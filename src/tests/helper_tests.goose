// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The helpers the road gates stand on (scenario.goose, motion.goose), each tried on a case whose answer is known
// before it is run, so a gate that trusts one is not trusting a measure nobody has checked.

namespace helper_tests;

import bindings;
import car;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.sweep;
import tests.scenario;
import vec;

let ROAD_SPEED:     f32 = 100.0 / 3.6;
let LOCKING_TORQUE: f32 = 3000.0;

fn run() {
    let r = fixtures::the_4x4();
    uniform_materials();
    seeds_a_legal_gear(r);
    holds_a_speed(r);
    finds_rest_and_path(r);
    reads_locks(r);
    reads_slip_and_course(r);
    through_the_bindings(r);
    smooths_and_finds_peaks();
}

fn uniform_materials() {
    let expected = [0.9, 0.55, 0.4, 0.12];
    let names = ["asphalt_dry", "asphalt_wet", "loose_gravel", "ice"];
    for i in 4 {
        let friction = scenario::uniform(scenario::the_games(), names[i]).ground_friction;
        harness::near(str("helpers: the uniform ", names[i], " ground's friction"), friction, expected[i], 0.0001);
    }
    let ice = scenario::uniform(scenario::the_games(), "ice");
    harness::check("helpers: a uniform ground keeps the config's step", ice.step == scenario::the_games().step);
}

fn seeds_a_legal_gear(r: rig::Rig) {
    // At 100 km/h 2nd to 5th lie between idle and redline, 1st is past its redline (72.4 km/h).
    let legal = scenario::legal_gears(r, ROAD_SPEED);
    harness::check("helpers: the gears legal at 100 km/h are 2nd to 5th", legal.len == 4 && legal[0] == 1 && legal[3] == 4);
    for gear in legal {
        var s = scenario::rolling_in_gear(r, scenario::the_games(), ROAD_SPEED, gear);
        defer scenario::destroy(s);
        harness::check(str("helpers: a car seeded in gear ", gear, " starts in it"), scenario::sample(s).gear == gear);
        harness::check(str("helpers: its seeded start rolls at 100 km/h in gear ", gear),
                       abs(motion::ground_speed(scenario::sample(s)) - ROAD_SPEED) < 0.01);
    }
    // At 5 m/s 3rd to 5th turn the engine under idle, so only 1st and 2nd are legal.
    let slow = scenario::legal_gears(r, 5.0);
    harness::check("helpers: at 5 m/s only 1st and 2nd are legal", slow.len == 2 && slow[0] == 0 && slow[1] == 1);
}

fn holds_a_speed(r: rig::Rig) {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), 20.0);
    defer scenario::destroy(s);
    let trace = scenario::run_holding_speed(s, 20.0, 0.0, 3.0);
    harness::check("helpers: a held-speed run records its start and every step", trace.len == 3 * 240 + 1);
    harness::within("helpers: a speed held at 20 m/s strays from it by, share", motion::speed_error(trace, 20.0, 1.0, 3.0), 0.0, motion::HELD_SPEED_TOLERANCE);
    // The same trace against a target it does not hold is reported, not skipped.
    harness::check("helpers: a speed not held is seen to stray by more than the tolerance",
                   motion::speed_error(trace, 25.0, 1.0, 3.0) > motion::HELD_SPEED_TOLERANCE);
    harness::near("helpers: the controller's throttle half a m/s short", scenario::held_throttle(20.0, 19.5), 0.5 * scenario::SPEED_GAIN, 0.0001);
    harness::check("helpers: the controller's throttle is held to its range",
                   scenario::held_throttle(20.0, 0.0) == 1.0 && scenario::held_throttle(20.0, 30.0) == 0.0);
}

