// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A cube let down on the exposed top of every element of the shipped course does what the element's surface says: it
// rests within 8 mm of the top where that is flat, never passes below a surface, holds where the tangent of the slope
// is under 0.8 of the friction its material ships, and slides a metre or more downhill where it is over 1.25 of it
// (success criterion 4). The friction is the course's record of the element's material, the slope the surface's own
// normal as the world reports it (which the paving probes and the hull-corner tests hold to the authored geometry),
// and a cube of friction 1.0 meets the surface at the factor itself.
module darg::tests::course_world_drop_tests;

import darg::physics;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::solid;
import darg::sim::world;
import darg::tests::course_world_tests;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;

const float HOLDS_BELOW = 0.8f;
const float SLIDES_ABOVE = 1.25f;
// A top is flat under this tangent (under half a degree), a cube on it rests where it is let down.
const float FLAT_BELOW = 0.01f;
const float REST_TOLERANCE = 0.008f;
// A held cube moves under this far across the slope: it lands on its uphill edge and settles flat, a few centimetres,
// where a cube that slides goes metres.
const float HOLD_TOLERANCE = 0.1f;
const float SLIDE_LENGTH = 1.0f;
// A slide is asserted only where the surface goes on this far downhill, so that a cube leaving a short top is no slide.
const float SLOPE_RUN = 1.6f;
// The ground is searched for on a grid of this many fractions of an element's extent.
const usz CANDIDATES = 9;
const float SETTLE_SECONDS = 3.0f;

struct Drop
{
	sz element;
	frame::Vec3 point;
	frame::Vec3 normal;
	frame::Vec3 start;
	BodyId cube;
}

fn float tangent_of(frame::Vec3 normal) => math::sqrt(math::max(0.0f, 1.0f - normal.y * normal.y)) / normal.y;

// The element's points in the world, from its authored points and where it stands.
fn frame::Vec3[] world_points(course::Course* course, course::Element* element)
{
	frame::Vec3[] points = course.points_of(element.shape);
	frame::Vec3[] placed = mem::talloc_array(frame::Vec3, points.len);
	foreach (i, p : points) placed[i] = element.transform.rotation.rotate_vec3(p) + element.transform.position;
	return placed;
}

// A place on each face of the element's exposed top, into `drops` from `*count`: a ray down meets the element's own
// shape there, facing up, and no place already taken has the same normal. The centre of its points first, then
// points between the centre and each of them. The number of places is returned.
fn usz exposed_tops(course_world_tests::Scene* scene, sz i, Drop[] drops, usz* count)
{
	course::Element* element = scene.course.elements.get_ref(i);
	frame::Vec3[] points = world_points(&scene.course, element);
	frame::Vec3 centre = { 0.0f, 0.0f, 0.0f };
	foreach (p : points) centre += p;
	centre = centre / (float)points.len;
	usz n = points.len;
	usz first = *count;
	for (usz k = 0; k < CANDIDATES * n + 1; k++)
	{
		frame::Vec3 at = centre;
		if (k > 0)
		{
			frame::Vec3 toward = points[(k - 1) % n];
			at = centre + (toward - centre) * ((float)(1 + (k - 1) / n) / (float)(CANDIDATES + 1));
		}
		RayResult hit = course_world_tests::ground_at(scene.sim.world, at.x, at.z);
		if (!hit.hit || hit.shape_id.index1 != scene.sim.course.elements[i].shape.index1 || hit.normal.y < 0.2f) continue;
		frame::Vec3 normal = { hit.normal.x, hit.normal.y, hit.normal.z };
		bool seen = false;
		for (usz d = first; d < *count; d++) seen = seen || (drops[d].normal - normal).length() < 0.01f;
		if (seen || *count == drops.len) continue;
		drops[*count] = { .element = i, .point = { hit.point.x, hit.point.y, hit.point.z }, .normal = normal };
		(*count)++;
	}
	return *count - first;
}

// Whether the surface goes on downhill from the drop for SLOPE_RUN: the same shape, at the same slope.
fn bool runs_downhill(course_world_tests::Scene* scene, Drop* drop)
{
	float across = math::sqrt(drop.normal.x * drop.normal.x + drop.normal.z * drop.normal.z);
	for (float t = 0.2f; t <= SLOPE_RUN; t += 0.2f)
	{
		frame::Vec3 at = drop.point + (frame::Vec3) { drop.normal.x, 0.0f, drop.normal.z } * (t / across);
		RayResult hit = course_world_tests::ground_at(scene.sim.world, at.x, at.z);
		if (!hit.hit || hit.shape_id.index1 != scene.sim.course.elements[drop.element].shape.index1 || math::abs(hit.normal.y - drop.normal.y) > 0.01f) return false;
	}
	return true;
}

