// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scripted target's path: waypoints run at set speeds. Its pose is a closed form of the simulation's step count,
// never a sum of steps, so it cannot drift and a replay with no commands reproduces it exactly (D-7AZD5LKLIELXLCGC).
// Nothing here reads a device or a clock, and nothing here knows a world: the simulation moves a body to the pose.
module darg::sim::target;

import darg::sim::frame;
import darg::sim::pose;
import std::math;
import std::math::quaternion;

// The most waypoints a path holds: enough to script any of the course's runs by hand.
const usz MAX_WAYPOINTS = 64;

// The most a target turns in one step: half of Box3D's cap on a body's rotation per step (pi/4), so a kinematic body
// always reaches its path's heading and f32 rounding never meets the cap (L-7LIDQMWPVVIQYZOF).
const double TURN_PER_STEP = math::PI / 8.0;

// How a target runs its waypoints: stopping at the last, from the last back to the first again and again, or to the
// last and back along the same segments.
enum Mode
{
	ONCE,
	LOOP,
	PINGPONG,
}

// A point of the path, and the speed in metres per second from it to the next.
struct Waypoint
{
	frame::Vec3 position;
	float speed;
}

// At least two waypoints and no segment of zero length: the course loader refuses anything else.
struct Path
{
	Mode mode;
	Waypoint[MAX_WAYPOINTS] waypoints;
	usz count;
}

// One move of a run: along a segment between two waypoints, either way.
struct Move
{
	frame::Vec3 from;
	frame::Vec3 to;
	double seconds;
}

// The pose after `tick` steps of `step_hz`. A run is its moves one after another, each heading along its segment, and
// between two moves the target stands at the waypoint and turns from the one's heading to the next's at
// TURN_PER_STEP, the shorter way round. A loop or a pingpong also turns after its last move, to set out again.
fn pose::Transform pose_at(Path* path, long tick, long step_hz)
{
	usz count = path.move_count();
	double t = (double)tick / (double)step_hz;
	double run = path.period(step_hz);
	t = path.mode == ONCE ? math::min(t, run) : t - run * math::floor(t / run);
	for (usz m = 0; m < count; m++)
	{
		Move move = path.move_of(m);
		bool last = m == count - 1 && path.mode == ONCE;
		if (t <= move.seconds || last)
		{
			float share = (float)math::min(t / move.seconds, 1.0);
			return { .position = math::lerp(move.from, move.to, share), .rotation = heading_rotation(move.yaw()) };
		}
		t -= move.seconds;
		double turn = path.turn_after(m);
		double seconds = turn_seconds(turn, step_hz);
		if (t <= seconds)
		{
			double share = seconds > 0.0 ? t / seconds : 1.0;
			return { .position = move.to, .rotation = heading_rotation(move.yaw() + turn * share) };
		}
		t -= seconds;
	}
	// Only a loop or a pingpong whose time rounds to its period reaches here: the next run's start.
	Move first = path.move_of(0);
	return { .position = first.from, .rotation = heading_rotation(first.yaw()) };
}

// Seconds for one run of the path: its moves and the turns between them.
fn double Path.period(&self, long step_hz)
{
	usz count = self.move_count();
	double total = 0.0;
	for (usz m = 0; m < count; m++)
	{
		total += self.move_of(m).seconds;
		if (m < count - 1 || self.mode != ONCE) total += turn_seconds(self.turn_after(m), step_hz);
	}
	return total;
}

// The turn about up that brings frame::FORWARD round to `yaw` radians, positive to the left.
fn Quat heading_rotation(double yaw) => quaternion::from_axis_angle{float}(frame::UP, (float)yaw);

// A move's heading as a yaw, positive to the left of frame::FORWARD.
fn double Move.yaw(&self)
{
	frame::Vec3 direction = self.to - self.from;
	return math::atan2((double)direction.dot(frame::LEFT), (double)direction.dot(frame::FORWARD));
}

// The moves of one run: each segment once for once and loop, out and back for pingpong.
fn usz Path.move_count(&self)
{
	switch (self.mode)
	{
		case ONCE:     return self.count - 1;
		case LOOP:     return self.count;
		case PINGPONG: return 2 * (self.count - 1);
	}
}

fn Move Path.move_of(&self, usz m)
{
	bool out = self.mode != PINGPONG || m < self.count - 1;
	usz segment = out ? m : 2 * (self.count - 1) - 1 - m;
	Waypoint from = self.waypoints[segment];
	Waypoint to = self.waypoints[(segment + 1) % self.count];
	double seconds = length_of(to.position - from.position) / (double)from.speed;
	return out ? { .from = from.position, .to = to.position, .seconds = seconds } : { .from = to.position, .to = from.position, .seconds = seconds };
}

// The length of `v`, squared in double: a displacement of 1e-30 m squares to zero in f32, and a segment of zero seconds
// would divide by zero in `pose_at`.
fn double length_of(frame::Vec3 v)
{
	double x = (double)v.x;
	double y = (double)v.y;
	double z = (double)v.z;
	return math::sqrt(x * x + y * y + z * z);
}

// The turn in radians from move `m`'s heading to the next move's, in (-pi, pi].
fn double Path.turn_after(&self, usz m)
{
	Move next = self.move_of((m + 1) % self.move_count());
	Move here = self.move_of(m);
	double turn = next.yaw() - here.yaw();
	while (turn > math::PI) turn -= 2.0 * math::PI;
	while (turn <= -math::PI) turn += 2.0 * math::PI;
	return turn;
}

fn double turn_seconds(double turn, long step_hz) => math::abs(turn) / (TURN_PER_STEP * (double)step_hz);
