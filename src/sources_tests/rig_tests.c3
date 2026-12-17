// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4's rig against what holds each of its figures: the golden skelly's own code gives at the pin, the typed vehicle read
// from the pinned sources, and the two tunings. Expected values are worked here from those documents and the model's boxes,
// never from the rig's own functions; a mutation of a document must move the figure that comes from it, which is what shows
// that no figure of the 4x4 is typed in code (STATE.md, criterion 1).
module darg::sources_tests::rig_tests;

import darg::scenario::fixture;
import darg::scenario::harness;
import darg::sim::assembly;
import darg::sim::command;
import darg::sim::content;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::tuning;
import darg::sim::vehicle;
import darg::sim::vehicle_tuning;
import darg::sim::wheel;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import darg::sources_tests::vehicle_tests;
import std::collections::list;
import std::math;

const String WHEEL_MODEL = "wheel_205r16";
// Floats hold what the golden's doubles give to 6e-8 of the figure: the gates leave a few times that.
const float SHARE = 0.00001f;
const float LOAD_SHARE_TOLERANCE = 0.00001f;
const float WHOLE_CENTRE_TOLERANCE = 0.001f;
const float WHEEL_MASS = 26.6f;

// The 4x4 as the typed vehicle reads it from the pinned sources, the two tunings as the game ships them, and the rig derived
// from them.
struct Pinned
{
	pins::Pins pins;
	cache::Cache sources;
	vehicle_source::Loaded loaded;
	vehicle::Vehicle driving;
	tuning::Tuning game;
	vehicle_tuning::VehicleTuning cited;
	rig::Rig rig;
}

fn void Pinned.open(&self)
{
	support::open(&self.pins, &self.sources);
	content::Refusal refusal;
	assert(vehicle_source::load(mem, &self.sources, support::VEHICLE, &self.loaded, &refusal), "the classic 4x4 is refused: %s", refusal.message());
	assembly::Documents documents;
	assert(vehicle_source::gather(&self.sources, support::VEHICLE, &documents, &refusal), "%s", refusal.message());
	assert(vehicle::read(mem, &self.loaded.assembly, documents.vehicles, &self.driving, &refusal), "the classic 4x4 does not drive: %s", refusal.message());
	assert(tuning::load((String)$embed("../../content/tuning.json"), &self.game, &refusal), "the shipped tuning: %s", refusal.message());
	assert(vehicle_tuning::load(support::shipped_vehicle_tuning_text(), self.pins.commit(), &self.cited, &refusal), "the vehicle tuning: %s", refusal.message());
	assert(rig::derive(&self.loaded.assembly, &self.driving, &self.cited, &self.game, &self.rig, &refusal), "the rig is refused: %s", refusal.message());
}

// The 4x4 a scenario runs on, with the rig's own figures.
fn fixture::Fixture Pinned.fixture(&self) => fixture::four_by_four(&self.rig, &self.loaded.assembly);

fn void Pinned.close(&self)
{
	self.driving.free();
	self.loaded.free(mem);
	self.sources.free();
}

fn bool near(float a, float b, float tolerance) => math::abs(a - b) <= tolerance;

fn bool within(float a, float b, float share) => math::abs(a - b) <= share * math::abs(b);

// The golden's wheel of `id`, in the driving section.
fn content::Node* golden_wheel(vehicle_tests::Golden* golden, String id)
{
	content::Node* driving = golden.reader.object(golden.root, "", "driving")!!;
	foreach (wheel : golden.reader.member(driving, "driving.", "wheels")!!.items)
	{
		if (golden.reader.name(wheel, "driving.wheels.", "id")!! == id) return wheel;
	}
	unreachable("the golden has no wheel %s", id);
}

// The index of the golden's wheel `id`, which its `staticLoadShares` follow.
fn sz golden_index(vehicle_tests::Golden* golden, String id)
{
	content::Node* driving = golden.reader.object(golden.root, "", "driving")!!;
	foreach (i, wheel : golden.reader.member(driving, "driving.", "wheels")!!.items)
	{
		if (golden.reader.name(wheel, "driving.wheels.", "id")!! == id) return i;
	}
	unreachable("the golden has no wheel %s", id);
}

fn content::Node* golden_driving(vehicle_tests::Golden* golden, String key) => golden.reader.member(golden.reader.object(golden.root, "", "driving")!!, "driving.", key)!!;

fn float number(vehicle_tests::Golden* golden, content::Node* parent, String scope, String key) => golden.reader.number(parent, scope, key)!!;

fn void the_chassis_and_the_whole_car_weigh_what_the_golden_does() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		content::Refusal refusal;
		vehicle_tests::Golden golden = vehicle_tests::read_golden(&refusal);
		content::Node* chassis = golden.partition("chassis");
		rig::Chassis* held = &pinned.rig.chassis;
		assert(near(held.mass, 1580.6f, 0.001f), "the chassis weighs %g kg", held.mass);
		assert(near(held.mass, number(&golden, chassis, "chassis.", "massKg"), 0.001f), "the chassis weighs %g kg, skelly's %g", held.mass, number(&golden, chassis, "chassis.", "massKg"));
		float[<3>] centre = golden.reader.vector(chassis, "chassis.", "centreOfMass")!!;
		assert((held.centre - centre).length() < 0.000001f, "the chassis centre is (%g, %g, %g)", held.centre.x, held.centre.y, held.centre.z);
		float[<3>] inertia = golden.reader.vector(chassis, "chassis.", "inertiaDiagonal")!!;
		for (usz axis = 0; axis < 3; axis++) assert(within(
			held.inertia[axis],
			inertia[axis],
			SHARE
		), "the chassis's inertia about axis %d is %g, skelly's %g", axis, held.inertia[axis], inertia[axis]);
		assert(held.friction == pinned.game.vehicle.chassis_friction);

		// The stowed spare is chassis kit, not a fifth wheel: the chassis weighs it, and the four wheels with it are the whole.
		float whole = number(&golden, golden.partition("whole"), "whole.", "massKg");
		assert(near(pinned.rig.total_mass(), whole, 0.01f), "the car weighs %g kg, skelly's %g", pinned.rig.total_mass(), whole);
		assert(pinned.loaded.assembly.stowed.len() == 1 && rig::CORNERS == 4);
	};
}

