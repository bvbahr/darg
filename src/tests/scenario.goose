// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scenario is a car on a ground in a world, driven by controls held from one time to the next and read
// back as one sample per step. The tests above it state what must hold; this makes the world, steps it and
// records it, and does no judging.

namespace scenario;

import bindings;
import car;
import command;
import course;
import engine;
import frame;
import math;
import physics;
import rig;
import sim;
import stepper;
import tests.fixtures;
import tests.theory;
import tuning;
import vec;
import wheel;

// How the world is made and stepped. Gravity is a magnitude, pulling down. The ground may be tilted about x
// by `tilt` radians, rising ahead for a positive angle, with the car spawned in its frame.
struct Config {
    step:            f32  = 1.0 / 60.0,
    sub_steps:       i64  = 4,
    gravity:         f32  = 9.81,
    ground_friction: f32  = 1.0,
    friction_mixing: i32  = sim::FRICTION_MIXING,
    sleep:           bool = false,
    continuous:      bool = true,
    contact_hertz:   f32  = 30.0,
    workers:         i32  = 1,
    tilt:            f32  = 0.0,
    ground_length:   f32  = 1600.0, // along z, from GROUND_BEHIND metres behind the origin
    bank:            f32  = 0.0, // the ground tipped about the car's long axis, its left side rising
}

// The ground's half width across x, which is centred on the origin, and how far behind the origin its length starts.
let GROUND_HALF_WIDTH: f32 = 400.0;
let GROUND_BEHIND:     f32 = 500.0;

// The step and sub-steps the game ships with; the W scenarios' own default is the design's 60 Hz.
fn the_games() -> Config {
    return Config { step: 1.0 / fixtures::shipped_tuning().step_hz, sub_steps: sim::SUB_STEPS };
}

struct Scenario {
    config: Config,
    world:  physics::World,
    ground: physics::Body,
    car:    car::Car,
    tick:   i64,
}

// The ground's frame: the world's, turned about x so that a tilt rises ahead, then about z so that a bank
// raises the left.
fn ground_frame(config: Config) -> physics::Quat {
    let slope = physics::quat_axis_angle(frame::LEFT, -config.tilt);
    return physics::mul(physics::quat_axis_angle(frame::FORWARD, config.bank), slope);
}

// A car of rig `r` with the 4x4's chassis boxes, spawned `position` in the ground's frame from where it
// stands at rest on a ground whose top is y = 0 there, wheels hanging `hang` below rest.
fn create(r: rig::Rig, config: Config, position: float3, hang: f32) -> Scenario {
    let world = physics::create_world(physics::WorldDef {
        gravity:           float3 { 0.0, -config.gravity, 0.0 },
        enable_sleep:      config.sleep,
        enable_continuous: config.continuous,
        contact_hertz:     config.contact_hertz,
        friction_mixing:   config.friction_mixing,
        workers:           config.workers,
        ..
    });
    let at = ground_frame(config);
    let ground = physics::create_body(world, physics::BodyDef {
        position: physics::rotate(at, float3 { 0.0, -1.0, 0.5 * config.ground_length - GROUND_BEHIND }),
        rotation: at,
        ..
    });
    physics::create_box_shape(ground, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: config.ground_friction, .. },
        ..
    }, float3 { GROUND_HALF_WIDTH, 1.0, 0.5 * config.ground_length });
    let standing = position + frame::UP * r.standing_height;
    let car = car::create(world, r, fixtures::chassis_boxes(),
                          car::Spawn { position: physics::rotate(at, standing), rotation: at, hang: hang });
    return Scenario { config: config, world: world, ground: ground, car: car, tick: 0 };
}

fn destroy(s: Scenario&) {
    physics::destroy(s.world);
}

// The car at the origin at its loaded rest, wheels just touching.
fn at_rest(r: rig::Rig, config: Config) -> Scenario {
    return create(r, config, float3_0, 0.0);
}

// The car at rest with every wheel turning to match `speed` forward, so no slip has to settle first, in the gear
// its box settles in at full throttle at that speed (`settled_gear`), so the run does not begin with the box
// shifting through the gears to find its place.
fn rolling(r: rig::Rig, config: Config, speed: f32) -> Scenario {
    var s = at_rest(r, config);
    car::set_velocity(s.car, physics::rotate(ground_frame(config), frame::FORWARD) * speed);
    s.car.box.gear = settled_gear(r, speed);
    return s;
}

