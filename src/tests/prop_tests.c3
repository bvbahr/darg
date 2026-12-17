// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course's props as bodies of the simulation (D-YSJDWFH3TAOY6YOA): they weigh what they were authored to, settle where
// they were put, are pushed by a target that runs into them, are drawn between the two latest poses the simulation
// recorded of them, and go back to their authored pose, at rest and awake, when reset, from sleep as well. The
// fixture course's crate stands in the path of its target, which runs from 10 m south of it at 5 m/s, and its cone and
// wedge stand clear of it.
module darg::tests::prop_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::solid;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::io;
import std::math;
import std::math::quaternion;

const usz CRATE = 0;
const usz CONE = 1;
const usz WEDGE = 2;
// The cone is a frustum of a 0.5 m square base, a 0.2 m square top and 0.6 m height: h / 3 (A1 + A2 + sqrt (A1 A2)).
const float CONE_VOLUME = 0.6f / 3.0f * (0.25f + 0.04f + 0.1f);
// The crate is a 0.6 m cube of 20 kg: m (a^2 + b^2) / 12 about an axis through its centre.
const float CRATE_INERTIA = 20.0f * (0.36f + 0.36f) / 12.0f;
// Mass in kilograms, to within what Box3D's float arithmetic gives a body of 20 to 40 kg.
const float MASS_TOLERANCE = 0.001f;
const float INERTIA_SHARE = 0.01f;
// A prop at rest on level ground settles under a millimetre in three seconds.
const float SETTLE_SECONDS = 3.0f;
const float SETTLED = 0.001f;
// The target reaches the crate 1.74 s in and carries it along ahead of it as far as the end of its run.
const float KNOCK_SECONDS = 4.5f;
const float KNOCKED_DISTANCE = 5.0f;
// A thrown prop has left the ground and not yet landed for the first steps after it is thrown.
const int THROWN_STEPS = 6;
const float THROWN_SPEED = 5.0f;
const physics::Vec3 SPIN = { 8.0f, 5.0f, 3.0f };

alias Scene = sim_scene::Scene;
alias angle_between = sim_scene::angle_between;
alias same_transform_bits = sim_scene::same_transform_bits;

fn void Scene.fixture(&self) => self.open(fixtures::fixture_course_texts());

// The fixture course with its mover not colliding, so the props rest.
fn void Scene.quiet(&self) => self.open(sim_scene::without_contact());

// The simulation stepped, idle, for `seconds`.
fn void Scene.step_for(&self, float seconds)
{
	int steps = (int)(seconds * self.tuning.step_hz + 0.5f);
	for (int i = 0; i < steps; i++) self.sim.step(command::IDLE);
}

fn BodyId Scene.body(&self, usz i) => self.sim.course.props[(sz)i].solid.body;

fn pose::Transform Scene.placed(&self, usz i) => self.sim.course.props[(sz)i].solid.transform();

fn float Scene.drift(&self, usz i) => (self.placed(i).position - self.course.props[(sz)i].transform.position).length();

fn float Scene.speed(&self, usz i) => solid_speed(self.body(i));

fn float solid_speed(BodyId body)
{
	physics::Vec3 v = physics::body_get_linear_velocity(body);
	return math::sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
}

// The largest difference of a component of two rotations written with the signs that agree: a turn of an angle moves
// components by about half of it, so this tells a half-way rotation from either end of a step a few hundredths of a
// radian long, which an angle of a dot product near 1 cannot.
fn float component_gap(quaternion::Quat a, quaternion::Quat b)
{
	float dot = a.v[0] * b.v[0] + a.v[1] * b.v[1] + a.v[2] * b.v[2] + a.v[3] * b.v[3];
	float sign = dot < 0.0f ? -1.0f : 1.0f;
	float gap = 0.0f;
	for (int i = 0; i < 4; i++) gap = math::max(gap, math::abs(a.v[i] - sign * b.v[i]));
	return gap;
}

fn float position_gap(frame::Vec3 a, frame::Vec3 b) => (a - b).length();

// A prop is thrown up, spinning, and left to fly.
fn void throw_prop(BodyId body, float sideways)
{
	physics::body_set_linear_velocity(body, { sideways, THROWN_SPEED, 0.0f });
	physics::body_set_angular_velocity(body, SPIN);
}

// --- the weight ---------------------------------------------------------------------------------------------------

