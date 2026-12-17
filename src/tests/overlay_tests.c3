// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the overlay says of a simulation (src/view/overlay.c3), read from the lines it makes: a car placed at a known speed, in a
// known gear, with a known command, on and off the ground, and what a refused and a good reload said. No window, no font.
module darg::tests::overlay_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::solid;
import darg::sim::drivetrain;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::rig;
import darg::sim::sim;
import darg::sim::wheel;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import darg::view::look;
import darg::view::overlay;
import std::collections::list;
import std::math;

const usz COLUMNS = 52;
const float TOLERANCE_MM = 0.15f;

// The car put 3 m above where it stood, going `speed` m/s along its nose: no tyre touches anything.
fn void lift(sim::Sim* sim, float speed)
{
	physics::Transform placed = solid::to_box3d(sim.home);
	sim.car.place(sim.home.position + frame::UP * 3.0f, placed.q, speed);
}

fn String line_with(String[] lines, String needle)
{
	foreach (line : lines) if (line.contains(needle)) return line;
	return "";
}

// The number after `label` on the line that holds it, or a huge one where there is none, so no comparison with it passes.
fn float number_after(String[] lines, String label)
{
	String line = line_with(lines, label);
	if (line.len == 0) return 1.0e30f;
	usz at = (usz)line.index_of(label)!!;
	String rest = line[at + label.len..].trim();
	usz end = 0;
	while (end < rest.len && (rest[end] == '-' || rest[end] == '+' || rest[end] == '.' || (rest[end] >= '0' && rest[end] <= '9'))) end++;
	float? parsed = rest[:end].to_float();
	return parsed ?? 1.0e30f;
}

fn void the_speed_is_worded_in_both_units() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		lift(&scene.sim, 10.0f);
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { }, COLUMNS);
		assert(lines[0] == "speed  36.0 km/h  (10.0 m/s)", "the first line is '%s'", lines[0]);
	};
}

fn void the_gear_and_the_revs_are_read_off_the_wheels() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		sim::Sim* sim = &scene.sim;
		rig::Rig* rig = &sim.car.rig;
		lift(sim, 10.0f);
		sim.car.gear = 2;
		String[] lines = overlay::lines(sim, &&(overlay::Facts) { }, COLUMNS);
		assert(line_with(lines, "gear   3").len > 0, "third gear is not worded as 3: %s", lines[1]);
		// The shaft turns at the driven wheels' spin through their final drive; the revs are that through the gear's ratio.
		float shaft;
		foreach (&corner : rig.corners)
		{
			if (corner.drive_share > 0.0f)
			{
				shaft = 10.0f / corner.wheel.tyre.radius * corner.final_drive;
				break;
			}
		}
		float expected = math::max(rig.drive.idle, shaft * rig.drive.ratios[2] * drivetrain::RPM_PER_RADIAN_PER_SECOND);
		float revs = number_after(lines, "revs");
		assert(math::abs(revs - expected) <= expected * 0.01f + 1.0f, "revs read %g, the wheels' %g through third gear's %g give %g", revs, shaft, rig.drive.ratios[2], expected);
		sim.car.gear = drivetrain::REVERSE;
		lines = overlay::lines(sim, &&(overlay::Facts) { }, COLUMNS);
		assert(line_with(lines, "gear   R").len > 0, "reverse is not worded as R: %s", lines[1]);
	};
}

fn void the_command_in_force_is_shown_held_to_its_range() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		overlay::Facts facts = { .command = { .throttle = 0.75f, .brake = 0.25f, .steer = -0.5f, .handbrake = 1.0f, .reset = true } };
		String[] lines = overlay::lines(&scene.sim, &facts, COLUMNS);
		assert(line_with(lines, "steer    -0.50  reset yes").len > 0, "the reset is not shown: %s", lines[3]);
		assert(line_with(lines, "throttle 0.75  brake 0.25  handbrake 1.00").len > 0, "the pedals are not shown: %s", lines[2]);
		assert(line_with(lines, "steer    -0.50").len > 0, "the steer is not shown: %s", lines[3]);
		// The simulation obeys the command held to its range, and so is shown that.
		facts.command = { .throttle = 3.0f, .brake = -1.0f, .steer = 2.0f };
		lines = overlay::lines(&scene.sim, &facts, COLUMNS);
		assert(line_with(lines, "throttle 1.00  brake 0.00  handbrake 0.00").len > 0, "a pedal beyond its range is shown as asked: %s", lines[2]);
		assert(line_with(lines, "steer    +1.00  reset no").len > 0, "a steer beyond its range, with no reset, is shown as asked: %s", lines[3]);
	};
}

