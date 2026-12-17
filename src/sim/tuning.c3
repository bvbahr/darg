// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The designer-facing numbers of the simulation (content/tuning.json), read whole by one loader that knows every
// key the file holds, as the pillars ask. What skelly says of the vehicle is read from skelly, and these are darg's own:
// how its joints hold, how its input feels, and where it starts.
module darg::sim::tuning;

import darg::sim::content;
import darg::sim::frame;
import std::core::dstring;

// The longest name a section holds, in characters.
const usz NAME_CAPACITY = content::KEY_CAPACITY;
// The fastest fixed step the simulation accepts: past it a frame could not hold a single step.
const int MAX_STEP_HZ = 1000;
// The most workers Box3D runs (B3_MAX_WORKERS in its constants.h): it clamps a world's worker count to 1 to this without
// a sign, so a count beyond it is refused here, and a test shows the bound is Box3D's.
const int MAX_WORKERS = 32;
// The most sub-steps a step may be given. Box3D's solver packs the index of each synchronisation it waits on into 16
// bits and takes three or more such stages of the constraint graph in every sub-step (solver.c, b3SolverStage_* and
// b3ExecuteMainStage), so beyond about 21,000 the indices wrap and a solve over several blocks can wait forever. No game
// needs a thousandth of that, and a limit this far from the wrap never has to be derived again.
const long MAX_SUB_STEPS = 1000;
// The most sides a tyre's cylinder hull has.
const int MAX_TYRE_SIDES = 32;

struct Name
{
	char[NAME_CAPACITY] chars;
	usz len;
}

fn String Name.str(&self) => (String)self.chars[:self.len];

// The steering joint's spring: how quickly and how hard it turns a wheel to the angle asked.
struct Steering
{
	float hertz;
	float damping_ratio;
	float max_torque;
}

struct Hold
{
	float hertz;
	float damping_ratio;
}

struct Vehicle
{
	Name blueprint; // a blueprint of skelly's registry
	Name start; // a start of the course
	float chassis_friction;
	int tyre_sides; // 0 for a sphere, else the sides of a cylinder hull
	Steering steering;
	Hold hold;
	float reverse_below; // m/s: below this forward speed the brake pedal drives backwards
}

// How the devices become commands (src/input/bindings.c3). A keyboard key is all or nothing, so its steer rises and
// returns at a rate, and less of the lock is reached the faster the car goes.
struct Input
{
	float stick_deadzone;
	float trigger_deadzone;
	float steer_seconds; // a held key turns from centre to full lock in this time
	float centre_seconds; // a released key returns from full lock to centre in this time
	float half_lock_speed; // m/s at which a held key reaches half the lock
}


struct Tuning
{
	int step_hz;
	frame::Vec3 gravity;
	int sub_steps; // Box3D's solver sub-steps in each fixed step
	int workers; // Box3D's worker threads
	Vehicle vehicle;
	Input input;
}

const String[] KEYS = { "step_hz", "gravity", "sub_steps", "workers", "vehicle", "input" };
const String[] VEHICLE_KEYS = { "blueprint", "start", "chassis_friction", "tyre_sides", "steering", "hold", "reverse_below" };
const String[] STEERING_KEYS = { "hertz", "damping_ratio", "max_torque" };
const String[] HOLD_KEYS = { "hertz", "damping_ratio" };
const String[] INPUT_KEYS = { "stick_deadzone", "trigger_deadzone", "steer_seconds", "centre_seconds", "half_lock_speed" };

const String DOCUMENT = "tuning";
// What a refusal of the override names, as the document's name names the base.
const String OVERRIDE_DOCUMENT = "tuning override";

// Validates `text` as the tuning document into `tuning`. False, with the reason in `refusal`, if any key is unknown,
// missing, given twice or out of range; `tuning` is then not to be used.
fn bool load(String text, Tuning* tuning, content::Refusal* refusal)
{
	return load_effective(text, null, null, mem, tuning, refusal);
}

// Validates `base` laid over by `over`, a partial tuning (D-XNEH4PPE6B2WOPZU), as the tuning document into `tuning`: `over`
// names members of the base and gives each a new value, and the tree they make is read by the loader above, so a value
// that is out of range is refused as the document's own would be. False, with the reason in `refusal`, if either text is
// not JSON, `over` names a key the base lacks or twice, or the merged document is refused; `tuning` is then not to be used.
fn bool load_over(String base, String over, Tuning* tuning, content::Refusal* refusal)
{
	return load_effective(base, &over, null, mem, tuning, refusal);
}

