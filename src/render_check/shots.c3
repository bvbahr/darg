// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The pictures the owner judges (the slice's criterion for the course's drawing): the shipped course drawn from fixed poses,
// each saved as a BMP. The poses are the free camera's own: its home, and its jump to each start the course names, so a
// picture shows what the free camera shows there; the moving target's is the camera held in its frame a few seconds into the
// simulation. Nothing here reads a clock, so the same course gives the same pictures. They are saved only where `--shots`
// names, for a person to look at, and published nowhere (D-P4AFTHHRZTOZCRY4).
module darg::render_check::shots;

import darg::gl::renderer;
import darg::render_check::world;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::tuning;
import darg::view::free_camera;
import darg::view::look;
import sdl3;
import std::io;
import std::math;

// One picture: its file's name, and the start the camera jumps to, or home if none.
struct Shot
{
	String name;
	String start;
}

// c3fmt off
const Shot[*] SHOTS = {
	{ "01-home", "" },
	{ "02-start", "s5a_standing_runup" },
	{ "03-jump", "s5b_jump_j1_standing" },
	{ "04-rough-washboard", "s5b_washboard_w2" },
	{ "05-rough-kerbs", "s5b_kerbs_slow" },
	{ "06-rollover-rig", "s5b_rollover_rig" },
	{ "07-prop-yard", "s5c_yard" },
};
// c3fmt on

// The moving target's picture: the course's first target, this many seconds into the simulation, seen from where this puts
// the eye in the world's frame relative to it, looking along the course and down by this pitch.
const String TARGET_SHOT = "08-moving-target";
const float TARGET_SECONDS = 3.0f;
const frame::Vec3 TARGET_EYE = { 0.0f, 5.0f, -14.0f };
const float TARGET_PITCH_DEGREES = -15.0f;

// Draws each picture into `directory`; false, after saying why on stderr, if one cannot be saved.
fn bool take(renderer::Renderer* renderer, world::World* world, tuning::Tuning* tuning, look::Look* look, course::Course* proving_ground, String directory, int width, int height)
{
	free_camera::Camera camera = free_camera::create(&look.free_camera, proving_ground);
	foreach (&shot : SHOTS)
	{
		if (shot.start.len == 0)
		{
			camera.go_home(proving_ground);
		}
		else
		{
			usz? at = proving_ground.start_named(shot.start);
			if (catch at)
			{
				io::eprintfn("shots: the course has no start %s", shot.start);
				return false;
			}
			camera.start = (sz)at - 1;
			camera.go_to_start(proving_ground, 1);
		}
		if (!save(renderer, world, look, &camera, shot.name, directory, width, height)) return false;
	}
	int steps = (int)(TARGET_SECONDS * (float)tuning.step_hz);
	for (int i = 0; i < steps; i++) world.simulation.step(command::IDLE);
	pose::Transform target = world.simulation.course.targets[0].pose.between(1.0f);
	camera.position = target.position + TARGET_EYE;
	camera.yaw = 0.0f;
	camera.pitch = math::deg_to_rad(TARGET_PITCH_DEGREES);
	return save(renderer, world, look, &camera, TARGET_SHOT, directory, width, height);
}

// Draws the course as `camera` sees it and saves the frame as `directory`/`name`.bmp.
fn bool save(renderer::Renderer* renderer, world::World* world, look::Look* look, free_camera::Camera* camera, String name, String directory, int width, int height)
{
	@pool()
	{
		renderer.draw_from(camera.view_projection((float)width / (float)height), camera.position, look.free_camera.far, look, world.draws(1.0f), width, height);
		String path = string::tformat("%s/%s.bmp", directory, name);
		if (!renderer::save_bmp(path, width, height))
		{
			io::eprintfn("shots: saving %s failed: %s", path, (ZString)sdl3::getError());
			return false;
		}
		io::printfn("shots: %s", path);
	};
	return true;
}
