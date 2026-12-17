// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What only a world can check, and the simulation refuses by name: a hull Box3D reduces, a paving that cannot be made,
// and a start with no ground, the wrong height, a slope or an element in its envelope. Each is a mutation of a fixture
// course that is first shown to have applied, and each refusal is read for its file, its record and its cause together.
// A refused course leaves no simulation, no mesh and no change in the course, and a refusal leaves the simulation that
// is already running as it was.
module darg::tests::course_world_refusal_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::rig;
import darg::sim::sim;
import darg::sim::tuning;
import darg::sim::wheel;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import darg::tests::sim_scene;
import std::math;

const String START_AT = "\"position\": [0.0, 0.0, -10.0]";

// `texts` read, and the simulation of its start `start` refused with a message holding `mentions`; no mesh is made when
// `meshes` is zero. What the refusal left is checked: the course as it was loaded.
fn void refuses(String name, fixtures::CourseTexts texts, String start, String mentions)
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(texts, &loaded);
		sz elements = loaded.elements.len();
		float first_height = loaded.elements[0].transform.position.y;
		tuning::Tuning tuning = sim_scene::game_tuning_at(start);
		String message = sim_scene::refusal_of(&tuning, &loaded);
		assert(message.contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, message, mentions);
		assert(loaded.elements.len() == elements && loaded.elements[0].transform.position.y == first_height, "%s: the refusal changed the course", name);
	};
}

fn fixtures::CourseTexts with_start(String position)
{
	return fixtures::fixture_course_texts().mutated("ground.json", START_AT, position);
}

fn void a_start_with_no_ground_is_refused() @test
{
	refuses("off the slab", with_start("\"position\": [30.0, 0.0, -10.0]"), "start", "course: ground.json: starts[0] \"start\": no ground below (30, -10)");
}

fn void a_start_off_the_ground_is_refused() @test
{
	refuses("floating", with_start("\"position\": [0.0, 0.5, -10.0]"), "start", "course: ground.json: starts[0] \"start\": the ground at (0, -10) is 0 m, not y 0.5");
	refuses("buried", with_start("\"position\": [0.0, -0.25, -10.0]"), "start", "the ground at (0, -10) is 0 m, not y -0.25");
	// A millimetre is within the tolerance and a centimetre is not.
	fixtures::CourseTexts near = with_start("\"position\": [0.0, 0.001, -10.0]");
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(near, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
	refuses("a centimetre", with_start("\"position\": [0.0, 0.01, -10.0]"), "start", " m, not y 0.01");
}

// The ramp's surface, found by asking the world, as a start on it.
fn void a_start_on_a_slope_is_refused() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	bool found = false;
	float x = 0.0f;
	float y = 0.0f;
	float z = 0.0f;
	float slope = 0.0f;
	for (float u = 8.0f; u < 18.0f && !found; u += 0.25f)
	{
		for (float v = -3.0f; v < 3.0f && !found; v += 0.25f)
		{
			RayResult hit = physics::world_cast_ray_closest(sim.world, { u, course::MAX_EXTENT, v }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid_elements());
			if (hit.hit && hit.normal.y < 0.99f)
			{
				found = true;
				x = u;
				y = hit.point.y;
				z = v;
				slope = math::rad_to_deg(math::acos(hit.normal.y));
			}
		}
	}
	assert(found, "the fixture's ramp was not found by a ray");
	assert(slope > 3.0f, "the ramp slopes %g degrees, under the limit", slope);
	String position = string::tformat("\"position\": [%.6f, %.6f, %.6f]", x, y, z);
	refuses("on the ramp", with_start(position), "start", "course: ground.json: starts[0] \"start\": the ground there slopes");
}

fn QueryFilter solid_elements()
{
	QueryFilter filter = physics::default_query_filter();
	filter.mask_bits = 1;
	return filter;
}

