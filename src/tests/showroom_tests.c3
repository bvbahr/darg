// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The showroom's document refused whole when malformed, naming the key, and the orbit camera's maths. Both use the tests'
// own fixture; the shipped document is only checked to load.
module darg::tests::showroom_tests;

import darg::sim::content;
import darg::sim::frame;
import darg::tests::fixtures;
import darg::view::camera;
import darg::view::colour;
import darg::view::orbit;
import darg::view::stage;
import std::math;

const float TOLERANCE = 0.0001f;
const float ASPECT = 16.0f / 9.0f;
const frame::Vec3 TARGET = { 1.0f, 0.8f, -2.0f };

fn stage::Stage read_stage()
{
	stage::Stage loaded;
	content::Refusal refusal;
	assert(stage::load(fixtures::showroom_text(), &loaded, &refusal), "the fixture showroom: %s", refusal.message());
	return loaded;
}

fn void refuses(String name, String from, String to, String mentions)
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::showroom_text(), from, to);
		stage::Stage loaded;
		content::Refusal refusal;
		assert(!stage::load(text, &loaded, &refusal), "%s: the showroom loaded", name);
		assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	};
}

// Whether the orbit puts its target in the middle of the screen: false too if the view is not a number.
fn bool centred(orbit::Orbit* orbit)
{
	camera::Camera camera = orbit.camera();
	float[<4>] clip = camera.view_projection(ASPECT) * (float[<4>]) { orbit.target.x, orbit.target.y, orbit.target.z, 1.0f };
	return math::abs(clip.x / clip.w) < TOLERANCE && math::abs(clip.y / clip.w) < TOLERANCE;
}

fn void the_shipped_showroom_loads() @test
{
	stage::Stage loaded;
	content::Refusal refusal;
	assert(stage::load(fixtures::shipped_showroom_text(), &loaded, &refusal), "%s", refusal.message());
	assert(loaded.vehicle() == "classic_4x4", "the showroom shows %s", loaded.vehicle());
}

fn void the_fixture_is_read_and_its_ground_is_decoded_to_linear_light() @test
{
	stage::Stage loaded = read_stage();
	assert(loaded.vehicle() == "cart");
	assert(loaded.orbit.distance == 10.0f && loaded.orbit.zoom_per_step == 0.2f);
	assert(loaded.ground.half_extents == (frame::Vec3) { 10.0f, 0.25f, 10.0f });
	assert(math::abs(loaded.ground.color.y - colour::to_linear(0.3f)) < TOLERANCE, "the ground's green is %g", loaded.ground.color.y);
}

fn void the_showroom_refuses_what_it_cannot_show() @test
{
	refuses("no vehicle named", "\"cart\"", "\"\"", "vehicle must be a text");
	refuses("an orbit that turns straight overhead", "\"max_pitch_degrees\": 80.0", "\"max_pitch_degrees\": 90.0", "orbit.max_pitch_degrees must be between");
	refuses("an orbit starting past its elevation's limits", "\"pitch_degrees\": 0.0", "\"pitch_degrees\": -70.0", "orbit.pitch_degrees must be from orbit.min_pitch_degrees");
	refuses("an orbit starting nearer than it may zoom", "\"distance\": 10.0", "\"distance\": 3.0", "orbit.distance must be from orbit.min_distance");
	refuses("a wheel step that closes the whole distance", "\"zoom_per_step\": 0.2", "\"zoom_per_step\": 1.0", "orbit.zoom_per_step must be between");
	refuses("a far plane not beyond the near", "\"far\": 100.0", "\"far\": 0.1", "orbit.far must be beyond orbit.near");
	refuses("a ground with no thickness", "[10.0, 0.25, 10.0]", "[10.0, 0.0, 10.0]", "ground.half_extents");
	refuses("a ground colour past full", "[0.3, 0.3, 0.3]", "[0.3, 1.5, 0.3]", "ground.color must have every channel from 0 to 1");
	refuses("an unknown key", "\"ground\"", "\"floor\"", "floor is not a known key");
	refuses("a key given twice", "\"vehicle\": \"cart\",", "\"vehicle\": \"cart\", \"vehicle\": \"cart\",", "vehicle is given 2 times");
}