// The gear the automatic rule comes to from 1st at full throttle at road `speed`, one gear at a time.
fn settled_gear(r: rig::Rig, speed: f32) -> i64 {
    var gear = 0;
    for _ in r.drive.ratios.len {
        let next = theory::next_gear(r, r.drive.braking, r.drive.margin, gear, 1.0, speed);
        guard next != gear else { break; }
        gear = next;
    }
    return gear;
}

// The road speed the constant drive's wheels are driven towards: above any the scenarios reach, and low
// enough that a wheel spinning free of the road turns well under a radian a sub-step. A tyre spun at
// the engine's redline through no gearing (2.3 rad a sub-step) sinks into the ground, as the contact's
// anchors turn away from the ground within the step.
let CONSTANT_DRIVE_TOP_SPEED: f32 = 40.0;

// The torque at each wheel the constant-drive runs drive with: skelly's peak 400 N m through third gear
// 1.4 and final drive 3.5 over four wheels, a middling pull the redline's speed is reached under.
let STEADY_TORQUE: f32 = 490.0;

// The rig with its engine and gears replaced by one that gives every wheel `torque` at full throttle
// whatever its speed, towards a spin it never reaches: the drive the wheel scenarios predict a car's
// response to, as a torque the engine's curve and gear changes would only blur. The four wheels each take
// a quarter of the gearbox's output. Their final drives stay what they are, so the typed couplings' gains
// (the final drive over its wheels) and the gearbox's shaft still turn the same wheels by the same ratios;
// the curve and the redline are worked back through that final drive instead.
fn constant_drive(r: rig::Rig, torque: f32) -> rig::Rig {
    var out = r;
    let final_drive = r.corners[rig::FRONT_LEFT].final_drive;
    let share = 1.0 / rig::CORNERS as f32;
    out.drive.redline = final_drive * CONSTANT_DRIVE_TOP_SPEED / r.corners[rig::FRONT_LEFT].tyre.radius * engine::RPM_PER_RADIAN_PER_SECOND;
    out.drive.curve.clear();
    out.drive.curve.push(float2 { r.drive.idle, torque / (share * final_drive) });
    out.drive.ratios.clear();
    out.drive.ratios.push(1.0);
    out.drive.reverse = 1.0;
    out.drive.braking = 0.0;
    out.drive.shift_seconds = 0.0;
    for i in rig::CORNERS { out.corners[i].drive_share = share; }
    return out;
}

// Whole steps over their length, so time never drifts.
fn time(s: Scenario) -> f32 {
    return s.tick * s.config.step;
}

// The length of a solver sub-step, which contact impulses are per.
fn sub_step(s: Scenario) -> f32 {
    return s.config.step / s.config.sub_steps;
}

// A static box in the world, flat on the ground unless turned.
fn add_slab(s: Scenario, center: float3, half_extents: float3, friction: f32, rotation: physics::Quat) -> physics::Body {
    let body = physics::create_body(s.world, physics::BodyDef { position: center, rotation: rotation, .. });
    physics::create_box_shape(body, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: friction, .. },
        ..
    }, half_extents);
    return body;
}

// How high a slab's top stands over the ground's, so a wheel is on a slab or on the ground and never both.
let SLAB_RAISE: f32 = 0.002;

// Two slabs meeting at x = 0, the left (+x) of friction `left` and the right (-x) of `right`, over the ground from
// `from_z` to `to_z`. The bodies are returned for a test that changes a friction on the way.
fn add_split(s: Scenario, left: f32, right: f32, from_z: f32, to_z: f32) -> physics::Body[2] {
    let middle = 0.5 * (from_z + to_z);
    let half = float3 { 20.0, 0.5, 0.5 * (to_z - from_z) };
    return [add_slab(s, float3 { 20.0, -0.5 + SLAB_RAISE, middle }, half, left, physics::quat_identity),
            add_slab(s, float3 { -20.0, -0.5 + SLAB_RAISE, middle }, half, right, physics::quat_identity)];
}

// The game's step over a ground of no friction of its own. A slab stands 2 mm above the ground, but the solver's
// speculative contacts reach further than that, so a ground with grip leaks its grip through the slab's:
// the slabs carry all the friction a split-grip scenario has.
fn slabs_only() -> Config {
    var config = the_games();
    config.ground_friction = 0.0;
    return config;
}

// A static ridge across the road: a triangular prism `length` along z from `z`, `height` high at the middle
// and `half_width` either side of x = 0. Its base is sunk a little so it never meets the ground edge on.
fn add_ridge(s: Scenario, z: f32, length: f32, height: f32, half_width: f32) -> physics::Body {
    let sunk: f32 = -0.05;
    let points = [
        float3 { -half_width, sunk, z }, float3 { half_width, sunk, z },
        float3 { -half_width, sunk, z + length }, float3 { half_width, sunk, z + length },
        float3 { -half_width, height, z + 0.5 * length }, float3 { half_width, height, z + 0.5 * length },
    ];
    let body = physics::create_body(s.world, physics::BodyDef { .. });
    let hull = physics::create_hull(points);
    defer physics::destroy(hull);
    physics::create_hull_shape(body, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: s.config.ground_friction, .. },
        ..
    }, hull);
    return body;
}

