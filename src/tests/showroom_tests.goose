// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The showroom's content refused at load when malformed, and the orbit camera's maths. Both use the
// tests' own fixture; the shipped showroom is only checked to load.

namespace showroom_tests;

import frame;
import mat;
import math;
import orbit;
import stage;
import tests.fixtures;
import tests.harness;
import vec;

let SHIPPED_PATH = "content/showroom.json";
let TOLERANCE: f32 = 0.0001;
let TARGET = float3 { 1.0, 0.8, -2.0 };

fn run() {
    let _, shipped_err = stage::read(SHIPPED_PATH);
    harness::check("showroom: the shipped showroom loads", shipped_err.len == 0);

    let valid = fixtures::text(fixtures::SHOWROOM_PATH);
    let st, err = stage::load(valid);
    harness::check("showroom: the fixture loads", err.len == 0);
    harness::check("showroom: the fixture's values are read", st.vehicle == "cart" && st.orbit.distance == 10.0
                   && st.orbit.zoom_per_step == 0.2 && st.ground_half_extents == float3 { 10.0, 0.25, 10.0 }
                   && st.ground_color == float3 { 0.3, 0.3, 0.3 });

    refuses(valid, "no vehicle named", "\"cart\"", "\"\"", "vehicle must name a blueprint");
    refuses(valid, "an orbit that turns straight overhead", "\"max_pitch_degrees\": 80.0", "\"max_pitch_degrees\": 90.0",
            "orbit.max_pitch_degrees must be between");
    refuses(valid, "an orbit starting past its elevation's limits", "\"pitch_degrees\": 0.0",
            "\"pitch_degrees\": -70.0", "orbit.pitch_degrees must be from orbit.min_pitch_degrees");
    refuses(valid, "an orbit starting nearer than it may zoom", "\"distance\": 10.0", "\"distance\": 3.0",
            "orbit.distance must be from orbit.min_distance");
    refuses(valid, "a wheel step that closes the whole distance", "\"zoom_per_step\": 0.2", "\"zoom_per_step\": 1.0",
            "orbit.zoom_per_step must be between");
    refuses(valid, "a ground with no thickness", "[10.0, 0.25, 10.0]", "[10.0, 0.0, 10.0]", "ground.half_extents");
    refuses(valid, "a ground colour past full", "[0.3, 0.3, 0.3]", "[0.3, 1.5, 0.3]",
            "ground.color must have every channel from 0 to 1");
    refuses(valid, "an unknown key", "\"ground\"", "\"floor\"", "floor is not a known key");

    the_orbit_starts_in_front_and_turns_round(st.orbit);
    the_orbit_keeps_within_its_limits(st.orbit);
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("showroom: ", name), from, to, mentions, stage::load);
}

fn the_orbit_starts_in_front_and_turns_round(t: orbit::Tuning) {
    var o = orbit::create(t, TARGET);
    harness::check("showroom: at no bearing or elevation the eye is straight in front of the target",
                   length(orbit::eye(o) - (TARGET + frame::FORWARD * t.distance)) < TOLERANCE);
    harness::check("showroom: the target is in the middle of the screen", centred(o));

    orbit::aim(o, 90.0, 0.0);
    harness::check("showroom: a quarter turn brings the eye to the subject's +x side",
                   length(orbit::eye(o) - (TARGET + float3 { t.distance, 0.0, 0.0 })) < TOLERANCE && centred(o));

    orbit::aim(o, 0.0, -45.0);
    harness::check("showroom: a negative elevation puts the eye under the target",
                   dot(orbit::eye(o) - TARGET, frame::UP) < 0.0 && centred(o));

    // A drag to the right turns the subject right, carrying the eye towards the subject's -x side.
    orbit::aim(o, 0.0, 0.0);
    orbit::drag(o, float2 { 10.0, 0.0 });
    harness::check("showroom: a drag to the right turns the eye by the tuning's degrees per pixel",
                   abs(degrees(o.yaw) + 10.0 * t.degrees_per_pixel) < TOLERANCE && orbit::eye(o).x < TARGET.x);
}

fn the_orbit_keeps_within_its_limits(t: orbit::Tuning) {
    var o = orbit::create(t, TARGET);
    orbit::drag(o, float2 { 0.0, 1000.0 });
    harness::check("showroom: dragging far down stops the eye at the highest elevation",
                   abs(degrees(o.pitch) - t.max_pitch_degrees) < TOLERANCE && centred(o));
    orbit::drag(o, float2 { 0.0, -10000.0 });
    harness::check("showroom: dragging far up stops the eye at the lowest elevation",
                   abs(degrees(o.pitch) - t.min_pitch_degrees) < TOLERANCE);

    var z = orbit::create(t, TARGET);
    orbit::zoom(z, 1.0);
    harness::check("showroom: a step of the wheel closes its share of the distance",
                   abs(z.distance - t.distance * (1.0 - t.zoom_per_step)) < TOLERANCE);
    orbit::zoom(z, 100.0);
    harness::check("showroom: zooming far in stops at the nearest distance", z.distance == t.min_distance);
    orbit::zoom(z, -100.0);
    harness::check("showroom: zooming far out stops at the farthest distance", z.distance == t.max_distance);
}

// Whether the target lands in the middle of the orbit's screen: false too if the view is not a number.
fn centred(o: orbit::Orbit) -> bool {
    let clip = mul(orbit::view_projection(o, 16.0 / 9.0), float4 { o.target.x, o.target.y, o.target.z, 1.0 });
    return abs(clip.x / clip.w) < TOLERANCE && abs(clip.y / clip.w) < TOLERANCE;
}
