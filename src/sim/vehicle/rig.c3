// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The figures of a car on four wheel joints (car.c3), each derived from the one place that holds it and none typed here: the
// chassis's mass, centre and boxes from the assembly (S2's chassis partition), each road wheel's site, size, grip, brakes,
// drive and travel from the typed vehicle, the ride, lock and rolling resistance skelly keeps in code from the vehicle tuning
// (content/vehicle_tuning.json), and what only darg's joints need from darg's tuning (content/tuning.json). A rig is plain
// data holding nothing of an allocator, so a test changes one figure of a copy and builds that.
//
// Road wheels are the typed vehicle's spinning fittings, joined to their assembly bodies by fitting and placed by where they
// stand, never by their position in a list; the stowed spare is no wheel and stays chassis kit, as S2 settled. The frame is
// the vehicle's: +z forward, +x to the left, its origin where the export puts it, which stands the wheels' bottoms
// `standing_height` below it.
module darg::sim::rig;

import darg::sim::assembly;
import darg::sim::content;
import darg::sim::mass;
import darg::sim::tuning;
import darg::sim::vehicle;
import darg::sim::vehicle_tuning;
import darg::sim::wheel;
import std::collections::list;
import std::math;

// The corners' order, and how many there are. Left is +x, the vehicle frame's.
const sz FRONT_LEFT = 0;
const sz FRONT_RIGHT = 1;
const sz REAR_LEFT = 2;
const sz REAR_RIGHT = 3;
const sz CORNERS = 4;
const String[CORNERS] CORNER_NAMES = { "front left", "front right", "rear left", "rear right" };

// The most torque points and forward gears a rig holds: skelly's 4x4 has five of each.
const sz MAX_CURVE = 16;
const sz MAX_GEARS = 10;

// How far a wheel's inertia about one diameter may differ from its inertia about another, as a share of it, before the wheel is
// not round: the seam gives a wheel the one inertia about every diameter.
const float ROUND_TOLERANCE = 0.0001f;

// How far apart along the car the two wheels of an axle may stand: a centimetre. The export's axle lines agree to the float, so
// the figure is only what a hand-authored vehicle's rounding may cost; a centimetre on a wheelbase of 2.5 m moves the inner
// Ackermann angle by under half a percent, and more is a stagger the steering geometry would average away.
const float AXLE_TOLERANCE = 0.01f;

struct Chassis
{
	float mass;
	float[<3>] centre; // of mass, in the vehicle's frame
	float[<3>] inertia; // about the centre, on the diagonal: pitch (x), yaw (y), roll (z)
	float friction;
}

// One road wheel and what holds it.
struct Corner
{
	sz fitting; // the wheel's, into the assembly's fittings, which draws it
	wheel::Def wheel; // what the seam builds it from
	float share; // of the chassis's weight it carries at rest
	vehicle::Brake brake;
	float drive_share; // of the gearbox's output torque; 0 for a wheel nothing drives
	float final_drive; // of the leg that drives it; 0 for a wheel nothing drives
}

// The engine's torque curve, points (rpm, N m) with revs rising, and the gears it drives through.
struct Drive
{
	float idle; // rpm
	float redline; // rpm
	float[<2>][MAX_CURVE] curve;
	sz curve_count;
	float[MAX_GEARS] ratios; // forward, falling
	sz gear_count;
	float reverse;
}

// The angles of the two steered wheels, rad, left positive.
struct Angles
{
	float left;
	float right;
}

struct Rig
{
	Chassis chassis;
	Corner[CORNERS] corners;
	float steering_lock; // rad: the centre-line wheel's turn at full lock, from which Ackermann gives each steered wheel's
	Drive drive;
	float standing_height; // how far the vehicle frame's origin stands above level ground at rest
	// What the springs were sized in, kept so that a rig whose centre or shares were moved can size them again, and so that a
	// prediction over the rig reads the ride's own figures.
	float gravity; // m/s2, down
	float ride_hertz; // the body's frequency on its springs
	float ride_damping_ratio;
}

