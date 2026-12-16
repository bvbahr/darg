// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The follow camera's maths, with the tests' own look fixture.
module darg::tests::camera_tests;

import darg::sim::frame;
import darg::sim::pose;
import darg::tests::fixtures;
import darg::view::camera;
import darg::view::look;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;
const float ASPECT = 16.0f / 9.0f;

fn pose::Transform at(frame::Vec3 position, Quat rotation) => { .position = position, .rotation = rotation };

fn Quat turn(float angle) => quaternion::from_axis_angle{float}(frame::UP, angle);

// Whether `point` lands in the middle of the camera's screen: false too if the view is not a number.
fn bool centred(camera::Camera* camera, frame::Vec3 point)
{
	float[<4>] clip = camera.view_projection(ASPECT) * (float[<4>]) { point.x, point.y, point.z, 1.0f };
	return math::abs(clip.x / clip.w) < TOLERANCE && math::abs(clip.y / clip.w) < TOLERANCE;
}

// The camera's distance from the target along the ground.
fn float reach(camera::Camera* camera)
{
	frame::Vec3 offset = camera.eye - camera.target;
	return (offset - frame::UP * offset.dot(frame::UP)).length();
}

fn void the_camera_rests_behind_the_heading_and_above() @test
{
	look::Look look = fixtures::read_look();
	// Facing +x, which is LEFT of +z in frame.c3 (RIGHT is -x): a quarter turn about +y.
	pose::Transform facing_x = at({ 3.0f, 1.0f, 5.0f }, turn(math::PI / 2.0f));
	camera::Camera camera = camera::create(&look.camera, facing_x);
	frame::Vec3 expected = facing_x.position + (frame::Vec3) { -look.camera.distance, look.camera.height, 0.0f };
	assert((camera.eye - expected).length() < TOLERANCE, "the camera rests behind the subject's heading and above it");
	assert(centred(&camera, facing_x.position), "the subject is in the middle of the screen");
}

fn void the_camera_eases_alike_at_any_frame_rate() @test
{
	look::Look look = fixtures::read_look();
	pose::Transform start = pose::IDENTITY;
	pose::Transform moved = at({ 0.0f, 0.0f, 10.0f }, pose::IDENTITY.rotation);
	camera::Camera one = camera::create(&look.camera, start);
	camera::Camera two = camera::create(&look.camera, start);
	frame::Vec3 rest = camera::create(&look.camera, moved).eye;
	float gap = (rest - one.eye).length();
	one.follow(moved, look.camera.smoothing);
	assert(math::abs((rest - one.eye).length() - gap * (float)math::exp(-1.0)) < 0.001f, "over one smoothing time the camera closes all but 1/e of the gap");
	two.follow(moved, look.camera.smoothing / 2.0f);
	two.follow(moved, look.camera.smoothing / 2.0f);
	assert((one.eye - two.eye).length() < 0.001f, "two half frames move the camera as far as one whole frame");
}

fn void a_subject_pointing_straight_down_leaves_the_heading() @test
{
	look::Look look = fixtures::read_look();
	camera::Camera camera = camera::create(&look.camera, pose::IDENTITY);
	// A quarter turn about +x points forward (+z) straight down.
	pose::Transform on_its_nose = at({ 0.0f, 0.0f, 0.0f }, quaternion::from_axis_angle{float}((frame::Vec3) { 1.0f, 0.0f, 0.0f }, math::PI / 2.0f));
	camera.follow(on_its_nose, look.camera.smoothing);
	assert((camera.heading - frame::FORWARD).length() < TOLERANCE);
}

// A subject that turns round and backs through the camera's place: a straight line to the new place would pass over it,
// where the view has no sideways direction and becomes NaN.
fn void the_camera_goes_round_a_subject_reversing_through_it() @test
{
	look::Look look = fixtures::read_look();
	look::CameraTuning* tuning = &look.camera;
	Quat reversed = turn(math::PI);
	float frame_seconds = tuning.smoothing / 10.0f;
	int frames = 20;
	camera::Camera camera = camera::create(tuning, pose::IDENTITY);
	bool kept_away = true;
	bool in_view = true;
	for (int i = 0; i <= frames; i++)
	{
		float backed = -tuning.distance * 2.0f * i / frames;
		pose::Transform subject = at({ 0.0f, 0.0f, backed }, reversed);
		camera.follow(subject, frame_seconds);
		kept_away = kept_away && reach(&camera) >= tuning.min_distance - TOLERANCE;
		in_view = in_view && centred(&camera, subject.position);
	}
	assert(kept_away, "backing through the camera, the camera keeps its distance along the ground");
	assert(in_view, "backing through the camera, the subject stays in the middle of the screen");

	// The worst case outright: the subject straight under the eye, with no time to move.
	camera::Camera above = camera::create(tuning, pose::IDENTITY);
	pose::Transform under = at({ 0.0f, 0.0f, -tuning.distance }, reversed);
	above.follow(under, 0.0f);
	assert(reach(&above) >= tuning.min_distance - TOLERANCE, "a subject straight under the eye pushes the camera off it");
	assert(centred(&above, under.position), "a subject straight under the eye stays in the middle of the screen");
}