fn void the_corners_stand_where_the_golden_puts_its_wheels_and_hold_their_figures() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		content::Refusal refusal;
		vehicle_tests::Golden golden = vehicle_tests::read_golden(&refusal);
		content::Node* wheels = golden_driving(&golden, "wheels");
		content::Node* legs = golden_driving(&golden, "legs");
		content::Node* shares = golden_driving(&golden, "staticLoadShares");
		float[<3>] midline = { };
		float[<3>] mean;
		float[<3>] spread;
		foreach (wheel : wheels.items) mean += golden.reader.vector(wheel, "driving.wheels.", "axle")!! / 4.0f;
		foreach (wheel : wheels.items)
		{
			float[<3>] away = golden.reader.vector(wheel, "driving.wheels.", "axle")!! - mean;
			spread += away * away;
		}
		float[<3>] chassis_centre = pinned.rig.chassis.centre;
		bool[rig::CORNERS] seen;
		foreach (corner, &held : pinned.rig.corners)
		{
			String id = pinned.loaded.assembly.fittings[held.fitting].id.str();
			content::Node* expected = golden_wheel(&golden, id);
			String scope = string::tformat("%s.", id);
			float[<3>] axle = golden.reader.vector(expected, scope, "axle")!!;
			// The corners are left first and the front pair first, left being +x, whatever order the wheels were listed in.
			sz at = (axle.z > midline.z ? rig::FRONT_LEFT : rig::REAR_LEFT) + (axle.x > midline.x ? 0 : 1);
			assert(at == (sz)corner && !seen[corner], "%s is corner %d of the rig, the golden puts it at %d", id, corner, at);
			seen[corner] = true;

			assert(held.wheel.site == axle, "%s stands at (%g, %g, %g), the golden's axle (%g, %g, %g)", id, held.wheel.site.x, held.wheel.site.y, held.wheel.site.z, axle.x, axle.y, axle.z);
			wheel::Tyre* tyre = &held.wheel.tyre;
			assert(tyre.radius == number(&golden, expected, scope, "rollingRadius"), "%s rolls on %g m", id, tyre.radius);
			assert(tyre.width == number(&golden, expected, scope, "width"), "%s is %g m wide", id, tyre.width);
			assert(tyre.mass == number(&golden, expected, scope, "massKg"), "%s weighs %g kg", id, tyre.mass);
			assert(held.wheel.steered == golden.reader.flag(expected, scope, "steered")!!, "%s's steering", id);
			assert(held.wheel.steered == (corner < rig::REAR_LEFT));

			content::Node* grips = golden.reader.object(expected, scope, "tyre")!!;
			float along = number(&golden, golden.reader.object(grips, scope, "longitudinal")!!, scope, "friction");
			float across = number(&golden, golden.reader.object(grips, scope, "lateral")!!, scope, "friction");
			assert(tyre.friction == 0.5f * (along + across), "%s grips with %g, the mean of skelly's %g and %g", id, tyre.friction, along, across);

			content::Node* brake = golden.reader.object(expected, scope, "brake")!!;
			assert(held.brake.pedal == number(&golden, brake, scope, "pedal"), "%s's pedal brake holds %g N m", id, held.brake.pedal);
			assert(held.brake.handbrake == number(&golden, brake, scope, "handbrake"), "%s's handbrake holds %g N m", id, held.brake.handbrake);

			// A leg's share of the gearbox's output is divided between its wheels.
			long leg = golden.reader.integer(expected, scope, "leg")!!;
			float on_leg;
			foreach (other : wheels.items) on_leg += golden.reader.integer(other, "driving.wheels.", "leg")!! == leg ? 1.0f : 0.0f;
			content::Node* driven = legs.items[(usz)leg];
			assert(held.drive_share == number(&golden, driven, "driving.legs.", "share") / on_leg, "%s takes %g of the drive", id, held.drive_share);
			assert(held.final_drive == number(&golden, driven, "driving.legs.", "finalDrive"), "%s's final drive is %g", id, held.final_drive);

			// The lever rule on the chassis's centre, worked by hand: the springs carry the chassis, not the wheels under it.
			float lever = (chassis_centre.x - mean.x) / spread.x * (axle.x - mean.x) + (chassis_centre.z - mean.z) / spread.z * (axle.z - mean.z);
			assert(near(held.share, 0.25f + lever, LOAD_SHARE_TOLERANCE), "%s carries %g of the chassis, by hand %g", id, held.share, 0.25f + lever);
			// Skelly balances the whole build's centre, which the wheels move by under a thousandth of a share.
			float load = (float)shares.items[golden_index(&golden, id)].number;
			assert(near(held.share, load, WHOLE_CENTRE_TOLERANCE), "%s carries %g of the chassis, skelly's %g", id, held.share, load);
		}
		foreach (flag : seen) assert(flag, "a corner of the rig has no wheel");
	};
}

