// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The renderer's seam. It reads the simulation and draws; it never changes it. A renderer
// interpolates each body's `Pose` (sim.goose) by `alpha`, the fraction from the previous step to the
// current one (stepper.goose), so motion is smooth at any frame rate.

namespace view;

import gfx;
import sim;

let CLEAR_COLOR = float4 { 0.1, 0.12, 0.16, 1.0 };

fn draw(s: sim::Sim&, alpha: f32) {
    gfx::begin_screen(CLEAR_COLOR);
    gfx::end_pass();
}
