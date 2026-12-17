// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the box car is made of, every figure of it read from a document and none typed here: the mass distribution of
// skelly's classic 4x4 as its own code gave it (fixtures/classic_4x4_golden.json), the game's tuning, skelly's stand-ins for
// what its code keeps (content/vehicle_tuning.json), and the few figures of the box car's own (fixtures/box_car.json), each
// of which cites where it comes from.
//
// What a spring must be to stand the car as DESIGN says is derived from those, not set: the joint's reduced mass turns
// the body frequency into the hertz the solver takes (L-7GPZS5R3EZML2HV3), so a figure that drifts fails a test.
//
// The frame is skelly's: +z forward, +x to the left, and the origin of the vehicle 0.007 m below the wheels' bottoms, so
// the car stands level with `lift` added to every height.
module darg::box_car::spec;

import darg::sim::content;
import darg::sim::mass;
import darg::sim::tuning;
import darg::sim::vehicle_tuning;
import darg::sim::wheel;
import std::math;

const sz WHEELS = 4;

const String GOLDEN = "classic_4x4_golden.json";
const String BOX_CAR = "box_car.json";

const String[] BOX_CAR_KEYS = { "tub", "wheel", "travel" };
const String[] TUB_KEYS = { "source", "half", "position" };
const String[] WHEEL_KEYS = { "source", "boxes" };
const String[] BOX_KEYS = { "min", "max" };
// The most boxes a wheel's model may fit its inertia to.
const usz WHEEL_BOXES = 4;
const String[] TRAVEL_KEYS = { "source", "droop", "bump" };

// How far apart two copies of one figure of skelly's may be before they are two figures: a golden holds its numbers as
// doubles, and the typed vehicle reads them as floats.
const float FIGURE_TOLERANCE = 0.0001f;

struct Wheel
{
	float[<3>] hub; // in the vehicle's frame, where the wheel's centre stands on a level car
	bool steered;
	float pedal; // N m the brake pedal holds the wheel with at full travel
	float handbrake; // N m the handbrake holds it with fully pulled
}

struct Spec
{
	// The chassis: everything of the car but its four wheels, the stowed spare among it.
	float chassis_mass;
	float[<3>] chassis_centre;
	float[<3>] chassis_inertia; // about its centre, on the diagonal
	float chassis_friction;
	float[<3>] tub_half; // the collision shape's half extents
	float[<3>] tub_position;

	// The whole car, which its parts must add up to.
	float whole_mass;
	float[<3>] whole_centre;

	// The four wheels, the front pair first, all of one tyre.
	Wheel[WHEELS] wheels;
	float tyre_mass;
	float tyre_radius;
	float tyre_width;
	mass::Box[WHEEL_BOXES] wheel_boxes; // the wheel model's collision boxes about its hub, which its inertia is fitted to
	usz wheel_box_count;
	float wheel_axle_inertia; // the wheel model's inertia about its axle: the box car's fit, or a rig's own for a spec described from one

	// What the springs and the steering are asked for.
	float gravity; // m/s2, down
	float body_hertz;
	float body_damping_ratio;
	float droop; // m of travel below the static pose
	float bump; // m above it
	float steering_lock; // rad: the centre-line wheel's turn at full lock
	float steering_limit; // rad: the joint's stop on a steered wheel, the inner wheel's Ackermann angle at the lock
	tuning::Steering steering;
	tuning::Hold hold; // how rigidly each joint holds what it holds
	float rolling_resistance; // of the tyre, which Box3D leaves at none

	// What the golden gives for a check beside the spec's own working.
	float articulation; // m: the solid axle's travel
}

// The skelly commit the golden was produced at, which the vehicle tuning's stand-ins must cite. False, with the reason in
// `refusal`, where the golden does not name one.
fn bool produced_at(String golden, tuning::Name* commit, content::Refusal* refusal)
{
	refusal.len = 0;
	content::Reader reader = { .document = GOLDEN, .refusal = refusal };
	@pool()
	{
		content::Node*? root = reader.parse(golden);
		if (catch root) return false;
		if (catch reader.require_object(root)) return false;
		content::Node*? produced = reader.object(root, "", "produced");
		if (catch produced) return false;
		String? text = reader.name(produced, "produced.", "skelly_commit");
		if (catch text) return false;
		*commit = { .len = text.len };
		mem::copy(&commit.chars, text.ptr, text.len);
	};
	return true;
}

