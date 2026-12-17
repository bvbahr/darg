// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W11's tests stand on, tried on their own: the theory of a wall, a strip and a step, how far a chassis and its tyres reach,
// what a run's end reads of a step, and the traces a gate must refuse (the gates of src/sources_tests/obstacle_tests.c3 read
// these, so a mistake in one would be a mistake in a gate).
module darg::tests::obstacle_helper_tests;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::fenders;
import darg::box_car::obstacle;
import darg::box_car::spec;
import darg::physics;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;
const float SIDE = 0.7071068f; // sin and cos of 45 degrees, half a quarter turn's half angle
const float APPROACH = 8.0f;

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

// ---- the theory ----

fn void a_sub_step_carries_the_car_as_far_as_its_speed_and_rate_say() @test
{
	assert(near(theory::sub_step_travel(25.0f, 60, 4), 25.0f / 240.0f), "a sub-step of 1/240 s at 25 m/s is %g m", theory::sub_step_travel(25.0f, 60, 4));
	assert(near(theory::sub_step_travel(25.0f, 240, 8), 25.0f / 1920.0f), "a sub-step of 1/1920 s at 25 m/s is %g m", theory::sub_step_travel(25.0f, 240, 8));
	assert(theory::sub_step_travel(25.0f, 60, 4) > 2.0f * 0.025f, "a wall of 0.05 m is not thinner than a sub-step at 60 Hz");
}

// The shipped box car, worked by hand: the tub's front stands at -0.2 + 2.2 m, the front tyres' at their hub and 0.375 m.
fn void the_tub_leads_the_front_tyres_by_what_the_spec_says() @test
{
	spec::Spec spec = documents::the_spec();
	assert(near(theory::chassis_front(&spec), 2.0f), "the tub's front is %g ahead of the origin, not 2", theory::chassis_front(&spec));
	float front_hub = math::max(spec.wheels[0].hub.z, spec.wheels[1].hub.z);
	assert(near(theory::tyre_front(&spec), front_hub + 0.375f), "the tyres' front is %g, not the front hub's %g and the radius", theory::tyre_front(&spec), front_hub);
	assert(near(theory::tub_lead(&spec), 2.0f - theory::tyre_front(&spec)), "the tub leads by %g", theory::tub_lead(&spec));
	assert(theory::tub_lead(&spec) > 0.0f, "the tub does not lead the tyres, so the chassis does not meet a wall first");
	// The fender probes stand inside the tub's front, so the chassis's front is the tub's.
	fenders::Fenders probes = documents::the_fenders();
	for (sz corner = 0; corner < spec::WHEELS; corner++)
	{
		float front = probes.centre(&spec, corner).z + probes.half.z;
		assert(front < theory::chassis_front(&spec), "corner %d's probe reaches %g, past the tub's front", (int)corner, front);
	}
}

fn void the_tub_hangs_over_the_ground_and_the_step_is_lower() @test
{
	spec::Spec spec = documents::the_spec();
	assert(near(theory::tub_height(&spec), spec.lift() + 0.62f - 0.3f), "the tub's underside is %g up", theory::tub_height(&spec));
	assert(theory::tub_height(&spec) > 0.25f, "a step of 0.25 m is not lower than the tub's underside at %g", theory::tub_height(&spec));
}

fn void a_coasting_car_loses_its_speed_to_the_tyres_rolling_drag() @test
{
	spec::Spec spec = documents::the_spec();
	float decel = theory::coast_deceleration(&spec);
	assert(near(decel, spec.rolling_resistance * spec.whole_mass * spec.gravity / theory::effective_mass(&spec)), "the deceleration is %g", decel);
	assert(near(decel, 0.1419f, 0.0005f), "the deceleration is %g, not the hand's 0.1419", decel);
	assert(near(theory::coast_share(&spec, 25.0f, 4.0f), 1.0f - decel * 4.0f / 25.0f), "the share after 4 s is %g", theory::coast_share(&spec, 25.0f, 4.0f));
	assert(near(theory::coast_distance(&spec, 1.2f), 1.2f * 1.2f / (2.0f * decel)), "the distance is %g", theory::coast_distance(&spec, 1.2f));
	assert(near(theory::coast_distance(&spec, 2.4f), 4.0f * theory::coast_distance(&spec, 1.2f)), "twice the speed does not coast four times as far");
}

