// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The box car every wheel-joint scenario runs on: its figures against skelly's golden and DESIGN's working, its build as
// the world holds it, and the three calls of the wheel seam. The tyre's own friction comes from skelly's vehicle sources
// (src/sources_tests/box_car_tests.c3, which also stands the car on the ground and reads its loads); nothing here depends on
// it, so the seam is tried with a figure of the test's own.
module darg::tests::box_car_tests;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::box_car::theory;
import darg::box_car::wheel;
import darg::physics;
import darg::sim::content;
import darg::sim::tuning;
import darg::sim::vehicle_tuning;
import std::collections::list;
import std::math;

// A tyre friction that the seam's tests do not depend on, and the tests of the build neither.
const float SEAM_FRICTION = 0.9f;

// DESIGN's figures for the golden, which its working rounds to the digits it gives.
const float DESIGN_STANDING_HEIGHT = 0.6478f;
const float DESIGN_CHASSIS_STANDING_HEIGHT = 0.6662f;
const float DESIGN_LIFT = 0.007f;
const float DESIGN_REAR_LEFT_SHARE = 0.2391f;
const float DESIGN_REAR_RIGHT_SHARE = 0.2556f;
const float DESIGN_REAR_LEFT_LOAD = 3968.0f;
const float DESIGN_REAR_RIGHT_LOAD = 4224.0f;
const float DESIGN_TOLERANCE = 0.00006f;
const float DESIGN_LOAD_TOLERANCE = 1.0f;
const float NEAR = 0.0001f;
// How far off its joint's axis a driven, steered wheel may stand while the joint still holds it: the soft constraint gives a
// millimetre under the drive's reaction, which a gate of a later scenario will set from its own load.
const float SEPARATION_HELD = 0.005f;

const sz REAR_RIGHT = 2; // +x is the car's left, and the wheels come front pair first, the right wheel first
const sz REAR_LEFT = 3;

const float[<3>] UP = { 0.0f, 1.0f, 0.0f };
const float[<3>] LEFT = { 1.0f, 0.0f, 0.0f };
const float[<3>] FORWARD = { 0.0f, 0.0f, 1.0f };

fn car::Rig shipped_rig()
{
	return { .spec = documents::the_spec(), .tyre_friction = SEAM_FRICTION };
}

fn spec::Spec the_spec() => documents::the_spec();

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

// The spec read again from the box car's document `text`, in place of the one it ships: the reason it is refused, or an empty
// string where it is not.
fn String refused_with(String box_car_text)
{
	content::Refusal refusal;
	tuning::Tuning game = documents::game_tuning();
	vehicle_tuning::VehicleTuning cited = documents::cited_tuning();
	spec::Spec spec;
	if (spec::read(documents::golden_text(), box_car_text, &game, &cited, &spec, &refusal)) return "";
	return refusal.message().copy(tmem);
}

// `text` with the one place it holds `from` given `to`: a case that changed nothing would prove nothing.
fn String replaced_once(String text, String from, String to)
{
	sz at = text.index_of(from)!!;
	assert(!text[at + from.len..].contains(from), "the anchor %s occurs more than once", from);
	return string::tformat("%s%s%s", text[:at], to, text[at + from.len..]);
}

// ---- the figures ----