// The shortest line the look may give (`look::OVERLAY_LEAST_COLUMNS`) is the longest line of the overlay's own words with the
// shipped figures and the command at its extremes: at that length no row of it is wrapped, and one column less wraps one, so
// the figure is held both ways. Figures past the shipped ones are held to wrap, not to fit, by the next test.
fn void the_least_columns_a_look_may_give_is_the_longest_fixed_line() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		lift(&scene.sim, 27.7f);
		scene.sim.car.gear = drivetrain::REVERSE;
		overlay::Facts widest = { .command = { .throttle = 1.0f, .brake = 1.0f, .steer = -1.0f, .handbrake = 1.0f, .reset = true } };
		usz unwrapped = overlay::lines(&scene.sim, &widest, 200).len;
		usz least = (usz)look::OVERLAY_LEAST_COLUMNS;
		String[] at_least = overlay::lines(&scene.sim, &widest, least);
		assert(at_least.len == unwrapped, "at the least columns, %d, the overlay wraps: %d rows for %d", least, at_least.len, unwrapped);
		usz one_short = overlay::lines(&scene.sim, &widest, least - 1).len;
		assert(one_short > unwrapped, "at %d columns the overlay still fits in %d rows: the least is not the longest line", least - 1, one_short);
	};
}

// A figure wider than the shipped ones, a speed of three digits and a steering torque of seven, wraps at its spaces and keeps
// every digit, however few columns the look gives.
fn void figures_wider_than_the_shipped_ones_wrap_and_lose_no_digit() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		lift(&scene.sim, 60.0f);
		scene.sim.tuning.vehicle.steering.max_torque = 1234567.0f;
		scene.sim.tuning.vehicle.steering.hertz = 1000000.0f;
		overlay::Facts facts;
		usz least = (usz)look::OVERLAY_LEAST_COLUMNS;
		String[] lines = overlay::lines(&scene.sim, &facts, least);
		foreach (line : lines) assert(line.len <= least, "a row of %d characters in %d columns: '%s'", line.len, least, line);
		assert(line_with(lines, "1234567").len > 0, "the steering torque lost a digit or was cut");
		assert(line_with(lines, "1000000").len > 0, "the steering frequency lost a digit or was cut");
		String[] narrow = overlay::lines(&scene.sim, &facts, 20);
		foreach (line : narrow) assert(line.len <= 20, "a row of %d characters in 20 columns: '%s'", line.len, line);
		assert(line_with(narrow, "216.0 km/h").len > 0, "a three-digit speed was cut by the wrap");
		assert(line_with(narrow, "60.0 m/s").len > 0, "the speed in m/s was cut by the wrap");
	};
}

// F5 reads nothing under a script, so the overlay's last line is the script's status then: its path, its frame and its segment.
fn void under_a_script_the_overlay_tells_of_the_script_and_not_of_a_reload() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		overlay::Facts facts = { .reload = "reload: nothing", .script = "content/scripts/corner.json", .script_frame = 120, .script_segment = 0, .script_segments = 2 };
		String[] lines = overlay::lines(&scene.sim, &facts, COLUMNS);
		assert(line_with(lines, "reload").len == 0, "a script's overlay speaks of a reload: '%s'", line_with(lines, "reload"));
		assert(lines[lines.len - 2] == "script  content/scripts/corner.json", "the script's path reads '%s'", lines[lines.len - 2]);
		assert(lines[lines.len - 1] == "frame 120  segment 1 of 2", "the script's status reads '%s'", lines[lines.len - 1]);
		facts.script_segment = 2;
		facts.script_frame = 540;
		lines = overlay::lines(&scene.sim, &facts, COLUMNS);
		assert(lines[lines.len - 1] == "frame 540  the script has ended", "a script that has run out reads '%s'", lines[lines.len - 1]);
		overlay::Facts by_hand = { .reload = "reload: nothing" };
		lines = overlay::lines(&scene.sim, &by_hand, COLUMNS);
		assert(lines[lines.len - 1] == "reload: nothing" && line_with(lines, "script").len == 0, "a drive by hand shows the reload and no script: '%s'", lines[lines.len - 1]);
	};
}