fn void props_weigh_what_they_were_authored_to() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	float crate = physics::body_get_mass(scene.body(CRATE));
	assert(math::abs(crate - 20.0f) < MASS_TOLERANCE, "the crate weighs %g kg, authored 20", crate);
	// A density over a shape that is not a box: the cone's volume is a frustum's, which the test works out on its own.
	float cone = physics::body_get_mass(scene.body(CONE));
	assert(math::abs(cone - 400.0f * CONE_VOLUME) < MASS_TOLERANCE * 10.0f, "the cone weighs %g kg, its density over its volume is %g", cone, 400.0f * CONE_VOLUME);
	// A mass over a profile: the wedge's volume is a triangular prism's (0.8 m by 0.4 m, half of it, over a metre).
	float wedge = physics::body_get_mass(scene.body(WEDGE));
	assert(math::abs(wedge - 40.0f) < MASS_TOLERANCE, "the wedge weighs %g kg, authored 40", wedge);
	// The inertia is the shape's, whatever the mass was authored as: a cube of 20 kg turns as m (a^2 + b^2) / 12.
	float inertia = physics::body_get_mass_data(scene.body(CRATE)).inertia.cx.x;
	assert(math::abs(inertia - CRATE_INERTIA) < CRATE_INERTIA * INERTIA_SHARE, "the crate's inertia is %g, a cube of its mass has %g", inertia, CRATE_INERTIA);
	io::printfn("weights: crate %g kg (20), cone %g kg (%g), wedge %g kg (40), crate inertia %g (%g)", crate, cone, 400.0f * CONE_VOLUME, wedge, inertia, CRATE_INERTIA);
}

// Each prop is made of its record's material: its friction is the material's, against a tyre of friction 1 the one
// the course's grip is read by.
fn void a_prop_has_the_friction_of_its_material() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	foreach (i, &prop : scene.course.props)
	{
		float wanted = scene.course.materials[(sz)prop.material].friction;
		float got = physics::shape_get_friction(scene.sim.course.props[i].solid.shape);
		assert(math::abs(got - wanted) < 1e-6f, "\"%s\" has friction %g, its material %g", prop.id.str(), got, wanted);
	}
	assert(scene.course.props.len() == 3);
}

// --- rest ---------------------------------------------------------------------------------------------------------

fn void props_set_down_on_the_ground_settle_under_a_millimetre_in_three_seconds() @test
{
	Scene scene;
	scene.quiet();
	defer scene.close();
	assert(!scene.course.targets[0].collides, "the mutation applied");
	scene.step_for(SETTLE_SECONDS);
	foreach (i, &prop : scene.course.props)
	{
		float drift = scene.drift((usz)i);
		float speed = scene.speed((usz)i);
		io::printfn("after %g s \"%s\" is %g m from where it was put, at %g m/s, awake %s", SETTLE_SECONDS, prop.id.str(), drift, speed, physics::body_is_awake(scene.body((usz)i)));
		assert(drift < SETTLED, "\"%s\" is %g m from where it was put after %g s", prop.id.str(), drift, SETTLE_SECONDS);
		assert(speed < SETTLED, "\"%s\" still moves at %g m/s after %g s", prop.id.str(), speed, SETTLE_SECONDS);
		assert(angle_between(scene.placed((usz)i).rotation, prop.transform.rotation) < 0.01f, "\"%s\" is turned", prop.id.str());
	}
}

// The shipped prop yard: every one of its props settles within a millimetre of where it was authored in three seconds,
// none moving a millimetre in the third second, and each weighs what it was authored to.
fn void the_shipped_prop_yard_carries_its_props_and_they_settle() @test
{
	Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	int cones = 0;
	int crates = 0;
	int blocks = 0;
	foreach (i, &prop : scene.course.props)
	{
		String id = prop.id.str();
		if (id.starts_with("yard_cone")) cones++;
		if (id.starts_with("yard_crate")) crates++;
		if (id.starts_with("yard_block")) blocks++;
		assert(prop.mass > 0.0f, "\"%s\" has no authored mass", id);
		float mass = physics::body_get_mass(scene.body((usz)i));
		assert(math::abs(mass - prop.mass) < prop.mass * 1e-5f, "\"%s\" weighs %g kg, authored %g", id, mass, prop.mass);
	}
	assert(cones == 12 && crates == 5 && blocks == 3 && scene.course.props.len() == 20, "the yard holds %d cones, %d crates and %d blocks", cones, crates, blocks);
	scene.step_for(SETTLE_SECONDS - 1.0f);
	pose::Transform[] before = mem::talloc_array(pose::Transform, scene.course.props.len());
	foreach (i, &prop : scene.course.props) before[i] = scene.placed((usz)i);
	scene.step_for(1.0f);
	float worst = 0.0f;
	foreach (i, &prop : scene.course.props)
	{
		float moved = position_gap(scene.placed((usz)i).position, before[i].position);
		worst = math::max(worst, moved);
		assert(moved < SETTLED, "\"%s\" moved %g m in the third second", prop.id.str(), moved);
		assert(scene.drift((usz)i) < SETTLED, "\"%s\" is %g m from where it was put", prop.id.str(), scene.drift((usz)i));
	}
	assert(worst < SETTLED);
	float farthest = 0.0f;
	foreach (i, &prop : scene.course.props) farthest = math::max(farthest, scene.drift((usz)i));
	io::printfn("the yard's %d props: the most one moved in the third second %g m, the farthest from its authored place %g m", scene.course.props.len(), worst, farthest);
}

