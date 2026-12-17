// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a scenario of the 4x4 is run in: a world from the constructor (D-G56RCNKVLOCELJNC), flat ground at y = 0, the car
// standing on it, a step that gives each wheel its command, and a sample of everything a gate reads after each step. A
// scenario sees the chassis, the commands and the wheel seam only.
module darg::scenario::harness;

import darg::physics;
import darg::scenario::fixture;
import darg::sim::command;
import darg::sim::content;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::tuning;
import darg::sim::wheel;
import darg::sim::world;
import std::collections::list;
import std::io;
import std::math;

// The surface of the ground the scenarios stand on unless one says otherwise: the course's dry asphalt.
const String GROUND_SURFACE = "asphalt_dry";

// The game's own content is read as shipped, embedded so that a test needs no working directory and no file access, and so that
// no scenario holds a copy of a figure of it.
fn String game_tuning_text() => (String)$embed("../../content/tuning.json");

fn String surfaces_text() => (String)$embed("../../content/course/surfaces.json");

// The game's tuning as shipped.
fn tuning::Tuning game_tuning()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(game_tuning_text(), &loaded, &refusal), "the shipped tuning: %s", refusal.message());
	return loaded;
}

// The friction of the surface a scenario's ground has by default, as the course's materials give it.
fn float ground_friction()
{
	content::Refusal refusal;
	content::Reader reader = { .document = "surfaces.json", .refusal = &refusal };
	@pool()
	{
		content::Node* root = reader.parse(surfaces_text())!!;
		content::Node* materials = reader.array(root, "", "materials", 1, 64)!!;
		foreach (material : materials.items)
		{
			if (reader.name(material, "materials.", "id")!! == GROUND_SURFACE) return reader.number(material, GROUND_SURFACE, "friction")!!;
		}
	};
	unreachable("the course's surfaces have no %s", GROUND_SURFACE);
}

// The step rate and the solver's sub-steps a scenario runs at unless it says otherwise: the Goose scenarios', which parity
// holds the gates of. The game's own are `the_games`.
const int SCENARIO_HZ = 60;
const int SCENARIO_SUB_STEPS = 4;

// The ground is Goose's (scenario.goose, `create`): a box 800 m across and 1600 m long, its top at y = 0, starting 500 m behind
// the car, so the car has 1100 m ahead of it. The longest run a scenario makes, W2.1's 9 s under 490 N m a wheel, covers about
// 116 m, which leaves the ground far from its edge at every rate.
const float[<3>] GROUND_HALF = { 400.0f, 1.0f, 800.0f };
const float GROUND_CENTRE_Z = 300.0f;

struct Config
{
	world::Settings world;
	float ground_friction;
	float tilt; // rad the ground is turned about the car's left, rising ahead for a positive angle, the car standing on it level
	float bank; // rad the ground is turned about the car's forward, its left side rising for a positive angle, the car standing on it level
}

// The scenarios' own step, on the game's gravity and the dry asphalt of the course, a single worker and no sleep: a scenario
// that wants to see the car sleep says so. Every rate has the same defaults beside it.
fn Config defaults()
{
	tuning::Tuning game = game_tuning();
	Config config = { .world = world::settings(&game), .ground_friction = ground_friction() };
	config.world.step_hz = SCENARIO_HZ;
	config.world.sub_steps = SCENARIO_SUB_STEPS;
	config.world.workers = 1;
	config.world.enable_sleep = false;
	return config;
}

// The game's rate and sub-steps as shipped, and nothing else of the scenarios' defaults changed.
fn Config the_games()
{
	tuning::Tuning game = game_tuning();
	Config config = defaults();
	config.world.step_hz = game.step_hz;
	config.world.sub_steps = game.sub_steps;
	return config;
}

// What one step leaves, for a gate to read: where the chassis is and how it moves, each wheel through the seam, and each wheel's
// body, which the seam does not give.
struct Sample
{
	int tick; // steps taken
	float time; // seconds
	Transform chassis;
	physics::Vec3 velocity;
	physics::Vec3 angular_velocity;
	bool chassis_touched; // whether the chassis touches anything but its own wheels: a tub on the road
	wheel::State[rig::CORNERS] wheels;
	Transform[rig::CORNERS] bodies;
	physics::Vec3[rig::CORNERS] body_velocities;
	physics::Vec3[rig::CORNERS] body_angular_velocities;
}

struct Scenario
{
	Config config;
	fixture::Fixture fixture; // the car's
	rig::Rig rig; // what a prediction reads of it: the fixture's
	WorldId world;
	BodyId ground;
	fixture::Car car;
	int tick;
}