// Reads the spec from the golden, the box car's own document, the game's tuning and skelly's stand-ins. False, with the
// reason in `refusal`, where a document is wrong, or where the car it describes would not stand as it is built.
fn bool read(String golden, String box_car, tuning::Tuning* game, vehicle_tuning::VehicleTuning* cited, Spec* spec, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		if (catch parse(golden, box_car, game, cited, spec, refusal)) return false;
	};
	return true;
}

fn void? parse(String golden_text, String box_car_text, tuning::Tuning* game, vehicle_tuning::VehicleTuning* cited, Spec* spec, content::Refusal* refusal)
{
	*spec = { };
	content::Reader golden = { .document = GOLDEN, .refusal = refusal };
	content::Node* root = golden.parse(golden_text)!;
	golden.require_object(root)!;

	content::Node* chassis = golden.object(root, "", "chassis")!;
	spec.chassis_mass = golden.positive(chassis, "chassis.", "massKg")!;
	spec.chassis_centre = golden.vector(chassis, "chassis.", "centreOfMass")!;
	spec.chassis_inertia = golden.positive_vector(chassis, "chassis.", "inertiaDiagonal")!;
	content::Node* whole = golden.object(root, "", "whole")!;
	spec.whole_mass = golden.positive(whole, "whole.", "massKg")!;
	spec.whole_centre = golden.vector(whole, "whole.", "centreOfMass")!;

	content::Node* driving = golden.object(root, "", "driving")!;
	content::Node* wheels = golden.array(driving, "driving.", "wheels", WHEELS, WHEELS)!;
	foreach (i, item : wheels.items)
	{
		String scope = string::tformat("driving.wheels[%d].", i);
		spec.wheels[i] = { .hub = golden.vector(item, scope, "axle")!, .steered = golden.flag(item, scope, "steered")! };
		content::Node* brake = golden.object(item, scope, "brake")!;
		String brake_scope = string::tformat("%sbrake.", scope);
		spec.wheels[i].pedal = golden.non_negative(brake, brake_scope, "pedal")!;
		spec.wheels[i].handbrake = golden.non_negative(brake, brake_scope, "handbrake")!;
		float mass = golden.positive(item, scope, "massKg")!;
		float radius = golden.positive(item, scope, "rollingRadius")!;
		float width = golden.positive(item, scope, "width")!;
		if (i == 0)
		{
			spec.tyre_mass = mass;
			spec.tyre_radius = radius;
			spec.tyre_width = width;
		}
		if (mass != spec.tyre_mass || radius != spec.tyre_radius || width != spec.tyre_width) return golden.refuse("%sthe wheels are not one tyre: the box car's four are", scope)~;
	}
	content::Node* beams = golden.array(driving, "driving.", "suspensionBeams", 1, 8)!;
	foreach (i, beam : beams.items)
	{
		float travel = golden.positive(beam, string::tformat("driving.suspensionBeams[%d].", i), "articulationMetres")!;
		if (i == 0) spec.articulation = travel;
		if (travel != spec.articulation) return golden.refuse("the suspension beams articulate %g and %g m: the box car's springs travel alike", spec.articulation, travel)~;
	}
	spec.check_arrangement(&golden)!;

	content::Reader own = { .document = BOX_CAR, .refusal = refusal };
	content::Node* box = own.parse(box_car_text)!;
	own.require_object(box)!;
	own.only_keys(box, "", BOX_CAR_KEYS)!;
	content::Node* tub = own.object(box, "", "tub")!;
	own.only_keys(tub, "tub.", TUB_KEYS)!;
	spec.tub_half = own.positive_vector(tub, "tub.", "half")!;
	spec.tub_position = own.vector(tub, "tub.", "position")!;
	spec.read_wheel(&own, own.object(box, "", "wheel")!)!;
	spec.wheel_axle_inertia = (float)spec.wheel_inertia().x;
	content::Node* travel = own.object(box, "", "travel")!;
	own.only_keys(travel, "travel.", TRAVEL_KEYS)!;
	spec.droop = own.positive(travel, "travel.", "droop")!;
	spec.bump = own.positive(travel, "travel.", "bump")!;
	if (math::abs(
		spec.droop + spec.bump - spec.articulation
	) > FIGURE_TOLERANCE) return own.refuse("the travel is %g m, the golden's solid axle articulates %g m", spec.droop + spec.bump, spec.articulation)~;

	if (game.vehicle.tyre_sides != 0) return own.refuse("the tyres are spheres, and the tuning gives them %d sides", game.vehicle.tyre_sides)~;
	if (!(game.gravity.y < 0.0f && game.gravity.x == 0.0f && game.gravity.z == 0.0f)) return own.refuse(
		"the box car stands in a gravity straight down, not (%g, %g, %g)",
		game.gravity.x,
		game.gravity.y,
		game.gravity.z
	)~;
	spec.gravity = -game.gravity.y;
	spec.chassis_friction = game.vehicle.chassis_friction;
	spec.steering = game.vehicle.steering;
	spec.hold = game.vehicle.hold;
	spec.body_hertz = cited.spring_hz;
	spec.body_damping_ratio = cited.damping_ratio;
	spec.rolling_resistance = cited.rolling_resistance;
	spec.steering_lock = cited.steering_lock;
	// A lock whose turning circle is inside the track turns the car about a point between its wheels, which has no Ackermann
	// angle for the inner wheel: the stop is not derived from it.
	if (!(math::tan(spec.steering_lock) * spec.half_track() < spec.wheelbase())) return own.refuse("a lock of %g rad turns the car about a point inside its track", spec.steering_lock)~;
	spec.steering_limit = spec.inner_lock();
	spec.check_masses(&own)!;
}

