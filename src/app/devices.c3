// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads the keyboard, the mouse and the gamepad through SDL3. This is the only file that touches a device; what it reads
// becomes `bindings::Readings`, or the `inspect_devices::State` the free camera's table reads, and the bindings make the
// command.
module darg::app::devices;

import darg::input::bindings;
import darg::input::inspect_devices;
import sdl3;
import std::math;

// A gamepad's axes run over the range of a short.
const float AXIS_RANGE = 32767.0f;

struct Devices
{
	SdlGamepad* pad;
	SdlWindow* window; // whose mouse the free camera captures while the view is turned
	inspect_devices::Presses went_down; // the presses since the last poll of the inspect devices
	float wheel; // notches turned since that poll
	inspect_devices::Drag dragged; // the motion made with the left button down since that poll
	bool pad_reset; // the pad's reset button went down since that poll
	bool pad_recentre; // the pad's right stick was clicked since that poll
}

// Notes a gamepad button's press, which like a key's is gone from the state by the next poll if it was let go. Only the pad
// the game reads counts: a second pad's button is nothing the car or the camera is told of.
fn void Devices.pad_pressed(&self, SdlGamepadButtonEvent* button)
{
	if (!self.pad) return;
	uint selected = (uint)sdl3::getGamepadID(self.pad);
	uint from = (uint)button.which;
	if (inspect_devices::counts_as_pad_press(button.button == (char)SdlGamepadButton.NORTH, from, selected)) self.pad_reset = true;
	if (inspect_devices::counts_as_pad_press(button.button == (char)SdlGamepadButton.RIGHT_STICK, from, selected)) self.pad_recentre = true;
}

// Notes a key's press, which the keyboard's state does not hold once the key is let go again before the next poll. A
// repeat of a key held down is not a press.
fn void Devices.pressed(&self, SdlKeyboardEvent* key)
{
	uint[inspect_devices::KEY_COUNT] codes;
	for (usz i = 0; i < inspect_devices::KEY_COUNT; i++) codes[i] = (uint)scancode(inspect_devices::Key::from_ordinal(i));
	self.went_down.note_event((uint)key.scancode, key.repeat, codes);
}

// Notes a mouse wheel event, which SDL delivers as an event and not as a state to read.
fn void Devices.turned(&self, SdlMouseWheelEvent* wheel) => self.wheel += wheel.y;

// Notes a mouse motion event: it drags the chase camera if the left button was down as it was made.
fn void Devices.moved(&self, SdlMouseMotionEvent* motion)
{
	self.dragged.note({ motion.xrel, motion.yrel }, (motion.state & SdlMouseButtonFlags.LMASK) != (SdlMouseButtonFlags)0);
}

// The scancode of each key the inspect devices name.
fn SdlScancode scancode(inspect_devices::Key key)
{
	switch (key)
	{
		case W:             return SdlScancode.W;
		case A:             return SdlScancode.A;
		case S:             return SdlScancode.S;
		case D:             return SdlScancode.D;
		case UP:            return SdlScancode.UP;
		case DOWN:          return SdlScancode.DOWN;
		case LEFT:          return SdlScancode.LEFT;
		case RIGHT:         return SdlScancode.RIGHT;
		case E:             return SdlScancode.E;
		case Q:             return SdlScancode.Q;
		case SPACE:         return SdlScancode.SPACE;
		case LEFT_CTRL:     return SdlScancode.LCTRL;
		case LEFT_SHIFT:    return SdlScancode.LSHIFT;
		case HOME:          return SdlScancode.HOME;
		case LEFT_BRACKET:  return SdlScancode.LEFTBRACKET;
		case RIGHT_BRACKET: return SdlScancode.RIGHTBRACKET;
		case T:             return SdlScancode.T;
		case TAB:           return SdlScancode.TAB;
		case R:             return SdlScancode.R;
		case F5:            return SdlScancode.F5;
		case C:             return SdlScancode.C;
		case F1:            return SdlScancode.F1;
	}
}

