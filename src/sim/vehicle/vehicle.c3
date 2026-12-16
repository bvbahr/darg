// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How an assembled vehicle drives, read as skelly's drive spike reads a build (`carModel.ts`, `carModelOf`): which wheels
// steer, which leg of the drive turns each, what its brakes hold it with, the engine and gears behind them, and what the
// wheels hang from. Every value is skelly's: its parts' `vehicle` blocks and the blueprint's support and drive links in
// vehicles.json, and the assembly's places and boxes. A role follows the links and capabilities, never a part's name, so a
// blueprint that moves a wheel to another axle moves its role with it. What skelly keeps only in code is darg's tuning
// (vehicle_tuning.c3) (D-IY3CWO2YAVLHSFOH).
//
// Text goes in and values come out, as for the assembly: vehicles.json is given as text with the assembly it was read
// beside, and nothing is read from anywhere else.
module darg::sim::vehicle;

import darg::sim::assembly;
import darg::sim::content;
import darg::sim::mass;
import std::collections::list;
import std::math;

const sz NONE = -1;

// The output of a part with a final drive that goes to its own wheels (skelly's `OWN_WHEELS`).
const String OWN_WHEELS = "wheels";

// The keys of a part's `vehicle` block: those darg reads, then those it leaves to skelly's game on purpose (what a part drops
// and blocks, how it sounds and opens). Another key is refused, so a skelly pin that adds a rating is seen rather than
// dropped.
const String[] VEHICLE_KEYS = {
	"capabilities", "engine", "gearbox", "split", "coupled", "lowRange", "finalDrive", "brake", "tyre", "suspension", "antiRoll", "drops", "obstruction", "opening", "engineVoice", "tyreVoice"
};
const String[] DRIVE_KEYS = { "from", "output" };
const String[] BRAKE_KEYS = { "torqueNewtonMetres", "handbrakeNewtonMetres" };
const String[] TYRE_KEYS = { "longitudinal", "lateral" };
const String[] GRIP_KEYS = { "friction", "peakSlip", "relaxationMetres" };
const String[] ENGINE_KEYS = { "idleRevs", "redlineRevs", "torqueCurve", "brakingNm", "startSimSeconds", "fuel" };
const String[] MANUAL_KEYS = { "shift", "ratios", "reverseRatio", "shiftSimSeconds", "slipSimSeconds" };
const String[] AUTOMATIC_KEYS = { "shift", "ratios", "reverseRatio", "shiftMargin" };
const String[] SOLID_KEYS = { "kind", "articulationMetres", "springTrackMetres" };
const String[] BOGIE_KEYS = { "kind", "articulationMetres", "pivot" };
const String[] ANTI_ROLL_KEYS = { "stiffnessNewtonsPerMetre", "dampingNewtonSimSecondsPerMetre" };

// How far a split's shares may sum from 1, as JSON decimals sum in floating point.
const double SPLIT_TOLERANCE = 0.000001;
// The most elements an array of a part's ratings may hold: far beyond any part, so that a count is only ever a bound on what is read.
const usz ARRAY_MOST = 1024;
// How far from the origin a road wheel may stand, in metres: far beyond any vehicle, so that the sums and squares of wheel
// places the beams and the load shares make stay within float.
const float EXTENT_MOST = 100000.0f;
// How far apart, in metres, a vehicle's wheels must stand along x and along z for the load shares' lever rule: a wheelbase
// or track under a tenth of a metre is no vehicle's, and a spread that small is mostly rounding in float.
const double LEAST_SPAN = 0.1;
// How far the load shares, as the floats handed back, may sum from 1: each share rounds by up to half a float ulp of 1
// (3e-8), so a handful of wheels stray by some 1e-7 and a thousandth of that is the room left to spare.
const double SHARE_SUM_TOLERANCE = 0.000001;
// How much of a support cycle a refusal spells out: the refusal's message is of a fixed length.
const usz CYCLE_SHOWN = 160;

// A run of `count` elements of a list, from `first`.
struct Span
{
	sz first;
	sz count;
}

// How a tyre grips along one axis: friction as a multiple of load at the peak slip, reached over the relaxation length
// (metres).
struct Grip
{
	float friction;
	float peak_slip;
	float relaxation;
}

struct Tyre
{
	Grip longitudinal;
	Grip lateral;
}

// The most torque a wheel's brakes hold it back with, in N m: with the pedal down, and with the handbrake on (0 where no
// handbrake reaches it).
struct Brake
{
	float pedal;
	float handbrake;
}

struct Wheel
{
	sz fitting; // into the assembly's fittings
	float[<3>] axle;
	float radius; // rolling radius, m
	float width; // m
	float mass; // kg
	Tyre tyre;
	bool steered;
	sz leg; // the leg of the drive that turns it, or NONE
	sz hanger; // the suspension it hangs from, or NONE
	sz claims; // the parts with a suspension or an anti-roll bar that carry it
	Brake brake;
}

// A part with a final drive that the engine's drive reaches, and its share of the gearbox's output torque.
struct Leg
{
	sz fitting;
	float share;
	float final_drive;
}

// One output of a part that turns its outputs together: the legs behind it, in `Vehicle.coupled_legs`. The outputs of one
// coupling turn together.
struct Output
{
	sz coupling;
	Span legs;
}

struct Engine
{
	float idle; // rpm
	float redline; // rpm
	float braking; // N m at the redline with the throttle shut, none at idle
	float start_seconds;
	assembly::Text fuel;
	Span curve; // torque points (rpm, N m), revs rising, in `Vehicle.curve`
}

enum Shift
{
	MANUAL,
	AUTOMATIC,
}

// A gearbox: a manual one has `shift_seconds` and `slip_seconds`, an automatic one its `margin`; the others are 0.
struct Gearbox
{
	Span ratios; // the forward gears, falling, in `Vehicle.ratios`
	float reverse;
	Shift shift;
	float shift_seconds;
	float slip_seconds;
	float margin;
}

enum SuspensionKind
{
	SOLID,
	BOGIE,
}

// A part's suspension: a solid axle has its `spring_track`, a bogie its `pivot`; the other is 0.
struct Suspension
{
	SuspensionKind kind;
	float articulation;
	float spring_track;
	float[<3>] pivot;
}

// A part's suspension; the wheels resting on it hang from it.
struct Hanger
{
	sz fitting;
	Suspension suspension;
}

// Two wheels a hanger's beam joins, as skelly's suspensionOf (vehicleSuspension.ts) lays it: a solid axle's far (+x) and near
// wheel, or one side of a bogie's front and back wheel. The beam turns about `pivot`; each end sits `offsets` from it along
// `along` (0, x across, for an axle; 2, z along, for a bogie), the first end's positive. `twist_share` is the share of the
// roll stiffness its springs give against springs at the wheels: their spacing over the track, squared, for an axle; none for
// a bogie, which turns freely.
struct Beam
{
	sz hanger;
	sz[2] ends;
	sz along;
	float[<3>] pivot;
	float[<2>] offsets;
	float articulation;
	float twist_share;
}