// An element beside the start that the vehicle's envelope reaches, though the ray down from the start meets only the slab.
fn void an_element_in_the_envelope_is_refused() @test
{
	String beam = "\"elements\": [\n    { \"id\": \"beam\", \"material\": \"dirt\", \"shape\": { \"kind\": \"box\", \"half_extents\": [0.5, 1.0, 1.0] }, \"position\": [1.5, 1.0, -10.0] },";
	fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", beam);
	refuses("a beam beside the start", texts, "start", "course: ground.json: starts[0] \"start\": the vehicle envelope overlaps element \"beam\"");
	// Moved a decimetre out of the envelope's reach (it reaches 1.1 m to the side), the same start is accepted.
	fixtures::CourseTexts clear = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", beam.tconcat("").replace(tmem, "1.5, 1.0", "1.7, 1.0"));
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(clear, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
}

// A structure overhead is not the ground under the start: a beam four metres up over a start clear of it is built, and
// the same beam lowered into the envelope's reach is refused for the envelope.
fn void a_beam_overhead_does_not_refuse_a_clear_start() @test
{
	String high = "\"elements\": [\n    { \"id\": \"beam\", \"material\": \"dirt\", \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 3.0] }, \"position\": [0.0, 4.0, -10.0] },";
	fixtures::CourseTexts clear = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", high);
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(clear, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
	fixtures::CourseTexts low = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", high.replace(tmem, "0.0, 4.0, -10.0", "0.0, 1.0, -10.0"));
	refuses("the same beam at a metre", low, "start", "course: ground.json: starts[0] \"start\": the vehicle envelope overlaps element \"beam\"");
}

// A kerb under the front left tyre, which the vehicle envelope (it starts 5 cm above the ground) does not reach. The tyre
// stands on the ground at its start, its hub 0.375 m up (0.368 m of the site and the export's 7 mm), and the check reaches
// 2.5 mm inside its radius: a start's ground may be 2 mm off, so a tyre may be in it by that much, and Box3D's query counts
// a shape within its 0.5 mm overlap slop as overlapping, which the 0.5 mm over makes up for. So a tyre in by up to the
// ground's 2 mm is clear and one in by more is not: a kerb 3 cm high is refused, so is one 4 mm high, and one 1 mm high is
// not. The kerb lies under the site, 1.34 m ahead of the start and 0.743 m to its left, and is buried to the top given
// (its box is 0.3 m, the smallest an element may be).
fn String kerb_to(
	float top
) => string::tformat(
	"\"elements\": [\n    { \"id\": \"kerb\", \"material\": \"dirt\", \"shape\": { \"kind\": \"box\", \"half_extents\": [0.2, 0.15, 0.2] }, \"position\": [0.743, %g, -8.66] },",
	top - 0.15f
);

const String KERB_REFUSED = "course: ground.json: starts[0] \"start\": the front left wheel of the 4x4, where it spawns, overlaps \"kerb\"";

fn void a_kerb_under_a_tyre_the_envelope_misses_is_refused() @test
{
	refuses("a kerb 3 cm under a tyre", fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.03f)), "start", KERB_REFUSED);
	refuses("a kerb 4 mm under a tyre", fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.004f)), "start", KERB_REFUSED);
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.001f)), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
}

// A tyre of five sides has its corners on the radius at 0, 72, 144, 216 and 288 degrees, so its lowest is a flat between the
// corners at 144 and 216: 0.375 cos 144 degrees = 0.303 m below the hub, 7.2 cm above the ground the hub stands 0.375 m
// over. A kerb 4 cm high is under it and the prism does not touch it, though a sphere of the tyre's radius would be in it.
fn void a_prism_tyre_is_no_sphere_to_the_spawn_check() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.04f)), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	tuning.vehicle.tyre_sides = 5;
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
	tuning.vehicle.tyre_sides = 0;
	String message = sim_scene::refusal_of(&tuning, &loaded);
	assert(message.contains(KERB_REFUSED), "a sphere of the tyre's radius is refused for the 4 cm kerb, not '%s'", message);
}

// A tyre of twelve sides has a corner at 180 degrees, straight down, so it rests on the ground as the sphere does and a kerb
// is refused by the same measure: 4 mm is in it and 1 mm is not.
fn void a_prism_tyre_standing_on_a_corner_is_refused_by_the_same_touch() @test
{
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	tuning.vehicle.tyre_sides = 12;
	refuses_with("a kerb 4 mm under a corner", tuning, fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.004f)), KERB_REFUSED);
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", kerb_to(0.001f)), &loaded);
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
}