// Lifts the whole car straight up by `height` and holds it still there, as a drop starts.
fn lift(s: Scenario, height: f32) {
    var bodies: physics::Body[>..] = [s.car.chassis];
    for w in s.car.wheels { bodies.push(w.body); }
    for body in bodies {
        let at = physics::transform(body);
        physics::set_transform(body, at.p + float3 { 0.0, height, 0.0 }, at.q);
        physics::set_linear_velocity(body, float3_0);
        physics::set_angular_velocity(body, float3_0);
    }
}

fn step(s: Scenario&, controls: car::Controls) {
    car::apply(s.car, controls, s.config.step);
    physics::step(s.world, s.config.step, s.config.sub_steps);
    car::finish(s.car, s.config.step);
    s.tick++;
}

// One step's record: time, the chassis, and each wheel.
struct Sample {
    time:     f32,
    at:       physics::Transform,
    velocity: float3,
    spin:     float3, // the chassis's angular velocity
    wheels:   wheel::State[rig::CORNERS],
    // The wheel bodies themselves, which a replay's bits and a blown-up world show in.
    wheel_at:       physics::Transform[rig::CORNERS],
    wheel_velocity: float3[rig::CORNERS],
    wheel_spin:     float3[rig::CORNERS],
    gear:           i64,
}

fn sample(s: Scenario) -> Sample {
    return sample_of(s.car, time(s), sub_step(s));
}

// The same of a car whose world something else steps: `time` seconds in, its solver sub-steps `sub_step` long.
fn sample_of(driven: car::Car, time: f32, sub_step: f32) -> Sample {
    var out = Sample {
        time:           time,
        at:             physics::transform(driven.chassis),
        velocity:       physics::linear_velocity(driven.chassis),
        spin:           physics::angular_velocity(driven.chassis),
        wheels:         car::read(driven, sub_step),
        wheel_at:       [default<physics::Transform>(); rig::CORNERS],
        wheel_velocity: [float3_0; rig::CORNERS],
        wheel_spin:     [float3_0; rig::CORNERS],
        gear:           car::gear(driven),
    };
    for w, i in driven.wheels {
        out.wheel_at[i] = physics::transform(w.body);
        out.wheel_velocity[i] = physics::linear_velocity(w.body);
        out.wheel_spin[i] = physics::angular_velocity(w.body);
    }
    return out;
}

// Controls from `at` seconds until the next key.
struct Key { at: f32, controls: car::Controls }

fn controls_at(keys: Key[:], seconds: f32) -> car::Controls {
    var held = car::COASTING;
    for k in keys {
        if k.at <= seconds { held = k.controls; }
    }
    return held;
}

// Steps for `seconds` under the keys and records every step, the starting state first.
fn run(s: Scenario&, keys: Key[:], seconds: f32) -> Sample[>..] {
    var trace: Sample[>..] = [];
    trace.push(sample(s));
    let steps = round(seconds / s.config.step) as i64;
    for _ in steps {
        step(s, controls_at(keys, time(s)));
        trace.push(sample(s));
    }
    return trace;
}

// The same, with the controls held throughout.
fn run_held(s: Scenario&, controls: car::Controls, seconds: f32) -> Sample[>..] {
    return run(s, [Key { at: 0.0, controls: controls }], seconds);
}

// --- helpers for the road gates ----------------------------------------------------------------------

// `config` with the ground set to the friction of course material `material` (content/course/surfaces.json):
// the uniform fixture. The tyre's own friction multiplies it (sim::FRICTION_MIXING).
fn uniform(config: Config, material: const u8[:]) -> Config {
    var out = config;
    out.ground_friction = fixtures::material_friction(material);
    return out;
}

// Whether `p` is at least `margin` metres inside the ground's edges, on a level ground.
fn on_ground(config: Config, p: float3, margin: f32) -> bool {
    return abs(p.x) < GROUND_HALF_WIDTH - margin && p.z > margin - GROUND_BEHIND
        && p.z < config.ground_length - GROUND_BEHIND - margin;
}

