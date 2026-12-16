// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a frame draws and in which order: opaque draws first, then the see-through ones, farthest first, so a pane behind
// another is already in the frame when the nearer one blends over it (D-YWWE2DED6BWR7HIY). Pure, so the order is tested
// without a window.
module darg::view::scene;

import darg::sim::frame;
import darg::view::colour;
import darg::view::mesh;
import darg::view::transform;
import std::math;

// One mesh at one placement. `blend` says the colour's alpha counts; for an opaque draw it is ignored (glTF's alpha only
// means anything for BLEND materials).
struct Draw
{
	usz mesh; // the index of the mesh, among the meshes the renderer holds
	transform::Placement placement;
	colour::Colour colour;
	bool blend;
	bool gridded;
}

// The indices of `draws` in the order to draw them. `bounds[draw.mesh]` is the mesh's bounds, whose centre through the
// placement is where a see-through draw is, since a model's primitives share one placement and cannot be told apart by
// its origin. Ties keep the draw order, so the order is stable. In the temporary allocator.
fn usz[] order(Draw[] draws, mesh::Bounds[] bounds, frame::Vec3 eye)
{
	usz[] indices = mem::talloc_array(usz, draws.len);
	float[] distances = mem::talloc_array(float, draws.len);
	usz count;
	for (usz i = 0; i < draws.len; i++)
	{
		if (draws[i].blend) continue;
		indices[count++] = i;
	}
	usz blended_from = count;
	for (usz i = 0; i < draws.len; i++)
	{
		if (!draws[i].blend) continue;
		frame::Vec3 centre = transform::apply(transform::model(draws[i].placement), bounds[draws[i].mesh].centre());
		distances[i] = (centre - eye).dot(centre - eye);
		// An insertion into the see-through run, after every draw at least as far: farthest first, ties in draw order.
		usz at = count++;
		while (at > blended_from && distances[indices[at - 1]] < distances[i])
		{
			indices[at] = indices[at - 1];
			at--;
		}
		indices[at] = i;
	}
	return indices;
}