fn void the_orbit_starts_in_front_and_turns_round() @test
{
	stage::Stage loaded = read_stage();
	orbit::Orbit orbit = orbit::create(&loaded.orbit, TARGET);
	frame::Vec3 front = TARGET + frame::FORWARD * loaded.orbit.distance;
	assert((orbit.eye() - front).length() < TOLERANCE, "at no bearing or elevation the eye is straight in front of the target");
	assert(centred(&orbit), "the target is in the middle of the screen");

	// A quarter turn brings the eye to the subject's left, +x.
	orbit.aim(90.0f, 0.0f);
	assert((orbit.eye() - (TARGET + frame::LEFT * loaded.orbit.distance)).length() < TOLERANCE && centred(&orbit));

	orbit.aim(0.0f, -45.0f);
	assert((orbit.eye() - TARGET).dot(frame::UP) < 0.0f && centred(&orbit), "a negative elevation puts the eye under the target");

	// A drag to the right turns the subject right, carrying the eye towards the subject's right, -x.
	orbit.aim(0.0f, 0.0f);
	orbit.drag(10.0f, 0.0f);
	assert(math::abs(math::rad_to_deg(orbit.yaw) + 10.0f * loaded.orbit.degrees_per_pixel) < TOLERANCE && orbit.eye().x < TARGET.x, "a drag turns the eye by the tuning's degrees per pixel");
}

fn void one_angle_is_aimed_without_the_other_moving() @test
{
	stage::Stage loaded = read_stage();
	float yaw = loaded.orbit.yaw_degrees;
	float pitch = loaded.orbit.pitch_degrees;
	orbit::Orbit yawed = orbit::create(&loaded.orbit, TARGET);
	yawed.aim_yaw(yaw + 50.0f);
	assert(math::abs(math::rad_to_deg(yawed.yaw) - (yaw + 50.0f)) < TOLERANCE && math::abs(math::rad_to_deg(yawed.pitch) - pitch) < TOLERANCE, "a bearing alone moved the elevation");
	orbit::Orbit pitched = orbit::create(&loaded.orbit, TARGET);
	pitched.aim_pitch(pitch + 20.0f);
	assert(math::abs(math::rad_to_deg(pitched.pitch) - (pitch + 20.0f)) < TOLERANCE && math::abs(math::rad_to_deg(pitched.yaw) - yaw) < TOLERANCE, "an elevation alone moved the bearing");
	pitched.aim_pitch(1000.0f);
	assert(math::abs(math::rad_to_deg(pitched.pitch) - loaded.orbit.max_pitch_degrees) < TOLERANCE, "an elevation alone is held within the limits");
}

fn void the_orbit_keeps_within_its_limits() @test
{
	stage::Stage loaded = read_stage();
	orbit::Orbit orbit = orbit::create(&loaded.orbit, TARGET);
	orbit.drag(0.0f, 1000.0f);
	assert(math::abs(math::rad_to_deg(orbit.pitch) - loaded.orbit.max_pitch_degrees) < TOLERANCE && centred(&orbit), "dragging far down stops the eye at the highest elevation");
	orbit.drag(0.0f, -10000.0f);
	assert(math::abs(math::rad_to_deg(orbit.pitch) - loaded.orbit.min_pitch_degrees) < TOLERANCE, "dragging far up stops the eye at the lowest elevation");

	orbit::Orbit zoomed = orbit::create(&loaded.orbit, TARGET);
	zoomed.zoom(1.0f);
	assert(math::abs(zoomed.distance - loaded.orbit.distance * (1.0f - loaded.orbit.zoom_per_step)) < TOLERANCE, "a step of the wheel closes its share of the distance");
	zoomed.zoom(100.0f);
	assert(zoomed.distance == loaded.orbit.min_distance, "zooming far in stops at the nearest distance");
	zoomed.zoom(-100.0f);
	assert(zoomed.distance == loaded.orbit.max_distance, "zooming far out stops at the farthest distance");
}

fn void the_camera_the_renderer_draws_through_has_the_orbits_lens() @test
{
	stage::Stage loaded = read_stage();
	orbit::Orbit orbit = orbit::create(&loaded.orbit, TARGET);
	camera::Camera camera = orbit.camera();
	assert(camera.tuning.fov_degrees == 50.0f && camera.tuning.near == 0.1f && camera.tuning.far == 100.0f);
	assert(camera.target == TARGET && camera.eye == orbit.eye());
}
