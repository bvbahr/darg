// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed game: an SDL3 window with a GL context, a fixed-step simulation moved by commands, and a render loop
// that draws the course and the bodies on it at their poses interpolated between steps. It opens flying the free camera
// over the course; Tab switches to driving the stand-in behind a follow camera and back. The devices are read here and
// become commands before the simulation sees them; the simulation reads no device, window or clock.
module darg::app::main;

import darg::app::devices;
import darg::app::files;
import darg::gl::context;
import darg::gl::renderer;
import darg::input::bindings;
import darg::input::free_camera_bindings;
import darg::input::inspect_devices;
import darg::input::view_mode;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::sim::frame;
import darg::view::camera;
import darg::view::colour;
import darg::view::course_drawing;
import darg::view::free_camera;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import sdl3;
import std::io;
import std::math;

const int WINDOW_WIDTH = 1280;
const int WINDOW_HEIGHT = 720;
const double NANOSECONDS = 1.0e9;
const uint IDLE_MILLISECONDS = 16;
const String USAGE = "usage: darg [--content DIR] [--frames N] [--screenshot FILE.bmp] [--demo]";

struct Options
{
	String content;
	// 0 runs until the window is closed.
	uint frames;
	// Set by --screenshot, whose path is never empty: a requested capture that does not happen fails the run.
	bool capture;
	String screenshot;
	// Drives by itself, as a pressed key would, for a run where nobody holds a key (a capture under Xvfb, which has no
	// way to press one here), and so opens driving and not flying.
	bool demo;
}

// What the demo holds down at `frame`: throttle, and the right key from a third of the way through the run.
fn bindings::Readings demo_readings(uint frame, uint frames) => { .forward = true, .right = frame * 3 >= frames };

fn int main(String[] args)
{
	Options options = { .content = "content" };
	for (usz i = 1; i < args.len; i++)
	{
		bool more = i + 1 < args.len;
		if (args[i] == "--content" && more)
		{
			options.content = args[++i];
		}
		else if (args[i] == "--frames" && more)
		{
			uint? frames = args[++i].to_uint();
			if (catch frames)
			{
				io::eprintfn(USAGE);
				return 2;
			}
			options.frames = frames;
		}
		else if (args[i] == "--demo")
		{
			options.demo = true;
		}
		else if (args[i] == "--screenshot" && more)
		{
			options.screenshot = args[++i];
			options.capture = true;
		}
		else
		{
			io::eprintfn(USAGE);
			return 2;
		}
	}
	// A capture is the last frame of a run that ends; one that never ends, or ends before drawing, would write nothing.
	if (options.capture && (options.frames == 0 || options.screenshot.len == 0))
	{
		io::eprintfn("--screenshot needs a file and --frames N with N above 0\n%s", USAGE);
		return 2;
	}
	tuning::Tuning tuning;
	look::Look look;
	course::Course proving_ground;
	defer proving_ground.free();
	if (!load_content(options.content, &tuning, &look, &proving_ground)) return 1;
	return play(&options, &tuning, &look, &proving_ground);
}