fn finds_rest_and_path(r: rig::Rig) {
    var s = scenario::rolling(scenario::without_engine_braking(r), scenario::the_games(), 10.0);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 2.0);
    harness::check("helpers: a rolling car has no rest in 2 s", motion::rest_time(trace) < 0.0);
    harness::within("helpers: the path of 2 s at 10 m/s, m", motion::path_length(trace), 19.4, 20.1);
    harness::within("helpers: a straight run's lateral excursion, m", motion::lateral_excursion(trace), 0.0, 0.05);
    harness::within("helpers: a straight run's heading excursion, degrees", motion::degrees(motion::heading_excursion(trace)), 0.0, 0.1);
    var turning = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(turning);
    let turn = scenario::run_held(turning, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.3 }, 2.0);
    harness::within("helpers: a left turn's lateral excursion, m", motion::lateral_excursion(turn), 1.0, 20.0);
    harness::within("helpers: a left turn's heading excursion, degrees", motion::degrees(motion::heading_excursion(turn)), 5.0, 120.0);
    // A car standing on the ground is at rest from the first sample that it is still.
    var standing = scenario::at_rest(r, scenario::the_games());
    defer scenario::destroy(standing);
    let still = scenario::run_held(standing, car::COASTING, 3.0);
    let rest = motion::rest_time(still);
    harness::within("helpers: a car dropped onto its wheels is at rest within 2 s", rest, 0.0, 2.0);
    harness::check("helpers: an angle past pi wraps to the same angle", abs(abs(motion::wrapped(3.0 * PI)) - PI) < 0.001);
    harness::near("helpers: an angle of 2 pi + 0.5 wraps to 0.5", motion::wrapped(2.0 * PI + 0.5), 0.5, 0.001);
}

fn reads_locks(r: rig::Rig) {
    // A free-rolling car locks nothing and is judged on every step above 2 m/s.
    var free = scenario::rolling(r, scenario::the_games(), 15.0);
    defer scenario::destroy(free);
    let rolled = scenario::run_held(free, car::COASTING, 1.0);
    let none = motion::lock_samples(r, rolled);
    for i in rig::CORNERS {
        harness::check(str("helpers: a rolling car's wheel ", i, " is sampled on every step"), none.samples[i] == 240);
        harness::check(str("helpers: a rolling car's wheel ", i, " never locks"), none.locked[i] == 0 && none.first[i] < 0.0);
    }
    // Brakes beyond any grip lock every wheel; the stop ends at 2 m/s, from which no sample is taken.
    var locking = r;
    for i in rig::CORNERS { locking.corners[i].brake.pedal = LOCKING_TORQUE; }
    var s = scenario::rolling(locking, scenario::the_games(), 15.0);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 }, 3.0);
    let locks = motion::lock_samples(locking, trace);
    for i in rig::CORNERS {
        harness::within(str("helpers: wheel ", i, " locks under brakes past the grip, at s"), locks.first[i], 0.0, 0.6);
        harness::check(str("helpers: wheel ", i, " is judged locked on most of its samples"), locks.locked[i] * 4 > locks.samples[i] * 3);
        harness::within(str("helpers: wheel ", i, " has seconds of samples"), motion::lock_seconds(trace, locks, i), 1.0, 2.5);
    }
}

