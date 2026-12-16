// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The look's content refused at load when malformed, and the follow camera's maths. Both use the
// tests' own fixture; the shipped look is only checked to load.

namespace look_tests;

import camera;
import frame;
import look;
import mat;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import vec;

let SHIPPED_PATH = "content/look.json";
let TOLERANCE: f32 = 0.0001;

fn run() {
    let _, shipped_err = look::read(SHIPPED_PATH);
    harness::check("the shipped look loads", shipped_err.len == 0);

    let valid = fixtures::text(fixtures::LOOK_PATH);
    let l, err = look::load(valid);
    harness::check("the fixture loads", err.len == 0);

    refuses(valid, "the camera sits on the subject", "\"distance\": 6.0", "\"distance\": 0.0",
            "camera.distance");
    refuses(valid, "the field of view is a half turn", "\"fov_degrees\": 60.0", "\"fov_degrees\": 180.0",
            "camera.fov_degrees");
    refuses(valid, "the smoothing is missing", "\"smoothing\": 0.25,", "", "camera.smoothing is missing");
    refuses(valid, "the camera's closest distance is beyond its resting one", "\"min_distance\": 2.0", "\"min_distance\": 7.0",
            "camera.min_distance must not be beyond camera.distance");
    refuses(valid, "the far plane is nearer than the near one", "\"far\": 300.0", "\"far\": 0.05",
            "camera.far");
    refuses(valid, "a camera key is unknown", "\"distance\": 6.0", "\"distance\": 6.0, \"zoom\": 2.0",
            "camera.zoom");
    refuses(valid, "the grid is a bare colour", "\"grid\": {\n    \"color\": [0.22, 0.25, 0.2],\n    \"spacing\": 1.0,\n    \"line_width\": 0.05\n  }",
            "\"grid\": [0.22, 0.25, 0.2]", "grid must be an object");
    refuses(valid, "the light comes from nowhere", "\"toward\": [-0.5, 1.0, -0.8]",
            "\"toward\": [0.0, 0.0, 0.0]", "light.toward");
    refuses(valid, "a colour channel is past 1", "\"color\": [0.22, 0.25, 0.2]",
            "\"color\": [1.5, 0.25, 0.2]", "grid.color");
    refuses(valid, "a camera key is given twice", "\"distance\": 6.0", "\"distance\": 6.0, \"distance\": 0.0",
            "camera.distance is given 2 times");
    refuses(valid, "the far plane is beyond f32", "\"far\": 300.0", "\"far\": 1e39", "camera.far is out of range");
    refuses(valid, "a colour channel is beyond f32", "\"color\": [0.22, 0.25, 0.2]",
            "\"color\": [0.22, 1e39, 0.2]", "grid.color is out of range");
    refuses(valid, "the document is not JSON", "{", "[", "look:");
    refuses(valid, "the grid's lines are missing their width", "\"spacing\": 1.0,\n    \"line_width\": 0.05",
            "\"spacing\": 1.0", "grid.line_width is missing");
    refuses(valid, "the grid's lines fill their cells", "\"line_width\": 0.05", "\"line_width\": 1.0",
            "grid.line_width must be under grid.spacing");
    refuses(valid, "the free camera's speed step does not change it", "\"speed_step\": 2.0", "\"speed_step\": 1.0",
            "free_camera.speed_step must be above 1");
    refuses(valid, "the free camera starts slower than its least", "\"move_speed\": 10.0", "\"move_speed\": 0.5",
            "free_camera.move_speed must be from free_camera.speed_min to free_camera.speed_max");
    refuses(valid, "the free camera looks straight up", "\"pitch_limit_degrees\": 80.0",
            "\"pitch_limit_degrees\": 90.0", "free_camera.pitch_limit_degrees");
    refuses(valid, "a free camera key is unknown", "\"move_speed\": 10.0", "\"move_speed\": 10.0, \"roll\": 1.0",
            "free_camera.roll");

    camera_rests_behind_and_above(l.camera);
    camera_eases_alike_at_any_frame_rate(l.camera);
    camera_keeps_its_heading_when_the_subject_points_up(l.camera);
    camera_goes_round_a_subject_reversing_through_it(l.camera);
    camera_turns_and_zooms_as_asked(l.camera);
    refuses(valid, "the camera zooms out short of its resting distance", "\"max_distance\": 30.0", "\"max_distance\": 5.0",
            "camera.max_distance must not be short of camera.distance");
    refuses(valid, "a zoom step closes the whole distance", "\"zoom_per_step\": 0.1", "\"zoom_per_step\": 1.0",
            "camera.zoom_per_step");
}

// A quarter turn right brings the camera to rest on the subject's right, and stays as the subject turns;
// zooming moves it along the same line within its limits; recentring puts it back behind.
fn camera_turns_and_zooms_as_asked(t: camera::Tuning) {
    let subject = physics::transform_identity;
    var c = camera::create(t, subject);
    camera::steer(c, camera::Command { turn_degrees: 90.0, zoom_steps: 0.0, recentre: false });
    harness::check("a quarter turn right rests the camera on the subject's right",
                   length(camera::place(c) - (frame::RIGHT * t.distance + frame::UP * t.height)) < TOLERANCE);
    let facing_left = physics::Transform { p: float3_0, q: physics::quat_axis_angle(frame::UP, PI / 2.0) };
    camera::aim(c, facing_left);
    let right_of_left = physics::rotate(facing_left.q, frame::RIGHT);
    harness::check("the turn stays with the subject as it turns",
                   length(camera::place(c) - (right_of_left * t.distance + frame::UP * t.height)) < TOLERANCE);
    camera::steer(c, camera::Command { turn_degrees: 0.0, zoom_steps: 1000.0, recentre: false });
    harness::check("zooming in stops at the closest distance", abs(reach_at_rest(c) - t.min_distance) < TOLERANCE);
    camera::steer(c, camera::Command { turn_degrees: 0.0, zoom_steps: -1000.0, recentre: false });
    harness::check("zooming out stops at the farthest distance", abs(reach_at_rest(c) - t.max_distance) < 0.001);
    camera::steer(c, camera::Command { turn_degrees: 0.0, zoom_steps: 0.0, recentre: true });
    camera::aim(c, subject);
    harness::check("recentring rests the camera behind at its distance", length(camera::place(c) - camera::create(t, subject).eye) < TOLERANCE);
    var eased = camera::create(t, subject);
    camera::steer(eased, camera::Command { turn_degrees: 180.0, zoom_steps: 0.0, recentre: false });
    for _ in 20 { camera::follow(eased, subject, t.smoothing); }
    harness::check("following, the camera eases round to its turned place", length(eased.eye - camera::place(eased)) < 0.01);
}