// A part's anti-roll bar across the wheels it carries: N/m and N s/m.
struct Bar
{
	sz fitting;
	float stiffness;
	float damping;
}

// How a vehicle drives. Its lists are in the allocator `read` was given.
struct Vehicle
{
	List{Wheel} wheels;
	Engine engine;
	Gearbox gearbox;
	float low_range; // what the low range gears every leg down by; 1 with no part that has one
	List{Leg} legs;
	List{Output} outputs; // the couplings' outputs, each coupling's together
	List{sz} coupled_legs;
	List{Hanger} hangers;
	List{Bar} bars;
	List{float[<2>]} curve; // the engine's torque points
	List{float} ratios; // the gearbox's forward ratios, falling
}

// Returns what `read` allocated.
fn void Vehicle.free(&self)
{
	self.wheels.free();
	self.legs.free();
	self.outputs.free();
	self.coupled_legs.free();
	self.hangers.free();
	self.bars.free();
	self.curve.free();
	self.ratios.free();
	*self = { };
}

// This vehicle's lists, held again in `allocator`.
fn Vehicle Vehicle.held(&self, Allocator allocator)
{
	Vehicle held = { .engine = self.engine, .gearbox = self.gearbox, .low_range = self.low_range };
	held.wheels.init_with_array(allocator, self.wheels.array_view());
	held.legs.init_with_array(allocator, self.legs.array_view());
	held.outputs.init_with_array(allocator, self.outputs.array_view());
	held.coupled_legs.init_with_array(allocator, self.coupled_legs.array_view());
	held.hangers.init_with_array(allocator, self.hangers.array_view());
	held.bars.init_with_array(allocator, self.bars.array_view());
	held.curve.init_with_array(allocator, self.curve.array_view());
	held.ratios.init_with_array(allocator, self.ratios.array_view());
	return held;
}

// Reads how the vehicle of `assembly` drives from skelly's registry `vehicles` (vehicles.json, as text) into `vehicle`, in
// `allocator`. False, with the reason in `refusal` naming the document and the field it refuses, leaves `vehicle` as it was
// and allocates nothing that stays: the vehicle is read aside and only copied into `allocator`, whole, once it has been read.
fn bool read(Allocator allocator, assembly::Assembly* assembly, String vehicles, Vehicle* vehicle, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		Vehicle? staged = stage(assembly, vehicles, refusal);
		if (catch staged) return false;
		*vehicle = staged.held(allocator);
	};
	return true;
}

// How far the vehicle's frame must rise for it to stand on level ground at y = 0: until its lowest road wheel touches.
fn float Vehicle.standing_height(&self)
{
	float lowest = math::FLOAT_MAX;
	foreach (&wheel : self.wheels) lowest = math::min(lowest, wheel.axle.y - wheel.radius);
	return -lowest;
}

// Each road wheel's share of the weight of a body with its centre of mass at `centre`, standing on level ground, by skelly's
// lever rule (`vehicleWeight.ts`, `staticLoadShares`): even, then tilted along x and along z until the shares balance on the
// centre, and none below `least`. Every road wheel darg rolls stands, so none is left out as skelly leaves out a track's
// hanging ones. The shares are in `allocator`, a share for each wheel.
//
// The rule divides by how far the wheels spread, so wheels that barely spread would turn a rounding error into a lever.
// Wheels must span `LEAST_SPAN` along x and along z, and the sums are made in double. Whatever the centre, the shares are
// then checked before they are handed over: each finite and within [0, 1], and together 1. False, with the reason in
// `refusal`, hands over nothing.
fn bool Vehicle.static_load_shares(&self, Allocator allocator, float[<3>] centre, float least, List{float}* out, content::Refusal* refusal)
{
	if (!(math::is_finite(centre.x) && math::is_finite(centre.z) && math::is_finite(least) && least >= 0.0f && least < 1.0f))
	{
		(void)refusal.refuse("the load shares need a finite centre and a least share from 0 up to but not including 1, got (%g, %g) and %g", (double)centre.x, (double)centre.z, (double)least);
		return false;
	}
	double n = (double)self.wheels.len();
	double[<3>] mean = { };
	double[<3>] low = { math::DOUBLE_MAX, 0.0, math::DOUBLE_MAX };
	double[<3>] high = { -math::DOUBLE_MAX, 0.0, -math::DOUBLE_MAX };
	foreach (&wheel : self.wheels)
	{
		double[<3>] axle = { wheel.axle.x, wheel.axle.y, wheel.axle.z };
		mean += axle / n;
		low = { math::min(low.x, axle.x), 0.0, math::min(low.z, axle.z) };
		high = { math::max(high.x, axle.x), 0.0, math::max(high.z, axle.z) };
	}
	if (!(high.x - low.x >= LEAST_SPAN && high.z - low.z >= LEAST_SPAN))
	{
		(void)refusal.refuse("the wheels must span at least %g m along x and along z for their load shares, spanning %g and %g", LEAST_SPAN, high.x - low.x, high.z - low.z);
		return false;
	}
	double[<3>] spread = { };
	foreach (&wheel : self.wheels)
	{
		double[<3>] d = { wheel.axle.x - mean.x, 0.0, wheel.axle.z - mean.z };
		spread += d * d;
	}
	double lever_x = ((double)centre.x - mean.x) / spread.x;
	double lever_z = ((double)centre.z - mean.z) / spread.z;
	List{double} weights;
	weights.tinit();
	double total = 0.0;
	foreach (&wheel : self.wheels)
	{
		double weight = math::max((double)least, 1.0 / n + lever_x * (wheel.axle.x - mean.x) + lever_z * (wheel.axle.z - mean.z));
		weights.push(weight);
		total += weight;
	}
	if (!(math::is_finite(total) && total > 0.0))
	{
		(void)refusal.refuse("the wheels' load shares do not add up to a weight, got %g", total);
		return false;
	}
	double sum = 0.0;
	foreach (&weight : weights)
	{
		*weight /= total;
		if (!(math::is_finite(*weight) && *weight >= 0.0 && *weight <= 1.0))
		{
			(void)refusal.refuse("a wheel's load share must be finite and within 0 to 1, got %g", *weight);
			return false;
		}
		sum += (double)(float)*weight;
	}
	if (!(math::abs(sum - 1.0) < SHARE_SUM_TOLERANCE))
	{
		(void)refusal.refuse("the wheels' load shares must sum to 1, got %g", sum);
		return false;
	}
	out.init(allocator);
	foreach (weight : weights) out.push((float)weight);
	return true;
}

