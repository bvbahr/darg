// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The showroom: a windowed entry of its own, with no simulation, that stands the vehicle content/showroom.json names on the
// ground and shows it to be looked over: drag with the left button to turn round it, the wheel to zoom. It draws the
// parts the vehicle's mass came from (D-5JO7DWGY6YPT64RZ), assembled from the pinned sources as `mise run vehicle-sources`
// leaves them. The devices are read here and move only the orbit camera; the simulation is not in this program.
//
// `--check` judges the frame at the start view instead of waiting for a viewer: it draws the vehicle, then the ground and
// sky alone, and says whether the vehicle changes enough of the frame, and no more than its parts could (view/coverage.c3).
// The frame it saves is for the owner to look at and is never published (D-P4AFTHHRZTOZCRY4).
module darg::showroom::main;

import darg::gl::context;
import darg::gl::renderer;
import darg::model::glb;
import darg::sim::content;
import darg::sim::frame;
import darg::sim::pose;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::view::camera;
import darg::view::colour;
import darg::view::coverage;
import darg::view::look;
import darg::view::mesh;
import darg::view::model_mesh;
import darg::view::orbit;
import darg::view::scene;
import darg::view::stage;
import darg::view::subject;
import darg::view::transform;
import sdl3;
import std::collections::list;
import std::io;
import std::io::file;

const int WINDOW_WIDTH = 1280;
const int WINDOW_HEIGHT = 720;
const uint IDLE_MILLISECONDS = 16;
const int EXIT_REFUSED = 3;
const String USAGE = "usage: showroom [--content DIR] [--yaw DEGREES] [--pitch DEGREES] [--frames N] [--screenshot FILE.bmp] [--check] [--subject all|wheels|none]";

struct Options
{
	String content;
	// Where the orbit starts, each angle apart, where the document's own start is not wanted: the other keeps the document's.
	bool yawed;
	float yaw;
	bool pitched;
	float pitch;
	// 0 runs until the window is closed.
	uint frames;
	// Set by --screenshot, whose path is never empty: a requested capture that does not happen fails the run.
	bool capture;
	String screenshot;
	bool check;
	subject::Selection selection;
}

// What the window shows: the stage and the look, the vehicle's parts, and where each model is: the renderer's index of its
// first primitive (the others follow it) and its bounds.
struct Showroom
{
	stage::Stage stage;
	look::Look look;
	vehicle_source::Loaded loaded;
	subject::Subject subject;
	usz[] first_primitive;
	mesh::Bounds[] model_bounds;
	usz ground;
}

fn int main(String[] args)
{
	Options options = { .content = "content" };
	if (!parse(args, &options))
	{
		io::eprintfn(USAGE);
		return 2;
	}
	// A capture is the last frame of a run that ends; one that never ends, or ends before drawing, would write nothing.
	if (options.capture && (options.frames == 0 && !options.check))
	{
		io::eprintfn("--screenshot needs --frames N with N above 0, or --check\n%s", USAGE);
		return 2;
	}
	Showroom showroom;
	if (!read(&options, &showroom)) return 1;
	defer showroom.loaded.free(mem);
	defer showroom.subject.free(mem);
	return show(&options, &showroom);
}

fn bool parse(String[] args, Options* options)
{
	for (usz i = 1; i < args.len; i++)
	{
		bool more = i + 1 < args.len;
		if (args[i] == "--content" && more)
		{
			options.content = args[++i];
		}
		else if (args[i] == "--yaw" && more)
		{
			double? yaw = args[++i].to_double();
			if (catch yaw) return false;
			options.yaw = (float)yaw;
			options.yawed = true;
		}
		else if (args[i] == "--pitch" && more)
		{
			double? pitch = args[++i].to_double();
			if (catch pitch) return false;
			options.pitch = (float)pitch;
			options.pitched = true;
		}
		else if (args[i] == "--frames" && more)
		{
			uint? frames = args[++i].to_uint();
			if (catch frames) return false;
			options.frames = frames;
		}
		else if (args[i] == "--screenshot" && more)
		{
			options.screenshot = args[++i];
			options.capture = options.screenshot.len > 0;
			if (!options.capture) return false;
		}
		else if (args[i] == "--check")
		{
			options.check = true;
		}
		else if (args[i] == "--subject" && more)
		{
			String subject = args[++i];
			if (subject == "all")
			{
				options.selection = ALL;
			}
			else if (subject == "wheels")
			{
				options.selection = ROAD_WHEELS;
			}
			else if (subject == "none")
			{
				options.selection = NONE;
			}
			else
			{
				return false;
			}
		}
		else
		{
			return false;
		}
	}
	return true;
}

