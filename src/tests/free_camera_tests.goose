// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The free camera's maths and its bindings, without a window: what a command does to the camera, and
// what the devices' readings make of a command. The course here is built in the test, so its starts
// and viewpoint are the test's own.

namespace free_camera_tests;

import course;
import free_camera;
import free_camera_bindings;
import frame;
import look;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tuning;
import vec;

let TOLERANCE: f32 = 0.0001;
let SECONDS:   f32 = 0.5;

fn run() {
    let l, err = look::load(fixtures::text(fixtures::LOOK_PATH));
    harness::check(str("the look fixture loads ", err), err.len == 0);
    let t = l.free_camera;
    var c = course::Course { .. };
    c.camera = course::Viewpoint { position: float3 { 1.0, 20.0, -30.0 }, yaw: 0.0, pitch: radians(-25.0) as f32 };
    c.starts.push(start("level", float3 { 5.0, 0.0, 5.0 }, 0.0));
    c.starts.push(start("turned", float3 { -5.0, 0.02, 40.0 }, PI / 2.0));

    starts_at_the_course_camera(t, c);
    flies_along_its_own_axes(t, c);
    flies_alike_at_any_frame_rate(t, c);
    same_commands_give_the_same_camera(t, c);
    a_diagonal_is_no_faster(t, c);
    speed_steps_and_their_limits(t, c);
    looks_round_within_the_pitch_limit(t, c);
    jumps_to_starts_and_home(t, c);
    rides_with_a_target(t, c);

    let input = fixtures::read_tuning().input;
    bindings_make_commands(t, input);
}

fn start(id: const u8[:], position: float3, yaw: f32) -> course::Start {
    return course::Start { id: id, origin: course::Origin { part: 0, path: "" }, note: "a test start",
                           position: position, yaw: yaw, speed: 0.0 };
}

fn close(a: float3, b: float3) -> bool {
    return length(a - b) < TOLERANCE;
}

// A camera at the origin looking level along forward.
fn level(t: free_camera::Tuning, c: const course::Course&) -> free_camera::Camera {
    var cam = free_camera::create(t, c);
    cam.position = float3_0;
    cam.pitch = 0.0;
    return cam;
}

fn moving(m: float3) -> free_camera::Command {
    var cmd = free_camera::IDLE;
    cmd.move = m;
    return cmd;
}

fn starts_at_the_course_camera(t: free_camera::Tuning, c: const course::Course&) {
    let cam = free_camera::create(t, c);
    harness::check("the free camera starts at the course's camera position", close(cam.position, c.camera.position));
    harness::check("and at its yaw and pitch", cam.yaw == c.camera.yaw && cam.pitch == c.camera.pitch);
    harness::check("and at its tuned speed", cam.speed == t.move_speed);
}

fn flies_along_its_own_axes(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var ahead = level(t, c);
    free_camera::advance(ahead, moving(float3 { 0.0, 0.0, 1.0 }), SECONDS, t, c, none);
    harness::check("forward flies along +z at its speed", close(ahead.position, frame::FORWARD * t.move_speed * SECONDS));

    var aside = level(t, c);
    free_camera::advance(aside, moving(float3 { 1.0, 0.0, 0.0 }), SECONDS, t, c, none);
    harness::check("right flies along -x", close(aside.position, frame::RIGHT * t.move_speed * SECONDS));

    var tilted = level(t, c);
    tilted.pitch = radians(-45.0) as f32;
    free_camera::advance(tilted, moving(float3 { 0.0, 1.0, 0.0 }), SECONDS, t, c, none);
    harness::check("up flies straight up, whatever the pitch", close(tilted.position, frame::UP * t.move_speed * SECONDS));

    var turned = level(t, c);
    turned.yaw = PI / 2.0;
    free_camera::advance(turned, moving(float3 { 0.0, 0.0, 1.0 }), SECONDS, t, c, none);
    harness::check("a quarter turn of yaw flies forward along +x, to the left",
                   close(turned.position, -frame::RIGHT * t.move_speed * SECONDS));

    var fast = level(t, c);
    var cmd = moving(float3 { 0.0, 0.0, 1.0 });
    cmd.fast = true;
    free_camera::advance(fast, cmd, SECONDS, t, c, none);
    harness::check("fast flies faster by its multiplier",
                   abs(fast.position.z - t.move_speed * t.fast_multiplier * SECONDS) < TOLERANCE);
}

fn flies_alike_at_any_frame_rate(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    let cmd = moving(float3 { 0.3, -0.2, 0.8 });
    var one = level(t, c);
    free_camera::advance(one, cmd, SECONDS, t, c, none);
    var two = level(t, c);
    free_camera::advance(two, cmd, SECONDS / 2.0, t, c, none);
    free_camera::advance(two, cmd, SECONDS / 2.0, t, c, none);
    harness::check("two half frames fly as far as one whole frame", close(one.position, two.position));
}

