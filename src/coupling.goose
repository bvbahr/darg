// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A compliant torsional coupling between two shafts: the transfer case that turns the front prop shaft with
// the rear, and a locked differential that turns an axle's two wheels together. Skelly solves a coupling
// analytically, asking its raycast model what speed each shaft would reach under a torque before committing
// one (`vehicleDriveline.ts:933–948`). Box3D's contact and joint solver is opaque to the car, which holds one
// torque over each step, so a coupling here is a spring and a damper between the shafts, with the twist as its
// state: the torque is held over the step and the twist is updated from the speeds the step ended at.
//
// The spring's frequency is chosen so that it is stable at the step it runs at. For the critically damped
// pair stepped explicitly, Jury's criterion asks `ω_n·dt < 2(√2 − 1) ≈ 0.8284`, and `2·ω_n·dt < 1` keeps the
// damper from overshooting, so `ω_n` is the target frequency, held under `OMEGA_DT_MAX / dt`. At 240 Hz that
// is the target's 94.2 rad/s (`ω_n·dt = 0.39`); at 60 Hz and every lower rate it is `0.40 / dt`
// (24 rad/s at 60 Hz, `ω_n·dt = 0.40`), so a coarser step softens the coupling, not destabilises it.
//
// Before a torque is committed it is held inside the free pair's passivity interval: the two shafts alone,
// with nothing else acting on them, cannot be given more energy over the step than the twist holds. After
// the step the twist is updated from the trapezoid of the speed difference, held to what the twist could
// have stored. A pair that the tyres and brakes act on within the step can still be given energy by them;
// `Coupling.work` is the step's estimate of what the coupling did, for the gates that watch it.

namespace coupling;

import math;

// The frequency, in Hz, a coupling is aimed at, and the most `ω_n·dt` it may have.
let COUPLING_HZ:  f32 = 15.0;
let OMEGA_DT_MAX: f32 = 0.40;

// What a coupling remembers: the twist of its spring (rad, the integral of the speed difference), the speed
// difference and the torque of the step it last began, whether it passed torque on that step, and the work
// the torque did across the last step it finished (J, the zero-order-hold estimate, not a measurement).
struct Coupling { twist: f32, last_dw: f32, last_tau: f32, active: bool, work: f32 }

let IDLE = Coupling { twist: 0.0, last_dw: 0.0, last_tau: 0.0, active: false, work: 0.0 };

// The spring's natural frequency in rad/s at a step of `dt` seconds; 0 for a step of none.
fn natural_frequency(dt: f32) -> f32 {
    guard dt > 0.0 else { return 0.0; }
    return min(2.0 * PI as f32 * COUPLING_HZ, OMEGA_DT_MAX / dt);
}

// The spring's stiffness, N m/rad, for a pair of reduced inertia `i_red` (kg m²) at a step of `dt`.
fn stiffness(i_red: f32, dt: f32) -> f32 {
    let w = natural_frequency(dt);
    return i_red * w * w;
}

// The energy the twist holds, J.
fn energy(c: Coupling, i_red: f32, dt: f32) -> f32 {
    return 0.5 * stiffness(i_red, dt) * c.twist * c.twist;
}

// The reduced inertia of two shafts of inertia `a` and `b` turned against one another; 0 if either has none.
fn reduced(a: f32, b: f32) -> f32 {
    return if a > 0.0 && b > 0.0 { a * b / (a + b) } else { 0.0 };
}

// The torque the coupling puts on shaft a, and the opposite on shaft b, over the step of `dt` that is about
// to be taken, from the shafts' speeds `w_a` and `w_b`. `max_tau` is the most it can hold. A `bypass`, no
// inertia or no step passes nothing, and no division is made.
fn begin(c: Coupling&, w_a: f32, w_b: f32, i_red: f32, max_tau: f32, dt: f32, bypass: bool) -> f32 {
    let dw = w_b - w_a;
    guard !bypass && i_red > 0.0 && dt > 0.0 else {
        c.active = false;
        c.last_tau = 0.0;
        c.last_dw = dw;
        return 0.0;
    }
    let w = natural_frequency(dt);
    let ki = i_red * w * w;
    let kp = 2.0 * i_red * w;
    let max_twist = max_tau / ki;
    let e_prev = 0.5 * ki * c.twist * c.twist;
    // The twist half a step on, which the torque is taken from, so a pair held at a constant difference
    // does not lag the spring.
    let predicted = clamp(c.twist + 0.5 * dw * dt, -max_twist, max_twist);
    let raw = kp * dw + ki * predicted;
    // Under the torque the free pair's difference ends the step at dw - tau (1/I_a + 1/I_b) dt, so the
    // work the pair is given is a quadratic in tau; the interval of torques whose work the twist can pay for.
    let radius = sqrt(dw * dw + 2.0 * e_prev / i_red);
    let low = i_red / dt * (dw - radius);
    let high = i_red / dt * (dw + radius);
    let tau = clamp(clamp(raw, low, high), -max_tau, max_tau);
    c.last_dw = dw;
    c.last_tau = tau;
    c.active = true;
    return tau;
}

// Updates the twist for the step just taken, from the shafts' speeds `w_a` and `w_b` at its end: the trapezoid
// of the speed difference over the step, held to the energy the twist held and the torque's work let it hold.
// A coupling that passed nothing on its step does nothing here.
fn finish(c: Coupling&, w_a: f32, w_b: f32, i_red: f32, max_tau: f32, dt: f32) {
    c.work = 0.0;
    guard c.active && i_red > 0.0 && dt > 0.0 else { return; }
    let ki = stiffness(i_red, dt);
    let max_twist = max_tau / ki;
    let dw_now = w_b - w_a;
    let dtheta = 0.5 * (c.last_dw + dw_now) * dt;
    let e_prev = 0.5 * ki * c.twist * c.twist;
    c.work = -c.last_tau * dtheta;
    let budget = max(0.0, e_prev + c.last_tau * dtheta);
    let held = sqrt(2.0 * budget / ki);
    c.twist = clamp(clamp(c.twist + dtheta, -max_twist, max_twist), -held, held);
}