// The beams the hangers make of the road wheels, by skelly's suspensionOf, in `allocator`. A hanger that carries the wrong
// wheels makes none, and its wheels hang on their own springs, as skelly leaves them; the parts riding a beam are not read, as
// darg's chassis is one rigid body. A wheel that more than one part with a suspension or an anti-roll bar carries is coupled
// by none of them, as skelly will not choose between them.
fn List{Beam} Vehicle.beams(&self, Allocator allocator)
{
	List{Beam} out;
	out.init(allocator);
	@pool()
	{
		foreach (h, &hanger : self.hangers)
		{
			List{sz} carried;
			carried.tinit();
			foreach (k, &wheel : self.wheels)
			{
				if (wheel.hanger == h && wheel.claims == 1) carried.push(k);
			}
			switch (hanger.suspension.kind)
			{
				case SOLID:
					if (carried.len() != 2) break;
					bool first_far = self.wheels[carried[0]].axle.x > self.wheels[carried[1]].axle.x;
					sz far = first_far ? carried[0] : carried[1];
					sz near = first_far ? carried[1] : carried[0];
					float[<3>] left = self.wheels[far].axle;
					float[<3>] right = self.wheels[near].axle;
					float track = left.x - right.x;
					if (!(left.x > 0.0f && right.x < 0.0f && hanger.suspension.spring_track <= track)) break;
					float spacing = hanger.suspension.spring_track / track;
					Beam beam = self.beam_of(h, { far, near }, 0, (left + right) / 2.0f, hanger.suspension.articulation, spacing * spacing);
					if (beam.offsets.x > 0.0f && beam.offsets.y < 0.0f) out.push(beam);
				case BOGIE:
					float[<3>] pivot = hanger.suspension.pivot;
					bool centred;
					foreach (k : carried) centred = centred || self.wheels[k].axle.x == pivot.x;
					if (centred) break;
					float[2] sides = { 1.0f, -1.0f };
					foreach (side : sides)
					{
						sz front = NONE;
						sz back = NONE;
						usz count;
						foreach (k : carried)
						{
							if (!((self.wheels[k].axle.x - pivot.x) * side > 0.0f)) continue;
							count++;
							if (front == NONE || self.wheels[k].axle.z > self.wheels[front].axle.z) front = k;
							if (back == NONE || self.wheels[k].axle.z < self.wheels[back].axle.z) back = k;
						}
						if (count != 2) continue;
						Beam beam = self.beam_of(h, { front, back }, 2, pivot, hanger.suspension.articulation, 0.0f);
						if (beam.offsets.x > 0.0f && beam.offsets.y < 0.0f) out.push(beam);
					}
			}
		}
	};
	return out;
}

fn Beam Vehicle.beam_of(&self, sz hanger, sz[2] ends, sz along, float[<3>] pivot, float articulation, float twist_share)
{
	return {
		.hanger = hanger,
		.ends = ends,
		.along = along,
		.pivot = pivot,
		.offsets = { self.wheels[ends[0]].axle[along] - pivot[along], self.wheels[ends[1]].axle[along] - pivot[along] },
		.articulation = articulation,
		.twist_share = twist_share,
	};
}

// --- reading skelly's registry --------------------------------------------------------------------------------------

// A fitting's links and its part's ratings, as read; a rating that is positive by skelly's schema is 0 where the part has none.
struct Part
{
	Span supports; // the fittings it rests on, in `Parts.supports`
	sz from; // the fitting its drive comes from, or NONE
	assembly::Text output; // the output of `from` it takes, or empty
	bool steered; // carries the `steered` capability
	bool wheel; // carries the `wheel` capability
	sz engine; // in `Parts.engines`, or NONE
	sz gearbox; // in `Parts.gearboxes`, or NONE
	float final_drive;
	Span split; // the outputs it divides the drive between, in `Parts.splits`
	bool coupled;
	float low_range;
	Brake brake;
	Tyre tyre;
	bool has_tyre;
}

struct Share
{
	assembly::Text output;
	float share;
}

// What reading the parts holds while it is read: each part, and the lists the parts' spans are into.
struct Parts
{
	List{Part} parts;
	List{sz} supports;
	List{Share} splits;
	List{Engine} engines;
	List{Gearbox} gearboxes;
	List{float[<2>]} curve;
	List{float} ratios;
}

// What reading the vehicle holds while it is read: the registry's parsed nodes and what has been built so far.
struct Reading
{
	content::Reader vehicles;
	assembly::Assembly* assembly;
	content::Node* items;
	content::Node* blueprint_fittings;
	String scope; // the blueprint's, "vehicleBlueprints[<id>]."
	Vehicle v;
	Parts p;
}

fn Vehicle? stage(assembly::Assembly* assembly, String vehicles, content::Refusal* refusal)
{
	Reading r = { .vehicles = { assembly::VEHICLES, refusal }, .assembly = assembly };
	r.v.wheels.tinit();
	r.v.legs.tinit();
	r.v.outputs.tinit();
	r.v.coupled_legs.tinit();
	r.v.hangers.tinit();
	r.v.bars.tinit();
	r.v.curve.tinit();
	r.v.ratios.tinit();
	r.v.low_range = 1.0f;
	r.p.parts.tinit();
	r.p.supports.tinit();
	r.p.splits.tinit();
	r.p.engines.tinit();
	r.p.gearboxes.tinit();
	r.p.curve.tinit();
	r.p.ratios.tinit();

	content::Node* registry = r.vehicles.parse(vehicles)!;
	r.vehicles.require_object(registry)!;
	r.vehicles.unique_keys(registry, "")!;
	r.items = r.array(registry, "", "items")!;
	String id = assembly.vehicle.str();
	content::Node* blueprint = assembly::by_id(&r.vehicles, r.array(registry, "", "vehicleBlueprints")!, "vehicleBlueprints", id, "the vehicle names")!;
	r.scope = string::tformat("vehicleBlueprints[%s].", id);
	r.vehicles.only_keys(blueprint, r.scope, assembly::BLUEPRINT_KEYS)!;
	r.blueprint_fittings = r.array(blueprint, r.scope, "fittings")!;

	for (sz i = 0; i < assembly.fittings.len(); i++) r.p.parts.push(r.part(i)!);
	r.supports_end()!;
	r.admit()!;
	r.plan()!;
	r.roll()!;
	return r.v;
}

fn content::Node*? Reading.array(&self, content::Node* parent, String scope, String key)
{
	return self.vehicles.array(parent, scope, key, 0, ARRAY_MOST);
}

// The lookups of ids, names, texts and flags are the assembly's (`assembly::by_id`, `name_of`, `text_of_member`, `flag_of`),
// so that the two read the registry alike.

// The number a node holds, which `scope` and `key` name in a message.
fn float? Reading.number_of(&self, content::Node* node, String scope, String key)
{
	if (node.kind != content::Kind.NUMBER) return self.vehicles.refuse("%s%s must be a number", scope, key)~;
	return self.vehicles.narrowed(self.vehicles.held(node, scope, key)!, scope, key);
}

