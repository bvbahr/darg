// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The smallest test harness that reports every check and fails the run if any failed. Goose has no
// test framework, and a headless entry point needs nothing more.

namespace harness;

import math;
import os;
import std;

var failures: i64;

// The modules named on the command line (`mise run test -- drive_tests`); none named runs them all.
var requested: const u8[:][>..] = [];
// Every module `main` lists, found in the first of its two passes, and those of them that ran in the second.
var discovering: bool;
var known:       const u8[:][>..] = [];
var ran:         const u8[:][>..] = [];

// Starts the first pass, which finds the modules without running them.
fn discover() {
    let all = args();
    for i in 1..all.len { requested.push(all[i]); }
    discovering = true;
}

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

fn listed(names, name: const u8[:]) -> bool {
    for each in names {
        if each == name { return true; }
    }
    return false;
}

// Runs `Run`, one test module's `run`, unless modules were named on the command line and this is not
// among them. While `discovering`, it only notes the name. `main` lists every module through this, in one
// function it calls twice (see `validate`), so that list is also where the names come from.
fn module<Run>(name: const u8[:]) {
    if discovering {
        known.push(name);
    } else if requested.len == 0 || listed(requested, name) {
        ran.push(name);
        Run();
    }
}

// Ends discovery: every module `main` lists is now known. A name on the command line that is not one fails
// the run, before any test runs, so a mistyped name never reads as a pass.
fn validate() {
    discovering = false;
    var unknown = false;
    for name in requested {
        if !listed(known, name) {
            print("unknown test module: ", name);
            unknown = true;
        }
    }
    if unknown {
        var names: u8[>..] = [];
        join(names, known, ", ");
        print("known modules: ", names);
        exit(2);
    }
}

// Ends the run: a nonzero exit if any check failed.
fn finish() {
    var names: u8[>..] = [];
    join(names, ran, ", ");
    if failures > 0 {
        print(failures, " check(s) failed in ", ran.len, " of ", known.len, " modules: ", names);
        exit(1);
    }
    print("all checks passed in ", ran.len, " of ", known.len, " modules: ", names);
}