fn reads_slip_and_course(r: rig::Rig) {
    var straight = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(straight);
    let line = scenario::run_held(straight, car::COASTING, 1.0);
    let end = line[line.len - 1];
    for i in rig::CORNERS {
        harness::within(str("helpers: wheel ", i, "'s slip rolling straight, degrees"), abs(motion::degrees(motion::wheel_slip(end, i))), 0.0, 0.5);
    }
    harness::within("helpers: the front axle's course rolling straight, degrees", abs(motion::degrees(motion::front_course(end))), 0.0, 0.5);
    // Held round to the left (the car's steer is towards its left) and to the right, the axle's course goes
    // to the side it turns, and the front tyres slip the more for the steer.
    var left = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(left);
    let lt = scenario::run_held(left, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.2 }, 2.0);
    var right = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(right);
    let rt = scenario::run_held(right, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: -0.2 }, 2.0);
    let left_course = motion::degrees(motion::front_course(lt[lt.len - 1]));
    let right_course = motion::degrees(motion::front_course(rt[rt.len - 1]));
    harness::within("helpers: the front axle's course in a left turn, degrees", left_course, 0.3, 10.0);
    harness::within("helpers: the front axle's course in a right turn, degrees", right_course, -10.0, -0.3);
    // At full lock the front tyres are steered far past what their grip turns the car by: they scrub, the
    // velocity pointing to the side the wheels turn from, opposite ways for the two locks.
    var lock_left = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(lock_left);
    let ll = scenario::run_held(lock_left, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 1.0 }, 1.0);
    var lock_right = scenario::rolling(r, scenario::the_games(), 10.0);
    defer scenario::destroy(lock_right);
    let lr = scenario::run_held(lock_right, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: -1.0 }, 1.0);
    let left_slip = motion::degrees(0.5 * (motion::wheel_slip(ll[ll.len - 1], rig::FRONT_LEFT) + motion::wheel_slip(ll[ll.len - 1], rig::FRONT_RIGHT)));
    let right_slip = motion::degrees(0.5 * (motion::wheel_slip(lr[lr.len - 1], rig::FRONT_LEFT) + motion::wheel_slip(lr[lr.len - 1], rig::FRONT_RIGHT)));
    harness::measure("helpers: the front tyres' slip at full left lock, degrees", left_slip);
    harness::measure("helpers: the front tyres' slip at full right lock, degrees", right_slip);
    harness::check("helpers: the two locks scrub the front tyres to opposite sides", left_slip * right_slip < 0.0);
    harness::within("helpers: the front tyres' slip at full lock, size in degrees", abs(left_slip), 5.0, 60.0);
}

fn through_the_bindings(r: rig::Rig) {
    let t = fixtures::shipped_tuning();
    let held = bindings::Readings { right: true, .. };
    let seconds: f32 = 1.5;
    var headings: f32[3] = [0.0; 3];
    let rates: i64[3] = [30, 60, 144];
    for k in 3 {
        var s = scenario::rolling(r, scenario::the_games(), 20.0);
        defer scenario::destroy(s);
        let trace = scenario::run_bound(s, t, held, 20.0, rates[k], seconds);
        harness::check(str("helpers: a ", rates[k], " Hz frame run records every step: ", trace.len), trace.len == 240 * 1.5 + 1);
        harness::check(str("helpers: a ", rates[k], " Hz right key turns the car right"), motion::yaw_rate(trace[trace.len - 1]) < 0.0);
        headings[k] = motion::degrees(motion::heading(trace[trace.len - 1].at));
        harness::within(str("helpers: the speed held through a ", rates[k], " Hz frame run, error share"),
                        motion::speed_error(trace, 20.0, 0.5, seconds), 0.0, 0.1);
    }
    harness::measure("helpers: the heading after the key's 1.5 s at 30, 60 and 144 Hz, degrees", headings[0]);
    harness::measure("helpers: the same at 60 Hz", headings[1]);
    harness::measure("helpers: the same at 144 Hz", headings[2]);
    harness::check("helpers: the frame rates turn the car alike", abs(headings[0] - headings[2]) < 0.15 * abs(headings[2]));
}