// The index of the assembly's fitting `id`, or a refusal saying `missing`.
fn sz? Reading.index_of(&self, String id, String missing)
{
	foreach (i, &fitting : self.assembly.fittings)
	{
		if (fitting.id.str() == id) return (sz)i;
	}
	return self.vehicles.refuse("%s", missing)~;
}

// --- each part's links and ratings ---------------------------------------------------------------------------------

fn Part? Reading.part(&self, sz i)
{
	assembly::Fitting* f = &self.assembly.fittings[i];
	String id = f.id.str();
	content::Node* fitting = assembly::by_id(&self.vehicles, self.blueprint_fittings, string::tformat("%sfittings", self.scope), id, "the assembly fits")!;
	String scope = string::tformat("%sfittings[%s].", self.scope, id);
	self.vehicles.only_keys(fitting, scope, assembly::FITTING_KEYS)!;
	Part result = { .supports = { self.p.supports.len(), 0 }, .from = NONE, .engine = NONE, .gearbox = NONE, .split = { self.p.splits.len(), 0 } };

	if (self.vehicles.has(fitting, "supportedBy"))
	{
		foreach (support : self.array(fitting, scope, "supportedBy")!.items)
		{
			if (support.kind != content::Kind.TEXT) return self.vehicles.refuse("%ssupportedBy must hold fitting ids", scope)~;
			self.p.supports.push(self.index_of(support.text, string::tformat("%ssupportedBy names %s, which is no fitting", scope, content::shorten(support.text)))!);
		}
		result.supports.count = self.p.supports.len() - result.supports.first;
	}
	if (self.vehicles.has(fitting, "drive"))
	{
		content::Node* drive = self.vehicles.object(fitting, scope, "drive")!;
		String drive_scope = string::tformat("%sdrive.", scope);
		self.vehicles.only_keys(drive, drive_scope, DRIVE_KEYS)!;
		String from = assembly::text_of_member(&self.vehicles, drive, drive_scope, "from")!;
		String missing = string::tformat("%sfrom names %s, which is no other fitting", drive_scope, content::shorten(from));
		result.from = self.index_of(from, missing)!;
		if (result.from == i) return self.vehicles.refuse("%s", missing)~;
		if (self.vehicles.has(drive, "output")) result.output = assembly::text_of(assembly::name_of(&self.vehicles, drive, drive_scope, "output")!);
	}

	content::Node* item = assembly::by_id(&self.vehicles, self.items, "items", f.part.str(), string::tformat("%spart names", scope))!;
	self.vehicles.unique_keys(item, string::tformat("items[%s].", f.part.str()))!;
	if (!self.vehicles.has(item, "vehicle")) return result;
	String at = string::tformat("items[%s].vehicle.", f.part.str());
	content::Node* ratings = self.vehicles.object(item, string::tformat("items[%s].", f.part.str()), "vehicle")!;
	self.vehicles.only_keys(ratings, at, VEHICLE_KEYS)!;
	foreach (capability : self.array(ratings, at, "capabilities")!.items)
	{
		if (capability.kind != content::Kind.TEXT) return self.vehicles.refuse("%scapabilities must hold names", at)~;
		if (capability.text == "track") return self.vehicles.refuse("%scapabilities names track, which darg does not run", at)~;
		if (capability.text == "steered") result.steered = true;
		if (capability.text == "wheel") result.wheel = true;
	}
	if (self.vehicles.has(ratings, "engine"))
	{
		result.engine = self.p.engines.len();
		Engine engine = self.engine(self.vehicles.object(ratings, at, "engine")!, string::tformat("%sengine.", at))!;
		self.p.engines.push(engine);
	}
	if (self.vehicles.has(ratings, "gearbox"))
	{
		result.gearbox = self.p.gearboxes.len();
		Gearbox gearbox = self.gearbox(self.vehicles.object(ratings, at, "gearbox")!, string::tformat("%sgearbox.", at))!;
		self.p.gearboxes.push(gearbox);
	}
	if (self.vehicles.has(ratings, "split")) result.split = self.split(self.vehicles.object(ratings, at, "split")!, string::tformat("%ssplit.", at))!;
	result.coupled = assembly::flag_of(&self.vehicles, ratings, at, "coupled")!;
	if (self.vehicles.has(ratings, "lowRange")) result.low_range = self.vehicles.positive(ratings, at, "lowRange")!;
	if (self.vehicles.has(ratings, "finalDrive")) result.final_drive = self.vehicles.positive(ratings, at, "finalDrive")!;
	if (self.vehicles.has(ratings, "brake"))
	{
		content::Node* brake = self.vehicles.object(ratings, at, "brake")!;
		String brake_scope = string::tformat("%sbrake.", at);
		self.vehicles.only_keys(brake, brake_scope, BRAKE_KEYS)!;
		result.brake.pedal = self.vehicles.positive(brake, brake_scope, "torqueNewtonMetres")!;
		if (self.vehicles.has(brake, "handbrakeNewtonMetres")) result.brake.handbrake = self.vehicles.positive(brake, brake_scope, "handbrakeNewtonMetres")!;
	}
	if (self.vehicles.has(ratings, "tyre"))
	{
		content::Node* tyre = self.vehicles.object(ratings, at, "tyre")!;
		String tyre_scope = string::tformat("%styre.", at);
		self.vehicles.only_keys(tyre, tyre_scope, TYRE_KEYS)!;
		result.tyre = { .longitudinal = self.grip(tyre, tyre_scope, "longitudinal")!, .lateral = self.grip(tyre, tyre_scope, "lateral")! };
		result.has_tyre = true;
	}
	if (self.vehicles.has(ratings, "suspension"))
	{
		self.v.hangers.push({ .fitting = i, .suspension = self.suspension(self.vehicles.object(ratings, at, "suspension")!, string::tformat("%ssuspension.", at))! });
	}
	if (self.vehicles.has(ratings, "antiRoll"))
	{
		content::Node* bar = self.vehicles.object(ratings, at, "antiRoll")!;
		String bar_scope = string::tformat("%santiRoll.", at);
		self.vehicles.only_keys(bar, bar_scope, ANTI_ROLL_KEYS)!;
		self.v.bars.push(
			{ .fitting = i, .stiffness = self.vehicles.positive(bar, bar_scope, "stiffnessNewtonsPerMetre")!, .damping = self.vehicles.positive(bar, bar_scope, "dampingNewtonSimSecondsPerMetre")! }
		);
	}
	return result;
}