fn void lifting_a_car_over_a_step_takes_its_height_in_energy() @test
{
	assert(near(theory::climb_energy_share(0.25f, 8.0f, 9.81f), 2.0f * 9.81f * 0.25f / 64.0f), "the share is %g", theory::climb_energy_share(0.25f, 8.0f, 9.81f));
	assert(near(theory::climb_energy_share(0.5f, 8.0f, 9.81f), 2.0f * theory::climb_energy_share(0.25f, 8.0f, 9.81f)), "twice the height does not take twice the energy");
}

// ---- the reach ----

fn void the_chassis_reaches_as_far_as_its_tub_and_probes_do_in_its_own_frame() @test
{
	spec::Spec spec = documents::the_spec();
	fenders::Fenders probes = documents::the_fenders();
	harness::Sample level = { .chassis = { .p = { 0.0f, 1.0f, 10.0f }, .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } } };
	assert(near(motion::chassis_front(&spec, &probes, &level), 12.0f), "a level chassis at z 10 reaches %g, not 12", motion::chassis_front(&spec, &probes, &level));
	// Turned a quarter about up, the chassis's x is the world's -z: the probes' outer faces, 0.74 + 0.12 out, lead the tub's 0.6.
	harness::Sample turned = { .chassis = { .p = { 0.0f, 1.0f, 10.0f }, .q = { { 0.0f, SIDE, 0.0f }, SIDE } } };
	assert(near(motion::chassis_front(&spec, &probes, &turned), 10.86f), "a turned chassis at z 10 reaches %g, not 10.86", motion::chassis_front(&spec, &probes, &turned));
}

fn void the_tyres_reach_as_far_as_the_furthest_hub_and_the_radius() @test
{
	spec::Spec spec = documents::the_spec();
	harness::Sample sample;
	foreach (i, &body : sample.bodies) body.p.z = 5.0f + (float)i;
	assert(near(motion::tyre_front(&spec, &sample), 8.0f + spec.tyre_radius), "the tyres reach %g, not the last hub's and the radius", motion::tyre_front(&spec, &sample));
}

// `count` samples at 60 Hz, the chassis level at `at`, still, with every hub at (0, `hub_y`, `hub_z`).
fn List{harness::Sample} still(int count, float at, float hub_y, float hub_z)
{
	List{harness::Sample} trace;
	trace.tinit();
	for (int tick = 0; tick < count; tick++)
	{
		harness::Sample sample = { .tick = tick, .time = harness::time_of(tick, 60) };
		sample.chassis = { .p = { 0.0f, 0.65f, at }, .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } };
		foreach (&body : sample.bodies)
		{
			body.p = { 0.0f, hub_y, hub_z };
			body.q = { { 0.0f, 0.0f, 0.0f }, 1.0f };
		}
		trace.push(sample);
	}
	return trace;
}

fn void a_reach_is_the_furthest_over_the_trace_and_the_last_at_its_end() @test
{
	@pool()
	{
		spec::Spec spec = documents::the_spec();
		fenders::Fenders probes = documents::the_fenders();
		List{harness::Sample} trace = still(5, 0.0f, 0.4f, 0.0f);
		trace[1].chassis.p.z = 3.0f;
		trace[2].chassis.p.z = 1.0f;
		trace[4].chassis.p.z = 2.0f;
		trace[1].bodies[2].p.z = 4.0f;
		trace[3].bodies[0].p.z = 2.0f;
		obstacle::Reach reach = obstacle::reach_of(&spec, &probes, trace.array_view());
		assert(near(reach.chassis_max, 5.0f), "the chassis reached %g, not 5", reach.chassis_max);
		assert(near(reach.chassis_end, 4.0f), "the chassis ended at %g, not 4", reach.chassis_end);
		assert(near(reach.tyre_max, 4.0f + spec.tyre_radius), "the tyres reached %g, not 4 and the radius", reach.tyre_max);
		assert(near(reach.tyre_end, spec.tyre_radius), "the tyres ended at %g, not the radius", reach.tyre_end);
	};
}

