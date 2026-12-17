// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed game: an SDL3 window with a GL context, a fixed-step simulation moved by commands, and a render loop
// that draws the course and the 4x4 on it at their poses interpolated between steps. It opens driving the 4x4 behind a
// follow camera; Tab switches to flying the free camera over the course and back. The vehicle's sources are read here, from
// the pinned cache, and its tuning from the content; the devices are read here and become commands before the simulation
// sees them; the simulation reads no device, window, clock or file.
module darg::app::main;

import darg::app::devices;
import darg::app::files;
import darg::app::gpu;
import darg::app::picture;
import darg::app::reload;
import darg::gl::context;
import darg::gl::renderer;
import darg::gl::screen_layer;
import darg::input::bindings;
import darg::input::chase_bindings;
import darg::input::free_camera_bindings;
import darg::input::inspect_devices;
import darg::input::script;
import darg::input::view_mode;
import darg::loop::carry;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::sim::frame;
import darg::ui::panel;
import darg::view::camera;
import darg::view::free_camera;
import darg::view::identity;
import darg::view::look;
import darg::view::overlay;
import darg::view::scene;
import darg::view::screen;
import sdl3;
import std::io;
import std::math;

const int WINDOW_WIDTH = 1280;
const int WINDOW_HEIGHT = 720;
const double NANOSECONDS = 1.0e9;
const uint IDLE_MILLISECONDS = 16;
const String USAGE = "usage: darg [--content DIR] [--tuning-override FILE] [--script FILE] [--overlay] [--frames N] [--screenshot FILE.bmp [--bare FILE.bmp]] [--demo]\n"
	"            [--commit ID] [--tree clean|dirty] [--content-tree ID]";

