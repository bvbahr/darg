// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A cube let down on every exposed upward face of the shipped course does what the face's surface says: it rests
// within 8 mm of the top where that is flat, never passes below a surface, holds where the tangent of the slope is
// under 0.8 of the friction its material ships, and slides a metre or more downhill where it is over 1.25 of it
// (success criterion 4). The friction is the course's record of the element's material, the slope the face's own
// normal, and a cube of friction 1.0 meets the surface at the factor itself.
//
// The faces are not found by the world: they are worked out from each element's authored points, the planes with
// every point behind them and an upward normal, and each is sampled from above. A sample either meets the world's
// surface in the face's plane with the face's normal (the face is exposed there), or something stands above it (it is
// covered there); a sample that is neither is a world that disagrees with its records, and fails. Every face with an
// exposed sample gets a cube, and every cube's outcome is checked against its own face.
module darg::tests::course_world_drop_tests;

import darg::physics;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::solid;
import darg::sim::world;
import darg::tests::course_world_tests;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::collections::list;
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
// A face is sampled at this many fractions of the way from its middle to each of its corners.
const sz SAMPLES = 9;
const float SETTLE_SECONDS = 3.0f;
// A face is upward when its normal is this far up (cos of about 78 degrees); steeper is a wall.
const float UPWARD = 0.2f;
// Points are on a plane when within this of it, and a sample meets the plane within it.
const float PLANE_EPSILON = 0.0002f;
const float SURFACE_TOLERANCE = 0.002f;
// A cube's corner is under a surface by at most this on any step (Box3D rests under a millimetre in; its slop is 5).
const float PENETRATION_LIMIT = 0.003f;
// How far above a corner the ray looking for a surface over it starts.
const float LOOK_UP = 0.3f;

// A face of an element's authored points that looks up: its plane and the places on it to sample.
struct Face
{
	sz element;
	frame::Vec3 normal;
	float offset;
	frame::Vec3[] samples;
}