fn void a_tyre_is_as_deep_in_a_box_as_its_sphere_is() @test
{
	@pool()
	{
		spec::Spec spec = documents::the_spec();
		List{harness::Sample} trace = still(3, 0.0f, 5.0f, 5.0f);
		trace[1].bodies[3].p = { 0.0f, 0.5f, 0.0f };
		float[<3>] half = { 1.0f, 0.5f, 1.0f };
		float[<3>] centre = { 0.0f, 0.5f, 0.0f };
		assert(near(
			obstacle::deepest_in_box(&spec, trace.array_view(), centre, half),
			spec.tyre_radius + 0.5f
		), "the deepest is %g", obstacle::deepest_in_box(&spec, trace.array_view(), centre, half));
	};
}

// ---- what a gate must refuse ----

fn void an_empty_or_short_trace_is_not_contiguous_for_the_seconds_asked() @test
{
	@pool()
	{
		List{harness::Sample} empty;
		empty.tinit();
		assert(!motion::contiguous(empty.array_view(), 60, 1.0f), "an empty trace covers a second");
		assert(!motion::contiguous(empty.array_view(), 60, 0.0f), "an empty trace covers no time");
		List{harness::Sample} one = still(1, 0.0f, 0.4f, 0.0f);
		assert(!motion::contiguous(one.array_view(), 60, 0.0f), "a trace of the start alone covers no time");
		List{harness::Sample} half = still(31, 0.0f, 0.4f, 0.0f);
		assert(!motion::contiguous(half.array_view(), 60, 1.0f), "half a second covers a second");
		List{harness::Sample} full = still(61, 0.0f, 0.4f, 0.0f);
		assert(motion::contiguous(full.array_view(), 60, 1.0f), "a second does not cover a second");
		assert(!motion::contiguous(full.array_view(), 60, 1.1f), "a second covers 1.1 s");
	};
}

fn void a_trace_with_a_hidden_sample_is_not_contiguous() @test
{
	@pool()
	{
		float zero = 0.0f;
		List{harness::Sample} nan_time = still(61, 0.0f, 0.4f, 0.0f);
		nan_time[30].time = zero / zero;
		assert(!motion::contiguous(nan_time.array_view(), 60, 1.0f), "a NaN timestamp in the middle is contiguous");
		List{harness::Sample} out_of_order = still(61, 0.0f, 0.4f, 0.0f);
		harness::Sample swapped = out_of_order[20];
		out_of_order[20] = out_of_order[21];
		out_of_order[21] = swapped;
		assert(!motion::contiguous(out_of_order.array_view(), 60, 1.0f), "two samples out of order are contiguous");
		List{harness::Sample} gap = still(61, 0.0f, 0.4f, 0.0f);
		gap.remove_at(30);
		assert(!motion::contiguous(gap.array_view(), 60, 1.0f), "a trace with a sample missing is contiguous");
		List{harness::Sample} ends = still(61, 0.0f, 0.4f, 0.0f);
		List{harness::Sample} first_and_last;
		first_and_last.tinit();
		first_and_last.push(ends[0]);
		first_and_last.push(ends[60]);
		assert(!motion::contiguous(first_and_last.array_view(), 60, 1.0f), "a trace of its first and last samples alone is contiguous");
		assert(!motion::contiguous(ends.array_view(), 120, 1.0f), "a trace at 60 Hz is contiguous at 120 Hz");
	};
}