fn void the_brakes_and_the_drive_are_the_4x4s_by_hand() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		float[rig::CORNERS] pedal = { 900.0f, 900.0f, 850.0f, 850.0f };
		float[rig::CORNERS] handbrake = { 0.0f, 0.0f, 1700.0f, 1700.0f };
		foreach (i, &corner : pinned.rig.corners)
		{
			assert(corner.brake.pedal == pedal[i] && corner.brake.handbrake == handbrake[i], "corner %d brakes with %g and %g N m", i, corner.brake.pedal, corner.brake.handbrake);
			assert(corner.drive_share == 0.25f && corner.final_drive == 3.5f, "corner %d takes %g of the drive through %g", i, corner.drive_share, corner.final_drive);
		}

		rig::Drive* drive = &pinned.rig.drive;
		assert(drive.idle == 700.0f && drive.redline == 5200.0f, "the engine idles at %g and redlines at %g rpm", drive.idle, drive.redline);
		float[<2>][5] curve = { { 700.0f, 280.0f }, { 1800.0f, 360.0f }, { 3000.0f, 400.0f }, { 4200.0f, 370.0f }, { 5200.0f, 290.0f } };
		assert(drive.curve_count == 5, "the torque curve has %d points", drive.curve_count);
		for (usz i = 0; i < 5; i++) assert(drive.curve[i] == curve[i], "the curve's point %d is (%g, %g)", i, drive.curve[i].x, drive.curve[i].y);
		float[5] ratios = { 2.9f, 1.9f, 1.4f, 1.0f, 0.8f };
		assert(drive.gear_count == 5, "the gearbox has %d gears", drive.gear_count);
		for (usz i = 0; i < 5; i++) assert(drive.ratios[i] == ratios[i], "gear %d is %g", i + 1, drive.ratios[i]);
		assert(drive.reverse == 2.6f, "reverse is %g", drive.reverse);

		// The same figures as the golden holds them.
		content::Refusal refusal;
		vehicle_tests::Golden golden = vehicle_tests::read_golden(&refusal);
		content::Node* engine = golden_driving(&golden, "engine");
		content::Node* knots = golden.reader.member(engine, "driving.engine.", "torqueCurve")!!;
		foreach (i, knot : knots.items)
		{
			assert(drive.curve[i].x == (float)knot.items[0].number && drive.curve[i].y == (float)knot.items[1].number, "the curve's point %d is not the golden's", i);
		}
		content::Node* gearbox = golden_driving(&golden, "gearbox");
		foreach (i, ratio : golden.reader.member(gearbox, "driving.gearbox.", "ratios")!!.items) assert(drive.ratios[i] == (float)ratio.number, "gear %d is not the golden's", i + 1);
	};
}

fn void the_frame_stands_where_the_lowest_tyre_touches() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		content::Refusal refusal;
		vehicle_tests::Golden golden = vehicle_tests::read_golden(&refusal);
		// The export's wheel centres sit 7 mm below their rolling radius (L-H2CW5SSIRP6KKUPV): the frame stands that high.
		float lift = -1000.0f;
		foreach (wheel : golden_driving(&golden, "wheels").items)
		{
			float height = number(&golden, wheel, "driving.wheels.", "rollingRadius") - golden.reader.vector(wheel, "driving.wheels.", "axle")!![1];
			lift = math::max(lift, height);
		}
		assert(near(pinned.rig.standing_height, lift, 0.000001f), "the frame stands %g m up, the golden's lowest tyre needs %g", pinned.rig.standing_height, lift);
		assert(near(pinned.rig.standing_height, pinned.driving.standing_height(), 0.0f));
		assert(near(pinned.rig.standing_height, 0.007f, 0.000001f));
	};
}

// A wheel's inertia about its hub, worked by hand from the wheel model's boxes: the mass spread over them by volume, each a solid
// cuboid about the hub it is centred on.
fn float[<2>] hand_inertia(assembly::Assembly* car, float mass)
{
	assembly::Model* model;
	foreach (&candidate : car.models)
	{
		if (candidate.id.str() == WHEEL_MODEL) model = candidate;
	}
	assert(model != null, "the 4x4 draws no %s", WHEEL_MODEL);
	double volume;
	for (usz i = 0; i < model.box_count; i++)
	{
		double[<3>] size = car.model_boxes[(sz)(model.first_box + i)].max - car.model_boxes[(sz)(model.first_box + i)].min;
		volume += size.x * size.y * size.z;
	}
	double axle;
	double diameter;
	for (usz i = 0; i < model.box_count; i++)
	{
		double[<3>] size = car.model_boxes[(sz)(model.first_box + i)].max - car.model_boxes[(sz)(model.first_box + i)].min;
		double share = (double)mass * size.x * size.y * size.z / volume;
		axle += share / 12.0 * (size.y * size.y + size.z * size.z);
		diameter += share / 12.0 * (size.z * size.z + size.x * size.x);
	}
	return { (float)axle, (float)diameter };
}