const float[<3>] LEFT = { 1.0f, 0.0f, 0.0f };
const float[<3>] AHEAD = { 0.0f, 0.0f, 1.0f };

// The ground's frame: the world's, turned about the car's left so that a tilt rises ahead, then about the car's forward so that a
// bank raises the left (as Goose's `ground_frame` composes them).
fn physics::Quat ground_frame(Config* config)
{
	float half = -config.tilt * 0.5f;
	physics::Quat slope = { maths::plain(LEFT * math::sin(half)), math::cos(half) };
	float lean = config.bank * 0.5f;
	physics::Quat banked = { maths::plain(AHEAD * math::sin(lean)), math::cos(lean) };
	return maths::compose(banked, slope);
}

// A world of the config with its ground and the car standing level on it, at rest: the vehicle's origin is the lift above the
// ground, which stands the car on its lowest wheel. The car may start `raise` metres above that with its wheels hanging
// `hang` below where their springs stand them, as a car released from a height.
fn Scenario create_on(fixture::Fixture* given, Config config, float raise = 0.0f, float hang = 0.0f)
{
	Scenario scenario = { .config = config, .fixture = *given, .rig = given.rig };
	scenario.world = world::create(&scenario.config.world);
	physics::Quat at = ground_frame(&config);

	BodyDef ground_def = physics::default_body_def();
	ground_def.body_type = BodyType.STATIC;
	ground_def.position = maths::plain(maths::rotate(at, { 0.0f, -1.0f, GROUND_CENTRE_Z }));
	ground_def.rotation = at;
	scenario.ground = physics::create_body(scenario.world, &ground_def);
	ShapeDef ground_shape = physics::default_shape_def();
	ground_shape.base_material.friction = config.ground_friction;
	BoxHull hull = physics::make_box_hull(GROUND_HALF.x, GROUND_HALF.y, GROUND_HALF.z);
	physics::create_hull_shape(scenario.ground, &ground_shape, &hull.base);

	float[<3>] origin = maths::rotate(at, { 0.0f, given.standing_height() + raise, 0.0f });
	scenario.car = scenario.fixture.build(scenario.world, origin, at, hang);
	return scenario;
}

fn void Scenario.destroy(&self)
{
	physics::destroy_world(self.world);
}

// The length of one of the step's solver sub-steps, in seconds.
fn float Scenario.sub_step(&self) => 1.0f / (float)(self.config.world.step_hz * self.config.world.sub_steps);

// One step, with each wheel given its command first.
fn Sample Scenario.step(&self, wheel::Command[rig::CORNERS] commands)
{
	foreach (i, &wheel : self.car.wheels) wheel.apply(commands[i]);
	world::step(self.world, &self.config.world);
	self.tick++;
	return self.sample();
}

// The wheels held to one command each step, for `steps` steps. The samples are in the temporary allocator.
fn List{Sample} Scenario.run_held(&self, int steps, wheel::Command[rig::CORNERS] commands)
{
	List{Sample} samples;
	samples.tinit();
	for (int i = 0; i < steps; i++) samples.push(self.step(commands));
	return samples;
}

// What each wheel is asked for under `asked`, the throttle giving each wheel `drive_torque` at full (Fixture.commands).
fn wheel::Command[rig::CORNERS] Scenario.commands(&self, command::Command asked, float drive_torque = fixture::STEADY_TORQUE) => self.fixture.commands(asked, drive_torque);

// What each wheel is asked for under `asked` by the 4x4's own engine and gearbox, from where its wheels turn now (Fixture.driven).
fn wheel::Command[rig::CORNERS] Scenario.driven(&self, command::Command asked) => self.fixture.driven(asked, &self.car);

// The car held to one command for `steps` steps.
fn List{Sample} Scenario.drive(&self, command::Command asked, int steps, float drive_torque = fixture::STEADY_TORQUE)
{
	return self.run_held(steps, self.commands(asked, drive_torque));
}