// --- a moving target ----------------------------------------------------------------------------------------------

// The target runs into the crate and carries it along ahead of it; the cone and wedge it never nears stay.
fn void a_moving_target_pushes_a_prop() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	scene.step_for(KNOCK_SECONDS);
	frame::Vec3 pushed = scene.placed(CRATE).position - scene.course.props[CRATE].transform.position;
	io::printfn("the crate was pushed %g m north and %g m sideways after %g s; the cone moved %g m, the wedge %g m", pushed.z, pushed.x, KNOCK_SECONDS, scene.drift(CONE), scene.drift(WEDGE));
	assert(pushed.z >= KNOCKED_DISTANCE, "the target pushed the crate %g m north, expected %g", pushed.z, KNOCKED_DISTANCE);
	assert(scene.drift(CONE) < SETTLED && scene.drift(WEDGE) < SETTLED, "a prop the target never nears moved");
}

// The same course with a target that does not collide leaves the crate where it was put.
fn void a_target_that_does_not_collide_pushes_nothing() @test
{
	Scene scene;
	scene.quiet();
	defer scene.close();
	scene.step_for(KNOCK_SECONDS);
	assert(scene.drift(CRATE) < SETTLED, "a target that does not collide moved the crate %g m", scene.drift(CRATE));
}

// --- the reset ----------------------------------------------------------------------------------------------------

fn void assert_authored(Scene* scene, String when)
{
	foreach (i, &prop : scene.course.props)
	{
		BodyId body = scene.body((usz)i);
		pose::Transform authored = prop.transform;
		assert(physics::body_is_awake(body), "%s: the \"%s\" is asleep", when, prop.id.str());
		assert(same_transform_bits(scene.placed((usz)i), authored), "%s: the \"%s\" is not at its authored pose", when, prop.id.str());
		physics::Vec3 linear = physics::body_get_linear_velocity(body);
		physics::Vec3 angular = physics::body_get_angular_velocity(body);
		assert(linear.x == 0.0f && linear.y == 0.0f && linear.z == 0.0f && angular.x == 0.0f && angular.y == 0.0f && angular.z == 0.0f, "%s: the \"%s\" is moving", when, prop.id.str());
		pose::Pose* recorded = &scene.sim.course.props[i].pose;
		assert(same_transform_bits(recorded.previous, authored) && same_transform_bits(recorded.current, authored), "%s: the \"%s\" is not recorded at rest at its authored pose", when, prop.id.str());
		assert(same_transform_bits(
			recorded.between(0.0f),
			authored
		) && same_transform_bits(
			recorded.between(0.5f),
			authored
		) && same_transform_bits(recorded.between(1.0f), authored), "%s: the \"%s\" is not drawn at its authored pose at every alpha", when, prop.id.str());
	}
}

// The cone is authored turned 37 degrees about the vertical, so a reset that put it back unturned is told from one
// that put it back as authored.
fn void assert_turned_authored(Scene* scene)
{
	float authored = angle_between(scene.course.props[CONE].transform.rotation, pose::IDENTITY.rotation);
	assert(math::abs(authored - 37.0f * math::PI / 180.0f) < 1e-4f, "the cone is authored turned %g rad, expected 37 degrees", authored);
}

