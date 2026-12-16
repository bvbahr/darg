// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a scenario of the box car is run in: a world from the constructor (D-G56RCNKVLOCELJNC), flat ground at y = 0, the car
// standing on it, a step that gives each wheel its command, and a sample of everything a gate reads after each step. A
// scenario sees the chassis, the commands and the wheel seam only, so the 4x4 can take the box car's place.
module darg::box_car::harness;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::box_car::wheel;
import darg::physics;
import darg::sim::tuning;
import darg::sim::world;
import std::collections::list;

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
}

// The scenarios' own step, on the game's gravity and the dry asphalt of the course, a single worker and no sleep: a scenario
// that wants to see the car sleep says so. Every rate has the same defaults beside it.
fn Config defaults()
{
	tuning::Tuning game = documents::game_tuning();
	Config config = { .world = world::settings(&game), .ground_friction = documents::ground_friction() };
	config.world.step_hz = SCENARIO_HZ;
	config.world.sub_steps = SCENARIO_SUB_STEPS;
	config.world.workers = 1;
	config.world.enable_sleep = false;
	return config;
}

// The game's rate and sub-steps as shipped, and nothing else of the scenarios' defaults changed.
fn Config the_games()
{
	tuning::Tuning game = documents::game_tuning();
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
	Vec3 velocity;
	Vec3 angular_velocity;
	wheel::State[spec::WHEELS] wheels;
	Transform[spec::WHEELS] bodies;
	Vec3[spec::WHEELS] body_velocities;
}

struct Scenario
{
	Config config;
	car::Rig rig;
	WorldId world;
	BodyId ground;
	car::Car car;
	int tick;
}

// A world of the config with its ground and the car standing level on it, at rest: the vehicle's origin is the lift above the
// ground, which stands the car on its lowest wheel.
fn Scenario create(car::Rig* rig, Config config)
{
	Scenario scenario = { .config = config, .rig = *rig };
	scenario.world = world::create(&scenario.config.world);

	BodyDef ground_def = physics::default_body_def();
	ground_def.body_type = BodyType.STATIC;
	ground_def.position = { 0.0f, -1.0f, GROUND_CENTRE_Z };
	scenario.ground = physics::create_body(scenario.world, &ground_def);
	ShapeDef ground_shape = physics::default_shape_def();
	ground_shape.base_material.friction = config.ground_friction;
	BoxHull hull = physics::make_box_hull(GROUND_HALF.x, GROUND_HALF.y, GROUND_HALF.z);
	physics::create_hull_shape(scenario.ground, &ground_shape, &hull.base);

	float[<3>] origin = { 0.0f, rig.spec.lift(), 0.0f };
	scenario.car = car::build(scenario.world, &scenario.rig, origin);
	return scenario;
}

fn void Scenario.destroy(&self)
{
	physics::destroy_world(self.world);
}

// The length of one of the step's solver sub-steps, in seconds.
fn float Scenario.sub_step(&self) => 1.0f / (float)(self.config.world.step_hz * self.config.world.sub_steps);

// One step, with each wheel given its command first.
fn Sample Scenario.step(&self, wheel::Command[spec::WHEELS] commands)
{
	foreach (i, &wheel : self.car.wheels) wheel.apply(commands[i]);
	world::step(self.world, &self.config.world);
	self.tick++;
	return self.sample();
}

// The wheels held to one command each step, for `steps` steps. The samples are in the temporary allocator.
fn List{Sample} Scenario.run_held(&self, int steps, wheel::Command[spec::WHEELS] commands)
{
	List{Sample} samples;
	samples.tinit();
	for (int i = 0; i < steps; i++) samples.push(self.step(commands));
	return samples;
}

// The wheels free, no motor and no steering, for `steps` steps.
fn List{Sample} Scenario.run(&self, int steps)
{
	wheel::Command[spec::WHEELS] free;
	return self.run_held(steps, free);
}

// The steps that make `seconds`, at this scenario's rate.
fn int Scenario.steps_for(&self, float seconds) => (int)(seconds * (float)self.config.world.step_hz + 0.5f);

// What the world holds now.
fn Sample Scenario.sample(&self)
{
	Sample sample = {
		.tick = self.tick,
		.time = (float)self.tick / (float)self.config.world.step_hz,
		.chassis = physics::body_get_transform(self.car.chassis),
		.velocity = physics::body_get_linear_velocity(self.car.chassis),
		.angular_velocity = physics::body_get_angular_velocity(self.car.chassis),
	};
	foreach (i, &wheel : self.car.wheels)
	{
		sample.wheels[i] = wheel.read(self.sub_step());
		sample.bodies[i] = physics::body_get_transform(wheel.body);
		sample.body_velocities[i] = physics::body_get_linear_velocity(wheel.body);
	}
	return sample;
}