fn void every_exposed_top_does_what_its_surface_says() @test
{
	course_world_tests::Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	@pool()
	{
		Drop[] drops = mem::talloc_array(Drop, (usz)scene.course.elements.len() * 8);
		usz count = 0;
		sz covered = 0;
		foreach (i, &element : scene.course.elements)
		{
			usz first = count;
			if (exposed_tops(&scene, i, drops, &count) == 0) covered++;
			foreach (&drop : drops[first:count - first])
			{
				// Level on its slope: the cube's underside clears the surface under its whole footprint, whose uphill
				// corner lies as far from the middle as the cube's half-width allows along the slope's direction.
				float across = math::abs(drop.normal.x) + math::abs(drop.normal.z);
				float reach = across == 0.0f ? 0.0f : sim_scene::CUBE_HALF * across / math::sqrt(drop.normal.x * drop.normal.x + drop.normal.z * drop.normal.z);
				float lift = sim_scene::CUBE_HALF + reach * tangent_of(drop.normal) + 0.002f;
				drop.start = drop.point + (frame::Vec3) { 0.0f, lift, 0.0f };
				drop.cube = sim_scene::drop_cube(scene.sim.world, drop.start, { 0.0f, 0.0f, 0.0f }, solid::ELEMENT);
			}
		}
		assert(covered < 20, "%d of %d elements have no exposed top", covered, scene.course.elements.len());
		int steps = (int)(SETTLE_SECONDS * scene.tuning.step_hz);
		float lowest = math::FLOAT_MAX;
		for (int s = 0; s < steps; s++)
		{
			world::step(scene.sim.world, &scene.sim.settings);
			if (s % 4 != 0) continue;
			foreach (&drop : drops[:count])
			{
				physics::Vec3 now = physics::body_get_position(drop.cube);
				RayResult below = course_world_tests::ground_at(scene.sim.world, now.x, now.z);
				if (below.hit) lowest = math::min(lowest, now.y - below.point.y);
			}
		}
		assert(lowest > 0.0f, "a cube's centre was %g under a surface", -lowest);
		int flat = 0;
		int held = 0;
		int slid = 0;
		int g60_slopes = 0;
		foreach (k, &drop : drops[:count])
		{
			course::Element* element = scene.course.elements.get_ref(drop.element);
			float mu = scene.course.materials[(sz)element.material].friction;
			float tangent = tangent_of(drop.normal);
			physics::Vec3 now = physics::body_get_position(drop.cube);
			frame::Vec3 moved = (frame::Vec3) { now.x, now.y, now.z } - drop.start;
			float across = math::sqrt(moved.x * moved.x + moved.z * moved.z);
			String id = element.id.str();
			if (tangent < FLAT_BELOW)
			{
				float rest = now.y - sim_scene::CUBE_HALF - drop.point.y;
				assert(math::abs(rest) < REST_TOLERANCE, "the cube on the flat top of \"%s\" rests %g from it", id, rest);
				flat++;
			}
			if (tangent < HOLDS_BELOW * mu)
			{
				assert(across < HOLD_TOLERANCE, "the cube on \"%s\" (tangent %g, mu %g) moved %g m across, and should have held", id, tangent, mu, across);
				held++;
				// The 60 % hill's slopes, which the ladder holds on: tangent 0.6 against 0.8 x 0.839.
				if (id == "hill_g60" && math::abs(tangent - 0.6f) < 0.02f) g60_slopes++;
			}
			else if (tangent > SLIDES_ABOVE * mu && runs_downhill(&scene, drop))
			{
				// Along the surface: the horizontal travel downhill over the cosine of the slope, which a cube falling
				// through the top does not make.
				float along = (moved.x * drop.normal.x + moved.z * drop.normal.z) / math::sqrt(drop.normal.x * drop.normal.x + drop.normal.z * drop.normal.z) / drop.normal.y;
				assert(along >= SLIDE_LENGTH, "the cube on \"%s\" (tangent %g, mu %g) went %g m downhill, and should have slid", id, tangent, mu, along);
				slid++;
			}
		}
		assert(flat > 50 && held > flat, "%d flat tops and %d holds were checked", flat, held);
		// The ladder of dirt holds up to g60: a slope of it with no friction would not.
		assert(g60_slopes == 2, "%d slopes of hill_g60 held, its two faces are wanted", g60_slopes);
		assert(slid >= 0);
	};
}
