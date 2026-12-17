// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The smallest test harness that reports every check and fails the run if any failed. Goose has no
// test framework, and a headless entry point needs nothing more.

namespace harness;

import math;
import std;

var failures: i64;

fn check(name: const u8[:], passed: bool) {
    if passed {
        print("ok   ", name);
    } else {
        print("FAIL ", name);
        failures++;
    }
}

// Prints a measured quantity as `name = value`, pass or fail, so a finding is copied straight from a run.
fn measure(name: const u8[:], value: f64) {
    print("     ", name, " = ", value);
}

// Measures `value` and checks that it lies from `low` to `high`, both included: a bound is a reason, so
// the line says which quantity it was and what it came to.
fn within(name: const u8[:], value: f64, low: f64, high: f64) {
    measure(name, value);
    check(str(name, " is from ", low, " to ", high), value >= low && value <= high);
}

// The same for a value that must be near `expected`, within the share `tolerance` of it.
fn near(name: const u8[:], value: f64, expected: f64, tolerance: f64) {
    let spread = abs(expected * tolerance);
    within(name, value, expected - spread, expected + spread);
}

// Replaces `from` with `to` in a copy of the valid document `valid` and expects `Load` to refuse it
// with an error naming `mentions`.
fn refuses<Load>(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    check(str(name, ": the mutation applies"), find(valid, from) >= 0);
    var text: u8[>..] = [];
    format_replaced(text, valid, from, to);
    let _, err = Load(text);
    check(str(name, ": refused naming ", mentions), find(err, mentions) >= 0);
}

// Ends the run: a nonzero exit if any check failed.
fn finish() {
    if failures > 0 {
        print(failures, " check(s) failed");
        exit(1);
    }
    print("all checks passed");
}
