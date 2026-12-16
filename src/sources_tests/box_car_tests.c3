// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The box car against skelly's own content, which only the sources' tests may read: its tyre's friction as the typed vehicle
// reads it from the pinned vehicles.json (the simulation reads no file, so the figure reaches the car as data in its rig),
// the box car's spec against what the typed vehicle says of the same 4x4, and the car settled on flat ground in the loads
// the lever rule gives it.
module darg::sources_tests::box_car_tests;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::box_car::theory;
import darg::box_car::tyre;
import darg::box_car::wheel;
import darg::physics;
import darg::sim::assembly;
import darg::sim::content;
import darg::sim::mass;
import darg::sim::vehicle;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import std::collections::list;
import std::math;

const float TOLERANCE = 0.0001f;
const String WHEEL_MODEL = "wheel_205r16";
// The settled car measures the loads within 0.002 % of the lever rule's, the sag within 0.01 % and the chassis 1.1 mm under its
// standing height, where the tyres sink into the ground. The gates leave a few times that.
const float LOAD_TOLERANCE = 0.005f; // of a corner's load
const float WEIGHT_TOLERANCE = 0.001f; // of the car's weight
const float HEIGHT_TOLERANCE = 0.003f; // m
const float SAG_TOLERANCE = 0.01f; // of the rest sag
const float REST_SPEED = 0.01f; // m/s
const float SETTLE_SECONDS = 3.0f;

// The 4x4 as the typed vehicle reads it from the pinned sources, and the friction of its tyre.
struct Pinned
{
	pins::Pins pins;
	cache::Cache sources;
	vehicle_source::Loaded loaded;
	vehicle::Vehicle driving;
	float tyre_friction;
}

fn void Pinned.open(&self)
{
	support::open(&self.pins, &self.sources);
	content::Refusal refusal;
	assert(vehicle_source::load(mem, &self.sources, support::VEHICLE, &self.loaded, &refusal), "the classic 4x4 is refused: %s", refusal.message());
	assembly::Documents documents;
	assert(vehicle_source::gather(&self.sources, support::VEHICLE, &documents, &refusal), "%s", refusal.message());
	assert(vehicle::read(mem, &self.loaded.assembly, documents.vehicles, &self.driving, &refusal), "the classic 4x4 does not drive: %s", refusal.message());
	assert(tyre::friction(&self.driving, &self.tyre_friction, &refusal), "the tyre: %s", refusal.message());
}

// The box car as the documents give it, on the pinned 4x4's tyre.
fn car::Rig Pinned.rig(&self) => { .spec = documents::the_spec(), .tyre_friction = self.tyre_friction };

fn void Pinned.close(&self)
{
	self.driving.free();
	self.loaded.free(mem);
	self.sources.free();
}

fn void the_tyre_is_the_mean_of_its_peaks_as_skelly_reads_them() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		vehicle::Tyre grip = pinned.driving.wheels[0].tyre;
		float friction = pinned.tyre_friction;
		assert(friction == 0.5f * (grip.lateral.friction + grip.longitudinal.friction), "the tyre grips with %g", friction);
		float least = math::min(grip.lateral.friction, grip.longitudinal.friction);
		float most = math::max(grip.lateral.friction, grip.longitudinal.friction);
		assert(friction > least && friction < most, "the tyre's %g is not between its peaks %g and %g", friction, least, most);
	};
}

// The friction the built tyres hold, read back from their shapes, is the mean of the pinned 4x4's own lateral and longitudinal
// peaks, worked here from the vehicle's wheels and not by the reader under test.
fn void the_built_tyres_grip_with_the_pinned_mean() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = { .spec = documents::the_spec(), .tyre_friction = pinned.tyre_friction };
		harness::Scenario scenario = harness::create(&rig, harness::defaults());
		defer scenario.destroy();
		foreach (i, &wheel : scenario.car.wheels)
		{
			vehicle::Tyre grip = pinned.driving.wheels[i].tyre;
			float mean = 0.5f * (grip.lateral.friction + grip.longitudinal.friction);
			float built = physics::shape_get_surface_material(wheel.shape).friction;
			assert(math::abs(built - mean) < TOLERANCE, "wheel %d's built tyre grips with %g, the pinned mean of its peaks %g", i, built, mean);
		}
	};
}