fn same_commands_give_the_same_camera(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var a = free_camera::create(t, c);
    var b = free_camera::create(t, c);
    for i in 90 {
        var cmd = moving(float3 { 0.5, if i % 3 == 0 { 1.0 } else { 0.0 }, 1.0 });
        cmd.look = float2 { 0.01, -0.005 };
        cmd.fast = i % 5 == 0;
        cmd.speed_steps = if i % 30 == 0 { 1.0 } else { 0.0 };
        cmd.next_start = if i == 45 { 1 } else { 0 };
        free_camera::advance(a, cmd, SECONDS, t, c, none);
        free_camera::advance(b, cmd, SECONDS, t, c, none);
    }
    harness::check("two cameras given the same commands end in the same state",
                   a.position == b.position && a.yaw == b.yaw && a.pitch == b.pitch && a.speed == b.speed
                   && a.start == b.start);
}

fn a_diagonal_is_no_faster(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var cam = level(t, c);
    free_camera::advance(cam, moving(float3 { 1.0, 1.0, 1.0 }), SECONDS, t, c, none);
    harness::check("forward, right and up together fly no faster than one",
                   abs(length(cam.position) - t.move_speed * SECONDS) < TOLERANCE);
}

fn speed_steps_and_their_limits(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var cam = level(t, c);
    var cmd = free_camera::IDLE;
    cmd.speed_steps = 1.0;
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("a notch faster multiplies the speed by its step", abs(cam.speed - t.move_speed * t.speed_step) < TOLERANCE);
    cmd.speed_steps = 100.0;
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("the speed stops at its most", cam.speed == t.speed_max);
    cmd.speed_steps = -100.0;
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("and at its least", cam.speed == t.speed_min);
}

fn looks_round_within_the_pitch_limit(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var cam = level(t, c);
    var cmd = free_camera::IDLE;
    cmd.look = float2 { 0.25, 10.0 };
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("looking turns the yaw by the command's", abs(cam.yaw - 0.25) < TOLERANCE);
    harness::check("looking up stops at the pitch limit", abs(cam.pitch - radians(t.pitch_limit_degrees)) < TOLERANCE);
    cmd.look = float2 { 0.0, -20.0 };
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("and looking down at its negative", abs(cam.pitch + radians(t.pitch_limit_degrees)) < TOLERANCE);
}

fn jumps_to_starts_and_home(t: free_camera::Tuning, c: const course::Course&) {
    let none: physics::Transform[] = [];
    var cam = level(t, c);
    var cmd = free_camera::IDLE;
    cmd.next_start = 1;
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    let first = c.starts[0];
    harness::check("the next start from none is the first", cam.start == 0);
    harness::check("it is seen from its offset", close(cam.position, first.position + t.start_offset));
    harness::check("looking down at it along its heading",
                   close(free_camera::forward(cam), normalize(first.position - cam.position)));

    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    let turned = c.starts[1];
    let behind = physics::rotate(physics::quat_axis_angle(frame::UP, turned.yaw), t.start_offset);
    harness::check("a turned start is seen from its offset turned with it",
                   close(cam.position, turned.position + behind));
    harness::check("looking along its heading", abs(cam.yaw - turned.yaw) < TOLERANCE);

    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("after the last start comes the first", cam.start == 0);
    cmd.next_start = -1;
    free_camera::advance(cam, cmd, SECONDS, t, c, none);
    harness::check("before the first start comes the last", cam.start == 1);

    var fresh = level(t, c);
    free_camera::advance(fresh, cmd, SECONDS, t, c, none);
    harness::check("the previous start from none is the last", fresh.start == 1);

    var home = free_camera::IDLE;
    home.home = true;
    free_camera::advance(cam, home, SECONDS, t, c, none);
    harness::check("home is the course's camera pose", close(cam.position, c.camera.position)
                                                       && cam.yaw == c.camera.yaw && cam.pitch == c.camera.pitch);
}