fn void a_zero_rate_or_a_bad_duration_is_not_contiguous() @test
{
	@pool()
	{
		float zero = 0.0f;
		List{harness::Sample} two = still(2, 0.0f, 0.4f, 0.0f);
		two[1].time = 1.0f;
		two[1].tick = 1;
		assert(!motion::contiguous(two.array_view(), 0, 1.0f), "a rate of zero is contiguous");
		assert(!motion::contiguous(two.array_view(), -1, 1.0f), "a negative rate is contiguous");
		List{harness::Sample} full = still(61, 0.0f, 0.4f, 0.0f);
		assert(motion::contiguous(full.array_view(), 60, 1.0f), "the control is not contiguous");
		assert(!motion::contiguous(full.array_view(), 60, -1.0f), "a negative duration is contiguous");
		assert(!motion::contiguous(full.array_view(), 60, zero / zero), "a NaN duration is contiguous");
		assert(!motion::contiguous(full.array_view(), 60, 1.0f / zero), "an infinite duration is contiguous");
	};
}

fn void a_run_reaches_only_a_duration_no_one_can_ask_for_never() @test
{
	@pool()
	{
		float zero = 0.0f;
		List{harness::Sample} full = still(61, 0.0f, 0.4f, 0.0f);
		assert(motion::reaches_at_least(full.array_view(), 60, 1.0f), "the control does not reach a second");
		assert(!motion::reaches_at_least(full.array_view(), 60, -1.0f), "a run reaches -1 s");
		assert(!motion::reaches_at_least(full.array_view(), 60, -1.0f / zero), "a run reaches minus infinity");
		assert(!motion::reaches_at_least(full.array_view(), 60, 1.0f / zero), "a run reaches infinity");
		assert(!motion::reaches_at_least(full.array_view(), 60, zero / zero), "a run reaches NaN seconds");
		assert(!motion::reaches_at_least(full.array_view(), 0, 1.0f), "a run reaches a second at no rate");
		assert(!motion::reaches_at_least(full.array_view(), 60, 1.0e30f), "a run reaches 1e30 s");
	};
}

fn void a_run_a_whole_tick_short_does_not_reach_the_seconds_even_at_a_high_rate() @test
{
	@pool()
	{
		// 0 to 999 at 1000 Hz is 0.999 s: a millisecond short of a second, which a fixed slack in seconds would pass.
		List{harness::Sample} trace;
		trace.tinit();
		for (int tick = 0; tick < 1000; tick++) trace.push({ .tick = tick, .time = harness::time_of(tick, 1000) });
		assert(!motion::reaches_at_least(trace.array_view(), 1000, 1.0f), "a tick short of a second reaches it");
		assert(motion::reaches_at_least(trace.array_view(), 1000, 0.999f), "0.999 s does not reach 0.999 s");
		trace.push({ .tick = 1000, .time = harness::time_of(1000, 1000) });
		assert(motion::reaches_at_least(trace.array_view(), 1000, 1.0f), "a whole second does not reach a second");
	};
}

fn void a_trace_longer_than_the_run_asked_is_not_contiguous() @test
{
	@pool()
	{
		// A 15 s trace with a moving sample at 13.5 s: read as a 14 s run it would pass and settle at nothing.
		List{harness::Sample} trace = still(901, 0.0f, 0.4f, 0.0f);
		trace[810].velocity.x = 0.2f;
		assert(!motion::contiguous(trace.array_view(), 60, 14.0f), "15 s is contiguous as 14 s");
		assert(motion::contiguous(trace.array_view(), 60, 15.0f), "15 s is not contiguous as 15 s");
	};
}

fn void a_nan_timestamp_cannot_hide_a_moving_sample_from_the_settle() @test
{
	@pool()
	{
		float zero = 0.0f;
		List{harness::Sample} trace = still(841, 0.0f, 0.4f, 0.0f);
		trace[810].time = zero / zero;
		trace[810].velocity.x = 0.2f;
		assert(near(obstacle::settle_speed(trace.array_view()), 0.0f), "the hidden sample was read after all");
		assert(!motion::contiguous(trace.array_view(), 60, 14.0f), "a trace with a hidden moving sample is contiguous");
	};
}

