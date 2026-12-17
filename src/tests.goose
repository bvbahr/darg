// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The headless entry point: steps the simulation with scripted commands and nothing else. It imports
// no gfx and polls no input, so it runs where there is no display and no GPU. `mise run test` runs it.
//
// The pins here and in darg.goose are one set; `mise run pins` checks that they agree. The test entry
// takes physics alone: gfx is the part that needs a window.

import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import tests.aid_tests;
import tests.assembly_tests;
import tests.baseline_tests;
import tests.brake_tests;
import tests.bump_tests;
import tests.coast_tests;
import tests.course_tests;
import tests.course_world_tests;
import tests.drive_tests;
import tests.driveline_tests;
import tests.free_camera_tests;
import tests.gear_tests;
import tests.gearbox_tests;
import tests.g4b_tests;
import tests.g10_tests;
import tests.g6_tests;
import tests.g7_tests;
import tests.g8_tests;
import tests.g9_tests;
import tests.glb_tests;
import tests.grip_tests;
import tests.harness;
import tests.helper_tests;
import tests.input_tests;
import tests.landing_tests;
import tests.look_tests;
import tests.obstacle_tests;
import tests.overlay_tests;
import tests.paving_tests;
import tests.pose_tests;
import tests.prop_tests;
import tests.rest_tests;
import tests.showroom_tests;
import tests.sim_tests;
import tests.stability_tests;
import tests.steering_tests;
import tests.stop_tests;
import tests.target_tests;
import tests.theory_tests;
import tests.tilt_tests;
import tests.tuning_tests;
import tests.vehicle_tests;
import tests.wheel_axis_tests;
import tests.wheel_motor_tests;
import tests.wheel_shape_tests;

// Every module, once: a pass that finds them, then a pass that runs the ones asked for.
fn modules() {
    harness::module("tuning_tests", tuning_tests::run);
    harness::module("look_tests", look_tests::run);
    harness::module("course_tests", course_tests::run);
    harness::module("paving_tests", paving_tests::run);
    harness::module("course_world_tests", course_world_tests::run);
    harness::module("sim_tests", sim_tests::run);
    harness::module("pose_tests", pose_tests::run);
    harness::module("prop_tests", prop_tests::run);
    harness::module("input_tests", input_tests::run);
    harness::module("aid_tests", aid_tests::run);
    harness::module("overlay_tests", overlay_tests::run);
    harness::module("free_camera_tests", free_camera_tests::run);
    harness::module("g4b_tests", g4b_tests::run);
    harness::module("gearbox_tests", gearbox_tests::run);
    harness::module("target_tests", target_tests::run);
    harness::module("glb_tests", glb_tests::run);
    harness::module("assembly_tests", assembly_tests::run);
    harness::module("vehicle_tests", vehicle_tests::run);
    harness::module("showroom_tests", showroom_tests::run);
    harness::module("wheel_axis_tests", wheel_axis_tests::run);
    harness::module("wheel_motor_tests", wheel_motor_tests::run);
    harness::module("rest_tests", rest_tests::run);
    harness::module("drive_tests", drive_tests::run);
    harness::module("driveline_tests", driveline_tests::run);
    harness::module("brake_tests", brake_tests::run);
    harness::module("steering_tests", steering_tests::run);
    harness::module("bump_tests", bump_tests::run);
    harness::module("grip_tests", grip_tests::run);
    harness::module("landing_tests", landing_tests::run);
    harness::module("stability_tests", stability_tests::run);
    harness::module("wheel_shape_tests", wheel_shape_tests::run);
    harness::module("obstacle_tests", obstacle_tests::run);
    harness::module("tilt_tests", tilt_tests::run);
    harness::module("helper_tests", helper_tests::run);
    harness::module("theory_tests", theory_tests::run);
    harness::module("coast_tests", coast_tests::run);
    harness::module("gear_tests", gear_tests::run);
    harness::module("stop_tests", stop_tests::run);
    harness::module("g6_tests", g6_tests::run);
    harness::module("g7_tests", g7_tests::run);
    harness::module("g8_tests", g8_tests::run);
    harness::module("g9_tests", g9_tests::run);
    harness::module("g10_tests", g10_tests::run);
    harness::module("baseline_tests", baseline_tests::run);
}

fn main() {
    harness::discover();
    modules();
    harness::validate();
    modules();
    harness::finish();
}