fn void the_tyres_are_the_exports_wheel_with_the_inertia_of_its_boxes() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		float[<2>] inertia = hand_inertia(&pinned.loaded.assembly, WHEEL_MASS);
		foreach (i, &corner : pinned.rig.corners)
		{
			wheel::Tyre* tyre = &corner.wheel.tyre;
			assert(within(tyre.axle_inertia, inertia.x, SHARE), "corner %d's wheel turns with %g kg m2 about its axle, by hand %g", i, tyre.axle_inertia, inertia.x);
			assert(within(tyre.diameter_inertia, inertia.y, SHARE), "corner %d's wheel turns with %g kg m2 about a diameter, by hand %g", i, tyre.diameter_inertia, inertia.y);
			assert(tyre.rolling_resistance == pinned.cited.rolling_resistance, "the tyre rolls with %g", tyre.rolling_resistance);
			assert(tyre.sides == pinned.game.vehicle.tyre_sides);
			assert(corner.wheel.steering.hertz == pinned.game.vehicle.steering.hertz && corner.wheel.steering.max_torque == pinned.game.vehicle.steering.max_torque);
			assert(corner.wheel.hold.hertz == pinned.game.vehicle.hold.hertz && corner.wheel.hold.damping_ratio == pinned.game.vehicle.hold.damping_ratio);
		}
	};
}

// What each spring must be to stand its corner at its site, worked by hand from the golden's chassis: the spring carries its
// corner's share at the body's frequency, the joint reaches it through the reduced mass of the chassis, the wheel and the
// anchor's lever, and a hub sits at its site when its spring is a sag of g / w^2 under it.
fn void the_springs_are_sized_to_their_corners_static_shares_by_hand() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		content::Refusal refusal;
		vehicle_tests::Golden golden = vehicle_tests::read_golden(&refusal);
		content::Node* chassis = golden.partition("chassis");
		double mass = golden.reader.wide(chassis, "chassis.", "massKg")!!;
		double[<3>] centre = golden.reader.wide_vector(chassis, "chassis.", "centreOfMass")!!;
		double[<3>] inertia = golden.reader.wide_vector(chassis, "chassis.", "inertiaDiagonal")!!;
		double gravity = -(double)pinned.game.gravity.y;
		double omega = 2.0 * math::PI * pinned.cited.spring_hz;
		double sag = gravity / (omega * omega);
		content::Node* beams = golden_driving(&golden, "suspensionBeams");
		foreach (i, &corner : pinned.rig.corners)
		{
			wheel::Spring* spring = &corner.wheel.spring;
			assert(near(spring.rest, (float)sag, 0.000001f), "corner %d's spring sags %g m, by hand %g", i, spring.rest, sag);
			double sprung = mass * corner.share;
			double[<3>] anchor = { corner.wheel.site.x, corner.wheel.site.y - sag, corner.wheel.site.z };
			double[<3>] lever = anchor - centre;
			double reduced = 1.0 / (1.0 / mass + 1.0 / (double)corner.wheel.tyre.mass + lever.z * lever.z / inertia.x + lever.x * lever.x / inertia.z);
			double ratio = math::sqrt(sprung / reduced);
			assert(within(spring.hertz, (float)(pinned.cited.spring_hz * ratio), 0.0001f), "corner %d's joint hertz is %g, by hand %g", i, spring.hertz, pinned.cited.spring_hz * ratio);
			assert(within(
				spring.damping_ratio,
				(float)(pinned.cited.damping_ratio * ratio),
				0.0001f
			), "corner %d's damping ratio is %g, by hand %g", i, spring.damping_ratio, pinned.cited.damping_ratio * ratio);
			// A stiffness of share * mass * w^2 under that share's weight is compressed by g / w^2: the hub is at its site.
			assert(near((float)(sprung * omega * omega * spring.rest), (float)(sprung * gravity), 0.001f * (float)(sprung * gravity)), "corner %d's spring does not carry its share at its sag", i);
			// The travel is half the axle's articulation each way about the sag, as skelly's beams give it.
			float articulation = (float)beams.items[0].members[0].value.number;
			foreach (member : beams.items[0].members)
			{
				if (member.key == "articulationMetres") articulation = (float)member.value.number;
			}
			assert(spring.droop == 0.5f * articulation && spring.bump == 0.5f * articulation, "corner %d travels %g below and %g above its sag", i, spring.droop, spring.bump);
		}
	};
}

// The rig keeps the ride a scenario predicts from: the gravity it stands in, as a magnitude, and the body's frequency and damping
// the springs were sized to, each from the document that holds it.
fn void the_rig_holds_the_ride_it_was_sized_to() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		assert(near(pinned.rig.gravity, -pinned.game.gravity.y, 0.0f), "the rig's gravity is %g, the tuning's %g down", pinned.rig.gravity, pinned.game.gravity.y);
		assert(near(pinned.rig.ride_hertz, pinned.cited.spring_hz, 0.0f), "the rig's ride is %g Hz, the vehicle tuning's %g", pinned.rig.ride_hertz, pinned.cited.spring_hz);
		assert(near(
			pinned.rig.ride_damping_ratio,
			pinned.cited.damping_ratio,
			0.0f
		), "the rig's damping ratio is %g, the vehicle tuning's %g", pinned.rig.ride_damping_ratio, pinned.cited.damping_ratio);
	};
}

