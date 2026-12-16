// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A build's mass, centre and inertia by skelly's own rule (vehicleBlueprint.ts, `assembledVehicle` and
// `inertiaOf`), so a vehicle weighs and turns in darg as it does in skelly: each body's mass is spread
// over its collision boxes by volume, each box adds a solid cuboid's inertia about its own centre and the
// parallel-axis term for its distance from the build's centre, and a body with no boxes is a point mass.
// Only the diagonal is kept: the build's products of inertia are under 1 % of it.

namespace mass;

import math;
import std;
import vec;

// An axis-aligned box in the frame of whatever holds it.
struct Box { min: float3, max: float3 }

// The boxes `first` to `first + count` of a box list.
struct Boxes { first: i64, count: i64 }

// A rigid body as skelly weighs it: a mass at a centre, spread over boxes.
struct Body { mass: f32, centre: float3, boxes: Boxes }

// What a set of bodies adds up to: the diagonal of the inertia is about the centre, along the frame's axes.
struct Properties { mass: f32, centre: float3, inertia: float3 }

// `bodies` together, their boxes in `boxes`.
fn assembled(bodies: Body[:], boxes: Box[:]) -> Properties {
    var total: f32 = 0.0;
    var moment = float3_0;
    for b in bodies {
        total += b.mass;
        moment += b.centre * b.mass;
    }
    // As skelly's `massCentre`: a build that weighs nothing has its centre at the origin.
    let centre = if total > 0.0 { moment / total } else { float3_0 };

    var inertia = float3_0;
    for b in bodies {
        var volume: f32 = 0.0;
        for i in b.boxes.count { volume += volume_of(boxes[b.boxes.first + i]); }
        if volume == 0.0 {
            inertia += cuboid(b.mass, float3_0, b.centre - centre);
        } else {
            for i in b.boxes.count {
                let box = boxes[b.boxes.first + i];
                inertia += cuboid(b.mass * volume_of(box) / volume, box.max - box.min, (box.min + box.max) * 0.5 - centre);
            }
        }
    }
    return Properties { mass: total, centre: centre, inertia: inertia };
}

// The inertia of `m` filling a box of `size` evenly, about a point `offset` from the box's centre.
fn cuboid(m: f32, size: float3, offset: float3) -> float3 {
    let s = size * size;
    let d = offset * offset;
    return float3 { m / 12.0 * (s.y + s.z) + m * (d.y + d.z),
                    m / 12.0 * (s.z + s.x) + m * (d.z + d.x),
                    m / 12.0 * (s.x + s.y) + m * (d.x + d.y) };
}

fn volume_of(b: Box) -> f32 {
    let size = b.max - b.min;
    return size.x * size.y * size.z;
}

// The smallest axis-aligned box holding `b` turned or reflected by the matrix `columns` and moved by
// `move`: a turned box no longer lies on the axes, so it blocks the bounds that hold it.
fn placed(b: Box, columns: float3[3], move: float3) -> Box {
    var out = Box { min: float3 { INF, INF, INF }, max: float3 { -INF, -INF, -INF } };
    for corner in 8 {
        let local = float3 { if corner & 1 != 0 { b.max.x } else { b.min.x },
                             if corner & 2 != 0 { b.max.y } else { b.min.y },
                             if corner & 4 != 0 { b.max.z } else { b.min.z } };
        let p = columns[0] * local.x + columns[1] * local.y + columns[2] * local.z + move;
        out.min = float3 { min(out.min.x, p.x), min(out.min.y, p.y), min(out.min.z, p.z) };
        out.max = float3 { max(out.max.x, p.x), max(out.max.y, p.y), max(out.max.z, p.z) };
    }
    return out;
}