fn void the_box_car_has_the_goldens_figures() @test
{
	spec::Spec spec = the_spec();
	assert(near(spec.chassis_mass + 4.0f * spec.tyre_mass, spec.whole_mass, 0.01f), "the parts weigh %g kg, the whole %g", spec.chassis_mass + 4.0f * spec.tyre_mass, spec.whole_mass);
	assert(near(spec.whole_mass, 1687.0f, 0.01f), "the whole car weighs %g kg", spec.whole_mass);
	assert(near(spec.chassis_mass, 1580.6f, 0.01f), "the chassis weighs %g kg", spec.chassis_mass);
	assert(near(spec.tyre_radius, 0.375f) && near(spec.tyre_mass, 26.6f, 0.01f), "the tyre is %g m and %g kg", spec.tyre_radius, spec.tyre_mass);
	assert(near(
		spec.chassis_centre.x,
		-0.0245458f
	) && near(
		spec.chassis_centre.y,
		0.6591576f
	) && near(spec.chassis_centre.z, 0.0835235f), "the chassis centres at (%g, %g, %g)", spec.chassis_centre.x, spec.chassis_centre.y, spec.chassis_centre.z);
	assert(near(
		spec.whole_centre.x,
		-0.022997685f
	) && near(spec.whole_centre.y, 0.640794118f) && near(spec.whole_centre.z, 0.082670587f), "the whole car centres at (%g, %g, %g)", spec.whole_centre.x, spec.whole_centre.y, spec.whole_centre.z);
	assert(near(
		spec.chassis_inertia.x,
		2878.905f,
		0.01f
	) && near(
		spec.chassis_inertia.y,
		2971.520f,
		0.01f
	) && near(spec.chassis_inertia.z, 581.9576f, 0.01f), "the chassis turns with (%g, %g, %g)", spec.chassis_inertia.x, spec.chassis_inertia.y, spec.chassis_inertia.z);
	assert(spec.chassis_centre.x < 0.0f, "the chassis's mass is not off the midline");
}

fn void the_car_stands_on_its_lowest_wheel() @test
{
	spec::Spec spec = the_spec();
	assert(near(spec.lift(), DESIGN_LIFT, DESIGN_TOLERANCE), "the frame rises %g m", spec.lift());
	assert(near(theory::standing_height(&spec), DESIGN_STANDING_HEIGHT, DESIGN_TOLERANCE), "the whole car's centre stands %g m up", theory::standing_height(&spec));
	assert(near(theory::chassis_standing_height(&spec), DESIGN_CHASSIS_STANDING_HEIGHT, DESIGN_TOLERANCE), "the chassis's centre stands %g m up", theory::chassis_standing_height(&spec));
}

fn void the_corners_share_the_chassis_by_the_lever_rule() @test
{
	spec::Spec spec = the_spec();
	float[spec::WHEELS] shares = spec.corner_shares();
	float total;
	foreach (share : shares) total += share;
	assert(near(total, 1.0f), "the shares sum to %g", total);
	assert(near(
		shares[REAR_LEFT],
		DESIGN_REAR_LEFT_SHARE,
		DESIGN_TOLERANCE
	) && near(shares[REAR_RIGHT], DESIGN_REAR_RIGHT_SHARE, DESIGN_TOLERANCE), "the rear shares are %g and %g", shares[REAR_LEFT], shares[REAR_RIGHT]);
	float[spec::WHEELS] loads = theory::static_loads(&spec);
	assert(near(
		loads[REAR_LEFT],
		DESIGN_REAR_LEFT_LOAD,
		DESIGN_LOAD_TOLERANCE
	) && near(loads[REAR_RIGHT], DESIGN_REAR_RIGHT_LOAD, DESIGN_LOAD_TOLERANCE), "the rear loads are %g and %g N", loads[REAR_LEFT], loads[REAR_RIGHT]);
	float carried;
	foreach (load : loads) carried += load;
	assert(near(carried, theory::weight(&spec), 0.01f), "the corners carry %g N of a %g N car", carried, theory::weight(&spec));
	assert(shares[REAR_LEFT] < shares[REAR_RIGHT], "the lighter rear is not the left");
}

