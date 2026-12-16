// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The shared transform of the render contract: how a placement becomes the matrices a renderer draws with, a reflected
// one included. Pure, so it is tested without a window.
module darg::view::transform;

import darg::sim::frame;
import darg::sim::pose;
import std::math;

// A shape's place in the world: scaled, optionally reflected across its own x, then posed. Mirroring is the placement's,
// not a second mesh, so one upload serves a part and its twin on the far side (the twin's winding is turned by
// `flips_winding`, its normals by `normal_matrix`).
struct Placement
{
	pose::Transform pose;
	frame::Vec3 scale;
	bool mirror;
}

// A placement that is not reflected.
fn Placement plain(pose::Transform pose, frame::Vec3 scale) => { .pose = pose, .scale = scale };

// The matrix, column major as OpenGL has it, that scales a unit shape by the placement's scale, reflects it across its x
// if the placement mirrors, and then poses it.
fn Matrix4f model(Placement placement)
{
	Matrix4f rotation = placement.pose.rotation.to_matrix();
	frame::Vec3 scale = placement.scale;
	if (placement.mirror) scale.x = -scale.x;
	Matrix4f model = rotation;
	for (usz column = 0; column < 3; column++)
	{
		for (usz row = 0; row < 4; row++) model.m[column * 4 + row] = rotation.m[column * 4 + row] * scale[column];
	}
	model.m[12] = placement.pose.position.x;
	model.m[13] = placement.pose.position.y;
	model.m[14] = placement.pose.position.z;
	model.m[15] = 1.0f;
	return model;
}

fn Matrix3f linear_part(Matrix4f model)
{
	return {
		.m = {
			model.m[0],
			model.m[1],
			model.m[2],
			model.m[4],
			model.m[5],
			model.m[6],
			model.m[8],
			model.m[9],
			model.m[10],
		}
	};
}

// What turns a normal of the unit shape into the normal of the placed one: the inverse transpose of the model's linear
// part, so a normal stays square to its surface under a stretch, and a reflection turns it with the surface. A placement
// squashed flat has no inverse and no normals to light, and draws nothing, so it gives zeros.
fn Matrix3f normal_matrix(Matrix4f model)
{
	Matrix3f linear = linear_part(model);
	Matrix3f? inverse = linear.inverse();
	if (catch inverse) return { };
	return inverse.transpose();
}

// True if the model reflects, which turns a triangle's counter-clockwise corners clockwise on screen: the renderer then
// takes clockwise as the front, so a mirrored part is not drawn inside out.
fn bool flips_winding(Matrix4f model)
{
	Matrix3f linear = linear_part(model);
	return linear.determinant() < 0.0f;
}

fn frame::Vec3 apply(Matrix4f model, frame::Vec3 point)
{
	float[<4>] placed = model * (float[<4>]) { point.x, point.y, point.z, 1.0f };
	return { placed.x, placed.y, placed.z };
}
