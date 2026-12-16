// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the classic 4x4 drives, read from the pinned sources, against what skelly's own drive spike reads of it at the pin
// (the golden's `driving` section, tools/skelly-golden), and the tuning that stands in for skelly's code constants, which must
// cite the pinned commit.
module darg::sources_tests::driving_tests;

import darg::sim::assembly;
import darg::sim::content;
import darg::sim::vehicle;
import darg::sim::vehicle_tuning;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import std::collections::list;
import std::math;

// How far a figure of skelly's may differ: metres and kilograms as the golden's own tolerance gives them, shares as floats sum.
const float TOLERANCE = 0.001f;
const float SHARE_TOLERANCE = 0.00001f;

// The golden's driving section, read as skelly gave it.
struct Driving
{
	content::Reader reader;
	content::Node* root;
	content::Node* driving;
}

fn Driving read_driving(content::Refusal* refusal)
{
	Driving golden = { .reader = { .document = "classic_4x4_golden.json", .refusal = refusal } };
	golden.root = golden.reader.parse(support::golden_text())!!;
	golden.driving = golden.reader.object(golden.root, "", "driving")!!;
	return golden;
}

fn float Driving.number(&self, content::Node* parent, String key) => (float)self.reader.wide(parent, "", key)!!;

fn content::Node* Driving.object(&self, content::Node* parent, String key) => self.reader.object(parent, "", key)!!;

fn content::Node* Driving.array(&self, content::Node* parent, String key) => self.reader.array(parent, "", key, 0, 64)!!;

fn String Driving.id(&self, content::Node* parent) => self.reader.name(parent, "", "id")!!;

fn float Driving.at(&self, content::Node* array, sz i) => (float)array.items[i].number;

// Whether `grip` is the golden's `expected`.
fn bool same_grip(Driving* golden, vehicle::Grip grip, content::Node* expected)
{
	return grip.friction == golden.number(expected, "friction") && grip.peak_slip == golden.number(expected, "peakSlip") && grip.relaxation == golden.number(expected, "relaxationMetres");
}

// A fitting's id, in the assembly the vehicle was read beside.
fn String id_of(assembly::Assembly* car, sz fitting) => car.fittings[fitting].id.str();