// A scenario reads the 4x4 in the golden's order (front right, front left, rear right, rear left), where the rig's is front left,
// front right, rear left, rear right: each place of the built car holds the other side's corner, at the rig's own site, and the
// commands of a full left lock, a throttle and the pedal reach the wheels they are for. The whole car weighs the chassis and its
// four tyres by hand.
fn void the_scenarios_fixture_builds_the_rig_in_the_goldens_order() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		// Golden place -> rig corner, by hand: FR 1, FL 0, RR 3, RL 2.
		sz[4] expected = { 1, 0, 3, 2 };
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		harness::Sample start = scenario.sample();
		float[<3>] origin = maths::vector(start.chassis.p);
		foreach (place, corner : expected)
		{
			float[<3>] hub = maths::vector(start.bodies[place].p) - origin;
			float[<3>] site = pinned.rig.corners[corner].wheel.site;
			assert(math::abs(hub.x - site.x) < 0.0001f && math::abs(hub.y - site.y) < 0.0001f && math::abs(hub.z - site.z) < 0.0001f, "place %d does not stand at the rig's corner %d", place, corner);
		}
		// The right front is the golden's first place and sits at the rig's negative x.
		assert(start.bodies[0].p.x < start.chassis.p.x && start.bodies[1].p.x > start.chassis.p.x, "the golden's first place is not on the right");

		// A full left lock turns the front pair, the left wheel the more, and leaves the rear pair straight.
		command::Command left = { .steer = -1.0f };
		wheel::Command[4] steered = scenario.commands(left);
		rig::Angles angles = pinned.rig.steering_angles(1.0f);
		assert(near(steered[1].steer_angle, angles.left, 0.00001f) && near(steered[0].steer_angle, angles.right, 0.00001f), "the lock does not reach the front pair as the rig has it");
		assert(steered[2].steer_angle == 0.0f && steered[3].steer_angle == 0.0f, "a rear wheel is steered");

		// The pedal holds each wheel with its own corner's torque.
		command::Command braked = { .brake = 1.0f };
		wheel::Command[4] stopped = scenario.commands(braked);
		foreach (place, corner : expected) assert(stopped[place].spin_torque == pinned.rig.corners[corner].brake.pedal, "place %d's pedal is not corner %d's", place, corner);

		float whole = pinned.rig.chassis.mass + 4.0f * WHEEL_MASS;
		assert(within(scenario.car.mass(), whole, 0.0001f), "the car weighs %g kg, by hand %g", scenario.car.mass(), whole);
		assert(near(fixture.standing_height(), pinned.rig.standing_height, 0.0f), "the car stands %g m, the rig's %g", fixture.standing_height(), pinned.rig.standing_height);
	};
}

fn void the_steering_follows_the_lock_by_ackermann_by_hand() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig* held = &pinned.rig;
		// The golden's wheels: the front axle at z = 1.34, the rear at -1.2, 0.743 m either side.
		float wheelbase = 1.34f + 1.2f;
		float half = 0.743f;
		assert(near(held.wheelbase(), wheelbase, 0.000001f) && near(held.half_track(), half, 0.000001f), "the wheelbase is %g and the half track %g", held.wheelbase(), held.half_track());
		assert(held.steering_lock == pinned.cited.steering_lock);
		float turn = math::tan(pinned.cited.steering_lock);
		float inner = math::atan(wheelbase * turn / (wheelbase - half * turn));
		float outer = math::atan(wheelbase * turn / (wheelbase + half * turn));
		rig::Angles left = held.steering_angles(1.0f);
		assert(near(left.left, inner, 0.00001f) && near(left.right, outer, 0.00001f), "full left turns the wheels %g and %g, by hand %g and %g", left.left, left.right, inner, outer);
		rig::Angles right = held.steering_angles(-1.0f);
		assert(near(right.left, -outer, 0.00001f) && near(right.right, -inner, 0.00001f), "full right turns the wheels %g and %g", right.left, right.right);
		rig::Angles straight = held.steering_angles(0.0f);
		assert(straight.left == 0.0f && straight.right == 0.0f);
		// The command scales the tangent of the centre-line wheel's angle, and is clamped.
		rig::Angles half_way = held.steering_angles(0.5f);
		assert(near(half_way.left, math::atan(wheelbase * 0.5f * turn / (wheelbase - half * 0.5f * turn)), 0.00001f), "half a command turns the inner wheel %g", half_way.left);
		rig::Angles past = held.steering_angles(3.0f);
		assert(past.left == left.left && past.right == left.right);
		// The joint's stop is the inner wheel's angle at full lock, past the lock itself, on the steered pair only.
		foreach (i, &corner : held.corners)
		{
			assert(near(corner.wheel.steering_limit, inner, 0.00001f), "corner %d's stop is %g rad, the inner wheel's %g", i, corner.wheel.steering_limit, inner);
			assert(corner.wheel.steering_limit > pinned.cited.steering_lock);
		}
	};
}