// Derives the rig of `vehicle`, read from `assembly`, under the vehicle tuning `cited` and the game's tuning `game`, into
// `rig`. False, with the reason in `refusal`, where the vehicle is not a car the seam can build: other than two wheels abreast
// on each of two axles, the front pair steering and the rear pair not; a wheel with no body, with no suspension or not round;
// two wheels at one corner; a lock that turns the car about a point inside its track; a gravity not straight down; or more
// torque points or gears than a rig holds. `rig` is then not to be used.
fn bool derive(assembly::Assembly* assembly, vehicle::Vehicle* vehicle, vehicle_tuning::VehicleTuning* cited, tuning::Tuning* game, Rig* rig, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		Rig? derived = build(assembly, vehicle, cited, game, refusal);
		if (catch derived) return false;
		*rig = derived;
	};
	return true;
}

fn Rig? build(assembly::Assembly* assembly, vehicle::Vehicle* vehicle, vehicle_tuning::VehicleTuning* cited, tuning::Tuning* game, content::Refusal* refusal)
{
	String name = assembly.vehicle.str();
	if (!(game.gravity.y < 0.0f && game.gravity.x == 0.0f && game.gravity.z == 0.0f)) return refusal.refuse(
		"%s: a rig stands in a gravity straight down, not (%g, %g, %g)",
		name,
		game.gravity.x,
		game.gravity.y,
		game.gravity.z
	)~;
	check_wheels(assembly, vehicle, refusal)!;

	mass::Properties body = assembly.chassis();
	Rig rig = {
		.chassis = {
			.mass = (float)body.mass,
			.centre = (float[<3>])body.centre,
			.inertia = (float[<3>])body.inertia,
			.friction = game.vehicle.chassis_friction,
		},
		.steering_lock = cited.steering_lock,
		.standing_height = vehicle.standing_height(),
		.gravity = -game.gravity.y,
		.ride_hertz = cited.spring_hz,
		.ride_damping_ratio = cited.damping_ratio,
	};
	rig.drive = drive_of(vehicle, name, refusal)!;

	List{float} shares;
	if (!vehicle.static_load_shares(tmem, rig.chassis.centre, cited.min_load_share, &shares, refusal)) return content::REFUSED~;
	float[<3>] middle;
	foreach (&wheel : vehicle.wheels) middle += wheel.axle / (float)CORNERS;
	sz[CORNERS] at = { -1, -1, -1, -1 };
	foreach (i, &wheel : vehicle.wheels)
	{
		sz corner = (wheel.axle.z > middle.z ? FRONT_LEFT : REAR_LEFT) + (wheel.axle.x > middle.x ? 0 : 1);
		if (at[corner] >= 0) return refusal.refuse("%s: %s is a second wheel at the %s corner", name, assembly.fittings[wheel.fitting].id.str(), CORNER_NAMES[corner])~;
		at[corner] = (sz)i;
	}

	// Ackermann takes each axle as a line across the car, so the two wheels of an axle stand abreast.
	for (sz pair = 0; pair < 2; pair++)
	{
		vehicle::Wheel* left = &vehicle.wheels[at[2 * pair]];
		vehicle::Wheel* right = &vehicle.wheels[at[2 * pair + 1]];
		float stagger = math::abs(left.axle.z - right.axle.z);
		if (!(stagger <= AXLE_TOLERANCE)) return refusal.refuse(
			"%s: %s and %s are the %s axle's wheels, %g m apart along the car: a rig has two wheels abreast on each axle",
			name,
			assembly.fittings[left.fitting].id.str(),
			assembly.fittings[right.fitting].id.str(),
			pair == 0 ? "front" : "rear",
			stagger
		)~;
	}

	foreach (i, &wheel : vehicle.wheels)
	{
		String id = assembly.fittings[wheel.fitting].id.str();
		sz corner = (wheel.axle.z > middle.z ? FRONT_LEFT : REAR_LEFT) + (wheel.axle.x > middle.x ? 0 : 1);
		if (wheel.steered != (corner < REAR_LEFT)) return refusal.refuse(
			"%s: %s, a %s wheel, %s: a rig steers its front wheels and no other",
			name,
			id,
			CORNER_NAMES[corner],
			wheel.steered ? "steers" : "does not steer"
		)~;
		rig.corners[corner] = corner_of(assembly, vehicle, cited, game, &rig.chassis, (sz)i, shares[i], name, refusal)!;
	}

	// A lock whose turning circle is inside the track turns the car about a point between its wheels, which has no Ackermann
	// angle for the inner wheel: the stop is not derived from it.
	if (!(math::tan(rig.steering_lock) * rig.half_track() < rig.wheelbase())) return refusal.refuse("%s: a lock of %g rad turns the car about a point inside its track", name, rig.steering_lock)~;
	float limit = rig.steering_angles(1.0f).left;
	foreach (&corner : rig.corners) corner.wheel.steering_limit = limit;
	return rig;
}