// Reads the tuning, the look and the course from `directory`; false, after saying why, if any is unreadable or refused.
// The course is the caller's to free, whatever this returns.
fn bool load_content(String directory, tuning::Tuning* tuning, look::Look* look, course::Course* proving_ground)
{
	content::Refusal refusal;
	@pool()
	{
		String tuning_path = string::tformat("%s/tuning.json", directory);
		String? tuning_text = files::read(tuning_path);
		if (catch tuning_text)
		{
			io::eprintfn("tuning: cannot read %s", tuning_path);
			return false;
		}
		if (!tuning::load(tuning_text, tuning, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		String look_path = string::tformat("%s/look.json", directory);
		String? look_text = files::read(look_path);
		if (catch look_text)
		{
			io::eprintfn("look: cannot read %s", look_path);
			return false;
		}
		if (!look::load(look_text, look, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		// A course the loader refuses stops the game as a bad tuning does.
		if (!files::read_course(string::tformat("%s/course", directory), proving_ground, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
	};
	return true;
}

fn int play(Options* options, tuning::Tuning* tuning, look::Look* look, course::Course* proving_ground)
{
	// Built before the window opens: a course the world refuses (a start off the ground, a hull that is no solid) stops
	// the game as a bad tuning does.
	content::Refusal refusal;
	sim::Sim sim;
	if (!sim::create(tuning, proving_ground, &sim, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer sim.destroy();
	context::Context context;
	defer context.close();
	if (catch err = context.open("darg", WINDOW_WIDTH, WINDOW_HEIGHT, { .gamepad = true }))
	{
		io::eprintfn("the window could not start: %s", err);
		return 1;
	}
	SdlWindow* window = context.window;

	renderer::Renderer renderer;
	if (catch err = renderer.init())
	{
		io::eprintfn("the renderer could not start: %s", err);
		return 1;
	}

	// What the course looks like, uploaded once: the static parts are in the world's frame, and a target's or a prop's is
	// placed each frame.
	course_drawing::Drawing drawing;
	if (!course_drawing::build(proving_ground, &drawing, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer drawing.free();
	usz[] mesh_ids = mem::new_array(usz, drawing.parts.len());
	defer free(mesh_ids);
	foreach (i, &part : drawing.parts)
	{
		mesh::Mesh uploaded = part.triangles.mesh();
		mesh_ids[i] = renderer.upload(&uploaded);
	}

	devices::Devices devices = { .window = window };
	devices.rescan();
	defer devices.close();

	stepper::Stepper stepper = stepper::create(tuning.step_hz);
	bindings::KeySteer key_steer;
	camera::Camera camera = camera::create(&look.camera, sim.body.current);
	free_camera::Camera free = free_camera::create(&look.free_camera, proving_ground);
	view_mode::Mode mode = options.demo ? view_mode::Mode.DRIVE : view_mode::Mode.INSPECT;

	bool running = true;
	bool captured = false;
	uint frame = 0;
	int width = WINDOW_WIDTH;
	int height = WINDOW_HEIGHT;
	ulong last = sdl3::getTicksNS();
	while (running)
	{
		SdlEvent event;
		while (sdl3::pollEvent(&event))
		{
			switch (event.type)
			{
				case SdlEventType.QUIT: running = false;
				case SdlEventType.GAMEPAD_ADDED:
				case SdlEventType.GAMEPAD_REMOVED: devices.rescan();
				case SdlEventType.MOUSE_WHEEL:     devices.turned(&event.wheel);
				case SdlEventType.KEY_DOWN:
					if (event.key.key == SdlKeycode.KEY_ESCAPE) running = false;
				default:
			}
		}
		if (!sdl3::getWindowSizeInPixels(window, &width, &height))
		{
			io::eprintfn("SDL_GetWindowSizeInPixels failed: %s", (ZString)sdl3::getError());
			return 1;
		}
		// A minimised window has no surface to draw into, and its aspect would divide by zero. Time passes unobserved.
		if (width <= 0 || height <= 0)
		{
			sdl3::delay(IDLE_MILLISECONDS);
			last = sdl3::getTicksNS();
			continue;
		}

		ulong now = sdl3::getTicksNS();
		double frame_seconds = (double)(now - last) / NANOSECONDS;
		last = now;

		// The devices are polled every frame, so that what was pressed since the last one is known in either mode.
		inspect_devices::State inspected = devices.poll_inspect(mode == view_mode::Mode.INSPECT);
		mode = mode.after(inspected.pressed(inspect_devices::Key.TAB));
		bindings::Readings readings = options.demo ? demo_readings(frame, options.frames) : devices.poll();
		command::Command command = mode.simulation_command(bindings::to_command(readings, &tuning.input, &key_steer, sim.speed(), (float)frame_seconds));
		int steps = stepper.advance(frame_seconds);
		for (int i = 0; i < steps; i++) sim.step(command);

		float alpha = stepper.alpha();
		pose::Transform shown = sim.body.between(alpha);
		// The follow camera keeps easing behind the stand-in whichever mode it is in, so that switching back finds it in place.
		camera.follow(shown, (float)frame_seconds);
		@pool()
		{
			pose::Transform[] targets = mem::talloc_array(pose::Transform, sim.course.targets.len());
			foreach (i, &target : sim.course.targets) targets[i] = target.pose.between(alpha);
			free_camera::Command flying = free_camera_bindings::to_command(inspect_devices::readings(&inspected), &look.free_camera, &tuning.input, (float)frame_seconds);
			free.advance(mode.camera_command(flying), (float)frame_seconds, proving_ground, targets);
			scene::Draw[] draws = scene_draws(&renderer, look, &drawing, mesh_ids, &sim, alpha, shown, tuning.stand_in.half_extent);
			float aspect = (float)width / (float)height;
			bool inspecting = mode == view_mode::Mode.INSPECT;
			Matrix4f view_projection = inspecting ? free.view_projection(aspect) : camera.view_projection(aspect);
			renderer.draw_from(view_projection, inspecting ? free.position : camera.eye, look, draws, width, height);
		};
		frame++;
		bool last_frame = options.frames > 0 && frame >= options.frames;
		if (last_frame && options.capture)
		{
			if (!renderer::save_bmp(options.screenshot, width, height))
			{
				io::eprintfn("saving %s failed: %s", options.screenshot, (ZString)sdl3::getError());
				return 1;
			}
			captured = true;
		}
		if (!sdlgl::swapWindow(window))
		{
			io::eprintfn("SDL_GL_SwapWindow failed: %s", (ZString)sdl3::getError());
			return 1;
		}
		if (last_frame) running = false;
	}
	// Closing the window before the requested frame is a run that did not do what it was asked.
	if (options.capture && !captured)
	{
		io::eprintfn("the window closed before frame %d, and %s was not written", options.frames, options.screenshot);
		return 1;
	}
	return 0;
}

// The frame's draws, in the temporary allocator: the course's parts and then the stand-in body, `body_half_extent` from its
// centre to each face (the extent the simulation collides with), a placement of the renderer's unit cube. The colours are
// linear light already.
fn scene::Draw[] scene_draws(renderer::Renderer* renderer, look::Look* look, course_drawing::Drawing* drawing, usz[] mesh_ids, sim::Sim* sim, float alpha, pose::Transform body, float body_half_extent)
{
	scene::Draw[] course = drawing.draws(sim, alpha, mesh_ids);
	scene::Draw[] draws = mem::talloc_array(scene::Draw, course.len + 1);
	draws[:course.len] = course[..];
	float side = 2.0f * body_half_extent;
	draws[course.len] = {
		.mesh = renderer.cube,
		.placement = transform::plain(body, { side, side, side }),
		.colour = colour::opaque(look.stand_in.color),
	};
	return draws;
}
