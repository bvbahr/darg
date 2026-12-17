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
}

const usz KEY_COUNT = Key::len;

struct Keys
{
	bool[KEY_COUNT] down;
}

fn bool Keys.held(&self, Key key) => self.down[key.ordinal];

// Whether either of two keys is held: every action has a letter and a second key beside it.
fn bool Keys.either(&self, Key a, Key b) => self.held(a) || self.held(b);

// What the devices held at one frame.
struct State
{
	Keys keys; // held at the poll, for the actions that last as long as the key
	Keys went_down; // pressed at any time since the last poll, which a press and a release between two polls leaves up in `keys`
	bool look_button; // the right mouse button
	float[<2>] mouse_motion; // pixels moved since the last frame, +x right, +y down the screen
	float wheel; // notches turned since the last frame, away from the player positive
	// The first pad, as sticks and triggers read, undeadened.
	bool pad_fast; // its right shoulder
	float[<2>] pad_move; // left stick
	float[<2>] pad_look; // right stick
	float pad_raise; // right trigger
	float pad_lower; // left trigger
}

// Whether `key` went down since the last frame, however briefly it was held: the actions that happen once, as Tab's switch
// and the jumps to a start or home, read this and not `keys`.
fn bool State.pressed(&self, Key key) => self.went_down.held(key);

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
		.previous_start = state.pressed(LEFT_BRACKET),
		.next_start = state.pressed(RIGHT_BRACKET),
		.follow = state.pressed(T),
		.move_stick = state.pad_move,
		.look_stick = state.pad_look,
		.raise = state.pad_raise,
		.lower = state.pad_lower,
	};
}
