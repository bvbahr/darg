// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The model matrix places a scaled unit shape at a pose, mirrored or not, and a mirrored part still faces its normals on
// screen. The screen is judged by a projected triangle's signed area, which is GL's own rule for a front face, so the test
// does not agree with the code only because it shares it.
module darg::tests::transform_tests;

import darg::sim::frame;
import darg::sim::pose;
import darg::view::camera;
import darg::view::mesh;
import darg::view::transform;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;

fn frame::Vec3 apply(Matrix4f model, frame::Vec3 point) => transform::apply(model, point);

fn transform::Placement at(frame::Vec3 position, frame::Vec3 scale, bool mirror)
{
	return { .pose = { .position = position, .rotation = pose::IDENTITY.rotation }, .scale = scale, .mirror = mirror };
}

fn void the_origin_goes_to_the_pose_position() @test
{
	pose::Transform pose = { .position = { 3.0f, 1.0f, -2.0f }, .rotation = pose::IDENTITY.rotation };
	assert((apply(transform::model(transform::plain(pose, { 1.0f, 1.0f, 1.0f })), { 0.0f, 0.0f, 0.0f }) - pose.position).length() < TOLERANCE);
}

fn void a_scale_applies_before_the_pose() @test
{
	pose::Transform pose = { .position = { 3.0f, 1.0f, -2.0f }, .rotation = pose::IDENTITY.rotation };
	frame::Vec3 corner = apply(transform::model(transform::plain(pose, { 8.0f, 0.1f, 4.0f })), { 0.5f, 0.5f, 0.5f });
	assert((corner - (frame::Vec3) { 7.0f, 1.05f, 0.0f }).length() < TOLERANCE);
}

fn void a_rotation_turns_the_shape_about_its_own_origin() @test
{
	// A quarter turn about +y takes +z to +x.
	pose::Transform pose = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = quaternion::from_axis_angle{float}(frame::UP, math::PI / 2.0f) };
	frame::Vec3 turned = apply(transform::model(transform::plain(pose, { 1.0f, 1.0f, 1.0f })), frame::FORWARD);
	assert((turned - (frame::Vec3) { 1.0f, 0.0f, 0.0f }).length() < TOLERANCE, "forward turned to (%g, %g, %g)", turned.x, turned.y, turned.z);
}

fn void a_mirror_reflects_across_the_shapes_own_x_before_the_pose() @test
{
	transform::Placement placement = at({ 3.0f, 1.0f, -2.0f }, { 2.0f, 1.0f, 1.0f }, true);
	frame::Vec3 placed = apply(transform::model(placement), { 0.5f, 0.25f, 0.5f });
	assert((placed - (frame::Vec3) { 2.0f, 1.25f, -1.5f }).length() < TOLERANCE, "placed at (%g, %g, %g)", placed.x, placed.y, placed.z);
}

fn void a_normal_stays_square_to_its_surface_under_a_stretch() @test
{
	Matrix4f model = transform::model(at({ 0.0f, 0.0f, 0.0f }, { 4.0f, 1.0f, 1.0f }, false));
	Matrix3f normals = transform::normal_matrix(model);
	// The surface of the plane x + y = 0 holds the direction (1, -1, 0), and (1, 1, 0) is its normal.
	frame::Vec3 tangent = apply(model, { 1.0f, -1.0f, 0.0f }) - apply(model, { 0.0f, 0.0f, 0.0f });
	float[<3>] normal = normals * (float[<3>]) { 1.0f, 1.0f, 0.0f };
	assert(math::abs(tangent.dot(normal)) < TOLERANCE, "a stretched normal leans %g off square", tangent.dot(normal));
}

fn void a_mirror_turns_the_normal_with_the_surface() @test
{
	Matrix3f normals = transform::normal_matrix(transform::model(at({ 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f }, true)));
	float[<3>] reflected = normals * (float[<3>]) { 1.0f, 0.0f, 0.0f };
	assert((reflected - (float[<3>]) { -1.0f, 0.0f, 0.0f }).length() < TOLERANCE, "the normal went to (%g, %g, %g)", reflected.x, reflected.y, reflected.z);
}

