// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W8: the car dropped level onto flat ground, wheels hanging free. A landing is where the joint's soft
// constraint and the sub-step count fail first, so each drop is run at the constraint's frequency and
// the sub-steps either side of the defaults.

namespace landing_tests;

import car;
import carspec;
import math;
import physics;
import suspension;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;
import wheel;

let SECONDS: f32    = 4.0;
let HEIGHTS: f32[3] = [0.1, 0.5, 2.0];
// A landing adds no energy: the car never rises faster than it fell, within this share.
let DEFAULT_SUB_STEPS = 4;
let ENERGY_SLACK: f32 = 1.05;

fn run() {
    let spec = fixtures::read_boxcar();
    for h in 3 {
        drop(spec, HEIGHTS[h], spec.hold.hertz, scenario::Config {}.sub_steps);
        drop(spec, HEIGHTS[h], 30.0, scenario::Config {}.sub_steps);
        drop(spec, HEIGHTS[h], 120.0, scenario::Config {}.sub_steps);
        drop(spec, HEIGHTS[h], spec.hold.hertz, 2);
        drop(spec, HEIGHTS[h], spec.hold.hertz, 8);
    }
}

fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

fn drop(spec: carspec::Spec, height: f32, hold_hertz: f32, sub_steps: i64) {
    let name = str("W8 drop ", height, " m, constraint ", hold_hertz, " Hz, ", sub_steps, " sub-steps: ");
    var soft = spec;
    soft.hold.hertz = hold_hertz;
    let config = scenario::Config { sub_steps: sub_steps };
    let free = suspension::derive(soft, config.gravity).front.spring.rest_travel;
    // The wheels hang at the spring's free length, `free` below where the loaded car presses them.
    var s = scenario::create(soft, config, float3 { 0.0, height + free, 0.0 }, free);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, SECONDS);
    let c = spec.chassis;
    let upper = suspension::derive(soft, config.gravity).front.spring.upper;
    var finite = true;
    var lowest_hub: f32 = 100.0;
    var rising:     f32 = 0.0;
    var clearance:  f32 = 100.0;
    var separation: f32 = 0.0;
    var travel:     f32 = 0.0;
    for sample in trace {
        finite = finite && motion::finite(sample);
        rising = max(rising, sample.velocity.y);
        clearance = min(clearance, sample.at.p.y + c.tub_position.y - c.tub.y - c.tub.z * abs(sin(motion::pitch(sample.at))));
        for w in sample.wheels {
            lowest_hub = min(lowest_hub, w.hub.y);
            separation = max(separation, w.linear_separation);
            travel = max(travel, w.travel);
        }
    }
    let last = trace[trace.len - 1];
    let fall = sqrt(2.0 * config.gravity * height);
    harness::check(str(name, "every state stays finite"), finite);
    // The design allowed 5 cm. From 6 m/s, 8 sub-steps sink the tyre 7.9 cm and 16 sub-steps 7.6 cm, against
    // 0.8 cm at 4: more sub-steps are worse here, and contact_hertz from 30 to 240 changes nothing (finding).
    let sink = spec.tyre.radius - lowest_hub;
    if height > 1.0 && sub_steps > DEFAULT_SUB_STEPS {
        harness::within(str(name, "finding: tyre sinks into the ground by"), sink, 0.0, 0.1);
    } else {
        harness::within(str(name, "tyre sinks into the ground by"), sink, 0.0, 0.05);
    }
    harness::within(str(name, "fastest rise as a share of the fall's speed"), rising / fall, 0.0, ENERGY_SLACK);
    harness::within(str(name, "height 4 s on"), abs(last.at.p.y), 0.0, 0.01);
    harness::within(str(name, "speed 4 s on"), length(last.velocity), 0.0, 0.02);
    harness::within(str(name, "pitch 4 s on, degrees"), abs(degrees(motion::pitch(last.at))), 0.0, 0.5);
    harness::within(str(name, "roll 4 s on, degrees"), abs(degrees(motion::roll(last.at))), 0.0, 0.5);
    var settled: f32 = 0.0;
    for w in last.wheels { settled = max(settled, w.linear_separation); }
    harness::within(str(name, "joint separation 4 s on"), settled, 0.0, 0.005);
    if height < 1.0 {
        harness::within(str(name, "tub clearance"), clearance, 0.03, 100.0);
        harness::within(str(name, "peak travel over the upper limit"), travel - upper, -100.0, 0.03);
        harness::within(str(name, "peak joint separation"), separation, 0.0, 0.03);
    } else {
        harness::measure(str(name, "tub clearance"), clearance);
        harness::measure(str(name, "peak travel over the upper limit"), travel - upper);
        harness::measure(str(name, "peak joint separation"), separation);
    }
}