// As `load`, or as `load_over` when `over` is not null, and, when `json` is not null, the tuning that results (the base with
// the override laid over it, as the loader read it) as compact JSON in `json`, in `allocator`, which the caller frees: what a
// feel note records of the tuning in force. On a refusal `json` is left empty.
fn bool load_effective(String base, String* over, String* json, Allocator allocator, Tuning* tuning, content::Refusal* refusal)
{
	content::Reader reader = { .document = DOCUMENT, .refusal = refusal };
	content::Reader overriding = { .document = OVERRIDE_DOCUMENT, .refusal = refusal };
	refusal.len = 0;
	if (json) *json = { };
	@pool()
	{
		content::Node*? root = reader.parse(base);
		if (catch root) return false;
		content::Node* partial;
		if (over)
		{
			content::Node*? parsed = overriding.parse(*over);
			if (catch parsed) return false;
			partial = parsed;
		}
		if (catch reader.require_object(root)) return false;
		if (over)
		{
			if (catch overriding.require_object(partial)) return false;
			if (catch overriding.merge(root, partial, "")) return false;
		}
		if (catch read(&reader, root, tuning)) return false;
		if (json)
		{
			DString text = dstring::temp();
			root.write_json(&text);
			*json = text.str_view().copy(allocator);
		}
	};
	return true;
}

// Reads the tuning from the parsed document `root`.
fn void? read(content::Reader* reader, content::Node* root, Tuning* tuning)
{
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	long step_hz = reader.integer(root, "", "step_hz")!;
	if (step_hz < 1 || step_hz > MAX_STEP_HZ) return reader.refuse("step_hz must be from 1 to %d, got %d", MAX_STEP_HZ, step_hz)~;
	tuning.step_hz = (int)step_hz;
	tuning.gravity = reader.vector(root, "", "gravity")!;
	// Box3D clamps a sub-step count below 1 to 1 and a worker count to its range, so a run would differ from its settings
	// without a sign.
	tuning.sub_steps = (int)reader.whole(root, "", "sub_steps", 1, MAX_SUB_STEPS)!;
	tuning.workers = (int)reader.whole(root, "", "workers", 1, MAX_WORKERS)!;
	parse_vehicle(reader, reader.object(root, "", "vehicle")!, &tuning.vehicle)!;
	parse_input(reader, reader.object(root, "", "input")!, &tuning.input)!;
}

fn void? parse_vehicle(content::Reader* reader, content::Node* node, Vehicle* vehicle)
{
	String scope = "vehicle.";
	reader.only_keys(node, scope, VEHICLE_KEYS)!;
	long sides = reader.integer(node, scope, "tyre_sides")!;
	if (sides != 0 && (sides < 3 || sides > MAX_TYRE_SIDES))
	{
		return reader.refuse("%styre_sides must be 0 for a sphere or from 3 to %d, got %d", scope, MAX_TYRE_SIDES, sides)~;
	}
	vehicle.tyre_sides = (int)sides;
	vehicle.blueprint = name(reader, node, scope, "blueprint")!;
	vehicle.start = name(reader, node, scope, "start")!;
	vehicle.chassis_friction = reader.non_negative(node, scope, "chassis_friction")!;

	content::Node* steering = reader.object(node, scope, "steering")!;
	String steering_scope = "vehicle.steering.";
	reader.only_keys(steering, steering_scope, STEERING_KEYS)!;
	vehicle.steering.hertz = reader.positive(steering, steering_scope, "hertz")!;
	vehicle.steering.damping_ratio = reader.positive(steering, steering_scope, "damping_ratio")!;
	vehicle.steering.max_torque = reader.positive(steering, steering_scope, "max_torque")!;

	content::Node* hold = reader.object(node, scope, "hold")!;
	String hold_scope = "vehicle.hold.";
	reader.only_keys(hold, hold_scope, HOLD_KEYS)!;
	vehicle.hold.hertz = reader.positive(hold, hold_scope, "hertz")!;
	vehicle.hold.damping_ratio = reader.positive(hold, hold_scope, "damping_ratio")!;

	vehicle.reverse_below = reader.positive(node, scope, "reverse_below")!;
}

fn void? parse_input(content::Reader* reader, content::Node* node, Input* input)
{
	String scope = "input.";
	reader.only_keys(node, scope, INPUT_KEYS)!;
	input.stick_deadzone = reader.fraction(node, scope, "stick_deadzone")!;
	input.trigger_deadzone = reader.fraction(node, scope, "trigger_deadzone")!;
	input.steer_seconds = reader.positive(node, scope, "steer_seconds")!;
	input.centre_seconds = reader.positive(node, scope, "centre_seconds")!;
	input.half_lock_speed = reader.positive(node, scope, "half_lock_speed")!;
	// A released key returns faster than a held one turns; the steering assistance splits a frame at centre on that.
	if (input.centre_seconds >= input.steer_seconds) return reader.refuse("input.centre_seconds must be under input.steer_seconds")~;
}

fn Name? name(content::Reader* reader, content::Node* parent, String scope, String key)
{
	String text = reader.name(parent, scope, key)!;
	Name kept = { .len = text.len };
	kept.chars[:text.len] = text[..];
	return kept;
}