fn Engine? Reading.engine(&self, content::Node* e, String scope)
{
	self.vehicles.only_keys(e, scope, ENGINE_KEYS)!;
	Engine result = {
		.idle = self.vehicles.positive(e, scope, "idleRevs")!,
		.redline = self.vehicles.positive(e, scope, "redlineRevs")!,
		.braking = self.vehicles.non_negative(e, scope, "brakingNm")!,
		.start_seconds = self.vehicles.positive(e, scope, "startSimSeconds")!,
		.fuel = assembly::text_of(self.vehicles.name(e, scope, "fuel")!),
		.curve = { self.p.curve.len(), 0 },
	};
	if (!(result.idle < result.redline)) return self.vehicles.refuse("%sidleRevs must be below redlineRevs", scope)~;
	foreach (point : self.array(e, scope, "torqueCurve")!.items)
	{
		String point_name = string::tformat("torqueCurve[%d]", result.curve.count);
		float[2] revs_torque;
		self.vehicles.numbers_of(point, scope, point_name, &revs_torque)!;
		if (!(revs_torque[0] > 0.0f && revs_torque[1] >= 0.0f)) return self.vehicles.refuse("%s%s must be revs above 0 and a torque not below 0", scope, point_name)~;
		if (result.curve.count > 0 && !(revs_torque[0] > self.p.curve[self.p.curve.len() - 1].x)) return self.vehicles.refuse("%s%s: revs must rise", scope, point_name)~;
		self.p.curve.push({ revs_torque[0], revs_torque[1] });
		result.curve.count++;
	}
	if (result.curve.count < 2) return self.vehicles.refuse("%storqueCurve needs at least two points", scope)~;
	if (!(self.p.curve[result.curve.first].x <= result.idle && self.p.curve[self.p.curve.len() - 1].x >= result.redline))
	{
		return self.vehicles.refuse("%storqueCurve must span idleRevs to redlineRevs", scope)~;
	}
	return result;
}

fn Gearbox? Reading.gearbox(&self, content::Node* g, String scope)
{
	String shift = assembly::text_of_member(&self.vehicles, g, scope, "shift")!;
	Gearbox result = { .ratios = { self.p.ratios.len(), 0 } };
	if (shift == "manual")
	{
		self.vehicles.only_keys(g, scope, MANUAL_KEYS)!;
		result.shift = MANUAL;
		result.shift_seconds = self.vehicles.non_negative(g, scope, "shiftSimSeconds")!;
		result.slip_seconds = self.vehicles.positive(g, scope, "slipSimSeconds")!;
	}
	else if (shift == "automatic")
	{
		self.vehicles.only_keys(g, scope, AUTOMATIC_KEYS)!;
		result.shift = AUTOMATIC;
		result.margin = self.vehicles.non_negative(g, scope, "shiftMargin")!;
	}
	else
	{
		return self.vehicles.refuse("%sshift must be manual or automatic", scope)~;
	}
	result.reverse = self.vehicles.positive(g, scope, "reverseRatio")!;
	foreach (r : self.array(g, scope, "ratios")!.items)
	{
		String ratio_name = string::tformat("ratios[%d]", result.ratios.count);
		float ratio = self.number_of(r, scope, ratio_name)!;
		if (!(ratio > 0.0f)) return self.vehicles.refuse("%s%s must be greater than 0", scope, ratio_name)~;
		if (result.ratios.count > 0 && !(ratio < self.p.ratios[self.p.ratios.len() - 1])) return self.vehicles.refuse("%s%s: ratios must fall", scope, ratio_name)~;
		self.p.ratios.push(ratio);
		result.ratios.count++;
	}
	if (result.ratios.count == 0) return self.vehicles.refuse("%sratios needs at least one gear", scope)~;
	return result;
}

// The outputs a part divides the drive between, and the share of each.
fn Span? Reading.split(&self, content::Node* s, String scope)
{
	Span result = { self.p.splits.len(), 0 };
	String name = scope[:scope.len - 1];
	self.vehicles.unique_keys(s, scope)!;
	double sum;
	foreach (output : s.members)
	{
		if (output.key.len == 0 || output.key.len > content::KEY_CAPACITY) return self.vehicles.refuse("%san output name must be 1 to %d characters", scope, content::KEY_CAPACITY)~;
		self.p.splits.push({ .output = assembly::text_of(output.key), .share = self.vehicles.share(s, scope, output.key)! });
		sum += self.vehicles.wide(s, scope, output.key)!;
	}
	result.count = self.p.splits.len() - result.first;
	if (result.count < 2) return self.vehicles.refuse("%s needs at least two outputs", name)~;
	if (!(math::abs(sum - 1.0) < SPLIT_TOLERANCE)) return self.vehicles.refuse("%s: the shares must sum to 1", name)~;
	return result;
}

fn Grip? Reading.grip(&self, content::Node* tyre, String scope, String axis)
{
	content::Node* g = self.vehicles.object(tyre, scope, axis)!;
	String at = string::tformat("%s%s.", scope, axis);
	self.vehicles.only_keys(g, at, GRIP_KEYS)!;
	return {
		.friction = self.vehicles.positive(g, at, "friction")!,
		.peak_slip = self.vehicles.positive(g, at, "peakSlip")!,
		.relaxation = self.vehicles.positive(g, at, "relaxationMetres")!,
	};
}

fn Suspension? Reading.suspension(&self, content::Node* s, String scope)
{
	String kind = assembly::text_of_member(&self.vehicles, s, scope, "kind")!;
	if (kind == "solid")
	{
		self.vehicles.only_keys(s, scope, SOLID_KEYS)!;
		return { .kind = SOLID, .articulation = self.vehicles.positive(s, scope, "articulationMetres")!, .spring_track = self.vehicles.positive(s, scope, "springTrackMetres")! };
	}
	if (kind != "bogie") return self.vehicles.refuse("%skind must be solid or bogie", scope)~;
	self.vehicles.only_keys(s, scope, BOGIE_KEYS)!;
	return { .kind = BOGIE, .articulation = self.vehicles.positive(s, scope, "articulationMetres")!, .pivot = self.vehicles.vector(s, scope, "pivot")! };
}

// --- the support graph, checked as skelly checks it (`vehicleBlueprint.ts`, `supportProblems`) ---------------------

// A fitting on the depth-first walk of the support graph, and the next of its supports to follow.
struct Climb
{
	sz fitting;
	sz next;
}

// Every chain of supports ends: no fitting rests, however far down its chain, on itself. The roles that pass down the chains
// (`rest_on`) would otherwise settle on a build skelly refuses. A support that names no fitting was refused as it was read.
fn void? Reading.supports_end(&self)
{
	sz count = self.p.parts.len();
	List{bool} climbing;
	List{bool} ended;
	climbing.tinit();
	ended.tinit();
	for (sz i = 0; i < count; i++)
	{
		climbing.push(false);
		ended.push(false);
	}
	List{Climb} path;
	path.tinit();
	for (sz start = 0; start < count; start++)
	{
		if (ended[start]) continue;
		climbing[start] = true;
		path.push({ start, 0 });
		while (path.len() > 0)
		{
			sz top = path.len() - 1;
			Climb at = path[top];
			Span supports = self.p.parts[at.fitting].supports;
			if (at.next == supports.count)
			{
				climbing[at.fitting] = false;
				ended[at.fitting] = true;
				path.pop()!!;
				continue;
			}
			path[top].next++;
			sz on = self.p.supports[supports.first + at.next];
			if (climbing[on])
			{
				DString cycle;
				cycle.tinit();
				sz from = top;
				while (path[from].fitting != on) from--;
				for (sz k = from; k < path.len(); k++) cycle.appendf("%s -> ", self.assembly.fittings[path[k].fitting].id.str());
				cycle.append(self.assembly.fittings[on].id.str());
				// The refusal's buffer is fixed, so a long cycle is cut after its first links; the fitting and key stay whole.
				String around = cycle.str_view();
				bool cut = around.len > CYCLE_SHOWN;
				return self.vehicles.refuse(
					"%sfittings[%s].supportedBy: the support runs round a cycle, %s%s",
					self.scope,
					self.assembly.fittings[on].id.str(),
					cut ? around[:CYCLE_SHOWN] : around,
					cut ? "..." : ""
				)~;
			}
			if (!ended[on])
			{
				climbing[on] = true;
				path.push({ on, 0 });
			}
		}
	}
}

