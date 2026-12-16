// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A model of the GLB reader as the render contract draws it: each primitive a mesh of interleaved positions and normals,
// and the model's bounds for where a see-through part sits in the draw order and for how much of a frame it can cover.
// Pure, so it is tested without a window.
module darg::view::model_mesh;

import darg::model::glb;
import darg::sim::frame;
import darg::view::colour;
import darg::view::mesh;
import std::math;

// `primitive` as a mesh, whose vertices are in the temporary allocator (the renderer copies what it uploads) and whose
// indices are the primitive's own.
fn mesh::Mesh of(glb::Primitive* primitive)
{
	float[] vertices = mem::talloc_array(float, primitive.vertices.len * mesh::FLOATS_PER_VERTEX);
	mesh::Bounds bounds = EMPTY;
	foreach (i, vertex : primitive.vertices)
	{
		float[] corner = vertices[(usz)i * mesh::FLOATS_PER_VERTEX:mesh::FLOATS_PER_VERTEX];
		for (usz axis = 0; axis < 3; axis++)
		{
			corner[axis] = vertex.position[axis];
			corner[3 + axis] = vertex.normal[axis];
		}
		bounds = grown(bounds, vertex.position);
	}
	return { .vertices = vertices, .indices = primitive.indices, .bounds = bounds };
}

// The colour a primitive is drawn with: its material's base colour, which glTF gives in linear light. Whether it blends is
// the material's own `blend`, which counts the alpha.
fn colour::Colour colour_of(glb::Primitive* primitive)
{
	float[<4>] factor = primitive.material.colour;
	return { factor[0], factor[1], factor[2], factor[3] };
}

// Nothing yet: any point grows it to that point.
const mesh::Bounds EMPTY = { { float::max, float::max, float::max }, { -float::max, -float::max, -float::max } };

fn mesh::Bounds grown(mesh::Bounds bounds, frame::Vec3 point) => { math::min(bounds.min, point), math::max(bounds.max, point) };

// The bounds of every primitive of `model`, in the model's frame.
fn mesh::Bounds bounds_of(glb::Model* model)
{
	mesh::Bounds bounds = EMPTY;
	foreach (&primitive : model.primitives)
	{
		foreach (&vertex : primitive.vertices) bounds = grown(bounds, vertex.position);
	}
	return bounds;
}