// A static box in the world, flat on the ground, of surface friction `friction`: a patch the tyres cross.
fn BodyId Scenario.add_slab(&self, float[<3>] centre, float[<3>] half, float friction)
{
	BodyDef def = physics::default_body_def();
	def.body_type = BodyType.STATIC;
	def.position = maths::plain(centre);
	BodyId body = physics::create_body(self.world, &def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = friction;
	BoxHull hull = physics::make_box_hull(half.x, half.y, half.z);
	physics::create_hull_shape(body, &shape_def, &hull.base);
	return body;
}

// Whether wheel `wheel`'s tyre touches body `other` now: a point of a contact with it that is closed or that pushed in the step,
// as the seam counts a point of a wheel's contacts.
fn bool Scenario.touches(&self, BodyId wheel, BodyId other)
{
	CInt capacity = physics::body_get_contact_capacity(wheel);
	if (capacity <= 0) return false;
	bool touching;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(wheel, contacts.ptr, capacity);
		for (int c = 0; c < count; c++)
		{
			bool wheel_is_a = wheel::same_body(physics::shape_get_body(contacts[c].shape_id_a), wheel);
			BodyId partner = physics::shape_get_body(wheel_is_a ? contacts[c].shape_id_b : contacts[c].shape_id_a);
			if (!wheel::same_body(partner, other)) continue;
			for (int m = 0; m < contacts[c].manifold_count; m++)
			{
				Manifold* manifold = &contacts[c].manifolds[m];
				for (int p = 0; p < manifold.point_count; p++)
				{
					ManifoldPoint* point = &manifold.points[p];
					if (point.separation < 0.0f || point.normal_impulse > 0.0f || point.total_normal_impulse > 0.0f) touching = true;
				}
			}
		}
	};
	return touching;
}

// Sets the car rolling forward at `speed` m/s along the ground, every wheel turning to match so that no slip has to settle first.
fn void Scenario.roll_at(&self, float speed)
{
	physics::Quat at = ground_frame(&self.config);
	float[<3>] ahead = maths::rotate(at, { 0.0f, 0.0f, 1.0f });
	float[<3>] axle = maths::rotate(at, { 1.0f, 0.0f, 0.0f });
	physics::body_set_linear_velocity(self.car.chassis, maths::plain(ahead * speed));
	foreach (&wheel : self.car.wheels)
	{
		physics::body_set_linear_velocity(wheel.body, maths::plain(ahead * speed));
		physics::body_set_angular_velocity(wheel.body, maths::plain(axle * (speed / self.rig.corners[0].wheel.tyre.radius)));
	}
}

// The wheels free, no motor and no steering, for `steps` steps.
fn List{Sample} Scenario.run(&self, int steps)
{
	wheel::Command[rig::CORNERS] free;
	return self.run_held(steps, free);
}

// The steps that make `seconds`, at this scenario's rate.
fn int Scenario.steps_for(&self, float seconds) => (int)(seconds * (float)self.config.world.step_hz + 0.5f);

// The time of step `tick` at `step_hz`: whole steps over their length, as Goose has it (the tick times the step's length,
// itself rounded to a float), so that a gate that compares two times rounds as Goose's does.
fn float time_of(int tick, int step_hz)
{
	float step = 1.0f / (float)step_hz;
	return (float)tick * step;
}

// What the world holds now.
fn Sample Scenario.sample(&self)
{
	Sample sample = {
		.tick = self.tick,
		.time = time_of(self.tick, self.config.world.step_hz),
		.chassis = physics::body_get_transform(self.car.chassis),
		.velocity = physics::body_get_linear_velocity(self.car.chassis),
		.angular_velocity = physics::body_get_angular_velocity(self.car.chassis),
		.chassis_touched = self.car.chassis_touched(),
	};
	foreach (i, &wheel : self.car.wheels)
	{
		sample.wheels[i] = wheel.read(self.sub_step());
		sample.bodies[i] = physics::body_get_transform(wheel.body);
		sample.body_velocities[i] = physics::body_get_linear_velocity(wheel.body);
		sample.body_angular_velocities[i] = physics::body_get_angular_velocity(wheel.body);
	}
	return sample;
}

// ---- what a scenario reports ----

// A measured quantity as `name = value`, pass or fail, so a figure is copied straight from a run and never asserted.
fn void measure(String name, float value)
{
	io::printfn("     %s = %g", name, value);
}

// A gate that holds or does not: it is printed with its verdict, and a failure stops the test with the line that says which.
fn void check(String name, bool passed)
{
	io::printfn("%s %s", passed ? "ok  " : "FAIL", name);
	assert(passed, "%s", name);
}

// The quantity measured, and gated to lie from `low` to `high`, both included: a bound is a reason, so the line says which
// quantity it was and what it came to.
fn void within(String name, float value, float low, float high)
{
	measure(name, value);
	check(string::tformat("%s is from %g to %g", name, low, high), value >= low && value <= high);
}

// The same for a value that must be near `expected`, within the share `tolerance` of it.
fn void near(String name, float value, float expected, float tolerance)
{
	float spread = math::abs(expected * tolerance);
	within(name, value, expected - spread, expected + spread);
}