fn void a_trace_is_finite_if_it_has_samples_and_all_are() @test
{
	@pool()
	{
		List{harness::Sample} empty;
		empty.tinit();
		assert(!obstacle::all_finite(empty.array_view()), "an empty trace is finite");
		List{harness::Sample} trace = still(3, 0.0f, 0.4f, 0.0f);
		assert(obstacle::all_finite(trace.array_view()), "a finite trace is not");
		float zero = 0.0f;
		trace[2].velocity.z = zero / zero;
		assert(!obstacle::all_finite(trace.array_view()), "a trace with a NaN in its last sample is finite");
	};
}

fn void the_settle_reads_only_the_last_second() @test
{
	@pool()
	{
		List{harness::Sample} trace = still(181, 0.0f, 0.4f, 0.0f);
		trace[30].velocity.z = 3.0f; // 0.5 s in: before the last second
		assert(near(obstacle::settle_speed(trace.array_view()), 0.0f), "a speed 2.5 s before the end is read as %g", obstacle::settle_speed(trace.array_view()));
		trace[150].velocity = { 0.3f, 0.0f, 0.4f }; // 2.5 s in: inside it
		assert(near(obstacle::settle_speed(trace.array_view()), 0.5f), "a ground speed of 0.5 in the last second reads %g", obstacle::settle_speed(trace.array_view()));
	};
}

fn void the_rollback_is_from_the_furthest_forward_and_the_rebound_is_the_fastest_back() @test
{
	@pool()
	{
		List{harness::Sample} trace = still(5, 0.0f, 0.4f, 0.0f);
		float[] zs = { 0.0f, 3.0f, 2.0f, 1.0f, 2.5f };
		foreach (i, z : zs) trace[i].chassis.p.z = z;
		assert(near(obstacle::peak_rollback(trace.array_view()), 2.0f), "the car rolled back %g, not 2", obstacle::peak_rollback(trace.array_view()));
		trace[2].velocity.z = -0.7f;
		trace[3].velocity.z = -0.4f;
		trace[4].velocity.z = 5.0f;
		assert(near(obstacle::peak_rebound(trace.array_view()), 0.7f), "the rebound is %g, not 0.7", obstacle::peak_rebound(trace.array_view()));
		List{harness::Sample} forward = still(3, 0.0f, 0.4f, 0.0f);
		forward[2].velocity.z = 4.0f;
		assert(near(obstacle::peak_rebound(forward.array_view()), 0.0f), "a car going forward rebounds at %g", obstacle::peak_rebound(forward.array_view()));
	};
}

// ---- how a car ends against a step ----

// The step the scenario puts across the road, its face at z 20.
fn void a_wheel_slides_forward_of_the_tub_by_its_signed_shift_along_the_chassis() @test
{
	@pool()
	{
		List{harness::Sample} trace = still(5, 0.0f, 0.4f, 0.0f);
		assert(near(obstacle::largest_slide_forward(trace.array_view()), 0.0f), "a car that holds together slides %g", obstacle::largest_slide_forward(trace.array_view()));
		trace[2].bodies[1].p.z = 0.3f;
		assert(near(obstacle::largest_slide_forward(trace.array_view()), 0.3f), "a wheel 0.3 m ahead slides %g", obstacle::largest_slide_forward(trace.array_view()));
		// A wheel that goes back reads negative, though its separation is as large: the reading is signed.
		List{harness::Sample} back = still(5, 0.0f, 0.4f, 0.0f);
		back[3].bodies[0].p.z = -0.4f;
		assert(near(obstacle::largest_slide_forward(back.array_view()), 0.0f), "a wheel 0.4 m back slides forward by %g", obstacle::largest_slide_forward(back.array_view()));
		// The whole car moving forward is no slide of a wheel off the tub.
		List{harness::Sample} moved = still(5, 0.0f, 0.4f, 0.0f);
		foreach (&body : moved[4].bodies) body.p.z = 2.0f;
		moved[4].chassis.p.z = 2.0f;
		assert(near(obstacle::largest_slide_forward(moved.array_view()), 0.0f), "a car moving as one slides %g", obstacle::largest_slide_forward(moved.array_view()));
	};
}