// Reads the stage and the look from the content directory and the vehicle from the pinned sources; false, after saying why,
// if any is unreadable or refused.
fn bool read(Options* options, Showroom* showroom)
{
	content::Refusal refusal;
	@pool()
	{
		String stage_path = string::tformat("%s/showroom.json", options.content);
		char[]? stage_text = file::load_temp(stage_path);
		if (catch stage_text)
		{
			io::eprintfn("showroom: cannot read %s", stage_path);
			return false;
		}
		if (!stage::load((String)stage_text, &showroom.stage, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		String look_path = string::tformat("%s/look.json", options.content);
		char[]? look_text = file::load_temp(look_path);
		if (catch look_text)
		{
			io::eprintfn("look: cannot read %s", look_path);
			return false;
		}
		if (!look::load((String)look_text, &showroom.look, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		pins::Pins pins;
		cache::Cache sources;
		if (!cache::locate(mem, &pins, &sources, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		defer sources.free();
		if (!vehicle_source::load(mem, &sources, showroom.stage.vehicle(), &showroom.loaded, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
	};
	showroom.subject = subject::of(mem, &showroom.loaded.assembly);
	return true;
}

fn int show(Options* options, Showroom* showroom)
{
	context::Context context;
	defer context.close();
	if (catch err = context.open("darg showroom", WINDOW_WIDTH, WINDOW_HEIGHT, { }))
	{
		io::eprintfn("the window could not start: %s", err);
		return 1;
	}
	renderer::Renderer renderer;
	defer renderer.free();
	if (catch err = renderer.init())
	{
		io::eprintfn("the renderer could not start: %s", err);
		return 1;
	}
	upload(&renderer, showroom);

	orbit::Orbit orbit = orbit::create(&showroom.stage.orbit, showroom.subject.centre);
	if (options.yawed) orbit.aim_yaw(options.yaw);
	if (options.pitched) orbit.aim_pitch(options.pitch);
	if (options.check) return check(options, showroom, &renderer, &orbit, context.window);
	return look_over(options, showroom, &renderer, &orbit, context.window);
}

// Uploads every primitive of every model once: a part and its twin on the far side, and every part of one model, share it.
fn void upload(renderer::Renderer* renderer, Showroom* showroom)
{
	showroom.first_primitive = mem::new_array(usz, showroom.loaded.meshes.len);
	showroom.model_bounds = mem::new_array(mesh::Bounds, showroom.loaded.meshes.len);
	foreach (i, &model : showroom.loaded.meshes)
	{
		showroom.model_bounds[i] = model_mesh::bounds_of(model);
		foreach (j, &primitive : model.primitives)
		{
			@pool()
			{
				mesh::Mesh mesh = model_mesh::of(primitive);
				usz at = renderer.upload(&mesh);
				if (j == 0) showroom.first_primitive[i] = at;
			};
		}
	}
	mesh::Mesh cube = mesh::unit_cube();
	showroom.ground = renderer.upload(&cube);
}

// The ground and then each primitive of each part, in the temporary allocator. From under the ground's plane the ground
// would hide the vehicle, so it is left out there.
fn scene::Draw[] draws(Showroom* showroom, subject::Part[] parts, bool ground_seen)
{
	List{scene::Draw} list;
	list.tinit();
	if (ground_seen)
	{
		stage::Ground* ground = &showroom.stage.ground;
		pose::Transform top = pose::IDENTITY;
		top.position.y = -ground.half_extents.y;
		list.push(
			{
				.mesh = showroom.ground,
				.placement = transform::plain(top, ground.half_extents * 2.0f),
				.colour = colour::opaque(ground.color),
				.gridded = true,
			}
		);
	}
	foreach (part : parts)
	{
		glb::Model* model = &showroom.loaded.meshes[part.model];
		foreach (j, &primitive : model.primitives)
		{
			list.push(
				{
					.mesh = showroom.first_primitive[part.model] + (usz)j,
					.placement = part.placement,
					.colour = model_mesh::colour_of(primitive),
					.blend = primitive.material.blend,
				}
			);
		}
	}
	return list.array_view();
}

// The window until it is closed or `--frames` are drawn, turned by the mouse.
fn int look_over(Options* options, Showroom* showroom, renderer::Renderer* renderer, orbit::Orbit* orbit, SdlWindow* window)
{
	bool running = true;
	bool captured = false;
	uint frame = 0;
	while (running)
	{
		SdlEvent event;
		while (sdl3::pollEvent(&event))
		{
			switch (event.type)
			{
				case SdlEventType.QUIT: running = false;
				case SdlEventType.KEY_DOWN:
					if (event.key.key == SdlKeycode.KEY_ESCAPE) running = false;
				case SdlEventType.MOUSE_MOTION:
					if ((event.motion.state & SdlMouseButtonFlags.LMASK) != (SdlMouseButtonFlags)0) orbit.drag(event.motion.xrel, event.motion.yrel);
				case SdlEventType.MOUSE_WHEEL: orbit.zoom(event.wheel.y);
				default:
			}
		}
		int width, height;
		if (!sdl3::getWindowSizeInPixels(window, &width, &height))
		{
			io::eprintfn("SDL_GetWindowSizeInPixels failed: %s", (ZString)sdl3::getError());
			return 1;
		}
		// A minimised window has no surface to draw into, and its aspect would divide by zero.
		if (width <= 0 || height <= 0)
		{
			sdl3::delay(IDLE_MILLISECONDS);
			continue;
		}
		@pool()
		{
			camera::Camera camera = orbit.camera();
			scene::Draw[] list = draws(showroom, showroom.subject.select(options.selection), camera.eye.y > 0.0f);
			renderer.draw(&camera, &showroom.look, list, width, height);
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

// Draws the start view with the selected parts and again with none, and judges what the first changes of the second. The
// first is saved if asked. Exits 0 for a frame that shows its subject, `EXIT_REFUSED` for one that does not.
fn int check(Options* options, Showroom* showroom, renderer::Renderer* renderer, orbit::Orbit* orbit, SdlWindow* window)
{
	int width, height;
	if (!sdl3::getWindowSizeInPixels(window, &width, &height) || width <= 0 || height <= 0)
	{
		io::eprintfn("SDL_GetWindowSizeInPixels failed: %s", (ZString)sdl3::getError());
		return 1;
	}
	camera::Camera camera = orbit.camera();
	float projected;
	float changed;
	@pool()
	{
		subject::Part[] parts = showroom.subject.select(options.selection);
		renderer.draw(&camera, &showroom.look, draws(showroom, parts, camera.eye.y > 0.0f), width, height);
		char[] drawn = renderer::read_frame(width, height);
		if (options.capture && !renderer::save_bmp(options.screenshot, width, height))
		{
			io::eprintfn("saving %s failed: %s", options.screenshot, (ZString)sdl3::getError());
			return 1;
		}
		renderer.draw(&camera, &showroom.look, draws(showroom, showroom.subject.select(NONE), camera.eye.y > 0.0f), width, height);
		char[] background = renderer::read_frame(width, height);
		changed = coverage::changed_share(drawn, background);
		frame::Vec3[] points = subject::corners(parts, showroom.model_bounds);
		projected = coverage::projected_share(camera.view_projection((float)width / (float)height), points, width, height);
	};
	bool accepted = coverage::shows_subject(changed, projected);
	io::printfn(
		"showroom check, %s parts: %.4f of the %dx%d frame changed from the ground and sky alone, at least %.2f and at most the parts' projection, %.4f: %s",
		options.selection,
		changed,
		width,
		height,
		coverage::FLOOR_SHARE,
		projected,
		accepted ? "shows the vehicle" : "REFUSED"
	);
	return accepted ? 0 : EXIT_REFUSED;
}