fn rides_with_a_target(t: free_camera::Tuning, c: const course::Course&) {
    var targets: physics::Transform[>..] = [physics::Transform { p: float3 { 10.0, 1.0, 0.0 }, q: physics::quat_identity }];
    var cam = level(t, c);
    var follow = free_camera::IDLE;
    follow.follow = 1;
    free_camera::advance(cam, follow, SECONDS, t, c, targets);
    harness::check("follow rides with the first target", cam.following == 0);
    harness::check("from where the camera was", close(cam.position, float3_0));

    targets[0].p += float3 { 0.0, 0.0, 7.0 };
    free_camera::advance(cam, free_camera::IDLE, SECONDS, t, c, targets);
    harness::check("a target that moves carries the camera with it", close(cam.position, float3 { 0.0, 0.0, 7.0 }));

    let quarter = physics::quat_axis_angle(frame::UP, PI / 2.0);
    targets[0].q = quarter;
    free_camera::advance(cam, free_camera::IDLE, SECONDS, t, c, targets);
    let expected = targets[0].p + physics::rotate(quarter, float3 { -10.0, -1.0, 0.0 });
    harness::check("a target that turns swings the camera round with it", close(cam.position, expected));
    harness::check("and turns its view as much", abs(cam.yaw - PI / 2.0) < TOLERANCE);

    free_camera::advance(cam, follow, SECONDS, t, c, targets);
    harness::check("after the last target follow rides with none", cam.following == free_camera::NONE);
    targets[0].p += float3 { 0.0, 0.0, 7.0 };
    free_camera::advance(cam, free_camera::IDLE, SECONDS, t, c, targets);
    harness::check("riding with none, the camera stays put", close(cam.position, expected));

    let none: physics::Transform[] = [];
    var alone = level(t, c);
    free_camera::advance(alone, follow, SECONDS, t, c, none);
    harness::check("with no targets, follow rides with none", alone.following == free_camera::NONE);
}

fn readings() -> free_camera_bindings::Readings {
    return free_camera_bindings::Readings {
        forward:      false, back: false, left: false, right: false, up: false, down: false, fast: false, looking: false,
        mouse_motion: float2_0, wheel: 0.0, home: false, previous_start: false, next_start: false, follow: false,
        move_stick:   float2_0, look_stick: float2_0, raise: 0.0, lower: 0.0,
    };
}

fn bindings_make_commands(t: free_camera::Tuning, input: tuning::Input) {
    harness::check("no input is the idle free camera command",
                   free_camera_bindings::to_command(readings(), t, input, SECONDS) == free_camera::IDLE);

    var keys = readings();
    keys.forward = true;
    keys.right = true;
    keys.up = true;
    let flying = free_camera_bindings::to_command(keys, t, input, SECONDS);
    harness::check("W, D and E fly forward, right and up", flying.move == float3 { 1.0, 1.0, 1.0 });

    var gamepad = readings();
    gamepad.move_stick = float2 { 0.0, -1.0 };
    gamepad.raise = 1.0;
    harness::check("the left stick pushed away and the right trigger fly forward and up",
                   free_camera_bindings::to_command(gamepad, t, input, SECONDS).move == float3 { 0.0, 1.0, 1.0 });
    gamepad.move_stick = float2 { input.stick_deadzone * 0.5, 0.0 };
    gamepad.raise = 0.0;
    harness::check("a stick inside the deadzone flies nowhere",
                   free_camera_bindings::to_command(gamepad, t, input, SECONDS).move == float3_0);
    keys.move_stick = float2 { 1.0, -1.0 };
    harness::check("keys and stick together stay within the command's range",
                   free_camera_bindings::to_command(keys, t, input, SECONDS).move == float3 { 1.0, 1.0, 1.0 });

    var mouse = readings();
    mouse.mouse_motion = float2 { 10.0, -5.0 };
    harness::check("the mouse does not look round unless its button is held",
                   free_camera_bindings::to_command(mouse, t, input, SECONDS).look == float2_0);
    mouse.looking = true;
    let look = free_camera_bindings::to_command(mouse, t, input, SECONDS).look;
    harness::check("the mouse moved right turns right, a negative yaw",
                   abs(look.x + 10.0 * radians(t.look_degrees_per_pixel)) < TOLERANCE);
    harness::check("the mouse moved up the screen looks up", abs(look.y - 5.0 * radians(t.look_degrees_per_pixel)) < TOLERANCE);

    var stick = readings();
    stick.look_stick = float2 { 1.0, 0.0 };
    harness::check("the right stick turns at its rate over the frame",
                   abs(free_camera_bindings::to_command(stick, t, input, SECONDS).look.x
                       + radians(t.stick_look_degrees_per_second) * SECONDS) < TOLERANCE);

    var other = readings();
    other.wheel = 2.0;
    other.next_start = true;
    other.follow = true;
    let cmd = free_camera_bindings::to_command(other, t, input, SECONDS);
    harness::check("two wheel notches are two speed steps", cmd.speed_steps == 2.0);
    harness::check("] is the next start and T the next target", cmd.next_start == 1 && cmd.follow == 1);
    other.previous_start = true;
    harness::check("[ and ] together go nowhere", free_camera_bindings::to_command(other, t, input, SECONDS).next_start == 0);
}