fn obstacle::Step the_step() => { .centre = { 0.0f, 0.125f, 40.0f }, .half = { 5.0f, 0.125f, 20.0f } };

// A car at rest, two seconds long, whose chassis stands at `at` and whose wheels (the front pair first, as the golden has them)
// stand at the `hub_y` and `hub_z` the front and the rear pair are given.
fn List{harness::Sample} ended(float at, float front_y, float front_z, float rear_y, float rear_z)
{
	List{harness::Sample} trace = still(121, at, rear_y, rear_z);
	foreach (&sample : trace)
	{
		for (sz i = 0; i < 2; i++) sample.bodies[i].p = { 0.0f, front_y, front_z };
	}
	return trace;
}

fn obstacle::Ending end_of(List{harness::Sample}* trace)
{
	spec::Spec spec = documents::the_spec();
	fenders::Fenders probes = documents::the_fenders();
	obstacle::Step step = the_step();
	return obstacle::ending(&spec, &probes, trace.array_view(), 60, &step, APPROACH);
}

fn void a_car_on_top_of_the_step_has_climbed() @test
{
	@pool()
	{
		List{harness::Sample} trace = ended(25.0f, 0.7f, 26.0f, 0.7f, 24.0f);
		obstacle::Ending end = end_of(&trace);
		assert(end.standing && end.climbed && !end.hung && !end.arrested
			&& !end.rebounded, "a car on top reads climbed %s hung %s arrested %s rebounded %s", end.climbed, end.hung, end.arrested, end.rebounded);
	};
}

fn void a_car_with_only_its_front_pair_on_top_is_hung() @test
{
	@pool()
	{
		List{harness::Sample} trace = ended(18.0f, 0.7f, 21.0f, 0.375f, 19.0f);
		obstacle::Ending end = end_of(&trace);
		assert(end.standing && end.hung && !end.climbed, "a car with its front pair up reads climbed %s hung %s", end.climbed, end.hung);
		// With the rear pair on top and the front pair short it is neither.
		List{harness::Sample} back = ended(18.0f, 0.375f, 19.0f, 0.7f, 21.0f);
		obstacle::Ending behind = end_of(&back);
		assert(!behind.hung && !behind.climbed && !behind.arrested && !behind.rebounded, "a car with its rear pair up alone is something: hung %s", behind.hung);
	};
}

fn void a_car_at_the_face_is_arrested_and_one_further_back_has_rebounded() @test
{
	@pool()
	{
		// The chassis' front is 2 m ahead of its origin: at 17.9 it is 0.1 m short of the face at 20.
		List{harness::Sample} against = ended(17.9f, 0.375f, 19.0f, 0.375f, 16.0f);
		obstacle::Ending end = end_of(&against);
		assert(near(end.front, -0.1f), "the chassis stands %g past the face, not -0.1", end.front);
		assert(end.arrested && end.rebounded && !end.climbed && !end.hung, "a car 0.1 m short of the face reads arrested %s rebounded %s", end.arrested, end.rebounded);
		List{harness::Sample} back = ended(10.0f, 0.375f, 11.0f, 0.375f, 8.0f);
		obstacle::Ending thrown = end_of(&back);
		assert(thrown.rebounded && !thrown.arrested, "a car 8 m short reads arrested %s rebounded %s", thrown.arrested, thrown.rebounded);
		// One that stands on the face, past 0.1 m over it with no wheel on top, is none of them.
		List{harness::Sample} inside = ended(19.0f, 0.375f, 21.0f, 0.375f, 16.0f);
		obstacle::Ending lost = end_of(&inside);
		assert(!lost.arrested && !lost.rebounded && !lost.climbed && !lost.hung, "a car with its front past the face and nothing on top reads one of the endings");
	};
}

