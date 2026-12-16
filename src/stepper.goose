// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Turns the frame clock into whole fixed steps. This is the only place frame time meets the
// simulation, and it hands the simulation a count of steps, never a duration.

namespace stepper;

// The most steps one frame may run. A frame that took longer than this many steps (a stall, a
// debugger) drops the rest instead of spiralling into ever longer frames.
let MAX_STEPS_PER_FRAME = 8;

struct Stepper { step_seconds: f64, pending: f64 }

fn create(step_hz: i64) -> Stepper {
    return Stepper { step_seconds: 1.0 / step_hz, pending: 0.0 };
}

// Takes a frame's duration and returns how many steps to run for it.
fn advance(s: Stepper&, frame_seconds: f64) -> i64 {
    s.pending += frame_seconds;
    var steps = 0;
    while s.pending >= s.step_seconds && steps < MAX_STEPS_PER_FRAME {
        s.pending -= s.step_seconds;
        steps++;
    }
    if s.pending >= s.step_seconds { s.pending = 0.0; }
    return steps;
}

// How far the frame sits from the last step towards the next, from 0 up to 1: the interpolation
// weight between a pose's previous and current values.
fn alpha(s: Stepper&) -> f32 {
    return (s.pending / s.step_seconds) as f32;
}

// Whole frames of `1 / frame_hz` seconds, for playback that must step the same on every run: as a Stepper
// does, each frame runs the steps that end by its end, but counted in integers, so no sum of durations
// drifts, and none is ever dropped however long the frame took to draw.
struct Paced { step_hz: i64, frame_hz: i64, frame: i64 }

fn paced(step_hz: i64, frame_hz: i64) -> Paced {
    return Paced { step_hz: step_hz, frame_hz: frame_hz, frame: 0 };
}

// Ends the current frame and returns how many steps to run for it.
fn advance_paced(p: Paced&) -> i64 {
    let before = steps_by(p, p.frame);
    p.frame++;
    return steps_by(p, p.frame) - before;
}

// The steps that end by the end of the first `frames` frames.
fn steps_by(p: Paced&, frames: i64) -> i64 {
    return frames * p.step_hz / p.frame_hz;
}

// As alpha: how far the end of the last frame sits from the last step towards the next.
fn paced_alpha(p: Paced&) -> f32 {
    return ((p.frame * p.step_hz - steps_by(p, p.frame) * p.frame_hz) as f64 / p.frame_hz) as f32;
}