// The rig of a car whose parts are listed in the other order is the same car: wheels are found by where they stand and joined to
// their bodies by fitting, not by position in a list.
fn void the_fittings_taken_in_reverse_order_derive_the_same_corners() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		assembly::Assembly* car = &pinned.loaded.assembly;
		sz count = car.fittings.len();
		assembly::Assembly reversed = *car;
		List{assembly::Fitting} fittings;
		fittings.tinit();
		for (sz i = count - 1; i >= 0; i--) fittings.push(car.fittings[i]);
		reversed.fittings = fittings;
		vehicle::Vehicle backwards = pinned.driving;
		List{vehicle::Wheel} wheels;
		wheels.tinit();
		for (sz i = pinned.driving.wheels.len() - 1; i >= 0; i--)
		{
			vehicle::Wheel wheel = pinned.driving.wheels[i];
			wheel.fitting = count - 1 - wheel.fitting;
			wheels.push(wheel);
		}
		backwards.wheels = wheels;

		content::Refusal refusal;
		rig::Rig other;
		assert(rig::derive(&reversed, &backwards, &pinned.cited, &pinned.game, &other, &refusal), "the reversed fittings are refused: %s", refusal.message());
		assert(within(other.chassis.mass, pinned.rig.chassis.mass, SHARE), "the chassis weighs %g kg reversed, %g forward", other.chassis.mass, pinned.rig.chassis.mass);
		assert((other.chassis.centre - pinned.rig.chassis.centre).length() < 0.00001f);
		assert(other.standing_height == pinned.rig.standing_height);
		foreach (i, &corner : pinned.rig.corners)
		{
			rig::Corner* twin = &other.corners[i];
			String id = car.fittings[corner.fitting].id.str();
			assert(reversed.fittings[twin.fitting].id.str() == id, "corner %d is %s forward and %s reversed", i, id, reversed.fittings[twin.fitting].id.str());
			assert(twin.wheel.site == corner.wheel.site && twin.wheel.steered == corner.wheel.steered);
			assert(twin.brake.pedal == corner.brake.pedal && twin.brake.handbrake == corner.brake.handbrake);
			assert(twin.drive_share == corner.drive_share && twin.final_drive == corner.final_drive);
			assert(within(twin.share, corner.share, SHARE) && within(twin.wheel.spring.hertz, corner.wheel.spring.hertz, SHARE));
			assert(twin.wheel.tyre.axle_inertia == corner.wheel.tyre.axle_inertia && twin.wheel.tyre.friction == corner.wheel.tyre.friction);
		}
	};
}

// Each figure follows the document it comes from: change the document and the figure moves, which a figure typed in code would
// not.
fn void a_changed_document_moves_the_figure_it_holds() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		content::Refusal refusal;

		vehicle_tuning::VehicleTuning stiff = pinned.cited;
		stiff.spring_hz = 3.0f;
		stiff.damping_ratio = 0.5f;
		stiff.rolling_resistance = 0.03f;
		stiff.steering_lock = 0.4f;
		tuning::Tuning game = pinned.game;
		game.vehicle.chassis_friction = 0.9f;
		game.vehicle.tyre_sides = 16;
		game.vehicle.steering = { .hertz = 20.0f, .damping_ratio = 0.5f, .max_torque = 900.0f };
		game.vehicle.hold = { .hertz = 30.0f, .damping_ratio = 1.5f };
		game.gravity.y = -3.0f;
		rig::Rig other;
		assert(rig::derive(&pinned.loaded.assembly, &pinned.driving, &stiff, &game, &other, &refusal), "the changed documents are refused: %s", refusal.message());
		float omega = 2.0f * (float)math::PI * 3.0f;
		assert(other.chassis.friction == 0.9f);
		assert(other.steering_lock == 0.4f);
		foreach (i, &corner : other.corners)
		{
			assert(near(corner.wheel.spring.rest, 3.0f / (omega * omega), 0.000001f), "corner %d sags %g m", i, corner.wheel.spring.rest);
			assert(corner.wheel.tyre.rolling_resistance == 0.03f && corner.wheel.tyre.sides == 16);
			assert(corner.wheel.steering.hertz == 20.0f && corner.wheel.steering.max_torque == 900.0f);
			assert(corner.wheel.hold.hertz == 30.0f && corner.wheel.hold.damping_ratio == 1.5f);
			assert(!within(corner.wheel.spring.hertz, pinned.rig.corners[i].wheel.spring.hertz, 0.01f), "corner %d's spring is as it was", i);
		}
		float turn = math::tan(0.4f);
		float inner = math::atan(other.wheelbase() * turn / (other.wheelbase() - other.half_track() * turn));
		assert(near(other.corners[0].wheel.steering_limit, inner, 0.00001f));

		// The typed vehicle's own: a brake, a tyre, a drive and a suspension of another strength.
		vehicle::Vehicle changed = pinned.driving.held(tmem);
		foreach (&wheel : changed.wheels)
		{
			wheel.brake.pedal *= 2.0f;
			wheel.tyre.lateral.friction = 1.2f;
			wheel.mass = 30.0f;
		}
		// One leg's final drive and share, and one hanger's articulation: only the wheels on that leg and that hanger may follow.
		assert(changed.legs.len() == 2 && changed.hangers.len() == 2);
		changed.legs[0].final_drive = 4.0f;
		changed.legs[0].share = 0.3f;
		changed.gearbox.reverse = 3.0f;
		changed.engine.redline = 6000.0f;
		changed.curve[0] = { 700.0f, 300.0f };
		changed.ratios[0] = 3.1f;
		float articulation = pinned.driving.hangers[0].suspension.articulation;
		changed.hangers[0].suspension.articulation = 0.6f;
		assert(articulation != 0.6f);
		assert(rig::derive(&pinned.loaded.assembly, &changed, &pinned.cited, &pinned.game, &other, &refusal), "the changed vehicle is refused: %s", refusal.message());
		bool moved_leg;
		bool kept_leg;
		bool moved_hanger;
		bool kept_hanger;
		foreach (i, &corner : other.corners)
		{
			assert(corner.brake.pedal == 2.0f * pinned.rig.corners[i].brake.pedal, "corner %d's pedal brake follows the vehicle", i);
			assert(corner.wheel.tyre.friction == 0.5f * (pinned.driving.wheels[0].tyre.longitudinal.friction + 1.2f), "corner %d's grip follows the vehicle", i);
			assert(corner.wheel.tyre.mass == 30.0f);

			vehicle::Wheel* wheel = wheel_of(&changed, corner.fitting);
			assert(wheel.leg != vehicle::NONE && wheel.hanger != vehicle::NONE);
			// Each wheel has what its own leg and its own hanger give it, and no other wheel's.
			float final_drive = wheel.leg == 0 ? 4.0f : pinned.driving.legs[wheel.leg].final_drive;
			assert(corner.final_drive == final_drive, "corner %d's final drive is %g, its leg's %g", i, corner.final_drive, final_drive);
			float on_leg;
			foreach (&other_wheel : changed.wheels) on_leg += other_wheel.leg == wheel.leg ? 1.0f : 0.0f;
			assert(corner.drive_share == changed.legs[wheel.leg].share / on_leg, "corner %d takes %g of the drive", i, corner.drive_share);
			float travel = 0.5f * (wheel.hanger == 0 ? 0.6f : pinned.driving.hangers[wheel.hanger].suspension.articulation);
			assert(corner.wheel.spring.droop == travel && corner.wheel.spring.bump == travel, "corner %d travels %g, its hanger's %g", i, corner.wheel.spring.droop, travel);
			moved_leg = moved_leg || wheel.leg == 0;
			kept_leg = kept_leg || wheel.leg != 0;
			moved_hanger = moved_hanger || wheel.hanger == 0;
			kept_hanger = kept_hanger || wheel.hanger != 0;
			// The corners that kept their leg and their hanger are as they were.
			if (wheel.leg != 0) assert(corner.drive_share == pinned.rig.corners[i].drive_share);
			if (wheel.hanger != 0) assert(corner.wheel.spring.droop == pinned.rig.corners[i].wheel.spring.droop);
		}
		assert(moved_leg && kept_leg && moved_hanger && kept_hanger, "the change must reach some corners and miss others");
		assert(other.drive.reverse == 3.0f && other.drive.redline == 6000.0f && other.drive.curve[0].y == 300.0f && other.drive.ratios[0] == 3.1f);
	};
}