fn void a_springs_hertz_is_derived_from_the_body_frequency() @test
{
	spec::Spec spec = the_spec();
	float omega_body = 2.0f * (float)math::PI * spec.body_hertz;
	for (sz i = 0; i < spec::WHEELS; i++)
	{
		float omega_joint = 2.0f * (float)math::PI * spec.joint_hertz(i);
		// The same stiffness, met by the joint's reduced mass and by the sprung mass at the body frequency.
		float stiffness = spec.sprung_mass(i) * omega_body * omega_body;
		float solver = spec.reduced_mass(i) * omega_joint * omega_joint;
		assert(near(solver, stiffness, 0.0001f * stiffness), "corner %d's spring is %g N/m, the body's %g", i, solver, stiffness);
		assert(spec.reduced_mass(i) < spec.tyre_mass, "corner %d's reduced mass is %g kg, above the wheel's", i, spec.reduced_mass(i));
		float ratio = spec.joint_damping_ratio(i) / spec.body_damping_ratio;
		assert(near(ratio, spec.joint_hertz(i) / spec.body_hertz, 0.0001f), "corner %d's damping does not scale as its hertz", i);
	}
	assert(near(spec.rest(), spec.gravity / (omega_body * omega_body), 0.000001f), "the rest sag is %g m", spec.rest());
}

fn void the_steering_stop_clears_the_inner_wheels_lock() @test
{
	spec::Spec spec = the_spec();
	assert(spec.inner_lock() > spec.steering_lock, "the inner wheel turns %g rad, the lock is %g", spec.inner_lock(), spec.steering_lock);
	assert(spec.steering_limit >= spec.inner_lock(), "the stop of %g rad holds the inner wheel at %g", spec.steering_limit, spec.inner_lock());
}

// ---- the documents' refusals ----

fn void the_travel_must_be_the_goldens() @test
{
	String text = documents::box_car_text();
	assert(refused_with(text) == "", "the shipped box car is refused");
	String reason = refused_with(replaced_once(text, "\"bump\": 0.2", "\"bump\": 0.3"));
	assert(reason.contains("articulates"), "a travel of 0.5 m was not refused for it: %s", reason);
}

fn void the_steering_stop_must_clear_the_lock() @test
{
	String reason = refused_with(replaced_once(documents::box_car_text(), "\"limit_degrees\": 40.0", "\"limit_degrees\": 20.0"));
	assert(reason.contains("short of"), "a stop short of the lock was not refused for it: %s", reason);
}

fn void an_unknown_key_of_the_box_car_is_refused() @test
{
	String reason = refused_with(replaced_once(documents::box_car_text(), "\"travel\": {", "\"travel\": { \"extra\": 1.0,"));
	assert(reason.contains("extra is not a known key"), "an unknown key was not refused for it: %s", reason);
}

fn void a_tyre_of_sides_is_refused() @test
{
	content::Refusal refusal;
	tuning::Tuning game = documents::game_tuning();
	game.vehicle.tyre_sides = 8;
	vehicle_tuning::VehicleTuning cited = documents::cited_tuning();
	spec::Spec spec;
	assert(!spec::read(documents::golden_text(), documents::box_car_text(), &game, &cited, &spec, &refusal), "a tyre of cylinder sides was accepted for a car of spheres");
	assert(refusal.message().contains("spheres"), "the refusal does not say so: %s", refusal.message());
}

// ---- the build ----

