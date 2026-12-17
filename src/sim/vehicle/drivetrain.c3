// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4's drive, pure, as the Goose S4 built it (D-FPHPJDPBSYO2GXX2): from the controls and how the wheels turn, which gear
// the gearbox is in and what each wheel is told. One shaft speed, the mean of the driven wheels' spin through their final
// drives, sets the revs; every step, coasting included, the gearbox takes the gear of the most torque at its output below the
// redline, or reverse for a negative throttle. Each driven wheel's motor targets the redline's spin through its gearing, with
// the throttle's share of the curve's torque at the present revs times its gearing and drive share; below idle the revs are
// held at idle, as a slipping clutch holds them, so the car pulls away on idle torque. A brake or the handbrake holds a wheel at
// zero spin with their torques added, and beats the throttle. Every figure is the rig's (rig.c3).
module darg::sim::drivetrain;

import darg::sim::controls;
import darg::sim::rig;
import darg::sim::wheel;
import std::math;

// The gear of a car in reverse; a forward gear is its index among the rig's ratios.
const int REVERSE = -1;

const float RPM_PER_RADIAN_PER_SECOND = 60.0f / (2.0f * (float)math::PI);

// The gear the drive is in and what each wheel is told.
struct Answer
{
	int gear;
	wheel::Command[rig::CORNERS] commands;
}

// The engine's torque at `rpm`, along its curve and held at the curve's ends past them.
fn float engine_torque(rig::Drive* drive, float rpm)
{
	float[<2>] first = drive.curve[0];
	if (rpm <= first.x) return first.y;
	for (sz i = 1; i < drive.curve_count; i++)
	{
		float[<2>] a = drive.curve[i - 1];
		float[<2>] b = drive.curve[i];
		if (rpm <= b.x) return a.y + (b.y - a.y) * (rpm - a.x) / (b.x - a.x);
	}
	return drive.curve[drive.curve_count - 1].y;
}

// The engine's revs at gear `ratio` with the gearbox's output at `shaft` rad/s, held at idle below it.
fn float revs(rig::Drive* drive, float ratio, float shaft) => math::max(drive.idle, math::abs(shaft) * ratio * RPM_PER_RADIAN_PER_SECOND);

// The forward gear for the gearbox's output at `shaft` rad/s: of the gears that keep the engine below its redline, the one that
// gives the most torque at the output; the top gear if none does.
fn int best_gear(rig::Drive* drive, float shaft)
{
	int best = (int)drive.gear_count - 1;
	float most = -1.0f;
	for (int gear = 0; gear < (int)drive.gear_count; gear++)
	{
		float ratio = drive.ratios[gear];
		float rpm = revs(drive, ratio, shaft);
		if (rpm > drive.redline) continue;
		float torque = engine_torque(drive, rpm) * ratio;
		if (torque > most)
		{
			most = torque;
			best = gear;
		}
	}
	return best;
}

fn float ratio_of(rig::Drive* drive, int gear) => gear == REVERSE ? drive.reverse : drive.ratios[gear];

// The gearbox's output speed the wheels show: the driven wheels' mean spin, in rad/s through their final drives.
fn float shaft_speed(rig::Rig* rig, float[rig::CORNERS] spins)
{
	float sum;
	int driven;
	foreach (i, &corner : rig.corners)
	{
		if (corner.drive_share <= 0.0f) continue;
		sum += spins[i] * corner.final_drive;
		driven++;
	}
	return driven == 0 ? 0.0f : sum / (float)driven;
}

// What corner `corner` is told in `gear` at `shaft`: a brake holds it at a stop with the brakes' torques added, else the throttle
// drives it through the gear and its leg towards the engine's redline, and with neither it turns free.
fn wheel::Command wheel_command(rig::Rig* rig, int gear, controls::Controls asked, sz corner, float steer_angle, float shaft)
{
	rig::Corner* held = &rig.corners[corner];
	float braking = math::clamp(asked.brake, 0.0f, 1.0f) * held.brake.pedal + math::clamp(asked.handbrake, 0.0f, 1.0f) * held.brake.handbrake;
	if (braking > 0.0f) return { .spin_speed = 0.0f, .spin_torque = braking, .steer_angle = steer_angle };
	float throttle = math::clamp(asked.throttle, -1.0f, 1.0f);
	float ratio = ratio_of(&rig.drive, gear);
	float gearing = ratio * held.final_drive;
	if (!(gearing > 0.0f) || throttle == 0.0f) return { .steer_angle = steer_angle };
	float redline = rig.drive.redline / RPM_PER_RADIAN_PER_SECOND / gearing;
	return {
		.spin_speed = throttle < 0.0f ? -redline : redline,
		.spin_torque = math::abs(throttle) * engine_torque(&rig.drive, revs(&rig.drive, ratio, shaft)) * gearing * held.drive_share,
		.steer_angle = steer_angle,
	};
}

// The gear and every wheel's command for `asked`, the wheels turning at `spins` rad/s (positive rolling forward).
fn Answer answer(rig::Rig* rig, controls::Controls asked, float[rig::CORNERS] spins)
{
	float shaft = shaft_speed(rig, spins);
	Answer out = { .gear = asked.throttle < 0.0f ? REVERSE : best_gear(&rig.drive, shaft) };
	rig::Angles angles = rig.steering_angles(asked.steer);
	foreach (i, &corner : rig.corners)
	{
		float angle = !corner.wheel.steered ? 0.0f : i == rig::FRONT_LEFT ? angles.left : angles.right;
		out.commands[i] = wheel_command(rig, out.gear, asked, i, angle, shaft);
	}
	return out;
}