// The rig without the air's drag, for a test of a mechanism whose prediction leaves it out: a wheel's rolling
// resistance, a landing's sink, a wall's reach. A gate on the car's road behaviour keeps the air.
fn without_air(r: rig::Rig) -> rig::Rig {
    var out = r;
    out.air = theory::NO_AIR;
    return out;
}

// The rig without the engine's braking, for a test of the chassis, tyres or ground that coasts at speed and
// would else be slowed by the driveline it does not look at. A gate on the car's road behaviour keeps it.
fn without_engine_braking(r: rig::Rig) -> rig::Rig {
    var out = r;
    out.drive.braking = 0.0;
    return out;
}

// The rig with its centre coupling taken out: the front and rear shafts turn independently, as the independent
// wheel motors the driveline had before the transfer case did. The reproductions of what the coupling cured
// (the 900/850 spin, the gearbox dropping to 1st as the rear wheels lag) run on it, as PLAN's mutation does.
fn uncoupled(r: rig::Rig) -> rig::Rig {
    var out = r;
    out.driveline.centre_bypass = true;
    return out;
}

// The rig with the differential `mode` on both its axles.
fn with_differential(r: rig::Rig, mode: tuning::Differential) -> rig::Rig {
    var out = r;
    out.driveline.differential = mode;
    return out;
}

// How fast the chassis moves over the ground, whichever way it points.
fn planar_speed(s: Scenario) -> f32 {
    return car::planar_speed(s.car);
}

// The forward gears legal at road `speed`: those whose revs there lie between idle and redline.
fn legal_gears(r: rig::Rig, speed: f32) -> i64[>..] {
    var gears: i64[>..] = [];
    for gear in r.drive.ratios.len {
        if theory::legal_gear(r, gear, speed) { gears.push(gear); }
    }
    return gears;
}

// The car rolling at `speed` on level ground as `rolling` has it, seeded in forward gear `gear` (0 is first),
// which must be legal at that speed: a gear the engine could not be in is no start for a rolling run.
fn rolling_in_gear(r: rig::Rig, config: Config, speed: f32, gear: i64) -> Scenario {
    guard theory::legal_gear(r, gear, speed) else {
        abort(str("gear ", gear, " is not legal at ", speed, " m/s: its revs are ", theory::gear_revs(r, gear, speed)));
    }
    var s = rolling(r, config, speed);
    s.car.box.gear = gear;
    return s;
}

// The held-speed controller: the throttle for a car going `speed` over the ground that is to hold `target`,
// each m/s short of it opening the throttle by SPEED_GAIN.
let SPEED_GAIN: f32 = 1.5;

fn held_throttle(target: f32, speed: f32) -> f32 {
    return clamp(SPEED_GAIN * (target - speed), 0.0, 1.0);
}

// Steps for `seconds` at steer `steer`, the throttle holding planar speed `target` as `held_throttle` has it,
// and records every step, the starting state first. Whether the speed was held is for the run's gate to say
// (motion::speed_error).
fn run_holding_speed(s: Scenario&, target: f32, steer: f32, seconds: f32) -> Sample[>..] {
    var trace: Sample[>..] = [];
    trace.push(sample(s));
    for _ in round(seconds / s.config.step) as i64 {
        step(s, car::Controls { throttle: held_throttle(target, planar_speed(s)), brake: 0.0, handbrake: 0.0, steer: steer });
        trace.push(sample(s));
    }
    return trace;
}

// The devices' readings from `at` seconds until the next press.
struct Press { at: f32, readings: bindings::Readings }

// A run through the shipped path from the devices to the car (`run_driven`): the presses; a `hold` over 0 sets each
// step's throttle to hold that planar speed, until `hold_until` seconds, when the throttle is off; at `drop_at`
// seconds, if not negative, the ground's friction becomes `drop_friction`; frames of `frame_hz`; and `seconds` long.
struct Drive {
    hold:          f32        = 0.0,
    hold_until:    f32        = 1.0e9,
    drop_at:       f32        = -1.0,
    drop_friction: f32        = 0.0,
    frame_hz:      i64        = 60,
    seconds:       f32        = 1.0,
    presses:       Press[>..] = [],
}

// What one frame of the bindings read and gave, with the steering they moved: the time it began, the feedback it
// was given, its readings, the held steer before it and after it, the front axle's course the aid remembered and
// whether it had seen ground, and the command.
struct Frame {
    time:     f32,
    feedback: command::Feedback,
    readings: bindings::Readings,
    before:   f32,
    after:    f32,
    course:   f32,
    seen:     bool,
    command:  command::Command,
}