// That the typed vehicle's road wheels are the assembly's spinning fittings, each once: a wheel with no body is refused, as is
// a spinning fitting no wheel rolls, whose body the chassis would leave out.
fn void? check_wheels(assembly::Assembly* assembly, vehicle::Vehicle* vehicle, content::Refusal* refusal)
{
	String name = assembly.vehicle.str();
	if (vehicle.wheels.len() != CORNERS) return refusal.refuse("%s: a rig has %d road wheels, the vehicle %d", name, CORNERS, vehicle.wheels.len())~;
	sz fittings = assembly.fittings.len();
	foreach (i, &wheel : vehicle.wheels)
	{
		if (wheel.fitting < 0 || wheel.fitting >= fittings) return refusal.refuse("%s: road wheel %d is fitting %d, which the assembly does not have", name, i, wheel.fitting)~;
		assembly::Fitting* fitting = &assembly.fittings[wheel.fitting];
		String id = fitting.id.str();
		if (!fitting.spin) return refusal.refuse("%s: %s is a road wheel of the vehicle and does not spin in the assembly", name, id)~;
		if (fitting.body.count == 0) return refusal.refuse("%s: %s has no body to weigh its wheel by", name, id)~;
		foreach (j, &other : vehicle.wheels)
		{
			if ((sz)j < (sz)i && other.fitting == wheel.fitting) return refusal.refuse("%s: %s is two road wheels", name, id)~;
		}
	}
	foreach (i, &fitting : assembly.fittings)
	{
		if (!fitting.spin) continue;
		bool rolls;
		foreach (&wheel : vehicle.wheels) rolls = rolls || wheel.fitting == (sz)i;
		if (!rolls) return refusal.refuse("%s: %s spins but the vehicle has no road wheel for it", name, fitting.id.str())~;
	}
}

// Road wheel `i` of the vehicle, whose load share is `share`, as the corner it stands at.
fn Corner? corner_of(
	assembly::Assembly* assembly,
	vehicle::Vehicle* vehicle,
	vehicle_tuning::VehicleTuning* cited,
	tuning::Tuning* game,
	Chassis* chassis,
	sz i,
	float share,
	String name,
	content::Refusal* refusal
)
{
	vehicle::Wheel* wheel = &vehicle.wheels[i];
	assembly::Fitting* fitting = &assembly.fittings[wheel.fitting];
	String id = fitting.id.str();
	if (wheel.hanger < 0 || wheel.hanger >= vehicle.hangers.len()) return refusal.refuse("%s: %s hangs from no suspension", name, id)~;
	// Skelly's articulation is the whole stroke of the axle's end: a wheel travels half of it each way about the loaded rest.
	float travel = 0.5f * vehicle.hangers[wheel.hanger].suspension.articulation;
	float drive_share;
	float final_drive;
	if (wheel.leg != vehicle::NONE)
	{
		if (wheel.leg < 0 || wheel.leg >= vehicle.legs.len()) return refusal.refuse("%s: %s is driven by a leg the vehicle does not have", name, id)~;
		sz driven;
		foreach (&other : vehicle.wheels) driven += other.leg == wheel.leg ? 1 : 0;
		drive_share = vehicle.legs[wheel.leg].share / (float)driven;
		final_drive = vehicle.legs[wheel.leg].final_drive;
	}

	// The wheel turns about its hub, which the golden puts at its centre of mass: its boxes' inertia about their own centre,
	// moved to the hub, with the mass the typed vehicle gives it.
	mass::Body[1] own = { fitting.body };
	mass::Properties weighed = mass::assembled(&own, assembly.boxes.array_view());
	float[<3>] inertia = (float[<3>])(weighed.inertia + mass::cuboid(weighed.mass, { }, weighed.centre - (mass::Vec3)wheel.axle));
	if (!(math::abs(
		inertia.y - inertia.z
	) <= ROUND_TOLERANCE * inertia.y)) return refusal.refuse("%s: %s is not round: its inertia is %g about one diameter and %g about the other", name, id, inertia.y, inertia.z)~;

	float gravity = -game.gravity.y;
	float[<3>] site = wheel.axle;
	float rest = wheel::sag(gravity, cited.spring_hz);
	float[<3>] anchor = site - wheel::HANG * rest;
	float sprung = chassis.mass * share;
	float reduced = wheel::reduced_mass(chassis.mass, chassis.inertia, wheel.mass, anchor - chassis.centre);
	return {
		.fitting = wheel.fitting,
		.wheel = {
			.site = site,
			.tyre = {
				.mass = wheel.mass,
				.axle_inertia = inertia.x,
				.diameter_inertia = inertia.y,
				.radius = wheel.radius,
				.width = wheel.width,
				.friction = 0.5f * (wheel.tyre.longitudinal.friction + wheel.tyre.lateral.friction),
				.rolling_resistance = cited.rolling_resistance,
				.sides = game.vehicle.tyre_sides,
			},
			.spring = wheel::spring(gravity, cited.spring_hz, cited.damping_ratio, sprung, reduced, travel, travel),
			.steered = wheel.steered,
			.steering = game.vehicle.steering,
			.hold = game.vehicle.hold,
		},
		.share = share,
		.brake = wheel.brake,
		.drive_share = drive_share,
		.final_drive = final_drive,
	};
}