// The camera's resting distance from the target along the ground.
fn reach_at_rest(c: camera::Camera) -> f32 {
    let offset = camera::place(c) - c.target;
    return length(offset - frame::UP * dot(offset, frame::UP));
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("look: ", name), from, to, mentions, look::load);
}

fn camera_rests_behind_and_above(t: camera::Tuning) {
    // Facing +x: a quarter turn right of +z, about +y.
    let facing_x = physics::Transform { p: float3 { 3.0, 1.0, 5.0 },
                                        q: physics::quat_axis_angle(frame::UP, PI / 2.0) };
    let c = camera::create(t, facing_x);
    let expected = facing_x.p + float3 { -t.distance, t.height, 0.0 };
    harness::check("the camera rests behind the subject's heading and above it",
                   length(c.eye - expected) < TOLERANCE);
    harness::check("the subject is in the middle of the screen", centred(c, facing_x.p));
}

// Whether `point` lands in the middle of the camera's screen: false too if the view is not a number.
fn centred(c: camera::Camera, point: float3) -> bool {
    let clip = mul(camera::view_projection(c, 16.0 / 9.0), float4 { point.x, point.y, point.z, 1.0 });
    return abs(clip.x / clip.w) < TOLERANCE && abs(clip.y / clip.w) < TOLERANCE;
}

// The camera's distance from the target along the ground.
fn reach(c: camera::Camera) -> f32 {
    let offset = c.eye - c.target;
    return length(offset - frame::UP * dot(offset, frame::UP));
}

fn camera_eases_alike_at_any_frame_rate(t: camera::Tuning) {
    let start = physics::transform_identity;
    let moved = physics::Transform { p: float3 { 0.0, 0.0, 10.0 }, q: physics::quat_identity };
    var one = camera::create(t, start);
    var two = camera::create(t, start);
    let rest = camera::create(t, moved).eye;
    let gap = length(rest - one.eye);

    camera::follow(one, moved, t.smoothing);
    harness::check("over one smoothing time the camera closes all but 1/e of the gap",
                   abs(length(rest - one.eye) - gap * exp(-1.0) as f32) < 0.001);
    camera::follow(two, moved, t.smoothing / 2.0);
    camera::follow(two, moved, t.smoothing / 2.0);
    harness::check("two half frames move the camera as far as one whole frame",
                   length(one.eye - two.eye) < 0.001);
}

fn camera_keeps_its_heading_when_the_subject_points_up(t: camera::Tuning) {
    var c = camera::create(t, physics::transform_identity);
    // A quarter turn about +x points forward (+z) straight down.
    let on_its_nose = physics::Transform { p: float3_0,
                                           q: physics::quat_axis_angle(float3 { 1.0, 0.0, 0.0 }, PI / 2.0) };
    camera::follow(c, on_its_nose, t.smoothing);
    harness::check("a subject pointing straight down leaves the heading as it was",
                   length(c.heading - frame::FORWARD) < TOLERANCE);
}

// A subject that turns round and backs through the camera's place: a straight line to the new place
// would pass over it, where the view has no sideways direction and becomes NaN.
fn camera_goes_round_a_subject_reversing_through_it(t: camera::Tuning) {
    let reversed = physics::quat_axis_angle(frame::UP, PI);
    let frame_seconds = t.smoothing / 10.0;
    let frames = 20;
    var c = camera::create(t, physics::transform_identity);
    var kept_away = true;
    var in_view = true;
    for i in frames + 1 {
        let backed = -t.distance * 2.0 * i / frames;
        let subject = physics::Transform { p: float3 { 0.0, 0.0, backed }, q: reversed };
        camera::follow(c, subject, frame_seconds);
        kept_away = kept_away && reach(c) >= t.min_distance - TOLERANCE;
        in_view = in_view && centred(c, subject.p);
    }
    harness::check("backing through the camera, the camera keeps its distance along the ground", kept_away);
    harness::check("backing through the camera, the subject stays in the middle of the screen", in_view);

    // The worst case outright: the subject straight under the eye, with no time to move.
    var above = camera::create(t, physics::transform_identity);
    let under = physics::Transform { p: float3 { 0.0, 0.0, -t.distance }, q: reversed };
    camera::follow(above, under, 0.0);
    harness::check("a subject straight under the eye pushes the camera off it",
                   reach(above) >= t.min_distance - TOLERANCE);
    harness::check("a subject straight under the eye stays in the middle of the screen",
                   centred(above, under.p));

    let settled = physics::Transform { p: float3_0, q: reversed };
    for _ in frames * 5 { camera::follow(c, settled, frame_seconds); }
    harness::check("the camera comes round to rest behind the reversed subject",
                   length(c.eye - float3 { 0.0, t.height, t.distance }) < 0.01);
}