fn void the_built_car_weighs_and_balances_as_the_golden() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	spec::Spec* spec = &rig.spec;
	assert(near(scenario.car.mass(), spec.whole_mass, 0.01f), "the bodies weigh %g kg", scenario.car.mass());
	float[<3>] centre = scenario.car.centre();
	float[<3>] expected = spec.whole_centre + UP * spec.lift();
	assert((centre - expected).length() < NEAR, "the car centres at (%g, %g, %g), not (%g, %g, %g)", centre.x, centre.y, centre.z, expected.x, expected.y, expected.z);
	assert(near(centre.y, theory::standing_height(spec)), "the car's centre is %g m up", centre.y);

	MassData chassis = physics::body_get_mass_data(scenario.car.chassis);
	assert(near(chassis.mass, spec.chassis_mass, 0.01f), "the chassis body weighs %g kg", chassis.mass);
	float[<3>] held = maths::vector(chassis.center);
	assert((held - spec.chassis_centre).length() < NEAR, "the chassis body's centre is (%g, %g, %g)", held.x, held.y, held.z);
	assert(near(
		chassis.inertia.cx.x,
		spec.chassis_inertia.x,
		0.01f
	) && near(
		chassis.inertia.cy.y,
		spec.chassis_inertia.y,
		0.01f
	) && near(chassis.inertia.cz.z, spec.chassis_inertia.z, 0.01f), "the chassis body turns with (%g, %g, %g)", chassis.inertia.cx.x, chassis.inertia.cy.y, chassis.inertia.cz.z);

	foreach (i, &wheel : scenario.car.wheels)
	{
		MassData tyre = physics::body_get_mass_data(wheel.body);
		assert(near(tyre.mass, spec.tyre_mass, 0.001f), "wheel %d weighs %g kg", i, tyre.mass);
		assert(near(tyre.inertia.cx.x, spec.axle_inertia(), 0.001f) && near(tyre.inertia.cy.y, spec.diameter_inertia(), 0.001f), "wheel %d turns with %g about its axle", i, tyre.inertia.cx.x);
		assert(near(spec.axle_inertia(), 1.870f, 0.001f), "a wheel's inertia is %g, not a disc's 1.870", spec.axle_inertia());
		Transform body = physics::body_get_transform(wheel.body);
		float[<3>] hub = maths::vector(body.p);
		assert(near(hub.y, spec.tyre_radius), "wheel %d's centre is %g m up, not a radius", i, hub.y);
	}
}

// What a ray down from above `x`, `z` meets first, as its height.
fn float height_at(harness::Scenario* scenario, float x, float z)
{
	RayResult hit = physics::world_cast_ray_closest(scenario.world, { x, 5.0f, z }, { 0.0f, -10.0f, 0.0f }, physics::default_query_filter());
	assert(hit.hit, "nothing is under (%g, %g)", x, z);
	return hit.point.y;
}

fn void the_chassis_is_the_tub_and_the_tyres_are_spheres() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	spec::Spec* spec = &rig.spec;
	float lift = spec.lift();
	float top = lift + spec.tub_position.y + spec.tub_half.y;
	assert(near(height_at(&scenario, 0.0f, spec.tub_position.z), top), "the tub's top is %g m up, not %g", height_at(&scenario, 0.0f, spec.tub_position.z), top);
	// The tub's ends: a ray along the chassis's length at the tub's mid height meets it at its end.
	float middle = lift + spec.tub_position.y;
	RayResult rear = physics::world_cast_ray_closest(scenario.world, { 0.0f, middle, -5.0f }, { 0.0f, 0.0f, 10.0f }, physics::default_query_filter());
	assert(rear.hit && near(rear.point.z, spec.tub_position.z - spec.tub_half.z), "the tub's rear is at %g m", rear.point.z);
	RayResult front = physics::world_cast_ray_closest(scenario.world, { 0.0f, middle, 5.0f }, { 0.0f, 0.0f, -10.0f }, physics::default_query_filter());
	assert(front.hit && near(front.point.z, spec.tub_position.z + spec.tub_half.z), "the tub's front is at %g m", front.point.z);
	// A tyre is a sphere of the tyre's radius at its hub: it stands a diameter high there and is lower beside its centre.
	foreach (wheel : spec.wheels)
	{
		assert(near(height_at(&scenario, wheel.hub.x, wheel.hub.z), 2.0f * spec.tyre_radius), "a tyre's top is %g m up", height_at(&scenario, wheel.hub.x, wheel.hub.z));
		float chord = math::sqrt(spec.tyre_radius * spec.tyre_radius - 0.2f * 0.2f);
		assert(near(height_at(&scenario, wheel.hub.x, wheel.hub.z + 0.2f), spec.tyre_radius + chord, 0.001f), "a tyre is not a sphere");
	}
}