struct Options
{
	String content;
	// A partial tuning laid over the content's, read again at each reload; empty for none.
	String tuning_override;
	// Starts with the overlay shown; F1 shows or hides it.
	bool overlay;
	// 0 runs until the window is closed.
	uint frames;
	// Set by --screenshot, whose path is never empty: a requested capture that does not happen fails the run.
	bool capture;
	String screenshot;
	// Set by --bare: where the same frame is saved a second time, drawn from the same camera without the 4x4, so that what the
	// car alone changes of a frame can be told from the rest of it (mise-tasks/smoke).
	String bare;
	// Drives by itself, as a pressed key would, for a run where nobody holds a key (a capture under Xvfb, which has no
	// way to press one here).
	bool demo;
	// Drives by the commands of a script (content/scripts), played in whole frames in place of the devices; empty for none.
	String script;
	// What the game was built from, which `mise run drive` asks git and gives (--commit, --tree, --content-tree); a fact not
	// given reads `unknown` in the identity.
	identity::Build build;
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
		else if (args[i] == "--tuning-override" && more && args[i + 1].len > 0)
		{
			options.tuning_override = args[++i];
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
		else if (args[i] == "--script" && more && args[i + 1].len > 0)
		{
			options.script = args[++i];
		}
		else if (args[i] == "--commit" && more && identity::is_id(args[i + 1]))
		{
			options.build.commit = args[++i];
		}
		else if (args[i] == "--content-tree" && more && identity::is_id(args[i + 1]))
		{
			options.build.content_tree = args[++i];
		}
		else if (args[i] == "--tree" && more && !@catch(identity::tree_named(args[i + 1])))
		{
			options.build.tree = identity::tree_named(args[++i])!!;
		}
		else if (args[i] == "--overlay")
		{
			options.overlay = true;
		}
		else if (args[i] == "--screenshot" && more)
		{
			options.screenshot = args[++i];
			options.capture = true;
		}
		else if (args[i] == "--bare" && more)
		{
			options.bare = args[++i];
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
	if (options.bare.len > 0 && !options.capture)
	{
		io::eprintfn("--bare needs --screenshot\n%s", USAGE);
		return 2;
	}
	// Two sources of commands would fight over every frame.
	if (options.demo && options.script.len > 0)
	{
		io::eprintfn("--demo and --script both give the commands\n%s", USAGE);
		return 2;
	}
	// Everything but the picture is read and built before the window opens: sources the cache lacks stop the game with the task
	// that fetches them, and a course the world refuses (a start off the ground, a hull that is no solid) or a car that does not
	// stand on its start stops it as a bad tuning does.
	reload::Drive drive;
	content::Refusal refusal;
	if (!reload::stage(&drive, options.content, options.tuning_override, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer drive.free_staged();
	script::Script played;
	if (options.script.len > 0 && !files::read_script(options.script, &played, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	return play(&options, &drive, &played);
}

// Draws the overlay over the frame just drawn: the lines the simulation and `facts` give, laid out and drawn in the corner. True
// if it is drawn; false, after saying why on stderr, if the panel is refused, and the overlay is then left hidden.
fn bool draw_overlay(panel::Panel* panel, screen_layer::ScreenLayer* layer, sim::Sim* sim, overlay::Facts* facts, look::Overlay* look, int width, int height)
{
	@pool()
	{
		String[] lines = overlay::lines(sim, facts, (usz)look.columns);
		screen::Layer? composed = panel.compose(lines, look);
		if (catch err = composed)
		{
			io::eprintfn("the overlay is hidden: %s", err);
			return false;
		}
		layer.draw(&composed, width, height);
		return true;
	};
}

fn int play(Options* options, reload::Drive* drive, script::Script* played)
{
	content::Refusal refusal;
	tuning::Tuning* tuning = &drive.tuning;
	look::Look* look = &drive.look;
	course::Course* proving_ground = &drive.course;
	sim::Sim* sim = &drive.sim;
	context::Context context;
	defer context.close();
	if (catch err = context.open("darg", WINDOW_WIDTH, WINDOW_HEIGHT, { .gamepad = true }))
	{
		io::eprintfn("the window could not start: %s", err);
		return 1;
	}
	SdlWindow* window = context.window;

	renderer::Renderer renderer;
	defer renderer.free();
	if (catch err = renderer.init())
	{
		io::eprintfn("the renderer could not start: %s", err);
		return 1;
	}

	// The overlay: its font baked once, from the content's file, at the look's size, and the layer that draws what it makes.
	char[] font;
	if (!files::read_font(options.content, &font, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer free(font.ptr);
	panel::Panel overlay_panel;
	if (catch err = overlay_panel.init(font, look.overlay.font_pixels))
	{
		io::eprintfn("the overlay's font could not be baked: %s", err);
		return 1;
	}
	defer overlay_panel.free();
	screen_layer::ScreenLayer overlay_layer;
	defer overlay_layer.free();
	if (catch err = overlay_layer.init())
	{
		io::eprintfn("the overlay could not start: %s", err);
		return 1;
	}
	bool overlay_shown = options.overlay;
	// What the last reload said, which the overlay shows: the stderr line, kept.
	DString reload_said = dstring::new_with_capacity(mem, 512);
	defer reload_said.free();

	// What the course and the 4x4 look like, uploaded once and again at each reload (picture.c3).
	picture::Uploader uploader = gpu::uploader(&renderer);
	if (!drive.draw(&uploader, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer drive.picture.free(&uploader);
	@pool()
	{
		io::eprintfn("%s", drive.identity_block(&options.build));
	};

	devices::Devices devices = { .window = window };
	devices.rescan();
	defer devices.close();

	// A script is the only source of commands (D-ZAA42NSQAI672DDV): it gives every one the simulation gets, in whole frames of
	// its own length that the wall clock does not touch, and the reset, the reload and the driving devices do nothing. The view's
	// own controls stay live, as they change nothing simulated.
	bool scripted = options.script.len > 0;
	stepper::Stepper stepper = stepper::create(tuning.step_hz);
	stepper::Paced paced = stepper::paced(tuning.step_hz, scripted ? played.frame_hz : 1);
	carry::Carry carried;
	bindings::KeySteer key_steer;
	camera::Camera camera = camera::create(&look.camera, sim.body.current);
	free_camera::Camera free = free_camera::create(&look.free_camera, proving_ground);
	view_mode::Mode mode = view_mode::Mode.DRIVE;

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
				case SdlEventType.GAMEPAD_REMOVED:     devices.rescan();
				case SdlEventType.MOUSE_WHEEL:         devices.turned(&event.wheel);
				case SdlEventType.MOUSE_MOTION:        devices.moved(&event.motion);
				case SdlEventType.GAMEPAD_BUTTON_DOWN: devices.pad_pressed(&event.gbutton);
				case SdlEventType.KEY_DOWN:
					devices.pressed(&event.key);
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
		// A scripted frame is its own length, whatever the wall clock says, so that the view's easing repeats with the run.
		double frame_seconds = scripted ? 1.0 / played.frame_hz : (double)(now - last) / NANOSECONDS;
		last = now;

		// The devices are polled every frame, so that what was pressed since the last one is known in either mode.
		inspect_devices::State inspected = devices.poll_inspect(mode == view_mode::Mode.INSPECT);
		mode = mode.after(inspected.presses(inspect_devices::Key.TAB));
		if (inspected.overlay_pressed()) overlay_shown = !overlay_shown;
		if (inspected.reload_pressed() && !scripted)
		{
			bool taken = reload::reload(drive, options.content, options.tuning_override, &uploader, &refusal);
			// A reload taken prints the new drive's identity with its line; one refused prints only the refusal, and the identity
			// is the running drive's, as it was.
			@pool()
			{
				reload::Announcement announced = reload::announce(drive, &options.build, taken, &refusal);
				io::eprintfn("%s", announced.printed);
				reload_said.clear();
				reload_said.append(announced.said);
			};
			if (taken)
			{
				// The drive starts again as a new one: its rate, its launch, the course and the cameras are the new documents'. What
				// the reload took is not a frame of the drive's time.
				stepper = stepper::create(tuning.step_hz);
				carried = { };
				key_steer = { };
				camera = camera::create(&look.camera, sim.body.current);
				free = free_camera::create(&look.free_camera, proving_ground);
			}
			frame_seconds = 0.0;
			last = sdl3::getTicksNS();
		}
		command::Command command;
		if (scripted)
		{
			command = played.command_at(paced.frame);
		}
		else
		{
			bindings::Readings readings = options.demo ? demo_readings(frame, options.frames) : devices.poll();
			readings.handbrake = readings.handbrake || inspected.handbrake_held();
			readings.reset = inspected.reset_pressed();
			command = mode.drive(readings, &tuning.input, &key_steer, sim.speed(), (float)frame_seconds);
		}
		// A press waits here for a step if this frame has none, and reaches exactly one.
		carried.note(command);
		int steps = scripted ? paced.advance() : stepper.advance(frame_seconds);
		for (int i = 0; i < steps; i++) sim.step(carried.for_step(command, i));

		float alpha = scripted ? paced.alpha() : stepper.alpha();
		pose::Transform shown = sim.body.between(alpha);
		// The follow camera keeps easing behind the 4x4 whichever mode it is in, so that switching back finds it in place.
		camera.steer(mode.chase_command(chase_bindings::to_command(inspect_devices::chase_readings(&inspected), &look.camera, tuning.input.stick_deadzone, (float)frame_seconds)));
		camera.follow(shown, (float)frame_seconds);
		bool last_frame = options.frames > 0 && frame + 1 >= options.frames;
		@pool()
		{
			pose::Transform[] targets = mem::talloc_array(pose::Transform, sim.course.targets.len());
			foreach (i, &target : sim.course.targets) targets[i] = target.pose.between(alpha);
			free_camera::Command flying = free_camera_bindings::to_command(inspect_devices::readings(&inspected), &look.free_camera, &tuning.input, (float)frame_seconds);
			free.advance(mode.camera_command(flying), (float)frame_seconds, proving_ground, targets);
			scene::Draw[] draws = drive.picture.draws(sim, alpha);
			float aspect = (float)width / (float)height;
			bool inspecting = mode == view_mode::Mode.INSPECT;
			Matrix4f view_projection = inspecting ? free.view_projection(aspect) : camera.view_projection(aspect);
			float far = inspecting ? free.tuning.far : camera.tuning.far;
			frame::Vec3 frame_eye = inspecting ? free.position : camera.eye;
			renderer.draw_from(view_projection, frame_eye, far, look, draws, width, height);
			overlay::Facts facts = { .command = command, .content = options.content, .tuning_override = options.tuning_override, .reload = reload_said.str_view(), .build = options.build };
			if (overlay_shown) overlay_shown = draw_overlay(&overlay_panel, &overlay_layer, sim, &facts, &look.overlay, width, height);
			if (last_frame && options.capture)
			{
				if (!renderer::save_bmp(options.screenshot, width, height))
				{
					io::eprintfn("saving %s failed: %s", options.screenshot, (ZString)sdl3::getError());
					return 1;
				}
				captured = true;
				if (options.bare.len > 0)
				{
					// The same frame from the same camera and the same course, the 4x4 left out.
					scene::Draw[] bare = drive.picture.draws(sim, alpha, false);
					renderer.draw_from(view_projection, frame_eye, far, look, bare, width, height);
					if (overlay_shown) overlay_shown = draw_overlay(&overlay_panel, &overlay_layer, sim, &facts, &look.overlay, width, height);
					if (!renderer::save_bmp(options.bare, width, height))
					{
						io::eprintfn("saving %s failed: %s", options.bare, (ZString)sdl3::getError());
						return 1;
					}
				}
			}
		};
		frame++;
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
