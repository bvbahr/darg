// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The smallest test harness that reports every check and fails the run if any failed. Goose has no
// test framework, and a headless entry point needs nothing more.

namespace harness;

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
