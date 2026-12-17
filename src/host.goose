// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the window's frame loop turns a frame into steps of the simulation: where the frame's command comes from and
// what the steps run under. The loop (darg.goose) and its headless tests run this and not copies of it.

namespace host;

import command;
import sim;
import stepper;

// Where a frame's command comes from: the script's, the one the last step ran under (the host stands still and the
// devices read nothing, as the window's losing focus released every key), none (the free camera has the devices),
// or the devices'.
enum Source { Script, Frozen, Idle, Devices }

fn source(scripted: bool, frame: stepper::Frame, inspecting: bool) -> Source {
    guard !scripted else { return Source.Script; }
    guard !frame.paused else { return Source.Frozen; }
    guard !inspecting else { return Source.Idle; }
    return Source.Devices;
}

// The command a frame runs under, from `source`: `scripted` and `devices` are what those two sources read, which the
// caller reads only for its own source (the devices' reading moves the key steer).
fn command_of(source: Source, h: Held, scripted: command::Command, devices: command::Command) -> command::Command {
    if source == Source.Script { return scripted; }
    if source == Source.Frozen { return h.stepped; }
    if source == Source.Idle { return command::IDLE; }
    return devices;
}

// The steps `frame` runs: a script's by its own frames, none for a paused host, else the frame clock's.
fn steps_of(scripted: bool, frame: stepper::Frame, pace: stepper::Paced&, clock: stepper::Stepper&) -> i64 {
    if scripted { return stepper::advance_paced(pace); }
    if frame.paused { return 0; }
    return stepper::advance(clock, frame.seconds);
}

// What the steps ran under last, which the overlay shows while paused, and a reset pressed in a frame too short for
// a step, which the next step runs.
struct Held { stepped: command::Command, resetting: bool }

fn held() -> Held {
    return Held { stepped: command::IDLE, resetting: false };
}

// What the simulation says of the car as the input side is to take it: while a reset is waiting for a step, the
// car is not the one the sim still holds, and its ground and course are forgotten.
fn feedback(world: sim::Sim&, h: Held) -> command::Feedback {
    let f = sim::feedback(world);
    return if h.resetting { command::forgotten(f) } else { f };
}

// Runs `steps` steps of `world` under `cmd`. A press is one frame's: a reset of `cmd` is kept until a step takes
// it, and goes to the first step alone.
fn run(world: sim::Sim&, h: Held&, cmd: command::Command, steps: i64) {
    h.resetting = h.resetting || cmd.reset;
    for _ in steps {
        var stepped = cmd;
        stepped.reset = h.resetting;
        sim::step(world, stepped);
        h.stepped = cmd;
        h.stepped.reset = false;
        h.resetting = false;
    }
}