// A cube let down on a face.
struct Drop
{
	Face* face;
	frame::Vec3 point;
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

// The planes through three of the element's points with every point behind or on them, and an upward normal, one
// face to a plane, each with the places on it to sample: the middle of its corners, and fractions of the way from the
// middle to each corner, which lie on the face as it is convex.
fn Face[] upward_faces(course::Course* course, sz index)
{
	course::Element* element = course.elements.get_ref(index);
	frame::Vec3[] p = world_points(course, element);
	List{Face} faces;
	faces.init(tmem);
	for (usz i = 0; i < p.len; i++)
	{
		for (usz j = i + 1; j < p.len; j++)
		{
			for (usz k = j + 1; k < p.len; k++)
			{
				frame::Vec3 normal = (p[j] - p[i]).cross(p[k] - p[i]);
				float length = normal.length();
				if (length < 0.000001f) continue;
				normal = normal / length;
				int ahead = 0;
				int behind = 0;
				foreach (q : p)
				{
					float d = normal.dot(q - p[i]);
					if (d > PLANE_EPSILON) ahead++;
					if (d < -PLANE_EPSILON) behind++;
				}
				if (ahead > 0 && behind > 0) continue;
				// The side with no points is outward.
				if (ahead > 0) normal = normal * -1.0f;
				if (normal.y < UPWARD) continue;
				float offset = normal.dot(p[i]);
				bool known = false;
				foreach (&face : faces) known = known || ((face.normal - normal).length() < 0.0001f && math::abs(face.offset - offset) < 0.0001f);
				if (known) continue;
				frame::Vec3[] corners = mem::talloc_array(frame::Vec3, p.len);
				sz n = 0;
				frame::Vec3 middle = { 0.0f, 0.0f, 0.0f };
				foreach (q : p)
				{
					if (math::abs(normal.dot(q) - offset) > PLANE_EPSILON) continue;
					corners[n++] = q;
					middle += q;
				}
				middle = middle / (float)n;
				frame::Vec3[] samples = mem::talloc_array(frame::Vec3, (usz)(1 + n * SAMPLES));
				samples[0] = middle;
				for (sz c = 0; c < n; c++)
				{
					for (sz f = 0; f < SAMPLES; f++)
					{
						samples[1 + c * SAMPLES + f] = middle + (corners[c] - middle) * ((float)(f + 1) / (float)(SAMPLES + 1));
					}
				}
				faces.push({ .element = index, .normal = normal, .offset = offset, .samples = samples });
			}
		}
	}
	return faces.to_array(tmem);
}

fn float Face.height_at(&self, frame::Vec3 at) => (self.offset - self.normal.x * at.x - self.normal.z * at.z) / self.normal.y;

// What the world has at a sample of a face, from above.
enum Surface
{
	EXPOSED,
	COVERED,
}

fn Surface surface_at(course_world_tests::Scene* scene, Face* face, frame::Vec3 at, RayResult* hit)
{
	*hit = course_world_tests::ground_at(scene.sim.world, at.x, at.z);
	String id = scene.course.elements.get_ref(face.element).id.str();
	assert(hit.hit, "\"%s\": the world has no surface at (%g, %g), where its record has a face", id, at.x, at.z);
	float plane = face.height_at(at);
	frame::Vec3 normal = { hit.normal.x, hit.normal.y, hit.normal.z };
	if (hit.shape_id.index1 == scene.sim.course.elements[face.element].shape.index1 && math::abs(hit.point.y - plane) < SURFACE_TOLERANCE)
	{
		assert((normal - face.normal).length() < 0.01f, "\"%s\": the world's normal at (%g, %g) is not the record's face's", id, at.x, at.z);
		return EXPOSED;
	}
	// Another surface at the face's height or above it is the ground there: a face a hair under one is buried in it.
	assert(hit.point.y >= plane - SURFACE_TOLERANCE, "\"%s\": the world's surface at (%g, %g) is %g, under the record's face at %g", id, at.x, at.z, hit.point.y, plane);
	return COVERED;
}

// Whether the surface goes on downhill from the drop for SLOPE_RUN: the same shape, at the same slope.
fn bool runs_downhill(course_world_tests::Scene* scene, Drop* drop)
{
	frame::Vec3 normal = drop.face.normal;
	float across = math::sqrt(normal.x * normal.x + normal.z * normal.z);
	for (float t = 0.2f; t <= SLOPE_RUN; t += 0.2f)
	{
		frame::Vec3 at = drop.point + (frame::Vec3) { normal.x, 0.0f, normal.z } * (t / across);
		RayResult hit = course_world_tests::ground_at(scene.sim.world, at.x, at.z);
		if (!hit.hit || hit.shape_id.index1 != scene.sim.course.elements[drop.face.element].shape.index1 || math::abs(hit.normal.y - normal.y) > 0.01f) return false;
	}
	return true;
}

// How far under a surface the lowest corner of the cube is, or zero when none is under one: a ray down from LOOK_UP
// above each corner meets the surface over it, which is then above the corner by the penetration.
fn float penetration(course_world_tests::Scene* scene, BodyId cube)
{
	pose::Transform at = solid::from_box3d(physics::body_get_transform(cube));
	float worst = 0.0f;
	for (int c = 0; c < 8; c++)
	{
		float h = sim_scene::CUBE_HALF;
		frame::Vec3 corner = at.rotation.rotate_vec3({ (c & 1) != 0 ? h : -h, (c & 2) != 0 ? h : -h, (c & 4) != 0 ? h : -h }) + at.position;
		RayResult over = physics::world_cast_ray_closest(scene.sim.world, { corner.x, corner.y + LOOK_UP, corner.z }, { 0.0f, -2.0f * LOOK_UP, 0.0f }, solid::seeing(solid::ELEMENT));
		if (over.hit) worst = math::max(worst, over.point.y - corner.y);
	}
	return worst;
}

// A cube set on the face at its first exposed sample, level on its slope: its underside clears the surface under its
// whole footprint, whose uphill corner lies as far from the middle as the cube's half-width allows along the slope.
fn Drop drop_on(course_world_tests::Scene* scene, Face* face, frame::Vec3 point)
{
	frame::Vec3 normal = face.normal;
	float across = math::abs(normal.x) + math::abs(normal.z);
	float reach = across == 0.0f ? 0.0f : sim_scene::CUBE_HALF * across / math::sqrt(normal.x * normal.x + normal.z * normal.z);
	float lift = sim_scene::CUBE_HALF + reach * tangent_of(normal) + 0.002f;
	frame::Vec3 start = point + (frame::Vec3) { 0.0f, lift, 0.0f };
	return { .face = face, .point = point, .start = start, .cube = sim_scene::drop_cube(scene.sim.world, start, { 0.0f, 0.0f, 0.0f }, solid::ELEMENT) };
}

// The faces each element of the shipped course exposes to the sky, in the order of its records: a box has its top, a
// hill its plateau and two slopes, a ledge or a cross-slope hill its top and one slope, a rubble hull as many as its
// points make. Written down once from the records, so that a face the world loses, or an element it drops, is a failure.
struct Inventoried
{
	String id;
	int faces;
}

const int INVENTORY_FACES = 244;

const Inventoried[] INVENTORY = {
	{ "base", 1 },
	{ "wall_south", 1 },
	{ "wall_north", 1 },
	{ "wall_west", 1 },
	{ "wall_east", 1 },
	{ "runup", 1 },
	{ "lane_dry", 1 },
	{ "lane_wet", 1 },
	{ "lane_loose", 1 },
	{ "lane_ice", 1 },
	{ "gravel_trap", 1 },
	{ "pad_west", 1 },
	{ "pad_wet_stripe", 1 },
	{ "pad_middle", 1 },
	{ "pad_south", 1 },
	{ "pad_ice_patch", 1 },
	{ "pad_north", 1 },
	{ "pad_east", 1 },
	{ "j1_approach", 1 },
	{ "j1_landing", 1 },
	{ "j2_approach", 1 },
	{ "j2_landing", 1 },
	{ "roll_lead_in", 1 },
	{ "roll_ice_lane", 1 },
	{ "roll_run_out", 1 },
	{ "arena", 1 },
	{ "prop_yard", 1 },
	{ "end_berm", 1 },
	{ "j1_kicker", 1 },
	{ "j1_table", 1 },
	{ "j1_down_ramp", 1 },
	{ "j2_kicker", 1 },
	{ "kerb_h05", 1 },
	{ "kerb_h10", 1 },
	{ "kerb_h19", 1 },
	{ "kerb_h30", 1 },
	{ "kerb_h37_5", 1 },
	{ "kerb_h50", 1 },
	{ "hump_h05", 3 },
	{ "hump_h10", 3 },
	{ "hump_h15", 3 },
	{ "w1_ridge_01", 3 },
	{ "w1_ridge_02", 3 },
	{ "w1_ridge_03", 3 },
	{ "w1_ridge_04", 3 },
	{ "w1_ridge_05", 3 },
	{ "w1_ridge_06", 3 },
	{ "w1_ridge_07", 3 },
	{ "w1_ridge_08", 3 },
	{ "w1_ridge_09", 3 },
	{ "w1_ridge_10", 3 },
	{ "w1_ridge_11", 3 },
	{ "w1_ridge_12", 3 },
	{ "w1_ridge_13", 3 },
	{ "w1_ridge_14", 3 },
	{ "w1_ridge_15", 3 },
	{ "w1_ridge_16", 3 },
	{ "w2_ridge_01", 3 },
	{ "w2_ridge_02", 3 },
	{ "w2_ridge_03", 3 },
	{ "w2_ridge_04", 3 },
	{ "w2_ridge_05", 3 },
	{ "w2_ridge_06", 3 },
	{ "w2_ridge_07", 3 },
	{ "w2_ridge_08", 3 },
	{ "w2_ridge_09", 3 },
	{ "w2_ridge_10", 3 },
	{ "w2_ridge_11", 3 },
	{ "w2_ridge_12", 3 },
	{ "rubble_01", 4 },
	{ "rubble_02", 1 },
	{ "rubble_03", 2 },
	{ "rubble_04", 2 },
	{ "rubble_05", 1 },
	{ "rubble_06", 1 },
	{ "rubble_07", 1 },
	{ "rubble_08", 4 },
	{ "rubble_09", 1 },
	{ "rubble_10", 4 },
	{ "rubble_11", 4 },
	{ "rubble_12", 1 },
	{ "rubble_13", 1 },
	{ "rubble_14", 1 },
	{ "rubble_15", 1 },
	{ "rubble_16", 1 },
	{ "rubble_17", 1 },
	{ "rubble_18", 3 },
	{ "rubble_19", 4 },
	{ "rubble_20", 3 },
	{ "rubble_21", 1 },
	{ "rubble_22", 1 },
	{ "rubble_23", 2 },
	{ "rubble_24", 1 },
	{ "rubble_25", 1 },
	{ "rubble_26", 4 },
	{ "rubble_27", 1 },
	{ "rubble_28", 1 },
	{ "rubble_29", 2 },
	{ "rubble_30", 1 },
	{ "rubble_31", 1 },
	{ "rubble_32", 1 },
	{ "rubble_33", 2 },
	{ "rubble_34", 4 },
	{ "rubble_35", 2 },
	{ "rubble_36", 3 },
	{ "causeway_up", 1 },
	{ "causeway_bank_1", 1 },
	{ "causeway_bank_2", 1 },
	{ "causeway_bank_3", 1 },
	{ "causeway_bank_4", 1 },
	{ "causeway_bank_5", 1 },
	{ "causeway_down", 1 },
	{ "ledge_h05", 2 },
	{ "ledge_h10", 2 },
	{ "ledge_h20", 2 },
	{ "ledge_h40", 2 },
	{ "hill_g05", 3 },
	{ "hill_g10", 3 },
	{ "hill_g20", 3 },
	{ "hill_g30", 3 },
	{ "hill_g45", 3 },
	{ "hill_g60", 3 },
	{ "hill_g100", 3 },
	{ "cross_g10", 2 },
	{ "cross_g20", 2 },
	{ "cross_g30", 2 },
	{ "roll_rail_west", 1 },
	{ "roll_rail_east", 1 },
};

fn void every_exposed_face_does_what_its_surface_says() @test
{
	course_world_tests::Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	@pool()
	{
		// What the records say, and what the world says of each place on it.
		List{Face} faces;
		faces.init(tmem);
		List{frame::Vec3} places;
		places.init(tmem);
		int covered_faces = 0;
		foreach (i, &element : scene.course.elements)
		{
			foreach (&face : upward_faces(&scene.course, i))
			{
				bool exposed = false;
				frame::Vec3 first;
				foreach (at : face.samples)
				{
					RayResult hit;
					if (surface_at(&scene, face, at, &hit) != EXPOSED || exposed) continue;
					exposed = true;
					first = { hit.point.x, hit.point.y, hit.point.z };
				}
				if (!exposed)
				{
					covered_faces++;
					continue;
				}
				faces.push(*face);
				places.push(first);
			}
		}
		// The inventory: the course has no face that nothing exposes, and each element has the faces its records give.
		assert(covered_faces == 0, "%d faces of the records are covered whole", covered_faces);
		assert(INVENTORY.len == scene.course.elements.len(), "the inventory has %d elements, the course %d", INVENTORY.len, scene.course.elements.len());
		int total = 0;
		foreach (i, &element : scene.course.elements)
		{
			int n = 0;
			int sloped = 0;
			foreach (&f : faces)
			{
				if (f.element != i) continue;
				n++;
				if (f.normal.y < 0.999f) sloped++;
			}
			assert(INVENTORY[i].id == element.id.str()
				&& INVENTORY[i].faces == n, "\"%s\" has %d exposed faces, the inventory has \"%s\" with %d", element.id.str(), n, INVENTORY[i].id, INVENTORY[i].faces);
			// A hill has its plateau and both of its slopes.
			if (element.id.str().starts_with("hill_g")) assert(sloped == 2, "\"%s\" has %d sloped faces, two are expected", element.id.str(), sloped);
			total += n;
		}
		assert(total == INVENTORY_FACES && total == faces.len(), "%d faces were exposed, %d are inventoried", faces.len(), INVENTORY_FACES);
		assert(faces.len() > 100, "%d exposed faces were worked out of the records, covered: %d", faces.len(), covered_faces);
		// Every exposed face gets a cube.
		Drop[] drops = mem::talloc_array(Drop, faces.len());
		foreach (k, &drop : drops) *drop = drop_on(&scene, &faces[k], places[k]);
		assert(drops.len == (usz)faces.len(), "%d cubes for %d exposed faces", drops.len, faces.len());
		int steps = (int)(SETTLE_SECONDS * scene.tuning.step_hz);
		float deepest = 0.0f;
		for (int s = 0; s < steps; s++)
		{
			world::step(scene.sim.world, &scene.sim.settings);
			foreach (&drop : drops) deepest = math::max(deepest, penetration(&scene, drop.cube));
		}
		assert(deepest < PENETRATION_LIMIT, "a cube's underside was %g under a surface", deepest);
		int flat = 0;
		int held = 0;
		int slid = 0;
		int between = 0;
		int g60_slopes = 0;
		bool g45 = false;
		foreach (&drop : drops)
		{
			course::Element* element = scene.course.elements.get_ref(drop.face.element);
			float mu = scene.course.materials[(sz)element.material].friction;
			frame::Vec3 normal = drop.face.normal;
			float tangent = tangent_of(normal);
			physics::Vec3 now = physics::body_get_position(drop.cube);
			frame::Vec3 moved = (frame::Vec3) { now.x, now.y, now.z } - drop.start;
			float across = math::sqrt(moved.x * moved.x + moved.z * moved.z);
			String id = element.id.str();
			if (id == "hill_g45") g45 = true;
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
				float horizontal = math::sqrt(normal.x * normal.x + normal.z * normal.z);
				float along = (moved.x * normal.x + moved.z * normal.z) / horizontal / normal.y;
				assert(along >= SLIDE_LENGTH, "the cube on \"%s\" (tangent %g, mu %g) went %g m downhill, and should have slid", id, tangent, mu, along);
				slid++;
			}
			else
			{
				// Between the two bounds the cube may hold or creep, but not run as on a surface with no grip: it goes
				// under half the way a frictionless cube would in the time, which is 0.5 g sin(slope) t^2.
				float horizontal = math::sqrt(normal.x * normal.x + normal.z * normal.z);
				float along = (moved.x * normal.x + moved.z * normal.z) / horizontal / normal.y;
				float sine = horizontal;
				float frictionless = 0.5f * -scene.tuning.gravity.y * sine * SETTLE_SECONDS * SETTLE_SECONDS;
				assert(along < 0.5f * frictionless, "the cube on \"%s\" (tangent %g, mu %g) went %g m downhill, over half of the %g of a surface with no grip", id, tangent, mu, along, frictionless);
				between++;
			}
		}
		assert(g45, "no cube was let down on hill_g45");
		assert(flat > 50 && held > flat, "%d flat tops and %d holds were checked", flat, held);
		// The ladder of dirt holds up to g60: a slope of it with no friction would not.
		assert(g60_slopes == 2, "%d slopes of hill_g60 held, its two faces are wanted", g60_slopes);
		assert(slid >= 0);
		assert(between > 0, "no face lay between the bounds, hill_g45's is wanted");
	};
}