// The engine and the gears of the vehicle's drive.
fn Drive? drive_of(vehicle::Vehicle* vehicle, String name, content::Refusal* refusal)
{
	if (vehicle.curve.len() > MAX_CURVE || vehicle.ratios.len() > MAX_GEARS) return refusal.refuse("%s: a rig holds up to %d torque points and %d gears", name, MAX_CURVE, MAX_GEARS)~;
	Drive drive = { .idle = vehicle.engine.idle, .redline = vehicle.engine.redline, .reverse = vehicle.gearbox.reverse };
	foreach (i, point : vehicle.curve) drive.curve[i] = point;
	drive.curve_count = vehicle.curve.len();
	foreach (i, ratio : vehicle.ratios) drive.ratios[i] = ratio;
	drive.gear_count = vehicle.ratios.len();
	return drive;
}

// --- the geometry the steering and the scenarios follow --------------------------------------------------------------

fn float Rig.front_z(&self) => 0.5f * (self.corners[FRONT_LEFT].wheel.site.z + self.corners[FRONT_RIGHT].wheel.site.z);

fn float Rig.rear_z(&self) => 0.5f * (self.corners[REAR_LEFT].wheel.site.z + self.corners[REAR_RIGHT].wheel.site.z);

// How far the steered axle stands ahead of the other.
fn float Rig.wheelbase(&self) => self.front_z() - self.rear_z();

// Half the steered axle's track.
fn float Rig.half_track(&self) => 0.5f * (self.corners[FRONT_LEFT].wheel.site.x - self.corners[FRONT_RIGHT].wheel.site.x);

// The whole car's mass, its wheels with it.
fn float Rig.total_mass(&self)
{
	float total = self.chassis.mass;
	foreach (&corner : self.corners) total += corner.wheel.tyre.mass;
	return total;
}

// The angles of the left and right front wheels for a steer command from -1 (right lock) to 1 (left lock): Ackermann, both
// tangent to circles about one point on the rear axle's line, the command scaling the tangent of the centre-line wheel's
// angle, so half a command is about half the turn at any speed.
fn Angles Rig.steering_angles(&self, float steer)
{
	float turn = math::abs(math::clamp(steer, -1.0f, 1.0f)) * math::tan(self.steering_lock);
	float length = self.wheelbase();
	float half = self.half_track();
	float inner = math::atan(length * turn / (length - half * turn));
	float outer = math::atan(length * turn / (length + half * turn));
	if (steer >= 0.0f) return { inner, outer };
	return { -outer, -inner };
}