fn vehicle::Wheel* wheel_of(vehicle::Vehicle* driving, sz fitting)
{
	foreach (&wheel : driving.wheels)
	{
		if (wheel.fitting == fitting) return wheel;
	}
	unreachable("the vehicle has no road wheel at fitting %d", fitting);
}

fn String refusal_of(assembly::Assembly* car, vehicle::Vehicle* driving, vehicle_tuning::VehicleTuning* cited, tuning::Tuning* game)
{
	rig::Rig rig;
	content::Refusal refusal;
	assert(!rig::derive(car, driving, cited, game, &rig, &refusal), "a rig was derived where one is refused");
	return string::tformat("%s", refusal.message());
}

fn void refuses(Pinned* pinned, vehicle::Vehicle* driving, String what, String mentions)
{
	String message = refusal_of(&pinned.loaded.assembly, driving, &pinned.cited, &pinned.game);
	assert(message.contains(mentions), "%s: refused as \"%s\", which does not mention \"%s\"", what, message, mentions);
}

fn String id_of(Pinned* pinned, vehicle::Vehicle* driving, sz wheel) => pinned.loaded.assembly.fittings[driving.wheels[wheel].fitting].id.str();

fn void a_rig_refuses_a_car_it_cannot_build_naming_the_fitting() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();

		vehicle::Vehicle driving = pinned.driving.held(tmem);
		driving.wheels[2].fitting = 9999;
		refuses(&pinned, &driving, "a road wheel with no fitting", "which the assembly does not have");

		// A fitting that is no wheel in the assembly, or has no body, or is a wheel twice.
		driving = pinned.driving.held(tmem);
		assembly::Assembly car = pinned.loaded.assembly.held(tmem);
		car.fittings[driving.wheels[1].fitting].spin = false;
		String message = refusal_of(&car, &driving, &pinned.cited, &pinned.game);
		assert(message.contains(id_of(&pinned, &driving, 1)) && message.contains("does not spin"), "%s", message);
		car = pinned.loaded.assembly.held(tmem);
		car.fittings[driving.wheels[3].fitting].body.count = 0;
		message = refusal_of(&car, &driving, &pinned.cited, &pinned.game);
		assert(message.contains(id_of(&pinned, &driving, 3)) && message.contains("no body"), "%s", message);
		driving.wheels[1].fitting = driving.wheels[0].fitting;
		refuses(&pinned, &driving, "one fitting two road wheels", id_of(&pinned, &driving, 0));

		// A spinning fitting no road wheel rolls would be left out of the chassis and rolled by nothing.
		driving = pinned.driving.held(tmem);
		car = pinned.loaded.assembly.held(tmem);
		sz hub;
		foreach (i, &fitting : car.fittings)
		{
			if (!fitting.spin) hub = i;
		}
		car.fittings[hub].spin = true;
		message = refusal_of(&car, &driving, &pinned.cited, &pinned.game);
		assert(message.contains(car.fittings[hub].id.str()) && message.contains("no road wheel"), "%s", message);

		// Other than four wheels: three, five.
		driving = pinned.driving.held(tmem);
		(void)driving.wheels.pop();
		refuses(&pinned, &driving, "three wheels", "a rig has 4 road wheels, the vehicle 3");
		driving = pinned.driving.held(tmem);
		driving.wheels.push(driving.wheels[0]);
		refuses(&pinned, &driving, "five wheels", "a rig has 4 road wheels, the vehicle 5");

		// Two wheels at one corner: the second of them is named.
		driving = pinned.driving.held(tmem);
		driving.wheels[1].axle = driving.wheels[0].axle;
		refuses(&pinned, &driving, "two wheels at one corner", id_of(&pinned, &driving, 1));
		refuses(&pinned, &driving, "two wheels at one corner", "a second wheel at the");

		// A steered axle missing, or two of them.
		driving = pinned.driving.held(tmem);
		foreach (&wheel : driving.wheels) wheel.steered = false;
		message = refusal_of(&pinned.loaded.assembly, &driving, &pinned.cited, &pinned.game);
		assert(message.contains("does not steer") && message.contains("front"), "%s", message);
		driving = pinned.driving.held(tmem);
		foreach (&wheel : driving.wheels) wheel.steered = true;
		message = refusal_of(&pinned.loaded.assembly, &driving, &pinned.cited, &pinned.game);
		assert(message.contains("steers") && message.contains("rear"), "%s", message);

		// A wheel that hangs from no suspension.
		driving = pinned.driving.held(tmem);
		driving.wheels[2].hanger = vehicle::NONE;
		refuses(&pinned, &driving, "a wheel with no suspension", id_of(&pinned, &driving, 2));
		refuses(&pinned, &driving, "a wheel with no suspension", "hangs from no suspension");

		// More torque points than a rig holds.
		driving = pinned.driving.held(tmem);
		for (int i = 0; i < 20; i++) driving.curve.push({ 6000.0f + (float)i, 100.0f });
		refuses(&pinned, &driving, "too long a curve", "torque points");

		// More gears than a rig holds.
		driving = pinned.driving.held(tmem);
		for (int i = 0; i < 12; i++) driving.ratios.push(0.5f);
		refuses(&pinned, &driving, "too many gears", "10 gears");

		// A wheel driven by a leg the vehicle does not have, past the legs or below them.
		driving = pinned.driving.held(tmem);
		driving.wheels[1].leg = (sz)driving.legs.len();
		refuses(&pinned, &driving, "a leg past the last", id_of(&pinned, &driving, 1));
		refuses(&pinned, &driving, "a leg past the last", "a leg the vehicle does not have");
		driving.wheels[1].leg = -2;
		refuses(&pinned, &driving, "a leg below the first", "a leg the vehicle does not have");
	};
}

