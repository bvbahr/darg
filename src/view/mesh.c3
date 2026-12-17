// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A mesh as the render contract draws it: positions and flat normals interleaved, u32 indices, and the bounds the draw
// order places. The vehicle's models and the course's solids come to this one type, so the course and the vehicle draw
// through one path. Pure data, so the order and the placement are tested without a window.
module darg::view::mesh;

import darg::sim::frame;

// Position xyz then normal xyz.
const usz FLOATS_PER_VERTEX = 6;

struct Bounds
{
	frame::Vec3 min;
	frame::Vec3 max;
}

fn frame::Vec3 Bounds.centre(&self) => (self.min + self.max) * 0.5f;

// `vertices` and `indices` are read, never owned: they point at constants or at what the caller keeps alive.
struct Mesh
{
	float[] vertices;
	uint[] indices;
	Bounds bounds;
}

// The six faces of a unit cube centred on the origin, a vertex to a group, each face wound counter-clockwise from
// outside.
// c3fmt off
const float[*] CUBE_VERTICES = {
	0.5f, -0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, 0.5f, 1, 0, 0,    0.5f, -0.5f, 0.5f, 1, 0, 0,
	-0.5f, -0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, -0.5f, -1, 0, 0, -0.5f, -0.5f, -0.5f, -1, 0, 0,
	-0.5f, 0.5f, -0.5f, 0, 1, 0,    -0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, -0.5f, 0, 1, 0,
	-0.5f, -0.5f, 0.5f, 0, -1, 0,   -0.5f, -0.5f, -0.5f, 0, -1, 0, 0.5f, -0.5f, -0.5f, 0, -1, 0,  0.5f, -0.5f, 0.5f, 0, -1, 0,
	-0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, 0.5f, 0.5f, 0, 0, 1,    -0.5f, 0.5f, 0.5f, 0, 0, 1,
	0.5f, -0.5f, -0.5f, 0, 0, -1,   -0.5f, -0.5f, -0.5f, 0, 0, -1, -0.5f, 0.5f, -0.5f, 0, 0, -1, 0.5f, 0.5f, -0.5f, 0, 0, -1,
};
const uint[*] CUBE_INDICES = {
	0, 1, 2, 0, 2, 3,       4, 5, 6, 4, 6, 7,       8, 9, 10, 8, 10, 11,
	12, 13, 14, 12, 14, 15, 16, 17, 18, 16, 18, 19, 20, 21, 22, 20, 22, 23,
};
// c3fmt on

// The unit square in the xy plane, centred on the origin, facing +z: what a pane is drawn with.
// c3fmt off
const float[*] QUAD_VERTICES = {
	-0.5f, -0.5f, 0, 0, 0, 1,   0.5f, -0.5f, 0, 0, 0, 1,   0.5f, 0.5f, 0, 0, 0, 1,   -0.5f, 0.5f, 0, 0, 0, 1,
};
const uint[*] QUAD_INDICES = { 0, 1, 2, 0, 2, 3 };
// c3fmt on

// The right triangle with its corners at (0, 0), (1, 0) and (0, 1) in the xy plane, facing +z. It has no mirror
// symmetry, so a reflected placement of it is told from the plain one.
// c3fmt off
const float[*] TRIANGLE_VERTICES = {
	0, 0, 0, 0, 0, 1,   1, 0, 0, 0, 0, 1,   0, 1, 0, 0, 0, 1,
};
const uint[*] TRIANGLE_INDICES = { 0, 1, 2 };
// c3fmt on

// The meshes are slices of read-only data, so a caller's copy of one cannot change another's.
fn Mesh unit_cube() => { .vertices = &CUBE_VERTICES, .indices = &CUBE_INDICES, .bounds = { { -0.5f, -0.5f, -0.5f }, { 0.5f, 0.5f, 0.5f } } };

fn Mesh unit_quad() => { .vertices = &QUAD_VERTICES, .indices = &QUAD_INDICES, .bounds = { { -0.5f, -0.5f, 0.0f }, { 0.5f, 0.5f, 0.0f } } };

fn Mesh right_triangle() => { .vertices = &TRIANGLE_VERTICES, .indices = &TRIANGLE_INDICES, .bounds = { { 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 0.0f } } };
