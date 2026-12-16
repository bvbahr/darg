// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The shared transform of the render contract: how a pose and a scale become the matrix a renderer draws with. Pure,
// so it is tested without a window.
module darg::view::transform;

import darg::sim::frame;
import darg::sim::pose;
import std::math;

// The matrix, column major as OpenGL has it, that scales a unit shape by `scale` and then places it at `transform`.
fn Matrix4f model(pose::Transform transform, frame::Vec3 scale)
{
	Matrix4f rotation = transform.rotation.to_matrix();
	Matrix4f model = rotation;
	for (usz column = 0; column < 3; column++)
	{
		for (usz row = 0; row < 4; row++) model.m[column * 4 + row] = rotation.m[column * 4 + row] * scale[column];
	}
	model.m[12] = transform.position.x;
	model.m[13] = transform.position.y;
	model.m[14] = transform.position.z;
	model.m[15] = 1.0f;
	return model;
}