fn void a_car_in_the_air_has_every_wheel_off_the_ground_at_rest() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		lift(&scene.sim, 0.0f);
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { }, COLUMNS);
		foreach (name : rig::CORNER_NAMES)
		{
			String line = line_with(lines, name);
			assert(line.len > 0, "no line for the %s wheel", name);
			assert(line.contains("air") && !line.contains("ground"), "the %s wheel in the air reads '%s'", name, line);
			// Placed with each hub at its site, the spring stands at its rest, so there is no travel from it.
			float travel = number_after({ line }, "air");
			assert(math::abs(travel) <= TOLERANCE_MM, "the %s wheel reads %g mm from rest, placed at rest", name, travel);
		}
	};
}

fn void a_car_standing_on_the_ground_has_every_wheel_on_it() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		for (int i = 0; i < 240; i++) scene.sim.step(command::IDLE);
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { }, COLUMNS);
		foreach (name : rig::CORNER_NAMES)
		{
			String line = line_with(lines, name);
			assert(line.contains("ground") && !line.contains("air"), "the %s wheel at rest on the ground reads '%s'", name, line);
			float travel = number_after({ line }, "ground");
			assert(math::abs(travel) < 15.0f, "the %s wheel stands %g mm from its spring's rest after settling", name, travel);
		}
	};
}

// Everything of a simulation the overlay reads, as the bits of its numbers: the tick, the gear, each wheel's held command, the
// poses of the chassis and the wheels, what each wheel says of itself (`car.read`, the drivetrain's state with it), and the
// pose and the velocities of every body Box3D holds for it: the chassis, the wheels, every target and every prop.
alias Words = List{uint};

fn void put_floats(Words* words, float ...values)
{
	foreach (value : values) words.push(bitcast(value, uint));
}

fn void put_vec(Words* words, frame::Vec3 value) => put_floats(words, value.x, value.y, value.z);

fn void put_transform(Words* words, pose::Transform at)
{
	put_vec(words, at.position);
	foreach (part : at.rotation.v) put_floats(words, part);
}

fn void put_pose(Words* words, pose::Pose* held)
{
	put_transform(words, held.previous);
	put_transform(words, held.current);
}

fn void put_body(Words* words, BodyId body)
{
	physics::Pos position = physics::body_get_position(body);
	physics::Quat rotation = physics::body_get_rotation(body);
	physics::Vec3 linear = physics::body_get_linear_velocity(body);
	physics::Vec3 angular = physics::body_get_angular_velocity(body);
	put_floats(words, position.x, position.y, position.z, rotation.v.x, rotation.v.y, rotation.v.z, rotation.s);
	put_floats(words, linear.x, linear.y, linear.z, angular.x, angular.y, angular.z);
}

fn Words seen(sim::Sim* sim)
{
	Words words;
	words.tinit();
	words.push((uint)((ulong)sim.tick & 0xFFFFFFFF));
	words.push((uint)((ulong)sim.tick >> 32));
	words.push((uint)sim.car.gear);
	put_pose(&words, &sim.body);
	foreach (&held : sim.wheels) put_pose(&words, held);
	put_body(&words, sim.car.chassis);
	foreach (&wheel : sim.car.wheels)
	{
		put_body(&words, wheel.body);
		put_floats(&words, wheel.held.spin_speed, wheel.held.spin_torque, wheel.held.steer_angle);
	}
	wheel::State[rig::CORNERS] states = sim.car.read((float)sim.step_seconds() / (float)sim.tuning.sub_steps);
	foreach (&state : states)
	{
		put_floats(&words, state.travel, state.spin_speed, state.steering_angle, state.load, state.separation, state.angular_separation, state.step_impulse);
		put_vec(&words, state.friction_force);
		words.push(state.grounded ? 1u : 0u);
		words.push(state.touches_chassis ? 1u : 0u);
	}
	foreach (&target : sim.course.targets)
	{
		put_pose(&words, &target.pose);
		put_body(&words, target.solid.body);
	}
	foreach (&prop : sim.course.props)
	{
		put_pose(&words, &prop.pose);
		put_body(&words, prop.solid.body);
	}
	return words;
}

// The first word two snapshots differ in, or their length when they are the same.
fn usz first_difference(Words* a, Words* b)
{
	if (a.len() != b.len()) return (usz)math::min(a.len(), b.len());
	foreach (i, word : a) if (word != (*b)[i]) return (usz)i;
	return (usz)a.len();
}