fn smooths_and_finds_peaks() {
    // A mean over 3 steps of 0, 3, 6, 9, 12: 0, 1.5, 3, 6, 9 (fewer to average at the start).
    let series: f32[5] = [0.0, 3.0, 6.0, 9.0, 12.0];
    let smooth = motion::moving_mean(series, 3.0, 1.0);
    let want: f32[5] = [0.0, 1.5, 3.0, 6.0, 9.0];
    for i in 5 { harness::near(str("helpers: the moving mean at ", i), smooth[i], want[i], 0.0001); }
    // The peak is the largest |value|, and counts only with `hold` seconds of series after it.
    let sweep: f32[8] = [1.0, 3.0, 5.0, -5.5, 4.0, 3.0, 2.0, 1.0];
    let found = motion::peak(sweep, 1.0, 2.0);
    harness::check("helpers: the peak is the largest magnitude", found.index == 3 && found.value == 5.5);
    harness::check("helpers: a peak with 4 s after it counts for a 2 s hold", found.counts);
    harness::check("helpers: and not for a 5 s hold", !motion::peak(sweep, 1.0, 5.0).counts);
    // The sweep ends at the peak confirmed, else at the lock, else at the limit.
    harness::check("helpers: a sweep with its peak held is over", motion::sweep_state(sweep, 1.0, 2.0, false, 60.0) == motion::Sweep.Peaked);
    harness::check("helpers: a sweep still rising runs on", motion::sweep_state(sweep[..3], 1.0, 2.0, false, 60.0) == motion::Sweep.Running);
    harness::check("helpers: a sweep at the lock without a peak ends there", motion::sweep_state(sweep[..3], 1.0, 2.0, true, 60.0) == motion::Sweep.Locked);
    harness::check("helpers: a sweep at the limit without a peak times out", motion::sweep_state(sweep[..3], 1.0, 2.0, false, 2.0) == motion::Sweep.TimedOut);
    // The limit counts every completed step: a series of four values has run four seconds, and its confirmation, were it
    // to come a step later, would be after a limit of four.
    let rising: f32[4] = [1.0, 2.0, 3.0, 4.0];
    harness::check("helpers: a series that has run 4 s times out at a limit of 4 s", motion::sweep_state(rising, 1.0, 2.0, false, 4.0) == motion::Sweep.TimedOut);
    harness::check("helpers: a series one step short of the limit runs on", motion::sweep_state(rising[..3], 1.0, 2.0, false, 4.0) == motion::Sweep.Running);
    // The peak (index 3) is confirmed with 2 s after it, on the sixth sample: the limit falling on that step still finds it,
    // and one step before it is a timeout.
    harness::check("helpers: a peak confirmed on the step the limit falls is the peak", motion::sweep_state(sweep[..6], 1.0, 2.0, false, 6.0) == motion::Sweep.Peaked);
    harness::check("helpers: the limit one step before the confirmation times out", motion::sweep_state(sweep[..5], 1.0, 2.0, false, 5.0) == motion::Sweep.TimedOut);
    // The plateau starts at 0.98 of the peak, and the progression is the slip at 0.9 of it over the slip at it.
    let lateral: f32[6] = [1.0, 4.0, 4.6, 4.95, 5.0, 4.9];
    let slip:    f32[6] = [0.5, 1.0, 1.5, 2.0, 2.5, 2.6];
    harness::check("helpers: the plateau starts at 0.98 of the peak", motion::plateau_start(lateral, 5.0) == 3);
    harness::near("helpers: the progression at 0.9 of the peak (slip 1.5 over 2.5)", motion::progression(lateral, slip, 4), 0.6, 0.0001);
    harness::check("helpers: nothing reaching a share gives -1", motion::first_reaching(lateral, 50.0, 0.9) == -1);
    // The mean of the magnitudes is not the magnitude of the mean: a series that changes sign keeps its size.
    var trace: scenario::Sample[>..] = [];
    for i in 5 {
        var at = default<scenario::Sample>();
        at.time = i * 0.5;
        trace.push(at);
    }
    let signed: f32[4] = [2.0, -2.0, 2.0, -2.0];
    harness::near("helpers: the mean of |series| over a sign change", sweep::mean_abs(signed, trace[..], 0.0, 2.0), 2.0, 0.0001);
    harness::near("helpers: the mean of |series| over the last two values", sweep::mean_abs(signed, trace[..], 1.5, 2.0), 2.0, 0.0001);
    harness::near("helpers: the trailing mean of the last two values", sweep::trailing_mean(lateral, 2), 4.95, 0.0001);
    harness::near("helpers: the trailing mean of an early sample has fewer to average", sweep::trailing_mean(lateral[..2], 5), 2.5, 0.0001);
}
