// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The headless entry point: steps the simulation with scripted commands and nothing else. It imports
// no gfx and polls no input, so it runs where there is no display and no GPU. `mise run test` runs it.
//
// The pins here and in darg.goose are one set; `mise run pins` checks that they agree. The test entry
// takes physics alone: gfx is the part that needs a window.

import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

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
import tests.glb_tests;
import tests.grip_tests;
import tests.harness;
import tests.helper_tests;
import tests.input_tests;
import tests.landing_tests;
import tests.look_tests;
import tests.obstacle_tests;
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

fn main() {
    tuning_tests::run();
    look_tests::run();
    course_tests::run();
    paving_tests::run();
    course_world_tests::run();
    sim_tests::run();
    pose_tests::run();
    prop_tests::run();
    input_tests::run();
    free_camera_tests::run();
    g4b_tests::run();
    gearbox_tests::run();
    target_tests::run();
    glb_tests::run();
    assembly_tests::run();
    vehicle_tests::run();
    showroom_tests::run();
    wheel_axis_tests::run();
    wheel_motor_tests::run();
    rest_tests::run();
    drive_tests::run();
    driveline_tests::run();
    brake_tests::run();
    steering_tests::run();
    bump_tests::run();
    grip_tests::run();
    landing_tests::run();
    stability_tests::run();
    wheel_shape_tests::run();
    obstacle_tests::run();
    tilt_tests::run();
    helper_tests::run();
    theory_tests::run();
    coast_tests::run();
    gear_tests::run();
    stop_tests::run();
    baseline_tests::run();
    harness::finish();
}