// Opens the first connected gamepad, if there is one. Called at start and whenever one is added or removed, so a pad
// pulled out mid-drive never leaves the car holding its last throttle.
fn void Devices.rescan(&self)
{
	if (self.pad)
	{
		sdl3::closeGamepad(self.pad);
		self.pad = null;
	}
	int count;
	SdlJoystickID* ids = sdl3::getGamepads(&count);
	if (!ids) return;
	if (count > 0) self.pad = sdl3::openGamepad(ids[0]);
	stdinc::free(ids);
}

fn void Devices.close(&self)
{
	// The mouse the free camera captured is let go: once it is no longer polled, nothing else would.
	if (self.window && sdl3::getWindowRelativeMouseMode(self.window)) (void)sdl3::setWindowRelativeMouseMode(self.window, false);
	if (self.pad) sdl3::closeGamepad(self.pad);
	self.pad = null;
}

// The keys and the pad. Keyboard: W or Up drives, S or Down brakes, A and D or Left and Right steer. Gamepad: the
// right trigger drives, the left brakes, the left stick steers.
fn bindings::Readings Devices.poll(&self)
{
	bool* keys = sdl3::getKeyboardState(null);
	bindings::Readings readings = {
		.forward = keys[(int)SdlScancode.W] || keys[(int)SdlScancode.UP],
		.back = keys[(int)SdlScancode.S] || keys[(int)SdlScancode.DOWN],
		.left = keys[(int)SdlScancode.A] || keys[(int)SdlScancode.LEFT],
		.right = keys[(int)SdlScancode.D] || keys[(int)SdlScancode.RIGHT],
	};
	if (self.pad)
	{
		readings.stick_x = axis(self.pad, SdlGamepadAxis.LEFTX);
		readings.accelerate = axis(self.pad, SdlGamepadAxis.RIGHT_TRIGGER);
		readings.brake = axis(self.pad, SdlGamepadAxis.LEFT_TRIGGER);
	}
	return readings;
}

// What the devices hold for the free camera and the view's switch (inspect_devices.c3 says which key is which). The right
// mouse button turns the view only while `inspecting`, and then the window takes the mouse, so its motion is not stopped by
// the window's edge; the mouse is let go as the button is, or as the view is left. Called every frame, so that what went
// down since the last one is known and the wheel's notches are taken.
fn inspect_devices::State Devices.poll_inspect(&self, bool inspecting)
{
	bool* down = sdl3::getKeyboardState(null);
	inspect_devices::State state = { .went_down = self.went_down };
	self.went_down = { };
	for (usz i = 0; i < inspect_devices::KEY_COUNT; i++) state.keys.down[i] = down[(int)scancode(inspect_devices::Key::from_ordinal(i))];
	float x, y;
	SdlMouseButtonFlags buttons = sdl3::getRelativeMouseState(&x, &y);
	bool looking = inspecting && ((uint)buttons & (uint)SdlMouseButtonFlags.RMASK) != 0;
	if (looking != sdl3::getWindowRelativeMouseMode(self.window)) (void)sdl3::setWindowRelativeMouseMode(self.window, looking);
	state.look_button = looking;
	state.drag = self.dragged.pixels;
	self.dragged = { };
	state.mouse_motion = { x, y };
	state.wheel = self.wheel;
	self.wheel = 0.0f;
	state.pad_reset = self.pad_reset;
	self.pad_reset = false;
	state.pad_recentre = self.pad_recentre;
	self.pad_recentre = false;
	if (self.pad)
	{
		state.pad_fast = sdl3::getGamepadButton(self.pad, SdlGamepadButton.RIGHT_SHOULDER);
		state.pad_handbrake = sdl3::getGamepadButton(self.pad, SdlGamepadButton.SOUTH);
		state.pad_move = { axis(self.pad, SdlGamepadAxis.LEFTX), axis(self.pad, SdlGamepadAxis.LEFTY) };
		state.pad_look = { axis(self.pad, SdlGamepadAxis.RIGHTX), axis(self.pad, SdlGamepadAxis.RIGHTY) };
		state.pad_raise = axis(self.pad, SdlGamepadAxis.RIGHT_TRIGGER);
		state.pad_lower = axis(self.pad, SdlGamepadAxis.LEFT_TRIGGER);
	}
	return state;
}

fn float axis(SdlGamepad* pad, SdlGamepadAxis axis) => math::clamp((float)sdl3::getGamepadAxis(pad, axis) / AXIS_RANGE, -1.0f, 1.0f);
