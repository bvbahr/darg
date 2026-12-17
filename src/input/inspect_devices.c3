// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Which keys, buttons and sticks make each reading the free camera's bindings take (free_camera_bindings.c3), so that
// flying it is the same on any host that can name the devices. The app (src/app/devices.c3) reads the devices into a
// `State` and nothing else of them reaches here, so the table is tested without a window. The keys are Goose's: WASD or
// the arrows fly, E or Space rise and Q or Left Ctrl sink, Left Shift is fast, Home goes home, [ and ] jump between the
// starts, T rides with the next target, and the right mouse button turns the view; on a pad the left stick flies, the
// right stick looks, the triggers raise and lower and the right shoulder is fast.
module darg::input::inspect_devices;

import darg::input::free_camera_bindings;

// The keys the free camera and the view's switch use.
enum Key
{
	W,
	A,
	S,
	D,
	UP,
	DOWN,
	LEFT,
	RIGHT,
	E,
	Q,
	SPACE,
	LEFT_CTRL,
	LEFT_SHIFT,
	HOME,
	LEFT_BRACKET,
	RIGHT_BRACKET,
	T,
	TAB,
	R,
	F5,
}

const usz KEY_COUNT = Key::len;

struct Keys
{
	bool[KEY_COUNT] down;
}

fn bool Keys.held(&self, Key key) => self.down[key.ordinal];

// Whether either of two keys is held: every action has a letter and a second key beside it.
fn bool Keys.either(&self, Key a, Key b) => self.held(a) || self.held(b);

// How many times each key went down since the last poll, which the keyboard's state at the poll cannot say: a key pressed
// and let go between two polls is up at the second, and two presses are one down. The app adds each key-down event as SDL
// delivers it and hands the count over at the poll.
struct Presses
{
	uint[KEY_COUNT] count;
}

fn void Presses.add(&self, Key key) => self.count[key.ordinal]++;

// Notes one key-down event: `code` is the device's code of the key that went down, `codes` the device's code of each key by
// its ordinal. A repeat of a key held down is not a press, and a code no key has is nobody's. The app calls this with SDL's
// scancodes for each event it is delivered, so the step from an event to a press is held here, without a device.
fn void Presses.note_event(&self, uint code, bool repeat, uint[KEY_COUNT] codes)
{
	if (repeat) return;
	for (usz i = 0; i < KEY_COUNT; i++)
	{
		if (codes[i] == code) self.add(Key::from_ordinal(i));
	}
}

// What the devices held at one frame.
struct State
{
	Keys keys; // held at the poll, for the actions that last as long as the key
	Presses went_down; // the presses since the last poll, for the actions that happen once a press
	bool look_button; // the right mouse button
	float[<2>] mouse_motion; // pixels moved since the last frame, +x right, +y down the screen
	float wheel; // notches turned since the last frame, away from the player positive
	// The first pad, as sticks and triggers read, undeadened.
	bool pad_fast; // its right shoulder
	bool pad_reset; // its top face button went down since the last poll
	bool pad_handbrake; // its bottom face button is held
	float[<2>] pad_move; // left stick
	float[<2>] pad_look; // right stick
	float pad_raise; // right trigger
	float pad_lower; // left trigger
}

// How many times `key` went down since the last frame, however briefly each was held: the actions that happen once a
// press, as Tab's switch and the jumps to a start or home, read this and not `keys`.
fn uint State.presses(&self, Key key) => self.went_down.count[key.ordinal];

fn bool State.pressed(&self, Key key) => self.presses(key) > 0;

// Whether the car is to be put back at the start: R went down, or the pad's top face button did, since the last frame.
fn bool State.reset_pressed(&self) => self.pressed(R) || self.pad_reset;

// Whether a pad's button going down is the reset the game reads: the top face button (`north`) of the pad the game reads
// (`selected`, which no pad has the id 0 of), and not of another pad that is plugged in, whose axes and held buttons are
// not read either. `from` is the id of the pad the event came from.
fn bool counts_as_pad_reset(bool north, uint from, uint selected) => north && selected != 0 && from == selected;

// Whether the drive is to be rebuilt from the files: F5 went down since the last frame (D-D27DHMNKZT2EEBU4).
fn bool State.reload_pressed(&self) => self.pressed(F5);

// The driving handbrake is held: Space, which the free camera rises with, or the pad's bottom face button.
fn bool State.handbrake_held(&self) => self.keys.held(SPACE) || self.pad_handbrake;

// The readings the free camera's bindings take from `state`.
fn free_camera_bindings::Readings readings(State* state)
{
	Keys* keys = &state.keys;
	return {
		.forward = keys.either(W, UP),
		.back = keys.either(S, DOWN),
		.left = keys.either(A, LEFT),
		.right = keys.either(D, RIGHT),
		.up = keys.either(E, SPACE),
		.down = keys.either(Q, LEFT_CTRL),
		.fast = keys.held(LEFT_SHIFT) || state.pad_fast,
		.looking = state.look_button,
		.mouse_motion = state.mouse_motion,
		.wheel = state.wheel,
		.home = state.pressed(HOME),
		.previous_start = (int)state.presses(LEFT_BRACKET),
		.next_start = (int)state.presses(RIGHT_BRACKET),
		.follow = (int)state.presses(T),
		.move_stick = state.pad_move,
		.look_stick = state.pad_look,
		.raise = state.pad_raise,
		.lower = state.pad_lower,
	};
}