fn void the_classic_4x4_drives_as_skelly_reads_it() @test
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		content::Refusal refusal;
		vehicle_source::Loaded loaded;
		assert(vehicle_source::load(mem, &sources, support::VEHICLE, &loaded, &refusal), "the classic 4x4 is refused: %s", refusal.message());
		defer loaded.free(mem);
		assembly::Documents documents;
		assert(vehicle_source::gather(&sources, support::VEHICLE, &documents, &refusal), "%s", refusal.message());
		assembly::Assembly* car = &loaded.assembly;
		vehicle::Vehicle driving;
		assert(vehicle::read(mem, car, documents.vehicles, &driving, &refusal), "the classic 4x4 does not drive: %s", refusal.message());
		defer driving.free();
		Driving golden = read_driving(&refusal);

		// The road wheels, each as skelly reads it, in skelly's order and no others.
		content::Node* wheels = golden.array(golden.driving, "wheels");
		assert(wheels.items.len() == driving.wheels.len(), "the 4x4 has %d road wheels, skelly's %d", driving.wheels.len(), wheels.items.len());
		foreach (i, expected : wheels.items)
		{
			vehicle::Wheel* wheel = &driving.wheels[i];
			String id = golden.id(expected);
			assert(id_of(car, wheel.fitting) == id, "road wheel %d is %s, skelly's %s", i, id_of(car, wheel.fitting), id);
			float[<3>] axle = golden.reader.vector(expected, id, "axle")!!;
			assert((wheel.axle - axle).length() < TOLERANCE, "%s stands at (%g, %g, %g)", id, wheel.axle.x, wheel.axle.y, wheel.axle.z);
			assert(math::abs(wheel.radius - golden.number(expected, "rollingRadius")) < TOLERANCE, "%s rolls on %g m", id, wheel.radius);
			assert(math::abs(wheel.width - golden.number(expected, "width")) < TOLERANCE, "%s is %g m wide", id, wheel.width);
			assert(math::abs(wheel.mass - golden.number(expected, "massKg")) < TOLERANCE, "%s weighs %g kg", id, wheel.mass);
			assert(wheel.steered == golden.reader.flag(expected, id, "steered")!!, "%s steers wrongly", id);
			assert(wheel.leg == golden.reader.integer(expected, id, "leg")!!, "%s is driven by leg %d", id, wheel.leg);
			content::Node* brake = golden.object(expected, "brake");
			assert(math::abs(
				wheel.brake.pedal - golden.number(brake, "pedal")
			) < TOLERANCE && math::abs(wheel.brake.handbrake - golden.number(brake, "handbrake")) < TOLERANCE, "%s brakes with %g and %g", id, wheel.brake.pedal, wheel.brake.handbrake);
			content::Node* tyre = golden.object(expected, "tyre");
			assert(same_grip(
				&golden,
				wheel.tyre.longitudinal,
				golden.object(tyre, "longitudinal")
			) && same_grip(&golden, wheel.tyre.lateral, golden.object(tyre, "lateral")), "%s grips unlike skelly's", id);
		}

		// The engine and its gearbox.
		content::Node* engine = golden.object(golden.driving, "engine");
		assert(driving.engine.idle == golden.number(engine, "idleRevs") && driving.engine.redline == golden.number(engine, "redlineRevs"));
		assert(driving.engine.braking == golden.number(engine, "brakingNm") && driving.engine.start_seconds == golden.number(engine, "startSimSeconds"));
		assert(driving.engine.fuel.str() == golden.reader.name(engine, "engine.", "fuel")!!);
		content::Node* points = golden.array(engine, "torqueCurve");
		assert(driving.engine.curve.count == points.items.len(), "the engine's curve has %d points", driving.engine.curve.count);
		foreach (i, point : points.items)
		{
			float[<2>] held = driving.curve[driving.engine.curve.first + i];
			assert(held.x == golden.at(point, 0) && held.y == golden.at(point, 1), "the engine's torque point %d is (%g, %g)", i, held.x, held.y);
		}
		content::Node* gearbox = golden.object(golden.driving, "gearbox");
		content::Node* ratios = golden.array(gearbox, "ratios");
		assert(driving.gearbox.ratios.count == ratios.items.len(), "the gearbox has %d forward gears", driving.gearbox.ratios.count);
		foreach (i, ratio : ratios.items) assert(driving.ratios[driving.gearbox.ratios.first + i] == (float)ratio.number, "gear %d is %g", i, driving.ratios[driving.gearbox.ratios.first + i]);
		assert(driving.gearbox.shift == MANUAL && golden.reader.name(gearbox, "gearbox.", "shift")!! == "manual");
		assert(driving.gearbox.shift_seconds == golden.number(gearbox, "shiftSimSeconds") && driving.gearbox.slip_seconds == golden.number(gearbox, "slipSimSeconds"));
		assert(driving.gearbox.reverse == golden.number(gearbox, "reverseRatio"));
		assert(math::abs(driving.low_range - golden.number(golden.driving, "lowRange")) < SHARE_TOLERANCE, "the low range is %g", driving.low_range);

		// The legs of the drive, and the couplings turning their outputs together.
		content::Node* legs = golden.array(golden.driving, "legs");
		assert(legs.items.len() == driving.legs.len(), "the drive has %d legs", driving.legs.len());
		foreach (i, expected : legs.items)
		{
			assert(id_of(car, driving.legs[i].fitting) == golden.id(expected), "leg %d is %s", i, id_of(car, driving.legs[i].fitting));
			assert(math::abs(
				driving.legs[i].share - golden.number(expected, "share")
			) < SHARE_TOLERANCE && driving.legs[i].final_drive == golden.number(expected, "finalDrive"), "leg %d shares %g at %g", i, driving.legs[i].share, driving.legs[i].final_drive);
		}
		// skelly's couplings are lists of outputs, each a list of legs.
		sz output;
		foreach (coupling, outputs : golden.array(golden.driving, "couplings").items)
		{
			foreach (expected : outputs.items)
			{
				assert(output < driving.outputs.len() && driving.outputs[output].coupling == (sz)coupling, "output %d is of coupling %d", output, coupling);
				vehicle::Span held = driving.outputs[output].legs;
				assert(held.count == expected.items.len(), "output %d has %d legs", output, held.count);
				foreach (k, leg : expected.items) assert(driving.coupled_legs[held.first + k] == (sz)leg.number, "output %d turns leg %d", output, driving.coupled_legs[held.first + k]);
				output++;
			}
		}
		assert(output == driving.outputs.len(), "the drive has %d coupled outputs, skelly's %d", driving.outputs.len(), output);

		// What each wheel carries at rest, by skelly's lever rule on the whole build's centre, with the tuning's least share.
		vehicle_tuning::VehicleTuning tuning;
		assert(vehicle_tuning::load(support::shipped_vehicle_tuning_text(), pins.commit(), &tuning, &refusal), "%s", refusal.message());
		content::Node* whole = golden.object(golden.root, "whole");
		List{float} shares;
		assert(driving.static_load_shares(
			tmem,
			golden.reader.vector(whole, "whole.", "centreOfMass")!!,
			tuning.min_load_share,
			&shares,
			&refusal
		), "the load shares are refused: %s", refusal.message());
		content::Node* expected_shares = golden.array(golden.driving, "staticLoadShares");
		assert(expected_shares.items.len() == shares.len());
		foreach (i, share : expected_shares.items) assert(math::abs(shares[i] - (float)share.number) < SHARE_TOLERANCE, "road wheel %d carries %g, skelly's %g", i, shares[i], share.number);

		// The suspension: each wheel hangs from its own axle's, and each axle is one beam.
		foreach (&wheel : driving.wheels)
		{
			String axle = wheel.axle.z > 0.0f ? "front_axle" : "rear_axle";
			assert(wheel.hanger >= 0 && id_of(car, driving.hangers[wheel.hanger].fitting) == axle, "%s does not hang from %s", id_of(car, wheel.fitting), axle);
		}
		List{vehicle::Beam} beams = driving.beams(tmem);
		content::Node* expected_beams = golden.array(golden.driving, "suspensionBeams");
		assert(expected_beams.items.len() == beams.len(), "the 4x4 has %d beams, skelly's %d", beams.len(), expected_beams.items.len());
		foreach (i, expected : expected_beams.items)
		{
			vehicle::Beam* beam = &beams[i];
			content::Node* ends = golden.array(expected, "ends");
			content::Node* offsets = golden.array(expected, "offsets");
			assert(id_of(car, driving.hangers[beam.hanger].fitting) == golden.reader.name(expected, "", "fittingId")!!, "beam %d hangs from %s", i, id_of(car, driving.hangers[beam.hanger].fitting));
			// The kind is the hanger's suspension; the riders (the springs a beam carries) are not compared, as darg's chassis is one
			// rigid body and the typed vehicle does not keep them.
			String kind = golden.reader.name(expected, "", "kind")!!;
			assert(driving.hangers[beam.hanger].suspension.kind == (kind == "solid"
				? vehicle::SuspensionKind.SOLID
				: vehicle::SuspensionKind.BOGIE) && (kind == "solid" || kind == "bogie"), "beam %d is a %s in skelly", i, kind);
			assert(beam.ends[0] == (sz)ends.items[0].number && beam.ends[1] == (sz)ends.items[1].number && beam.along == golden.reader.integer(
				expected,
				"",
				"along"
			)!!, "beam %d joins the wrong wheels", i);
			assert((beam.pivot - golden.reader.vector(expected, "", "pivot")!!).length() < SHARE_TOLERANCE, "beam %d turns about the wrong point", i);
			assert(math::abs(
				beam.offsets.x - golden.at(offsets, 0)
			) < SHARE_TOLERANCE && math::abs(beam.offsets.y - golden.at(offsets, 1)) < SHARE_TOLERANCE, "beam %d has ends at (%g, %g)", i, beam.offsets.x, beam.offsets.y);
			assert(beam.articulation == golden.number(expected, "articulationMetres"), "beam %d articulates %g m", i, beam.articulation);
			assert(math::abs(beam.twist_share - golden.number(expected, "twistShare")) < SHARE_TOLERANCE, "beam %d twists %g", i, beam.twist_share);
		}
	};
}

fn void the_shipped_tuning_cites_the_pinned_skelly_commit() @test
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		vehicle_tuning::VehicleTuning tuning;
		content::Refusal refusal;
		assert(vehicle_tuning::load(support::shipped_vehicle_tuning_text(), pins.commit(), &tuning, &refusal), "the shipped vehicle tuning: %s", refusal.message());
		// Another pin has every stand-in checked again.
		assert(!vehicle_tuning::load(support::shipped_vehicle_tuning_text(), "0000000000000000000000000000000000000000", &tuning, &refusal));
		assert(refusal.message().contains("skelly.commit must be the skelly commit the vehicle sources pin"), "%s", refusal.message());
	};
}
