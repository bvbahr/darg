// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the world is shown (content/look.json): the camera, the light and the colours, checked as
// content.goose checks every document. None of it reaches the simulation.

namespace look;

import camera;
import content;
import exception;
import free_camera;
import json;

struct Light {
    toward:   float3, // the direction light comes from, at unit length
    ambient:  f32,    // the share of a surface's colour seen where no direct light falls
    sky:      float3,
    sky_tint: f32,    // how far the ambient light leans from white to the sky's colour, 0 to 1
}

// Lines drawn on a surface along the world's x and z axes, `line_width` wide on the surface.
struct Grid { color: float3, spacing: f32, line_width: f32 }

// The course's own colours are its materials' and markers' (content/course/); the grid is drawn on
// every element.
struct Look {
    camera:      camera::Tuning,
    free_camera: free_camera::Tuning,
    light:       Light,
    grid:        Grid,
    box_color:   float3,
}

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Look, u8[] {
    return content::read<Look>("look", path, parse);
}

// Validates `text` as a look document. The error is empty on success.
fn load(text: u8[:]) -> Look, u8[] {
    return content::load<Look>("look", text, parse);
}

fn parse(root: json::Node&) -> Look {
    content::only_keys(root, "", ["camera", "free_camera", "light", "grid", "box"]);
    let light .= content::object(root, "", "light");
    content::only_keys(light, "light.", ["toward", "ambient", "sky", "sky_tint"]);
    let grid .= content::object(root, "", "grid");
    content::only_keys(grid, "grid.", ["color", "spacing", "line_width"]);
    let box .= content::object(root, "", "box");
    content::only_keys(box, "box.", ["color"]);
    let l = Look {
        camera:      camera::parse_tuning(content::object(root, "", "camera"), "camera."),
        free_camera: free_camera::parse_tuning(content::object(root, "", "free_camera"), "free_camera."),
        light: Light {
            toward:   content::direction(light, "light.", "toward"),
            ambient:  content::fraction(light, "light.", "ambient"),
            sky:      content::color(light, "light.", "sky"),
            sky_tint: content::share(light, "light.", "sky_tint"),
        },
        grid: Grid {
            color:      content::color(grid, "grid.", "color"),
            spacing:    content::positive(grid, "grid.", "spacing"),
            line_width: content::positive(grid, "grid.", "line_width"),
        },
        box_color: content::color(box, "box.", "color"),
    };
    // Lines as wide as the spacing would cover every surface whole.
    guard l.grid.line_width < l.grid.spacing else {
        exception::throw(str("grid.line_width must be under grid.spacing"));
    }
    return l;
}