// --- the drive's links, admitted as skelly admits them (`vehicleDriveline.ts`, `admitDrive`) ------------------------

fn void? Reading.admit(&self)
{
	sz count = self.p.parts.len();
	// The links first: the part rules follow them back towards the engine, which ends only on sound ones.
	for (sz i = 0; i < count; i++)
	{
		Part part = self.p.parts[i];
		if (part.from == NONE) continue;
		String at = string::tformat("%sfittings[%s].drive.", self.scope, self.assembly.fittings[i].id.str());
		sz on = part.from;
		sz steps;
		while (on != NONE)
		{
			if (on == i || steps > count) return self.vehicles.refuse("%sfrom: the drive runs round a loop", at)~;
			on = self.p.parts[on].from;
			steps++;
		}
		if (part.output.str() == OWN_WHEELS) return self.vehicles.refuse("%soutput names %s, which is the part's own wheels and no output to a fitting", at, OWN_WHEELS)~;
		Part source = self.p.parts[part.from];
		String source_id = self.assembly.fittings[part.from].id.str();
		if (source.split.count > 0)
		{
			if (!self.split_has(source, part.output.str())) return self.vehicles.refuse("%soutput must name one of the outputs of %s", at, source_id)~;
		}
		else if (part.output.len > 0)
		{
			return self.vehicles.refuse("%soutput names an output of %s, which has no split", at, source_id)~;
		}
	}
	for (sz i = 0; i < count; i++)
	{
		Part part = self.p.parts[i];
		String at = string::tformat("%sfittings[%s].", self.scope, self.assembly.fittings[i].id.str());
		usz fed;
		bool fed_without_final_drive;
		foreach (child : self.p.parts)
		{
			if (child.from != i) continue;
			fed++;
			fed_without_final_drive = fed_without_final_drive || child.final_drive == 0.0f;
		}
		if (part.final_drive > 0.0f && (part.split.count > 0 || fed > 0) && !self.split_has(part, OWN_WHEELS))
		{
			return self.vehicles.refuse("%sshares the drive with its own wheels, so its split needs a \"%s\" output", at, OWN_WHEELS)~;
		}
		// Only the wheel ends sharing an axle are divided by an open differential; any other division is the part's to
		// declare.
		if (!(part.split.count > 0 || fed <= 1 || !fed_without_final_drive))
		{
			return self.vehicles.refuse("%sdivides the drive between fittings and needs a split to say how", at)~;
		}
	}
	// The plan has one low range for the whole drive, so a part that geared down only the axles behind it would be taken for
	// one that gears them all.
	for (sz i = 0; i < count; i++)
	{
		if (!(self.p.parts[i].low_range > 0.0f)) continue;
		for (sz j = 0; j < count; j++)
		{
			if (!(self.p.parts[j].final_drive > 0.0f)) continue;
			sz on = j;
			bool engine;
			bool through;
			while (on != NONE)
			{
				engine = engine || self.p.parts[on].engine != NONE;
				through = through || on == i;
				on = self.p.parts[on].from;
			}
			if (engine && !through)
			{
				return self.vehicles.refuse("%sfittings[%s] has a low range, so every driven axle must take its drive through it", self.scope, self.assembly.fittings[i].id.str())~;
			}
		}
	}
}

fn bool Reading.split_has(&self, Part part, String output)
{
	for (sz k = 0; k < part.split.count; k++)
	{
		if (self.p.splits[part.split.first + k].output.str() == output) return true;
	}
	return false;
}

fn float Reading.split_share(&self, Part part, String output)
{
	for (sz k = 0; k < part.split.count; k++)
	{
		if (self.p.splits[part.split.first + k].output.str() == output) return self.p.splits[part.split.first + k].share;
	}
	return 0.0f;
}

// --- the plan: what the engine drives, as skelly's `drivePlanOf` ----------------------------------------------------

// A leg of the drive that belongs to an output of a coupling.
struct Member
{
	sz output;
	sz leg;
}

// A fitting a part feeds: its weight in the part's division of the drive, and where its legs go.
struct Child
{
	sz node;
	float weight;
	Span within;
	sz joins;
}

// A part the walk has still to visit: the share of the gearbox's output it takes, whether a gearbox stands ahead of it, the
// coupling outputs its legs belong to (in `Plan.reached`), and the coupling whose output it is fed alone from, or NONE
// (skelly's `DriveReach`).
struct Visit
{
	sz node;
	float share;
	bool past;
	Span within;
	sz joins;
}

// The plan's working state: the outputs of each coupling as made, the legs each output reaches, and what gears the drive.
struct Plan
{
	List{sz} output_couplings; // the coupling each output made belongs to
	List{Member} members;
	List{sz} reached; // lists of outputs a visit's legs belong to
	List{Child} children; // each visited part's feeds, as the walk works them out
	sz couplings;
	sz gearbox;
	float low_range;
}

