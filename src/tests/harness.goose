// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The smallest test harness that reports every check and fails the run if any failed. Goose has no
// test framework, and a headless entry point needs nothing more.

namespace harness;

var failures: i64;

fn check(name: const u8[:], passed: bool) {
    if passed {
        print("ok   ", name);
    } else {
        print("FAIL ", name);
        failures++;
    }
}

// Ends the run: a nonzero exit if any check failed.
fn finish() {
    if failures > 0 {
        print(failures, " check(s) failed");
        exit(1);
    }
    print("all checks passed");
}