fn void a_joint_has_the_frames_the_springs_and_the_stops_the_spec_derives() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	spec::Spec* spec = &rig.spec;
	foreach (i, &wheel : scenario.car.wheels)
	{
		JointId joint = wheel.joint;
		Transform a = physics::joint_get_local_frame_a(joint);
		Transform b = physics::joint_get_local_frame_b(joint);
		float[<3>] anchor = maths::vector(a.p);
		assert((anchor - spec.anchor(i)).length() < NEAR, "wheel %d's anchor is (%g, %g, %g)", i, anchor.x, anchor.y, anchor.z);
		assert(near(a.q.s, 0.5f) && near(a.q.v.x, 0.5f) && near(a.q.v.y, 0.5f) && near(a.q.v.z, 0.5f), "wheel %d's frame A is not the third of a turn about (1, 1, 1)", i);
		assert(near(b.q.s, 0.5f) && near(b.q.v.x, 0.5f) && near(b.q.v.y, 0.5f) && near(b.q.v.z, 0.5f), "wheel %d's frame B is not the third of a turn about (1, 1, 1)", i);
		assert(b.p.x == 0.0f && b.p.y == 0.0f && b.p.z == 0.0f, "wheel %d's frame B is off the wheel's centre", i);
		// Frame A's x is up, frame B's z is the axle.
		float[<3>] slide = maths::rotate(a.q, LEFT);
		float[<3>] axle = maths::rotate(b.q, FORWARD);
		assert((slide - UP).length() < NEAR, "wheel %d slides along (%g, %g, %g)", i, slide.x, slide.y, slide.z);
		assert((axle - LEFT).length() < NEAR, "wheel %d spins about (%g, %g, %g)", i, axle.x, axle.y, axle.z);

		assert(physics::wheel_joint_get_suspension_hertz(joint) == spec.joint_hertz(i), "wheel %d's spring is %g Hz", i, physics::wheel_joint_get_suspension_hertz(joint));
		assert(physics::wheel_joint_get_suspension_damping_ratio(joint) == spec.joint_damping_ratio(i), "wheel %d's damping ratio is %g", i, physics::wheel_joint_get_suspension_damping_ratio(joint));
		assert(near(
			physics::wheel_joint_get_lower_suspension_limit(joint),
			spec.rest() - spec.droop
		) && near(physics::wheel_joint_get_upper_suspension_limit(joint), spec.rest() + spec.bump), "wheel %d's travel is not its droop and bump about the rest", i);
		assert(physics::wheel_joint_is_spin_motor_enabled(joint) && physics::wheel_joint_get_max_spin_torque(joint) == 0.0f, "wheel %d's motor is not free", i);
		assert(physics::wheel_joint_is_steering_enabled(joint) && physics::wheel_joint_is_steering_limit_enabled(joint), "wheel %d's steering is not on", i);
		float reach = spec.wheels[i].steered ? spec.steering_limit : 0.0f;
		assert(physics::wheel_joint_get_lower_steering_limit(
			joint
		) == -reach && physics::wheel_joint_get_upper_steering_limit(
			joint
		) == reach, "wheel %d's steering reaches (%g, %g) rad", i, physics::wheel_joint_get_lower_steering_limit(joint), physics::wheel_joint_get_upper_steering_limit(joint));
		assert(physics::wheel_joint_get_steering_hertz(
			joint
		) == spec.steering.hertz && physics::wheel_joint_get_max_steering_torque(joint) == spec.steering.max_torque, "wheel %d's steering is not the tuning's", i);
	}
}

// ---- the seam ----