fn void? Reading.plan(&self)
{
	// The first engine in the build is the one that drives it.
	sz engine = NONE;
	foreach (i, &part : self.p.parts)
	{
		if (engine == NONE && part.engine != NONE) engine = (sz)i;
	}
	if (engine == NONE) return self.vehicles.refuse("%sfittings: no part has an engine, so nothing drives the wheels", self.scope)~;
	Plan pl = { .gearbox = NONE, .low_range = 1.0f };
	pl.output_couplings.tinit();
	pl.members.tinit();
	pl.reached.tinit();
	pl.children.tinit();
	self.walk(&pl, engine);
	if (pl.gearbox == NONE || self.v.legs.len() == 0) return self.vehicles.refuse("%sfittings: the engine's drive reaches no final drive through a gearbox", self.scope)~;

	// The low ranges of the parts on the way multiply, and a product of valid ratings can leave what a float holds.
	if (!math::is_finite(pl.low_range) || !(pl.low_range > 0.0f)) return self.vehicles.refuse("%sfittings: the low ranges compound out of range, got %g", self.scope, (double)pl.low_range)~;

	Engine driving = self.p.engines[self.p.parts[engine].engine];
	self.v.engine = driving;
	self.v.engine.curve = { self.v.curve.len(), driving.curve.count };
	for (sz k = 0; k < driving.curve.count; k++) self.v.curve.push(self.p.curve[driving.curve.first + k]);
	Gearbox box = self.p.gearboxes[pl.gearbox];
	self.v.gearbox = box;
	self.v.gearbox.ratios = { self.v.ratios.len(), box.ratios.count };
	for (sz k = 0; k < box.ratios.count; k++) self.v.ratios.push(self.p.ratios[box.ratios.first + k]);
	self.v.low_range = pl.low_range;

	// A coupling joins only outputs that reach a leg, and only one with two or more such outputs couples anything.
	sz kept_couplings;
	for (sz c = 0; c < pl.couplings; c++)
	{
		sz reaching;
		for (sz o = 0; o < pl.output_couplings.len(); o++)
		{
			if (pl.output_couplings[o] == c && pl.legs_behind(o) > 0) reaching++;
		}
		if (reaching <= 1) continue;
		for (sz o = 0; o < pl.output_couplings.len(); o++)
		{
			if (pl.output_couplings[o] != c || pl.legs_behind(o) == 0) continue;
			sz first = self.v.coupled_legs.len();
			foreach (&m : pl.members)
			{
				if (m.output == o) self.v.coupled_legs.push(m.leg);
			}
			self.v.outputs.push({ .coupling = kept_couplings, .legs = { first, self.v.coupled_legs.len() - first } });
		}
		kept_couplings++;
	}
}

fn sz Plan.legs_behind(&self, sz output)
{
	sz count;
	foreach (&m : self.members)
	{
		if (m.output == output) count++;
	}
	return count;
}

// Walks the drive from the engine depth first, each part's feeds in the order the blueprint lists them, as skelly's recursive
// walk does. Admission refused loops, so the walk ends.
fn void Reading.walk(&self, Plan* pl, sz engine)
{
	List{Visit} visits;
	visits.tinit();
	visits.push({ .node = engine, .share = 1.0f, .joins = NONE });
	while (visits.len() > 0)
	{
		Visit visit = visits.pop()!!;
		Part part = self.p.parts[visit.node];
		if (!visit.past && part.gearbox != NONE) pl.gearbox = part.gearbox;
		// Reductions one behind another multiply, as a box with one built in ahead of a two-speed case would.
		if (part.low_range > 0.0f) pl.low_range *= part.low_range;
		bool geared = visit.past || part.gearbox != NONE;

		// What it passes to each fitting it feeds and to its own wheels: by its split, or else equally, which is an open
		// differential. An output nothing is fed from gives its share to the others.
		sz children = pl.children.len();
		foreach (j, &other : self.p.parts)
		{
			if (other.from == visit.node) pl.children.push({ .node = (sz)j, .joins = NONE });
		}
		float own;
		if (geared && part.final_drive > 0.0f) own = part.split.count > 0 ? self.split_share(part, OWN_WHEELS) : 1.0f;
		float total = own;
		for (sz k = children; k < pl.children.len(); k++)
		{
			String output = self.p.parts[pl.children[k].node].output.str();
			sz on_output;
			for (sz d = children; d < pl.children.len(); d++)
			{
				if (self.p.parts[pl.children[d].node].output.str() == output) on_output++;
			}
			pl.children[k].weight = part.split.count > 0 ? self.split_share(part, output) / (float)on_output : 1.0f;
			total += pl.children[k].weight;
		}
		float own_share = total > 0.0f ? own / total : 0.0f;

		if (!part.coupled && own_share == 0.0f && pl.children.len() - children == 1)
		{
			// A part that only carries the drive on has no place of its own: the fitting it feeds stands where it does.
			pl.children[children].within = visit.within;
			pl.children[children].joins = visit.joins;
		}
		else
		{
			sz outputs = !part.coupled ? NONE : visit.joins != NONE ? visit.joins : pl.new_coupling();
			Span placed = visit.within;
			if (!part.coupled && visit.joins != NONE) placed = pl.reached_with(placed, pl.new_output(visit.joins));
			if (visit.share * own_share > 0.0f && part.final_drive > 0.0f)
			{
				sz leg = self.v.legs.len();
				self.v.legs.push({ .fitting = visit.node, .share = visit.share * own_share, .final_drive = part.final_drive });
				for (sz o = 0; o < placed.count; o++) pl.members.push({ .output = pl.reached[placed.first + o], .leg = leg });
				if (outputs != NONE) pl.members.push({ .output = pl.new_output(outputs), .leg = leg });
			}
			// Where each fed fitting's legs go: a fitting alone on its output of a coupling joins that output with its own;
			// those sharing an output share one new output of it.
			for (sz k = children; k < pl.children.len(); k++)
			{
				String output = self.p.parts[pl.children[k].node].output.str();
				bool alone = true;
				sz earlier = NONE;
				for (sz e = children; e < pl.children.len(); e++)
				{
					bool same_output = self.p.parts[pl.children[e].node].output.str() == output;
					if (e != k && same_output) alone = false;
					if (e < k && earlier == NONE && same_output) earlier = e;
				}
				if (outputs == NONE || alone)
				{
					pl.children[k].within = placed;
					pl.children[k].joins = outputs;
				}
				else if (earlier != NONE)
				{
					pl.children[k].within = pl.children[earlier].within;
				}
				else
				{
					pl.children[k].within = pl.reached_with(placed, pl.new_output(outputs));
				}
			}
		}
		// Pushed last first, so the first fed is walked first and whole.
		sz k = pl.children.len();
		while (k > children)
		{
			k--;
			Child child = pl.children[k];
			visits.push({ .node = child.node, .share = total > 0.0f ? visit.share * child.weight / total : 0.0f, .past = geared, .within = child.within, .joins = child.joins });
		}
	}
}

// The outputs in `within` and one more, as a new list in `Plan.reached`.
fn Span Plan.reached_with(&self, Span within, sz output)
{
	sz first = self.reached.len();
	for (sz o = 0; o < within.count; o++) self.reached.push(self.reached[within.first + o]);
	self.reached.push(output);
	return { first, within.count + 1 };
}

fn sz Plan.new_coupling(&self)
{
	self.couplings++;
	return self.couplings - 1;
}

fn sz Plan.new_output(&self, sz coupling)
{
	self.output_couplings.push(coupling);
	return self.output_couplings.len() - 1;
}

// --- the road wheels ------------------------------------------------------------------------------------------------