fn void a_reset_puts_every_prop_back_at_rest_and_awake() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	// The crate has been carried off by the target; the cone is thrown and spun and still in the air when it is reset.
	scene.step_for(KNOCK_SECONDS - THROWN_STEPS / (float)scene.tuning.step_hz);
	throw_prop(scene.body(CONE), 1.0f);
	for (int i = 0; i < THROWN_STEPS; i++) scene.sim.step(command::IDLE);
	assert(scene.drift(CRATE) > 1.0f, "before the reset the crate is %g m from its authored place", scene.drift(CRATE));
	assert(scene.drift(CONE) > 0.01f && scene.speed(CONE) > 1.0f, "before the reset the cone is in the air, %g m from its place at %g m/s", scene.drift(CONE), scene.speed(CONE));
	assert_turned_authored(&scene);
	float crate_was = scene.drift(CRATE);
	float cone_was = scene.drift(CONE);
	float cone_turned = angle_between(scene.placed(CONE).rotation, scene.course.props[CONE].transform.rotation);
	assert(cone_turned > 0.05f, "before the reset the cone is turned only %g rad from its authored rotation", cone_turned);
	scene.sim.reset_props();
	io::printfn("reset: the crate was %g m and the cone %g m and %g rad from their authored places", crate_was, cone_was, cone_turned);
	assert_authored(&scene, "right after the reset");
	// And it stays: stepped on, a reset prop rests where it was authored (the target has run on, away from it).
	scene.step_for(1.0f);
	assert(scene.drift(CONE) < SETTLED && scene.drift(WEDGE) < SETTLED, "a prop reset in the air did not land where it was authored");
	assert(scene.drift(CRATE) < SETTLED, "the crate, reset, is %g m from where it was authored after a second", scene.drift(CRATE));
}

// A prop at rest long enough to be asleep, moved while asleep to somewhere else and left asleep, wakes and goes back.
fn void a_reset_wakes_a_sleeping_prop_and_puts_it_back() @test
{
	Scene scene;
	scene.quiet();
	defer scene.close();
	scene.step_for(SETTLE_SECONDS);
	BodyId body = scene.body(CONE);
	assert(!physics::body_is_awake(body), "the cone, at rest for %g s, is awake", SETTLE_SECONDS);
	pose::Transform authored = scene.course.props[CONE].transform;
	assert_turned_authored(&scene);
	// Moved 3 m and turned a quarter turn about the vertical, both away from the authored pose.
	pose::Transform away = authored;
	away.position.z += 3.0f;
	away.rotation = { .v = { 0.0f, 0.7071068f, 0.0f, 0.7071068f } };
	physics::Transform moved = solid::to_box3d(away);
	physics::body_set_transform(body, moved.p, moved.q);
	physics::body_set_awake(body, false);
	assert(!physics::body_is_awake(body), "the cone woke when it was moved: this holds nothing of sleep");
	assert(scene.drift(CONE) > 2.9f, "the cone was not moved");
	scene.sim.reset_props();
	assert_authored(&scene, "reset from sleep");
}

// A reset while the prop is asleep and where it was authored leaves it awake there too.
fn void a_reset_wakes_a_sleeping_prop_where_it_stands() @test
{
	Scene scene;
	scene.quiet();
	defer scene.close();
	scene.step_for(SETTLE_SECONDS);
	assert(!physics::body_is_awake(scene.body(WEDGE)), "the wedge, at rest for %g s, is awake", SETTLE_SECONDS);
	scene.sim.reset_props();
	assert_authored(&scene, "reset where it slept");
}

// --- poses --------------------------------------------------------------------------------------------------------

