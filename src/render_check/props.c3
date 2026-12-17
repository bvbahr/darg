// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The props check: a prop the simulation has thrown into the air is drawn where the simulation has it and not where the course
// put it. The shipped course is built into a simulation, its first prop thrown up and stepped, and the course drawn at the
// pose the simulation recorded; the frame is read back twice, with the prop and without it, and the pixels that differ are
// the prop's. Their centre must lie on the simulated pose, and far from the authored one.
module darg::render_check::props;

import darg::gl::renderer;
import darg::physics;
import darg::render_check::readback;
import darg::render_check::world;
import darg::sim::command;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::tuning;
import darg::view::course_drawing;
import darg::view::look;
import darg::view::scene;
import darg::view::transform;
import std::io;
import std::math;

// The prop is thrown up at this speed and stepped for this long, which lifts it several of its own sizes off the ground.
const float THROWN_SPEED = 12.0f;
const float THROWN_SECONDS = 0.5f;
// The camera stands this far from the prop's authored place along the course, this high, and looks at a point this high over
// it, which keeps both the place it was put and the place it was thrown to in view.
const float EYE_BACK = 14.0f;
const float EYE_HEIGHT = 3.0f;
const float AIM_HEIGHT = 2.5f;
// Where in the interval between the simulation's last two steps the frame is drawn.
const float ALPHA = 0.5f;
// The pixels of the prop's silhouette must number at least this many.
const int LEAST_PIXELS = 50;
// The drawing places a prop's mesh unscaled.
const frame::Vec3 PROP_SCALE = { 1.0f, 1.0f, 1.0f };
// The authored place must be at least this many times the prop's own projected size from where it is seen.
const float AUTHORED_APART = 2.0f;

// Throws the first prop of `world` up, steps it, and draws it with `look`'s free camera; false if the prop is not drawn where
// the simulation has it.
fn bool check(renderer::Renderer* renderer, world::World* world, tuning::Tuning* tuning, look::Look* look, int width, int height)
{
	physics::body_set_linear_velocity(world.simulation.course.props[0].solid.body, { 0.0f, THROWN_SPEED, 0.0f });
	int steps = (int)(THROWN_SECONDS * (float)tuning.step_hz);
	for (int i = 0; i < steps; i++) world.simulation.step(command::IDLE);

	// The prop's own mesh, placed where the simulation has it between its last two steps and where the course put it.
	course_drawing::Part* prop = world.prop_part(0);
	pose::Transform simulated = world.simulation.course.props[0].pose.between(ALPHA);
	pose::Transform authored = world.simulation.course.props[0].authored;
	frame::Vec3 eye = { authored.position.x, authored.position.y + EYE_HEIGHT, authored.position.z - EYE_BACK };
	frame::Vec3 aim = { authored.position.x, authored.position.y + AIM_HEIGHT, authored.position.z };
	Matrix4f view_projection = readback::looking(&look.free_camera, eye, aim, width, height);

	bool passed;
	@pool()
	{
		scene::Draw[] draws = world.draws(ALPHA);
		// The pixels cannot tell the pose half way between the steps from either end of it, a few centimetres apart: the model
		// matrix the prop is drawn with is held to the simulated pose's, and to differ from the authored one's, to the bit.
		Matrix4f drawn = transform::model(draws[world.prop_slot(0)].placement);
		Matrix4f wanted = transform::model(transform::plain(simulated, PROP_SCALE));
		Matrix4f put = transform::model(transform::plain(authored, PROP_SCALE));
		bool exact = drawn.m == wanted.m;
		bool moved = drawn.m != put.m;
		renderer.draw_from(view_projection, eye, look.free_camera.far, look, draws, width, height);
		readback::Pixels seen = readback::read(width, height);
		renderer.draw_from(view_projection, eye, look.free_camera.far, look, world.draws(ALPHA, prop), width, height);
		readback::Pixels alone = readback::read(width, height);

		// The prop's pixels, and where they centre.
		int pixels;
		double sum_x, sum_y;
		for (int y = 0; y < height; y++)
		{
			for (int x = 0; x < width; x++)
			{
				if (seen.at(x, y) == alone.at(x, y)) continue;
				pixels++;
				sum_x += (double)x;
				sum_y += (double)y;
			}
		}
		frame::Vec3 centre = prop.triangles.bounds.centre();
		readback::Projected at_simulated = readback::project(view_projection, placed(simulated, centre), width, height);
		readback::Projected at_authored = readback::project(view_projection, placed(authored, centre), width, height);
		// The prop's size on screen: from its centre to the farthest corner of its bounds, where the simulation has it.
		double size;
		frame::Vec3 low = prop.triangles.bounds.min;
		frame::Vec3 high = prop.triangles.bounds.max;
		for (int corner = 0; corner < 8; corner++)
		{
			frame::Vec3 point = { (corner & 1) != 0 ? high.x : low.x, (corner & 2) != 0 ? high.y : low.y, (corner & 4) != 0 ? high.z : low.z };
			readback::Projected at = readback::project(view_projection, placed(simulated, point), width, height);
			size = math::max(size, math::hypot((double)(at.x - at_simulated.x), (double)(at.y - at_simulated.y)));
		}
		double seen_x = pixels > 0 ? sum_x / (double)pixels : -1.0;
		double seen_y = pixels > 0 ? sum_y / (double)pixels : -1.0;
		double from_simulated = math::hypot(seen_x - (double)at_simulated.x, seen_y - (double)at_simulated.y);
		double from_authored = math::hypot(seen_x - (double)at_authored.x, seen_y - (double)at_authored.y);
		passed = pixels >= LEAST_PIXELS && at_simulated.on_screen && from_simulated <= size && from_authored >= AUTHORED_APART * size;
		io::printfn(
			"props: a prop thrown %.1f m up is drawn by %d pixels centred %.0f px from where the simulation has it and %.0f px from where it was put, its own size %.0f px, within one and beyond %g of it: %s",
			simulated.position.y - authored.position.y,
			pixels,
			from_simulated,
			from_authored,
			size,
			AUTHORED_APART,
			passed ? "pass" : "FAIL"
		);
		io::printfn("props: its model matrix is the pose half way between the last two steps to the bit, and not the authored one: %s", exact && moved ? "pass" : "FAIL");
		passed &= exact && moved;
	};
	return passed;
}

// A point of a prop's own frame, in the world when the prop is at `at`.
fn frame::Vec3 placed(pose::Transform at, frame::Vec3 point) => at.rotation.rotate_vec3(point) + at.position;