fn void? Reading.roll(&self)
{
	sz count = self.p.parts.len();
	// A wheel takes its roles down its support chain: one resting on a steered part is steered, one resting on a leg's part is
	// driven by that leg, and one resting on a part with a suspension hangs from it.
	List{bool} steered;
	steered.tinit();
	foreach (&part : self.p.parts) steered.push(part.steered);
	self.rest_on(steered.array_view());
	List{sz} leg_roots;
	leg_roots.tinit();
	foreach (&leg : self.v.legs) leg_roots.push(leg.fitting);
	List{sz} hanger_roots;
	hanger_roots.tinit();
	foreach (&hanger : self.v.hangers) hanger_roots.push(hanger.fitting);
	List{sz} claimants = self.claimants();
	List{bool} carried = self.resting_on(leg_roots.array_view());
	List{bool} hung = self.resting_on(hanger_roots.array_view());
	List{bool} claimed = self.resting_on(claimants.array_view());

	mass::Box[] boxes = self.assembly.boxes.array_view();
	for (sz i = 0; i < count; i++)
	{
		Part part = self.p.parts[i];
		assembly::Fitting* f = &self.assembly.fittings[i];
		String at = string::tformat("%sfittings[%s].", self.scope, f.id.str());
		if (part.wheel != f.spin) return self.vehicles.refuse("%sspin must be given exactly where the part is a wheel: darg rolls road wheels alone", at)~;
		if (!part.wheel) continue;
		if (!part.has_tyre) return self.vehicles.refuse("%spart %s is a wheel with no tyre", at, f.part.str())~;
		double lowest = math::DOUBLE_MAX;
		double highest = -math::DOUBLE_MAX;
		for (usz b = 0; b < f.body.count; b++)
		{
			lowest = math::min(lowest, boxes[f.body.first + b].min.x);
			highest = math::max(highest, boxes[f.body.first + b].max.x);
		}
		// Narrowed to float checked, and each dimension must stay positive in float as it was in double.
		float radius = self.vehicles.narrowed(self.assembly.rolling_radius(f), at, "radius")!;
		float width = self.vehicles.narrowed(highest - lowest, at, "width")!;
		float mass = self.vehicles.narrowed(f.body.mass, at, "mass")!;
		if (!(radius > 0.0f && width > 0.0f && mass > 0.0f)) return self.vehicles.refuse(
			"%sthe wheel's radius %g, width %g and mass %g must each be positive in float",
			at,
			(double)radius,
			(double)width,
			(double)mass
		)~;
		float[<3>] axle = {
			self.vehicles.narrowed(f.at.x, at, "x")!,
			self.vehicles.narrowed(f.at.y, at, "y")!,
			self.vehicles.narrowed(f.at.z, at, "z")!,
		};
		// The beams' pivots and the load shares add and square these in float, which only a vehicle of a sane size keeps finite.
		if (!(math::abs(axle.x) <= EXTENT_MOST && math::abs(axle.y) <= EXTENT_MOST && math::abs(axle.z) <= EXTENT_MOST))
		{
			return self.vehicles.refuse("%sat: a wheel must stand within %g m of the origin, got (%g, %g, %g)", at, (double)EXTENT_MOST, (double)axle.x, (double)axle.y, (double)axle.z)~;
		}
		self.v.wheels.push(
			{
				.fitting = i,
				.axle = axle,
				.radius = radius,
				.width = width,
				.mass = mass,
				.tyre = part.tyre,
				.steered = steered[i],
				.leg = first_resting(carried.array_view(), leg_roots.len(), count, i),
				.hanger = first_resting(hung.array_view(), hanger_roots.len(), count, i),
				.claims = count_resting(claimed.array_view(), claimants.len(), count, i),
			}
		);
	}
	if (self.v.wheels.len() == 0) return self.vehicles.refuse("%sfittings: no part is a road wheel, so nothing rolls", self.scope)~;

	// A brake works at the hub: it holds the wheels resting on its own part, and nothing further down the chain, shared evenly
	// among them (skelly's `brakesOf`).
	for (sz j = 0; j < count; j++)
	{
		Brake brake = self.p.parts[j].brake;
		if (!(brake.pedal > 0.0f)) continue;
		sz held;
		foreach (&wheel : self.v.wheels)
		{
			if (self.rests_directly(wheel.fitting, j)) held++;
		}
		foreach (&wheel : self.v.wheels)
		{
			if (!self.rests_directly(wheel.fitting, j)) continue;
			wheel.brake.pedal += brake.pedal / (float)held;
			wheel.brake.handbrake += brake.handbrake / (float)held;
		}
	}
	// Brakes of several parts add up at a wheel, and a sum of valid ratings can leave what a float holds.
	foreach (&wheel : self.v.wheels)
	{
		if (!math::is_finite(wheel.brake.pedal) || !math::is_finite(wheel.brake.handbrake))
		{
			return self.vehicles.refuse("%sfittings[%s]: the brakes at the wheel add up out of range", self.scope, self.assembly.fittings[wheel.fitting].id.str())~;
		}
	}
}

// For each of the `roots`, which fittings rest on it however far down their chain: a row of the parts' length per root.
fn List{bool} Reading.resting_on(&self, sz[] roots)
{
	sz count = self.p.parts.len();
	List{bool} carried;
	carried.tinit();
	foreach (root : roots)
	{
		sz first = carried.len();
		for (sz i = 0; i < count; i++) carried.push(i == root);
		self.rest_on(carried.array_view()[first:count]);
	}
	return carried;
}

// The fittings whose part has a suspension or an anti-roll bar, each once: skelly's suspension parts.
fn List{sz} Reading.claimants(&self)
{
	List{sz} out;
	out.tinit();
	foreach (&hanger : self.v.hangers) out.push(hanger.fitting);
	foreach (&bar : self.v.bars)
	{
		bool listed;
		foreach (fitting : out) listed = listed || fitting == bar.fitting;
		if (!listed) out.push(bar.fitting);
	}
	return out;
}

// How many of `count` roots' rows of `carried` hold fitting `i`.
fn sz count_resting(bool[] carried, sz count, sz parts, sz i)
{
	sz n;
	for (sz k = 0; k < count; k++)
	{
		if (carried[k * parts + i]) n++;
	}
	return n;
}

// The first of `count` roots whose row of `carried` holds fitting `i`, or NONE.
fn sz first_resting(bool[] carried, sz count, sz parts, sz i)
{
	for (sz k = 0; k < count; k++)
	{
		if (carried[k * parts + i]) return k;
	}
	return NONE;
}

// Grows `carried` to every fitting resting, however far down its chain, on one it already holds.
fn void Reading.rest_on(&self, bool[] carried)
{
	bool grown = true;
	while (grown)
	{
		grown = false;
		foreach (i, &part : self.p.parts)
		{
			for (sz k = 0; k < part.supports.count && !carried[i]; k++)
			{
				if (!carried[self.p.supports[part.supports.first + k]]) continue;
				carried[i] = true;
				grown = true;
			}
		}
	}
}

fn bool Reading.rests_directly(&self, sz fitting, sz on)
{
	Span s = self.p.parts[fitting].supports;
	for (sz k = 0; k < s.count; k++)
	{
		if (self.p.supports[s.first + k] == on) return true;
	}
	return false;
}