// A prop is thrown spinning: each step's recorded poses are the body's own transforms read before and after it, and a
// frame drawn at alpha 0 is the pose before, at alpha 1 the pose after, and at 0.5 half way, in position and in
// rotation. The expected poses are read from the body around the step, never from the record.
fn void a_thrown_spinning_prop_is_drawn_between_its_steps() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	throw_prop(scene.body(CONE), 1.0f);
	float turned_most = 0.0f;
	for (int i = 0; i < THROWN_STEPS; i++)
	{
		pose::Transform before = scene.placed(CONE);
		scene.sim.step(command::IDLE);
		pose::Transform after = scene.placed(CONE);
		pose::Pose* recorded = &scene.sim.course.props[CONE].pose;
		assert(same_transform_bits(recorded.previous, before), "step %d: the previous pose is not where the body was", i);
		assert(same_transform_bits(recorded.current, after), "step %d: the current pose is not where the body is", i);
		// What the frame shows at each alpha, against the body's own transforms.
		pose::Transform at_0 = recorded.between(0.0f);
		pose::Transform at_half = recorded.between(0.5f);
		pose::Transform at_1 = recorded.between(1.0f);
		assert(same_transform_bits(at_0, before), "step %d: alpha 0 does not draw the pose before the step", i);
		assert(same_transform_bits(at_1, after), "step %d: alpha 1 does not draw the pose after the step", i);
		frame::Vec3 middle = (before.position + after.position) * 0.5f;
		assert(position_gap(at_half.position, middle) < 1e-6f, "step %d: alpha 0.5 is %g m from the middle of the step", i, position_gap(at_half.position, middle));
		// Half way round is the normalised mean of the two rotations for a step this short, and is neither end.
		quaternion::Quat mean;
		float sign = before.rotation.v[0] * after.rotation.v[0] + before.rotation.v[1] * after.rotation.v[1] + before.rotation.v[2] * after.rotation.v[2]
			+ before.rotation.v[3] * after.rotation.v[3] < 0.0f
			? -1.0f
			: 1.0f;
		float norm = 0.0f;
		for (int k = 0; k < 4; k++)
		{
			mean.v[k] = before.rotation.v[k] + sign * after.rotation.v[k];
			norm += mean.v[k] * mean.v[k];
		}
		norm = math::sqrt(norm);
		for (int k = 0; k < 4; k++) mean.v[k] /= norm;
		assert(component_gap(at_half.rotation, mean) < 1e-6f, "step %d: alpha 0.5 is %g from half way round", i, component_gap(at_half.rotation, mean));
		assert(component_gap(before.rotation, after.rotation) > 1e-3f, "step %d: the prop did not turn, so this holds nothing of rotation", i);
		assert(component_gap(at_half.rotation, before.rotation) > 1e-4f && component_gap(at_half.rotation, after.rotation) > 1e-4f, "step %d: alpha 0.5 is an end of the step", i);
		assert(position_gap(before.position, after.position) > 1e-3f, "step %d: the prop did not move", i);
		turned_most = math::max(turned_most, angle_between(before.rotation, after.rotation));
		io::printfn(
			"step %d: moved %g m, turned %g rad; alpha 0.5 is %g from the mean rotation, %g from the step's start",
			i,
			position_gap(before.position, after.position),
			angle_between(before.rotation, after.rotation),
			component_gap(at_half.rotation, mean),
			component_gap(at_half.rotation, before.rotation)
		);
	}
	assert(turned_most > 0.01f, "the prop turned only %g rad in a step", turned_most);
}

// Every prop's records are its body's, step after step, through a run in which the target carries one along and a
// thrown one spins through the air and lands.
fn void every_prop_records_its_bodys_pose_each_step() @test
{
	Scene scene;
	scene.fixture();
	defer scene.close();
	throw_prop(scene.body(CONE), 1.0f);
	int moved = 0;
	for (int i = 0; i < 4 * scene.tuning.step_hz; i++)
	{
		pose::Transform[3] before;
		for (usz p = 0; p < 3; p++) before[p] = scene.placed(p);
		scene.sim.step(command::IDLE);
		for (usz p = 0; p < 3; p++)
		{
			pose::Pose* recorded = &scene.sim.course.props[(sz)p].pose;
			assert(same_transform_bits(recorded.previous, before[p]) && same_transform_bits(recorded.current, scene.placed(p)), "step %d: prop %d's records are not its body's", i, p);
			if (!same_transform_bits(before[p], scene.placed(p))) moved++;
		}
	}
	assert(moved > 100, "the props moved in %d records, which holds little", moved);
}

// Two simulations stepped alike end with the same props, to the bit, the thrown one and the pushed one among them.
fn void two_simulations_stepped_alike_agree_on_their_props() @test
{
	Scene a;
	a.fixture();
	defer a.close();
	Scene b;
	b.fixture();
	defer b.close();
	throw_prop(a.body(CONE), 1.0f);
	throw_prop(b.body(CONE), 1.0f);
	for (int i = 0; i < 4 * a.tuning.step_hz; i++)
	{
		a.sim.step(command::IDLE);
		b.sim.step(command::IDLE);
	}
	for (sz p = 0; p < 3; p++)
	{
		assert(same_transform_bits(a.sim.course.props[p].pose.current, b.sim.course.props[p].pose.current), "prop %d ended in two places", p);
		assert(same_transform_bits(a.sim.course.props[p].pose.previous, b.sim.course.props[p].pose.previous), "prop %d was recorded in two places", p);
	}
	assert(a.drift(CRATE) > 1.0f, "the crate was pushed, or the agreement holds nothing");
}