// An axle is two wheels abreast, within a centimetre: a wheel moved along the car beyond that is a staggered pair, which
// Ackermann would average into a wheelbase that no wheel has.
fn void a_rig_refuses_staggered_axles_and_takes_a_centimetre() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		for (sz moved = 0; moved < 4; moved++)
		{
			vehicle::Vehicle driving = pinned.driving.held(tmem);
			driving.wheels[moved].axle.z += 0.05f;
			String message = refusal_of(&pinned.loaded.assembly, &driving, &pinned.cited, &pinned.game);
			assert(message.contains(id_of(&pinned, &driving, moved)) && message.contains("two wheels abreast"), "wheel %d: %s", moved, message);

			driving = pinned.driving.held(tmem);
			driving.wheels[moved].axle.z += 0.005f;
			// The hub moved off its wheel's boxes by 5 mm is no longer round, which is another refusal's to make: the axle's is not.
			rig::Rig rig;
			content::Refusal refusal;
			if (!rig::derive(&pinned.loaded.assembly, &driving, &pinned.cited, &pinned.game, &rig, &refusal))
			{
				assert(!string::tformat("%s", refusal.message()).contains("abreast"), "wheel %d, 5 mm along: %s", moved, refusal.message());
			}
		}

		// The rear pair at 0.6 m apart along the car, each still in its own quadrant of the wheels' mean: four wheels at four
		// different places, which sorting them into quadrants alone lets through.
		vehicle::Vehicle driving = pinned.driving.held(tmem);
		foreach (&wheel : driving.wheels)
		{
			if (wheel.axle.z < 0.0f) wheel.axle.z += wheel.axle.x < 0.0f ? 0.3f : -0.3f;
		}
		String message = refusal_of(&pinned.loaded.assembly, &driving, &pinned.cited, &pinned.game);
		assert(message.contains("two wheels abreast") && message.contains("rear"), "%s", message);
	};
}

fn void a_rig_refuses_a_wheel_that_is_not_round_a_lock_inside_the_track_and_a_sideways_gravity() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();

		assembly::Assembly car = pinned.loaded.assembly.held(tmem);
		assembly::Fitting* fitting = &car.fittings[pinned.driving.wheels[0].fitting];
		car.boxes[(sz)fitting.body.first].max.z += 0.1;
		String message = refusal_of(&car, &pinned.driving, &pinned.cited, &pinned.game);
		assert(message.contains(fitting.id.str()) && message.contains("not round"), "%s", message);

		// A lock of 1.5 rad turns the car about a point inside its track: tan(1.5) * 0.743 m is far over the 2.54 m wheelbase.
		vehicle_tuning::VehicleTuning sharp = pinned.cited;
		sharp.steering_lock = 1.5f;
		message = refusal_of(&pinned.loaded.assembly, &pinned.driving, &sharp, &pinned.game);
		assert(message.contains("inside its track"), "%s", message);

		tuning::Tuning slanted = pinned.game;
		slanted.gravity = { 0.5f, -9.81f, 0.0f };
		message = refusal_of(&pinned.loaded.assembly, &pinned.driving, &pinned.cited, &slanted);
		assert(message.contains("straight down"), "%s", message);
	};
}