// A crate whose lower inner corner stands `into` metres inside the front left tyre's outer rim along both the axle and the
// radius, at the bottom of a twelve-sided tyre (a corner at 180 degrees, so the rim's corner is straight down at the ground).
// The corner's depth along the rim's diagonal is `into` times sqrt(2). The check draws the rim's corner in by 2.5 mm along that
// diagonal (1.77 mm each way): a crate in by 1 mm each way (1.4 mm) is clear, and one in by 2 mm each way (2.8 mm, which
// drawing the rim in by 2.5 mm each way, 3.5 mm along the diagonal, would pass) is refused.
fn String crate_at_the_rim(float into)
{
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	tuning.vehicle.tyre_sides = 12;
	rig::Rig rig;
	content::Refusal refusal;
	sim::CarSource* car = pinned_car::source();
	assert(rig::derive(car.assembly, car.vehicle, car.tuning, &tuning, &rig, &refusal), "the rig: %s", refusal.message());
	wheel::Def* front = &rig.corners[rig::FRONT_LEFT].wheel;
	// The start is (0, 0, -10) turned to face +z, the ground at 0, the hub a radius up.
	float x = front.site.x + 0.5f * front.tyre.width - into + 0.3f;
	float y = into - 0.3f;
	float z = -10.0f + front.site.z;
	return string::tformat(
		"\"props\": [\n    { \"id\": \"rim\", \"material\": \"dirt\", \"mass\": 20.0, \"shape\": { \"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3] }, \"position\": [%g, %g, %g] },",
		x,
		y,
		z
	);
}

fn void a_prop_at_the_rims_diagonal_is_refused_by_the_touch_along_it() @test
{
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	tuning.vehicle.tyre_sides = 12;
	refuses_with("a crate in by 2 mm each way at the rim", tuning, fixtures::fixture_course_texts()
		.mutated("ground.json", "\"props\": [", crate_at_the_rim(0.002f)), "the front left wheel of the 4x4, where it spawns, overlaps \"rim\"");
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts().mutated("ground.json", "\"props\": [", crate_at_the_rim(0.001f)), &loaded);
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	sim.destroy();
}

fn void refuses_with(String name, tuning::Tuning tuning, fixtures::CourseTexts texts, String mentions)
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(texts, &loaded);
	String message = sim_scene::refusal_of(&tuning, &loaded);
	assert(message.contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, message, mentions);
}

// A prop authored inside the car is an overlap as much as an element is: the car would be flung from it on the first step.
fn void a_prop_inside_the_car_is_refused() @test
{
	String crate = "\"props\": [\n    { \"id\": \"inside\", \"material\": \"dirt\", \"mass\": 20.0, \"shape\": { \"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3] }, \"position\": [0.0, 0.8, -10.0] },";
	fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", "\"props\": [", crate);
	refuses("a crate in the cabin", texts, "start", "course: ground.json: starts[0] \"start\": the chassis of the 4x4, where it spawns, overlaps \"inside\"");
}

// A start the tuning does not name is refused by the tuning's key, before anything is built.
fn void a_vehicle_start_the_course_lacks_is_refused() @test
{
	refuses("a start the course has no record of", fixtures::fixture_course_texts(), "nowhere", "tuning: vehicle.start \"nowhere\" is not a start of the course");
}

// A point of a hull that falls inside the others is no corner: the world's hull is not the one that was drawn.
fn void a_hull_point_that_is_not_a_corner_is_refused() @test
{
	String lump = "\"elements\": [\n    { \"id\": \"lump\", \"material\": \"dirt\", \"shape\": { \"kind\": \"hull\", \"points\": [[-1.0, 0.0, -1.0], [1.0, 0.0, -1.0], [-1.0, 0.0, 1.0], [1.0, 0.0, 1.0], [0.0, 1.0, 0.0], [0.0, 0.3, 0.0]] }, \"position\": [5.0, 0.0, 5.0] },";
	fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", lump);
	refuses("an interior point", texts, "start", "course: ground.json: elements[0] \"lump\": shape.points[5] is not a vertex of the hull Box3D makes of them");
	// A dropped point half a millimetre under the apex lies within the tolerance of a corner that is another point's.
	fixtures::CourseTexts beside = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", lump.replace(tmem, "[0.0, 0.3, 0.0]", "[0.0, 0.9995, 0.0]"));
	refuses("a point beside the apex", beside, "start", "course: ground.json: elements[0] \"lump\": shape.points[5] is not a vertex of the hull Box3D makes of them (points[4] is the corner");
	// 0.05 mm under the apex is inside the pyramid and a point of its own, distinct in f32; it is no corner.
	fixtures::CourseTexts under = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", lump.replace(tmem, "[0.0, 0.3, 0.0]", "[0.0, 0.99995, 0.0]"));
	refuses("a point 0.05 mm under the apex", under, "start", "course: ground.json: elements[0] \"lump\": shape.points[5] is not a vertex of the hull Box3D makes of them");
}