fn void a_car_still_moving_thrown_back_hard_rolled_far_or_lying_sideways_stands_in_no_ending() @test
{
	@pool()
	{
		// Still moving in the last second.
		List{harness::Sample} moving = ended(10.0f, 0.375f, 11.0f, 0.375f, 8.0f);
		moving[120].velocity.x = 0.2f;
		obstacle::Ending end = end_of(&moving);
		assert(!end.standing && !end.rebounded && !end.arrested, "a car still moving at 0.2 m/s stands");
		// Thrown back at 0.2 of its approach, 1.6 m/s, over MAX_REBOUND's 0.15.
		List{harness::Sample} thrown = ended(10.0f, 0.375f, 11.0f, 0.375f, 8.0f);
		thrown[20].velocity.z = -1.6f;
		obstacle::Ending hard = end_of(&thrown);
		assert(!hard.standing && !hard.rebounded, "a car thrown back at 1.6 m/s stands");
		thrown[20].velocity.z = -1.1f; // 0.1375 of the approach: within
		assert(end_of(&thrown).rebounded, "a car thrown back at 1.1 m/s, within MAX_REBOUND, does not stand");
		// Rolled back further than a rebound at MAX_REBOUND coasts.
		List{harness::Sample} rolled = ended(10.0f, 0.375f, 11.0f, 0.375f, 8.0f);
		spec::Spec spec = documents::the_spec();
		float bound = theory::coast_distance(&spec, obstacle::MAX_REBOUND * APPROACH);
		rolled[10].chassis.p.z = 10.0f + bound + 1.0f;
		obstacle::Ending far = end_of(&rolled);
		assert(near(far.rollback, bound), "the bound is %g, not %g", far.rollback, bound);
		assert(!far.standing && !far.rebounded, "a car rolled %g m back, past the %g m a rebound coasts, stands", far.rolled_back, bound);
		// Lying across the road: turned a quarter about up.
		List{harness::Sample} sideways = ended(10.0f, 0.375f, 11.0f, 0.375f, 8.0f);
		foreach (&sample : sideways) sample.chassis.q = { { 0.0f, SIDE, 0.0f }, SIDE };
		obstacle::Ending lying = end_of(&sideways);
		assert(!lying.standing, "a car lying across the road stands");
	};
}

fn void an_ending_is_not_read_from_a_run_too_short_to_settle_in() @test
{
	@pool()
	{
		List{harness::Sample} short_run = still(31, 10.0f, 0.375f, 8.0f);
		assert(!motion::reaches_at_least(short_run.array_view(), 60, obstacle::SETTLE_SECONDS), "half a second covers the settle");
		List{harness::Sample} long_run = still(181, 10.0f, 0.375f, 8.0f);
		assert(motion::reaches_at_least(long_run.array_view(), 60, obstacle::SETTLE_SECONDS), "three seconds do not reach one");
		float zero = 0.0f;
		long_run[100].time = zero / zero;
		assert(!motion::reaches_at_least(long_run.array_view(), 60, obstacle::SETTLE_SECONDS), "a run with a NaN timestamp reaches the settle");
	};
}

// ---- the obstacle in the world ----

fn void an_obstacle_is_pressed_on_by_a_body_that_rests_on_it() @test
{
	car::Rig rig = { .spec = documents::the_spec(), .tyre_friction = 0.9f };
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	BodyId slab = scenario.add_slab({ 0.0f, 0.5f, 30.0f }, { 1.0f, 0.5f, 1.0f }, 1.0f);
	assert(!obstacle::pressed_on(slab), "a slab nothing touches is pressed on");
	assert(!obstacle::pressed_on(scenario.ground), "a ground nothing but a resting car's wheels touch is pressed on before the first step");
	obstacle::Run run = obstacle::drive(&scenario, scenario.ground, 0.5f);
	assert(run.pressed, "the ground the car stands on is not pressed on over half a second");
	assert(run.trace.len() == 31, "a run of half a second at 60 Hz has %d samples, not 31 (the start and 30 steps)", (int)run.trace.len());
	assert(near(run.trace[0].time, 0.0f) && near(run.trace[30].time, 0.5f), "the run goes from %g to %g s", run.trace[0].time, run.trace[30].time);
	obstacle::Run apart = obstacle::drive(&scenario, slab, 0.2f);
	assert(!apart.pressed, "a slab the car never reaches is pressed on");
}
