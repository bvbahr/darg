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
    refuses(valid, "the far plane is nearer than the near one", "\"far\": 300.0", "\"far\": 0.05",
            "camera.far");
    refuses(valid, "a camera key is unknown", "\"distance\": 6.0", "\"distance\": 6.0, \"zoom\": 2.0",
            "camera.zoom");
    refuses(valid, "the box is a bare colour", "\"box\": {\n    \"color\": [0.9, 0.48, 0.16]\n  }",
            "\"box\": [0.9, 0.48, 0.16]", "box must be an object");
    refuses(valid, "the light comes from nowhere", "\"toward\": [-0.5, 1.0, -0.8]",
            "\"toward\": [0.0, 0.0, 0.0]", "light.toward");
    refuses(valid, "a colour channel is past 1", "\"color\": [0.9, 0.48, 0.16]",
            "\"color\": [1.5, 0.48, 0.16]", "box.color");
    refuses(valid, "a camera key is given twice", "\"distance\": 6.0", "\"distance\": 6.0, \"distance\": 0.0",
            "camera.distance is given 2 times");
    refuses(valid, "the far plane is beyond f32", "\"far\": 300.0", "\"far\": 1e39", "camera.far is out of range");
    refuses(valid, "a colour channel is beyond f32", "\"color\": [0.9, 0.48, 0.16]",
            "\"color\": [0.9, 1e39, 0.16]", "box.color is out of range");
    refuses(valid, "the document is not JSON", "{", "[", "look:");

    camera_rests_behind_and_above(l.camera);
    camera_eases_alike_at_any_frame_rate(l.camera);
    camera_keeps_its_heading_when_the_subject_points_up(l.camera);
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
    let clip = mul(camera::view_projection(c, 16.0 / 9.0), float4 { 3.0, 1.0, 5.0, 1.0 });
    harness::check("the subject is in the middle of the screen",
                   abs(clip.x / clip.w) < TOLERANCE && abs(clip.y / clip.w) < TOLERANCE);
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