// The car is two wheels abreast on each of two axles, the front pair steered: what the lever rule, the Ackermann angle and
// the spring derivations read it as.
fn void? Spec.check_arrangement(&self, content::Reader* reader)
{
	bool[WHEELS] steered = { true, true, false, false };
	foreach (i, wheel : self.wheels)
	{
		if (wheel.steered != steered[i]) return reader.refuse("wheel %d is %s: the box car's front pair steers and its rear pair does not", i, wheel.steered ? "steered" : "not steered")~;
		if (wheel.hub.x != -self.wheels[i ^ 1].hub.x || wheel.hub.z != self.wheels[i ^ 1].hub.z) return reader.refuse("wheel %d does not stand abreast of wheel %d", i, i ^ 1)~;
	}
	if (!(self.wheels[0].hub.z > self.wheels[2].hub.z)) return reader.refuse("the steered pair is not ahead of the other")~;
	if (self.wheels[0].hub.x == self.wheels[1].hub.x) return reader.refuse("the wheels have no track")~;
}

// The parts add up to the whole, whose centre the lighter and heavier parts balance.
fn void? Spec.check_masses(&self, content::Reader* reader)
{
	float mass = self.chassis_mass + (float)WHEELS * self.tyre_mass;
	if (math::abs(mass - self.whole_mass) > FIGURE_TOLERANCE * self.whole_mass) return reader.refuse("the chassis and four wheels weigh %g kg, the whole car %g kg", mass, self.whole_mass)~;
	float[<3>] centre = self.chassis_centre * self.chassis_mass;
	foreach (wheel : self.wheels) centre += wheel.hub * self.tyre_mass;
	centre /= mass;
	if ((centre - self.whole_centre).length() > FIGURE_TOLERANCE) return reader.refuse(
		"the parts balance at (%g, %g, %g), the whole car at (%g, %g, %g)",
		centre.x,
		centre.y,
		centre.z,
		self.whole_centre.x,
		self.whole_centre.y,
		self.whole_centre.z
	)~;
}

// How far the vehicle's frame must rise for the car to stand on level ground at y = 0: until its lowest wheel touches.
fn float Spec.lift(&self)
{
	float lowest = math::FLOAT_MAX;
	foreach (wheel : self.wheels) lowest = math::min(lowest, wheel.hub.y - self.tyre_radius);
	return -lowest;
}