// The boxes the box car's document gives the wheel are the pinned wheel model's own, which the wheel's inertia is fitted to.
fn void the_wheels_boxes_are_the_pinned_models() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		spec::Spec spec = documents::the_spec();
		assembly::Model* model;
		foreach (&candidate : pinned.loaded.assembly.models)
		{
			if (candidate.id.str() == WHEEL_MODEL) model = candidate;
		}
		assert(model != null, "the 4x4 draws no %s", WHEEL_MODEL);
		assert(model.box_count == spec.wheel_box_count, "the model has %d boxes, the box car's wheel %d", model.box_count, spec.wheel_box_count);
		for (usz i = 0; i < spec.wheel_box_count; i++)
		{
			mass::Box pinned_box = pinned.loaded.assembly.model_boxes[(sz)(model.first_box + i)];
			mass::Box ours = spec.wheel_boxes[i];
			// Exactly: the model's coordinates are powers of two, which the document and the spec hold without rounding.
			assert(pinned_box.min == ours.min && pinned_box.max == ours.max, "the wheel's box %d is not the model's", i);
		}
	};
}

fn void the_box_car_is_the_vehicle_skelly_reads() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		vehicle::Vehicle* driving = &pinned.driving;
		spec::Spec spec = documents::the_spec();
		assert(driving.wheels.len() == spec::WHEELS, "the 4x4 has %d road wheels", driving.wheels.len());
		foreach (i, &wheel : driving.wheels)
		{
			assert((wheel.axle - spec.wheels[i].hub).length() < TOLERANCE, "wheel %d stands at (%g, %g, %g)", i, wheel.axle.x, wheel.axle.y, wheel.axle.z);
			assert(math::abs(
				wheel.radius - spec.tyre_radius
			) < TOLERANCE && math::abs(wheel.mass - spec.tyre_mass) < TOLERANCE && math::abs(wheel.width - spec.tyre_width) < TOLERANCE, "wheel %d is not the box car's tyre", i);
			assert(wheel.steered == spec.wheels[i].steered, "wheel %d steers wrongly", i);
		}
		assert(math::abs(driving.standing_height() - spec.lift()) < TOLERANCE, "skelly stands the 4x4 %g m up, the box car %g", driving.standing_height(), spec.lift());
		List{float} shares;
		shares.tinit();
		content::Refusal refusal;
		assert(driving.static_load_shares(tmem, spec.chassis_centre, 0.0f, &shares, &refusal), "%s", refusal.message());
		float[spec::WHEELS] lever = spec.corner_shares();
		foreach (i, share : shares) assert(math::abs(share - lever[i]) < TOLERANCE, "skelly's corner %d takes %g of the chassis, the box car's %g", i, share, lever[i]);
	};
}

fn void the_car_comes_to_rest_in_the_loads_the_lever_rule_gives() @test
{
	@pool()
	{
		Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = { .spec = documents::the_spec(), .tyre_friction = pinned.tyre_friction };
		harness::Scenario scenario = harness::create(&rig, harness::defaults());
		defer scenario.destroy();
		List{harness::Sample} samples = scenario.run(scenario.steps_for(SETTLE_SECONDS));
		harness::Sample last = samples[samples.len() - 1];

		float speed = maths::vector(last.velocity).length();
		assert(speed < REST_SPEED, "the car still moves at %g m/s after %g s", speed, SETTLE_SECONDS);
		float[spec::WHEELS] expected = theory::static_loads(&rig.spec);
		float total;
		foreach (i, state : last.wheels)
		{
			assert(state.grounded, "wheel %d is off the ground", i);
			assert(math::abs(state.load - expected[i]) <= LOAD_TOLERANCE * expected[i], "wheel %d carries %g N, the lever rule's %g", i, state.load, expected[i]);
			assert(math::abs(state.travel - rig.spec.rest()) <= SAG_TOLERANCE * rig.spec.rest(), "wheel %d stands %g m up its spring, the rest sag %g", i, state.travel, rig.spec.rest());
			total += state.load;
		}
		assert(math::abs(total - theory::weight(&rig.spec)) <= WEIGHT_TOLERANCE * theory::weight(&rig.spec), "the wheels carry %g N of a %g N car", total, theory::weight(&rig.spec));
		float height = last.chassis.p.y + rig.spec.chassis_centre.y;
		assert(math::abs(height - theory::chassis_standing_height(&rig.spec)) <= HEIGHT_TOLERANCE, "the chassis's centre stands %g m up, not %g", height, theory::chassis_standing_height(&rig.spec));
	};
}