// What the overlay reads it leaves as it found it, in a car that is moving, in gear, with a command given and a reload said.
fn void the_overlay_leaves_every_figure_of_the_simulation_as_it_found_it() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		for (int i = 0; i < 90; i++) scene.sim.step({ .throttle = 1.0f, .steer = 0.3f });
		scene.sim.car.gear = 1;
		overlay::Facts facts = { .command = { .throttle = 0.5f, .reset = true }, .content = "content", .reload = overlay::refused("a reason") };
		Words before = seen(&scene.sim);
		overlay::lines(&scene.sim, &facts, COLUMNS);
		Words after = seen(&scene.sim);
		usz at = first_difference(&before, &after);
		assert(at == (usz)before.len() && before.len() == after.len(), "the overlay changed the simulation: word %d of %d is not as it was", at, before.len());
	};
}

fn void the_overlay_reads_the_simulation_and_changes_nothing() @test
{
	@pool()
	{
		// Two runs of the same drive, one looked at by the overlay at every step and one not, are the same run to the bit.
		sim_scene::Scene looked;
		looked.open(fixtures::fixture_course_texts());
		defer looked.close();
		sim_scene::Scene unseen;
		unseen.open(fixtures::fixture_course_texts());
		defer unseen.close();
		for (int i = 0; i < 90; i++)
		{
			overlay::lines(&looked.sim, &&(overlay::Facts) { .reload = "reload refused: x" }, COLUMNS);
			looked.sim.step({ .throttle = 1.0f, .steer = 0.3f });
			unseen.sim.step({ .throttle = 1.0f, .steer = 0.3f });
		}
		assert(looked.sim.tick == unseen.sim.tick && looked.sim.tick == 90, "the runs are at ticks %d and %d", looked.sim.tick, unseen.sim.tick);
		assert(looked.sim.speed() > 0.5f, "the run did not move: %g m/s", looked.sim.speed());
		assert(sim_scene::same_bits(looked.sim.body.current.position, unseen.sim.body.current.position), "the overlay's look moved the car");
		assert(bitcast(looked.sim.speed(), uint) == bitcast(unseen.sim.speed(), uint), "the overlay's look changed the speed");
	};
}

fn void a_refused_reload_is_worded_in_lines_that_fit_and_lose_nothing() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		String message = "tuning override: vehicle.steering.hertz must be positive, got -3; nothing was changed in the running drive";
		String said = overlay::refused(message);
		assert(said == string::tformat("reload refused: %s", message), "the refusal is worded '%s'", said);
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { .reload = said }, COLUMNS);
		usz first = lines.len;
		foreach (i, line : lines) if (line.starts_with("reload refused: ")) first = (usz)i;
		assert(first < lines.len, "no line says the reload was refused");
		assert(first + 1 < lines.len, "the refusal fits one line and so does not test the wrapping");
		DString joined;
		joined.tinit();
		foreach (i, line : lines[first..])
		{
			assert(line.len <= COLUMNS, "'%s' is %d characters of %d", line, line.len, COLUMNS);
			joined.append(i == 0 ? line : line.trim());
			if ((usz)i + 1 < lines.len - first) joined.append_char(' ');
		}
		assert(joined.str_view() == said, "the wrapped refusal reads '%s', not '%s'", joined.str_view(), said);
	};
}

fn void a_good_reload_is_worded_with_where_the_drive_restarts() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { .reload = overlay::reloaded("start") }, COLUMNS);
		assert(line_with(lines, "reload: the drive restarts at \"start\"").len > 0, "the good reload is not worded");
		assert(line_with(lines, "refused").len == 0, "a good reload reads as refused");
		lines = overlay::lines(&scene.sim, &&(overlay::Facts) { }, COLUMNS);
		assert(line_with(lines, "reload: none yet").len > 0, "before a reload the overlay says none has been");
	};
}

fn void a_word_longer_than_a_line_is_cut_and_a_cut_leaves_a_character_whole() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		// One ASCII letter and then two-byte characters, so that a cut at a line's length falls between the bytes of one.
		String word = "xééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééé";
		String[] lines = overlay::lines(&scene.sim, &&(overlay::Facts) { .reload = word }, COLUMNS);
		usz found;
		foreach (line : lines)
		{
			if (!line.contains("é")) continue;
			found += line.len;
			assert(line.len <= COLUMNS, "'%s' is %d bytes of %d", line, line.len, COLUMNS);
			// A line ends on a whole character: not on a lead byte, whose continuation the next line would then start with.
			assert((line[^1] & 0xC0) != 0xC0, "'%s' ends in the middle of a character", line);
			String body = line.trim();
			assert((body[0] & 0xC0) != 0x80, "'%s' starts in the middle of a character", line);
		}
		assert(found >= word.len, "the cut lost text: %d of %d bytes", found, word.len);
	};
}