// A prop's hull is held to the same rule: an authored point inside it is no corner, and the refusal names the prop.
fn void a_prop_point_that_is_not_a_corner_is_refused() @test
{
	String cone_top = "[-0.1, 0.6, -0.1], [0.1, 0.6, -0.1], [-0.1, 0.6, 0.1], [0.1, 0.6, 0.1]]";
	fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", cone_top, "[-0.1, 0.6, -0.1], [0.1, 0.6, -0.1], [-0.1, 0.6, 0.1], [0.1, 0.6, 0.1], [0.0, 0.3, 0.0]]");
	refuses("an interior point of a prop", texts, "start", "course: ground.json: props[1] \"cone\": shape.points[8] is not a vertex of the hull Box3D makes of them (it lies inside it");
}

// The apex written twice, exactly, is one point and the hull is the pyramid's.
fn void a_point_written_twice_is_one_point() @test
{
	String lump = "\"elements\": [\n    { \"id\": \"lump\", \"material\": \"dirt\", \"shape\": { \"kind\": \"hull\", \"points\": [[-1.0, 0.0, -1.0], [1.0, 0.0, -1.0], [-1.0, 0.0, 1.0], [1.0, 0.0, 1.0], [0.0, 1.0, 0.0], [0.0, 1.0, 0.0]] }, \"position\": [5.0, 0.0, 5.0] },";
	fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", "\"elements\": [", lump);
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(texts, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim made;
	content::Refusal refusal;
	assert(sim::create(&tuning, &loaded, pinned_car::source(), &made, &refusal), "%s", refusal.message());
	made.destroy();
}

// The paving cannot be made: the refusal is the paving's, and no mesh was made, as none is before every region is paved.
fn void a_course_that_cannot_be_paved_is_refused_before_any_mesh() @test
{
	fixtures::CourseTexts texts = fixtures::ramps_course_texts().mutated("ramps_slabs.json", "\"position\": [6.0, -0.25, 5.0]", "\"position\": [5.0, -0.25, 5.0]");
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(texts, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("west");
	Meshes meshes;
	sim::Sim refused;
	content::Refusal refusal;
	assert(!sim::create(&tuning, &loaded, pinned_car::source(), &refused, &refusal, { .observe = &count_mesh, .context = &meshes }));
	assert(refusal.message().contains("overlaps element \"east\" at the height of its top"), "refused with '%s'", refusal.message());
	assert(meshes.made == 0, "%d meshes were made before the paving was refused", meshes.made);
}

struct Meshes
{
	int made;
}

fn void count_mesh(void* context, WorldId world, MeshData* mesh)
{
	Meshes* meshes = context;
	meshes.made++;
}

// A running simulation is not touched by a replacement that is refused.
fn void a_refused_replacement_keeps_the_running_simulation() @test
{
	course::Course good;
	defer good.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &good);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim running = sim_scene::make(&tuning, &good);
	defer running.destroy();
	for (int i = 0; i < 30; i++) running.step({ .throttle = 1.0f });
	frame::Vec3 before = running.body.current.position;

	course::Course bad;
	defer bad.free();
	fixtures::read_course(with_start("\"position\": [30.0, 0.0, -10.0]"), &bad);
	String message = sim_scene::refusal_of(&tuning, &bad);
	assert(message.contains("no ground below"));

	assert(physics::world_is_valid(running.world), "the running world was destroyed");
	assert(running.body.current.position == before, "the running body moved without a step");
	running.step({ .throttle = 1.0f });
	assert(running.body.current.position.z > before.z, "the running simulation no longer steps");
}

// Building into a simulation that is live is refused, not done over it: the running one keeps its world, which a
// zeroing would have leaked.
fn void a_build_into_a_live_simulation_is_refused() @test
{
	course::Course good;
	defer good.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &good);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim running = sim_scene::make(&tuning, &good);
	defer running.destroy();
	physics::WorldId world = running.world;
	content::Refusal refusal;
	assert(!sim::create(&tuning, &good, pinned_car::source(), &running, &refusal));
	assert(refusal.message().contains("already holds a live simulation"), "refused with '%s'", refusal.message());
	assert(running.world.index1 == world.index1 && running.world.generation == world.generation && physics::world_is_valid(world), "the live world was replaced or destroyed");
	running.step({ .throttle = 1.0f });
	// Destroyed, the same output takes a build.
	running.destroy();
	assert(sim::create(&tuning, &good, pinned_car::source(), &running, &refusal), "refused after destroy: %s", refusal.message());
}