// The readings held at `seconds` by `presses`: none before the first.
fn readings_at(presses: Press[:], seconds: f32) -> bindings::Readings {
    var held = bindings::Readings { .. };
    for p in presses {
        if p.at <= seconds + 1.0e-4 { held = p.readings; }
    }
    return held;
}

// Steps through the shipped path from the devices to the car: the drive's readings turned into a command by the
// bindings once a frame, and each step's controls made of it by `sim::controls`. The frames are cut into the step's
// own whole steps as the paced playback does (stepper::paced), so a frame rate that does not divide the step rate
// still runs every step. Records every step, the starting state first, and every frame into `frames`.
fn run_driven(s: Scenario&, t: tuning::Tuning, drive: const Drive&, frames: Frame[>..]&) -> Sample[>..] {
    guard round(1.0 / s.config.step) as i64 == t.step_hz else {
        abort(str("the scenario steps at ", 1.0 / s.config.step, " Hz, the tuning at ", t.step_hz));
    }
    var trace: Sample[>..] = [];
    trace.push(sample(s));
    var steering = bindings::centred();
    var reversing = false;
    var dropped = false;
    var pace = stepper::paced(t.step_hz, drive.frame_hz);
    for k in round(drive.seconds * drive.frame_hz) as i64 {
        let at = k / drive.frame_hz as f32;
        let readings = readings_at(drive.presses, at);
        let feedback = car::feedback(s.car, sub_step(s));
        let before = steering.value;
        var cmd = bindings::to_command(readings, t.input, steering, feedback, 1.0 / drive.frame_hz);
        frames.push(Frame { time: at, feedback: feedback, readings: readings, before: before, after: steering.value,
                            course: steering.course, seen: steering.seen, command: cmd });
        for _ in stepper::advance_paced(pace) {
            if drive.drop_at >= 0.0 && !dropped && time(s) >= drive.drop_at - 1.0e-4 {
                for shape in physics::shapes(s.ground) { physics::set_friction(shape, drive.drop_friction); }
                dropped = true;
            }
            if drive.hold > 0.0 {
                cmd.throttle = if time(s) >= drive.hold_until - 1.0e-4 { 0.0 } else { held_throttle(drive.hold, planar_speed(s)) };
            }
            let driven = sim::controls(cmd, planar_speed(s), reversing, t.vehicle.reverse_below);
            reversing = driven.reversing;
            step(s, driven.controls);
            trace.push(sample(s));
        }
    }
    return trace;
}

// The same with `readings` held throughout and the speed `hold` held, the frames not kept.
fn run_bound(s: Scenario&, t: tuning::Tuning, readings: bindings::Readings, hold: f32, frame_hz: i64,
             seconds: f32) -> Sample[>..] {
    var frames: Frame[>..] = [];
    var drive = Drive { hold: hold, frame_hz: frame_hz, seconds: seconds, .. };
    drive.presses.push(Press { at: 0.0, readings: readings });
    return run_driven(s, t, drive, frames);
}

// The game's sim on the course `c`, its car of rig `r` at the start named `id`, rolling at the start's speed in
// the gear the box settles in at it, as `rolling` has a car. The course must outlive it.
fn on_course(t: tuning::Tuning, c: const course::Course&, r: rig::Rig, id: const u8[:]) -> sim::Sim {
    let start = course::start_named(c, id);
    guard start != course::NO_START else { abort(str("the course has no start ", id)); }
    return on_course_at(t, c, r, id, c.starts[start].speed);
}

// The same, rolling at `speed` along the start's heading rather than the start's own.
fn on_course_at(t: tuning::Tuning, c: const course::Course&, r: rig::Rig, id: const u8[:], speed: f32) -> sim::Sim {
    let start = course::start_named(c, id);
    guard start != course::NO_START else { abort(str("the course has no start ", id)); }
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), start);
    car::set_velocity(s.car, physics::rotate(course::rotation(c.starts[start]), frame::FORWARD) * speed);
    s.car.box.gear = settled_gear(r, speed);
    return s;
}

// One step's record of a sim: its tick's time, and the solver sub-steps it takes.
fn course_sample(s: sim::Sim&) -> Sample {
    let step = 1.0 / s.tuning.step_hz;
    return sample_of(s.car, s.tick * step, step / sim::SUB_STEPS);
}

// One step of a sim under `controls` as `step` takes it of a scenario: the car's own, with no command's reverse latch
// or reset between, and the course's targets left where they stand.
fn course_step(s: sim::Sim&, controls: car::Controls) {
    let step = 1.0 / s.tuning.step_hz;
    car::apply(s.car, controls, step);
    physics::step(s.world, step, sim::SUB_STEPS);
    car::finish(s.car, step);
    s.tick++;
}