fn void only_a_reflection_flips_the_winding() @test
{
	assert(!transform::flips_winding(transform::model(at({ 0.0f, 0.0f, 0.0f }, { 2.0f, 3.0f, 4.0f }, false))));
	assert(transform::flips_winding(transform::model(at({ 0.0f, 0.0f, 0.0f }, { 2.0f, 3.0f, 4.0f }, true))));
}

fn camera::Camera looking_at_the_origin_from_the_front()
{
	return { .tuning = { .fov_degrees = 45.0f, .near = 0.1f, .far = 100.0f }, .eye = { 0.0f, 0.0f, 10.0f }, .target = { 0.0f, 0.0f, 0.0f } };
}

// The signed area, in normalised device coordinates (x right, y up, as the screen shows them), of the triangle the mesh's
// first three corners make once placed: positive when they run counter-clockwise on screen.
fn float screen_area(camera::Camera* camera, Matrix4f model, mesh::Mesh* triangle)
{
	Matrix4f view_projection = camera.view_projection(16.0f / 9.0f);
	float[<2>][3] corners;
	for (usz i = 0; i < 3; i++)
	{
		frame::Vec3 world = apply(model, { triangle.vertices[i * mesh::FLOATS_PER_VERTEX], triangle.vertices[i * mesh::FLOATS_PER_VERTEX + 1], triangle.vertices[i * mesh::FLOATS_PER_VERTEX + 2] });
		float[<4>] clip = view_projection * (float[<4>]) { world.x, world.y, world.z, 1.0f };
		corners[i] = { clip.x / clip.w, clip.y / clip.w };
	}
	float[<2>] a = corners[1] - corners[0];
	float[<2>] b = corners[2] - corners[0];
	return a.x * b.y - a.y * b.x;
}

// GL's rule: a triangle is front-facing when its screen winding matches the winding the renderer takes as the front, which
// is clockwise for a placement that flips the winding.
fn bool front_facing_on_screen(camera::Camera* camera, Matrix4f model, mesh::Mesh* triangle)
{
	float area = screen_area(camera, model, triangle);
	return transform::flips_winding(model) ? area < 0.0f : area > 0.0f;
}

// The placed normal of the mesh's first corner points towards the eye.
fn bool normal_faces_the_eye(camera::Camera* camera, Matrix4f model, mesh::Mesh* triangle)
{
	frame::Vec3 corner = apply(model, { triangle.vertices[0], triangle.vertices[1], triangle.vertices[2] });
	float[<3>] normal = transform::normal_matrix(model) * (float[<3>]) { triangle.vertices[3], triangle.vertices[4], triangle.vertices[5] };
	return normal.dot(camera.eye - corner) > 0.0f;
}

fn void every_placement_that_faces_the_eye_is_drawn_and_every_one_that_turns_away_is_culled() @test
{
	camera::Camera camera = looking_at_the_origin_from_the_front();
	mesh::Mesh triangle = mesh::right_triangle();
	// A half turn about +y shows the triangle's back.
	quaternion::Quat half_turn = quaternion::from_axis_angle{float}(frame::UP, math::PI);
	bool[2] flags = { false, true };
	foreach (mirror : flags)
	{
		foreach (turned_away : flags)
		{
			transform::Placement placement = {
				.pose = { .position = { 1.0f, 0.5f, 0.0f }, .rotation = turned_away ? half_turn : pose::IDENTITY.rotation },
				.scale = { 2.0f, 1.0f, 1.0f },
				.mirror = mirror,
			};
			Matrix4f model = transform::model(placement);
			bool faces = normal_faces_the_eye(&camera, model, &triangle);
			assert(faces == !turned_away, "mirror %s, turned away %s: the normal faces the eye is %s", mirror, turned_away, faces);
			assert(front_facing_on_screen(&camera, model, &triangle) == faces, "mirror %s, turned away %s: drawn is not the normal facing the eye (%s)", mirror, turned_away, faces);
		}
	}
}
