// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the driving overlay says of the steering: the steer is the command's, which under the steering aid is the aid's;
// the aid is named; and the half-lock line, which says what a key does without the aid, is shown only while the aid is
// off. The overlay draws these lines and decides on `readout::shows_half_lock` alone (overlay.goose), so what is read
// here is what is drawn.

namespace overlay_tests;

import bindings;
import command;
import readout;
import tests.fixtures;
import tests.harness;
import tuning;

fn run() {
    let off = shown(tuning::SteeringAid.Off);
    let keys = shown(tuning::SteeringAid.Keys);
    let both = shown(tuning::SteeringAid.Both);

    harness::check("overlay: with the aid off it says so", readout::aid_line(off) == "steering aid off");
    harness::check("overlay: with the aid off the half-lock line is shown", readout::shows_half_lock(off));
    harness::check("overlay: and says the speed a held key reaches half the lock at", readout::half_lock_line(off) == "key half lock at 20.0 m/s");
    harness::check("overlay: with the aid on the keys it names them, the window and the speed",
                   readout::aid_line(keys) == "steering aid keys" && readout::aid_window_line(keys) == "aid window 3.0 deg, over 3.0 m/s");
    harness::check("overlay: with the aid on both it names keys and stick", readout::aid_line(both) == "steering aid keys and stick");
    harness::check("overlay: with the aid on the keys the half-lock line is not shown", !readout::shows_half_lock(keys));
    harness::check("overlay: with the aid on both the half-lock line is not shown", !readout::shows_half_lock(both));

    var wide = keys;
    wide.aid_window = 5.5;
    wide.aid_speed = 4.0;
    harness::check("overlay: the aid line follows the tuning's window and speed", readout::aid_window_line(wide) == "aid window 5.5 deg, over 4.0 m/s");

    // The steer line reads the command, so it is the aid's own steer: a right key at 20 m/s on the aid reaches the
    // window's 3 degrees at a 28 degree lock, a tenth of it, not the half lock it reaches without.
    harness::check("overlay: the steer line shows the aid's steer, the window's", readout::steer_line(steer_of(keys)) == "steer 0.10 (right positive)");
    harness::check("overlay: and with the aid off the half lock's", readout::steer_line(steer_of(off)) == "steer 0.50 (right positive)");
    harness::check("overlay: and writes it as the command has it",
                   readout::steer_line(command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.5, reset: false }) == "steer 0.50 (right positive)");
    lines_stay_short();
}

// The panel is 360 pixels wide, drawn in a fixed-pitch font, so a line fits by its characters. The aid's two lines are
// kept apart so that the longest of them, at the tuning's bounds, stays within the longest line the panel already
// draws (the throttle line, 41 characters). A headless host cannot measure the font itself; the windowed build can.
let LONGEST_LINE_CHARACTERS = 41;

fn lines_stay_short() {
    for setting in [tuning::SteeringAid.Off, tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        var input = shown(setting);
        input.aid_window = tuning::MAX_AID_WINDOW_DEGREES;
        // 99.9 m/s is a long value to show, not a bound of the tuning, which leaves the aid speed open.
        input.aid_speed = 99.9;
        input.half_lock_speed = 99.9;
        harness::check("overlay: the aid line fits the panel", readout::aid_line(input).len <= LONGEST_LINE_CHARACTERS);
        harness::check("overlay: the aid window line fits the panel", readout::aid_window_line(input).len <= LONGEST_LINE_CHARACTERS);
        harness::check("overlay: the half-lock line fits the panel", readout::half_lock_line(input).len <= LONGEST_LINE_CHARACTERS);
    }
}

// The tuning's input as the aid `setting` has it.
fn shown(setting: tuning::SteeringAid) -> tuning::Input {
    var input = fixtures::shipped_tuning().input;
    input.steering_aid = setting;
    return input;
}

// The command a right key settles at, at 20 m/s going straight on the ground, under `input`.
fn steer_of(input: tuning::Input) -> command::Command {
    var steering = bindings::centred();
    var cmd = command::IDLE;
    let feedback = command::Feedback { speed: 20.0, ground_course: 0.0, ground_seen: true, lock: 0.49 };
    for _ in 180 { cmd = bindings::to_command(bindings::Readings { right: true, .. }, input, steering, feedback, 1.0 / 60.0); }
    return cmd;
}