// Corner `corner` (0 to 7) of the tub in the vehicle's frame: bit 0 of the index picks the high x, bit 1 the high y and bit 2 the
// high z. The car's hull is these eight points, and a scenario that asks where the tub is reads them the same way.
fn float[<3>] Spec.tub_corner(&self, int corner) => box_corner(self.tub_position, self.tub_half, corner);

// Corner `corner` (0 to 7) of the box of half extents `half` centred at `centre`, numbered as the tub's.
fn float[<3>] box_corner(float[<3>] centre, float[<3>] half, int corner)
{
	float[<3>] sign = { corner & 1 ? 1.0f : -1.0f, corner & 2 ? 1.0f : -1.0f, corner & 4 ? 1.0f : -1.0f };
	return centre + sign * half;
}

// Each wheel's share of the chassis's weight on level ground by the lever rule: even, then tilted along x and along z until
// the shares balance on the chassis's centre (skelly's `staticLoadShares`, with the chassis's centre).
fn float[WHEELS] Spec.corner_shares(&self)
{
	float[<3>] mean;
	foreach (wheel : self.wheels) mean += wheel.hub / (float)WHEELS;
	float[<3>] spread;
	foreach (wheel : self.wheels) spread += (wheel.hub - mean) * (wheel.hub - mean);
	float lever_x = (self.chassis_centre.x - mean.x) / spread.x;
	float lever_z = (self.chassis_centre.z - mean.z) / spread.z;
	float[WHEELS] shares;
	foreach (i, wheel : self.wheels) shares[i] = 1.0f / (float)WHEELS + lever_x * (wheel.hub.x - mean.x) + lever_z * (wheel.hub.z - mean.z);
	return shares;
}

// The same car with its chassis's centre of mass moved across to `x` (W2.1's control puts it on the midline): the whole car's
// centre follows it, and each corner's share is worked again from the new centre by `corner_shares`.
fn Spec Spec.with_chassis_centre_x(&self, float x)
{
	Spec moved = *self;
	moved.chassis_centre.x = x;
	moved.whole_centre.x = self.whole_centre.x + (x - self.chassis_centre.x) * self.chassis_mass / self.whole_mass;
	return moved;
}

// The part of the chassis a corner's spring carries.
fn float Spec.sprung_mass(&self, sz corner) => self.chassis_mass * self.corner_shares()[corner];

// How far the spring is compressed at rest, the same at every corner: the body frequency's own, g / w^2.
fn float Spec.rest(&self) => wheel::sag(self.gravity, self.body_hertz);

// Where a corner's joint sits on the chassis, in the vehicle's frame: its spring's free length below the wheel.
fn float[<3>] Spec.anchor(&self, sz corner)
{
	float[<3>] hub = self.wheels[corner].hub;
	return { hub.x, hub.y - self.rest(), hub.z };
}

// The mass the solver's spring meets at a corner (wheel::reduced_mass).
fn float Spec.reduced_mass(&self, sz corner) => wheel::reduced_mass(self.chassis_mass, self.chassis_inertia, self.tyre_mass, self.anchor(corner) - self.chassis_centre);

// What a corner's spring must be to carry `sprung_mass` at `body_hertz`, in the solver's terms (wheel::spring).
fn wheel::Spring Spec.spring(&self, sz corner) => wheel::spring(self.gravity, self.body_hertz, self.body_damping_ratio, self.sprung_mass(corner), self.reduced_mass(corner), self.droop, self.bump);

fn float Spec.joint_hertz(&self, sz corner) => self.spring(corner).hertz;

fn float Spec.joint_damping_ratio(&self, sz corner) => self.spring(corner).damping_ratio;