fn void a_fresh_wheel_reads_its_rest() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	foreach (i, &wheel : scenario.car.wheels)
	{
		wheel::State state = wheel.read(scenario.sub_step());
		assert(near(state.travel, rig.spec.rest()), "wheel %d's travel is %g m, the rest sag %g", i, state.travel, rig.spec.rest());
		assert(near(state.separation, 0.0f), "wheel %d is %g m off its joint", i, state.separation);
		assert(state.spin_speed == 0.0f && state.steering_angle == 0.0f && state.load == 0.0f && !state.grounded, "wheel %d is not at rest", i);
	}
}

fn void apply_sets_the_motor_and_the_steering() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	wheel::Command command = { .spin_speed = 3.0f, .spin_torque = 700.0f, .steer_angle = 0.2f };
	foreach (&wheel : scenario.car.wheels) wheel.apply(command);
	foreach (i, &wheel : scenario.car.wheels)
	{
		assert(physics::wheel_joint_get_spin_motor_speed(wheel.joint) == 3.0f && physics::wheel_joint_get_max_spin_torque(wheel.joint) == 700.0f, "wheel %d's motor is not as asked", i);
		float target = physics::wheel_joint_get_target_steering_angle(wheel.joint);
		assert(target == (rig.spec.wheels[i].steered ? 0.2f : 0.0f), "wheel %d's steering target is %g", i, target);
	}
}

fn void apply_wakes_the_chassis_only_when_the_command_changes() @test
{
	car::Rig rig = shipped_rig();
	harness::Config config = harness::defaults();
	config.world.enable_sleep = true;
	harness::Scenario scenario = harness::create(&rig, config);
	defer scenario.destroy();
	scenario.run(scenario.steps_for(3.0f));
	assert(!physics::body_is_awake(scenario.car.chassis), "the settled car is still awake");

	wheel::Command held = { };
	foreach (&wheel : scenario.car.wheels) wheel.apply(held);
	assert(!physics::body_is_awake(scenario.car.chassis), "a command that changed nothing woke the car");
	held.spin_torque = 100.0f;
	scenario.car.wheels[0].apply(held);
	assert(physics::body_is_awake(scenario.car.chassis), "a motor setter left a car asleep that was asked to drive");

	scenario.run(scenario.steps_for(3.0f));
	assert(!physics::body_is_awake(scenario.car.chassis), "the car did not settle again");
	scenario.car.wheels[1].apply({ .steer_angle = 0.1f });
	assert(physics::body_is_awake(scenario.car.chassis), "a steering change left the car asleep");
	scenario.run(scenario.steps_for(3.0f));
	scenario.car.wheels[REAR_LEFT].apply({ .steer_angle = 0.1f });
	assert(!physics::body_is_awake(scenario.car.chassis), "a steering target on an unsteered wheel woke the car");
}

fn void read_gives_what_the_wheel_did() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	float spin = 3.0f;
	float steer = 0.2f;
	wheel::Command[spec::WHEELS] commands;
	foreach (i, &command : commands) *command = { .spin_speed = spin, .spin_torque = 3000.0f, .steer_angle = steer };
	List{harness::Sample} samples = scenario.run_held(scenario.steps_for(1.0f), commands);
	harness::Sample last = samples[samples.len() - 1];
	foreach (i, state : last.wheels)
	{
		assert(near(state.spin_speed, spin, 0.05f * spin), "wheel %d spins at %g rad/s, the motor's %g", i, state.spin_speed, spin);
		float steered = rig.spec.wheels[i].steered ? steer : 0.0f;
		assert(near(state.steering_angle, steered, 0.01f), "wheel %d steers %g rad, not %g", i, state.steering_angle, steered);
		assert(state.grounded && state.load > 0.0f, "wheel %d does not press the ground", i);
		assert(state.separation < SEPARATION_HELD, "wheel %d is %g m off its joint", i, state.separation);
	}
	assert(last.velocity.z > 0.0f, "the car does not drive forward");
	assert(last.tick == samples.len(), "the sample counts %d steps of %d", last.tick, samples.len());
}