// What the seam builds corner `corner` from: the tyre of `tyre_friction`, a sphere or the prism of `tyre_sides` sides, on this
// spec's spring and steering.
fn wheel::Def Spec.wheel_def(&self, sz corner, float tyre_friction, int tyre_sides = 0)
{
	return {
		.site = self.wheels[corner].hub,
		.tyre = {
			.mass = self.tyre_mass,
			.axle_inertia = self.axle_inertia(),
			.diameter_inertia = self.diameter_inertia(),
			.radius = self.tyre_radius,
			.width = self.tyre_width,
			.friction = tyre_friction,
			.rolling_resistance = self.rolling_resistance,
			.sides = tyre_sides,
		},
		.spring = self.spring(corner),
		.steered = self.wheels[corner].steered,
		.steering_limit = self.steering_limit,
		.steering = self.steering,
		.hold = self.hold,
	};
}

// The inner wheel's angle when the centre-line wheel is at the cited lock, which the steering's stop must not hold short:
// the turn's radius from the centre-line angle, and each wheel on its own radius.
fn float Spec.inner_lock(&self)
{
	float turn = math::tan(self.steering_lock);
	return math::atan(self.wheelbase() * turn / (self.wheelbase() - self.half_track() * turn));
}

// How far the steered axle stands ahead of the other.
fn float Spec.wheelbase(&self) => self.wheels[0].hub.z - self.wheels[2].hub.z;

// Half the steered axle's track.
fn float Spec.half_track(&self) => math::abs(self.wheels[0].hub.x);

// The wheel's boxes, which its inertia is fitted to as the Goose line fits it and skelly weighs a body: the mass spread over
// the boxes by volume. They are the wheel's own model, about its hub, so the wheel turns about the middle of them; and the
// biggest is the tyre the golden gives, as wide as it and as tall as its rolling diameter.
fn void? Spec.read_wheel(&self, content::Reader* reader, content::Node* wheel)
{
	reader.only_keys(wheel, "wheel.", WHEEL_KEYS)!;
	content::Node* boxes = reader.array(wheel, "wheel.", "boxes", 1, WHEEL_BOXES)!;
	double biggest;
	usz largest;
	foreach (i, item : boxes.items)
	{
		String scope = string::tformat("wheel.boxes[%d].", i);
		reader.only_keys(item, scope, BOX_KEYS)!;
		float[<3>] low = reader.vector(item, scope, "min")!;
		float[<3>] high = reader.vector(item, scope, "max")!;
		mass::Box box = { .min = (mass::Vec3)low, .max = (mass::Vec3)high };
		float[<3>] size = high - low;
		if (!(size.min() > 0.0f)) return reader.refuse("%smax must be above min on every axis", scope)~;
		if (math::abs(low + high).max() > FIGURE_TOLERANCE) return reader.refuse("%sis not centred on the hub: a wheel turns about the middle of its boxes", scope)~;
		if (math::abs(size.y - size.z) > FIGURE_TOLERANCE) return reader.refuse("%sis %g m tall and %g m deep: a wheel is round", scope, size.y, size.z)~;
		self.wheel_boxes[i] = box;
		if (mass::volume_of(box) > biggest)
		{
			biggest = mass::volume_of(box);
			largest = (usz)i;
		}
	}
	float[<3>] tyre = (float[<3>])(self.wheel_boxes[largest].max - self.wheel_boxes[largest].min);
	if (math::abs(
		tyre.x - self.tyre_width
	) > FIGURE_TOLERANCE || math::abs(
		tyre.y - 2.0f * self.tyre_radius
	) > FIGURE_TOLERANCE) return reader.refuse("the wheel's biggest box is %g m wide and %g m tall, not the golden's tyre of %g and %g", tyre.x, tyre.y, self.tyre_width, 2.0f * self.tyre_radius)~;
	self.wheel_box_count = (usz)boxes.items.len();
}

// A wheel's inertia about its hub, on the diagonal: about its axle, which is x, and about a diameter.
fn mass::Vec3 Spec.wheel_inertia(&self)
{
	mass::Body[1] wheel = { { .mass = self.tyre_mass, .first = 0, .count = self.wheel_box_count } };
	return mass::assembled(&wheel, &self.wheel_boxes).inertia;
}

fn float Spec.axle_inertia(&self) => self.wheel_axle_inertia;

fn float Spec.diameter_inertia(&self) => (float)self.wheel_inertia().y;
