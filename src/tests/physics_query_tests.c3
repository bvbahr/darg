// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Box3D's queries from C3: a ray cast and an overlap each call back into C3 during the query, on the caller's thread,
// reaching state only through the context pointer. A mistake in a callback's signature shows only at run time, so each
// is held with a known answer: a ray through two boxes, and a sphere over two shapes. Then the closest hit, and what a
// query filter lets a query see.
module darg::tests::physics_query_tests;

import darg::physics;
import darg::tests::physics_scene;
import darg::tests::physics_step;
import std::math;

alias Vec3 = physics::Vec3;

const float TOLERANCE = 1e-4f;
const int MAX_HITS = 4;

// Two unit-half boxes on the x axis, 5 m apart: a ray along the axis from -5 meets the first at x -1 and the second at 4.
const Vec3 FIRST_AT = { 0.0f, 0.0f, 0.0f };
const Vec3 SECOND_AT = { 5.0f, 0.0f, 0.0f };
const Vec3 UNIT_HALF = { 1.0f, 1.0f, 1.0f };
const Vec3 RAY_START = { -5.0f, 0.0f, 0.0f };
const Vec3 RAY_ALONG = { 20.0f, 0.0f, 0.0f };
const float FIRST_HIT = 4.0f / 20.0f;
const float SECOND_HIT = 9.0f / 20.0f;

struct Hits
{
	int count;
	float answer;
	ShapeId[MAX_HITS] shape;
	Pos[MAX_HITS] point;
	Vec3[MAX_HITS] normal;
	float[MAX_HITS] fraction;
	ulong[MAX_HITS] user_material_id;
	CInt[MAX_HITS] triangle_index;
	CInt[MAX_HITS] child_index;
}

fn float collect_hit(ShapeId shape, Pos point, Vec3 normal, float fraction, ulong user_material_id, CInt triangle_index, CInt child_index, void* context)
{
	Hits* hits = context;
	if (hits.count < MAX_HITS)
	{
		hits.shape[hits.count] = shape;
		hits.point[hits.count] = point;
		hits.normal[hits.count] = normal;
		hits.fraction[hits.count] = fraction;
		hits.user_material_id[hits.count] = user_material_id;
		hits.triangle_index[hits.count] = triangle_index;
		hits.child_index[hits.count] = child_index;
	}
	hits.count++;
	return hits.answer;
}

struct Found
{
	int count;
	int stop_after;
	ShapeId[MAX_HITS] shape;
}

fn bool collect_shape(ShapeId shape, void* context)
{
	Found* found = context;
	if (found.count < MAX_HITS) found.shape[found.count] = shape;
	found.count++;
	return found.stop_after == 0 || found.count < found.stop_after;
}

fn bool near(float a, float b) => math::abs(a - b) <= TOLERANCE;

struct Scene
{
	WorldId world;
	Box first;
	Box second;
}

fn Scene two_boxes(ShapeDef* first_def = null, ShapeDef* second_def = null)
{
	WorldId world = physics_step::game_world();
	Box first = physics_scene::add_box(world, BodyType.STATIC, FIRST_AT, UNIT_HALF, first_def);
	Box second = physics_scene::add_box(world, BodyType.STATIC, SECOND_AT, UNIT_HALF, second_def);
	return { world, first, second };
}

fn void a_ray_calls_back_for_each_shape_it_meets() @test
{
	Scene scene = two_boxes();
	Hits hits = { .answer = 1.0f };
	TreeStats stats = physics::world_cast_ray(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter(), &collect_hit, &hits);
	assert(hits.count == 2, "the ray met %d shapes, not two", hits.count);
	assert(stats.leaf_visits > 0, "the ray reports no leaf visited");

	// Box3D gives the shapes in no order: the nearer is the first box.
	int near_hit = hits.fraction[0] < hits.fraction[1] ? 0 : 1;
	int far_hit = 1 - near_hit;
	assert(physics_scene::same_shape(hits.shape[near_hit], scene.first.shape), "the nearer hit is not the first box");
	assert(physics_scene::same_shape(hits.shape[far_hit], scene.second.shape), "the farther hit is not the second box");
	assert(near(hits.fraction[near_hit], FIRST_HIT) && near(hits.fraction[far_hit], SECOND_HIT), "the hits are at %f and %f of the ray", hits.fraction[near_hit], hits.fraction[far_hit]);
	assert(near(hits.point[near_hit].x, -1.0f) && near(hits.point[far_hit].x, 4.0f), "the hits are at x %f and %f", hits.point[near_hit].x, hits.point[far_hit].x);
	assert(near(hits.normal[near_hit].x, -1.0f) && near(hits.normal[far_hit].x, -1.0f), "the hits' normals do not face the ray");
	physics::destroy_world(scene.world);
}

// Every integer the callback is given arrives as the closest-hit query, which has no callback, reports it, and the
// material ids above 32 bits arrive whole. (A mesh hit's, with a triangle index that differs from the child index,
// is in physics_mesh_tests.c3.)
fn void a_ray_callback_is_given_each_hits_ids_whole() @test
{
	ShapeDef first_def = physics::default_shape_def();
	first_def.base_material.user_material_id = 0x1_0000_0001UL;
	ShapeDef second_def = physics::default_shape_def();
	second_def.base_material.user_material_id = 0x2_0000_0002UL;
	Scene scene = two_boxes(&first_def, &second_def);
	Hits hits = { .answer = 1.0f };
	physics::world_cast_ray(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter(), &collect_hit, &hits);
	assert(hits.count == 2, "the ray met %d shapes, not two", hits.count);
	int near_hit = hits.fraction[0] < hits.fraction[1] ? 0 : 1;
	assert(hits.user_material_id[near_hit] == 0x1_0000_0001UL, "the nearer box's user material id came as %x", hits.user_material_id[near_hit]);
	assert(hits.user_material_id[1 - near_hit] == 0x2_0000_0002UL, "the farther box's user material id came as %x", hits.user_material_id[1 - near_hit]);

	RayResult closest = physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter());
	assert(closest.user_material_id == 0x1_0000_0001UL, "the closest hit's user material id is %x", closest.user_material_id);
	assert(hits.triangle_index[near_hit] == closest.triangle_index
		&& hits.child_index[near_hit]
			== closest.child_index, "the callback was given triangle %d, child %d; the closest hit says %d, %d", hits.triangle_index[near_hit], hits.child_index[near_hit], closest.triangle_index, closest.child_index);
	physics::destroy_world(scene.world);
}

fn void a_ray_calls_back_once_when_its_answer_ends_the_cast() @test
{
	Scene scene = two_boxes();
	Hits hits = { .answer = 0.0f };
	physics::world_cast_ray(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter(), &collect_hit, &hits);
	assert(hits.count == 1, "an answer of 0 left the ray calling back %d times", hits.count);

	// An answer of -1 ignores the shape and carries on, so both are met.
	Hits ignoring = { .answer = -1.0f };
	physics::world_cast_ray(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter(), &collect_hit, &ignoring);
	assert(ignoring.count == 2, "an answer of -1 left the ray calling back %d times", ignoring.count);
	physics::destroy_world(scene.world);
}

fn void the_closest_hit_is_the_nearer_box() @test
{
	Scene scene = two_boxes();
	RayResult closest = physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, physics::default_query_filter());
	assert(closest.hit, "the ray missed both boxes");
	assert(physics_scene::same_shape(closest.shape_id, scene.first.shape), "the closest hit is not the first box");
	assert(near(closest.fraction, FIRST_HIT) && near(closest.point.x, -1.0f), "the closest hit is at %f of the ray, x %f", closest.fraction, closest.point.x);
	assert(near(closest.normal.x, -1.0f) && near(closest.normal.y, 0.0f), "the closest hit's normal is (%f, %f)", closest.normal.x, closest.normal.y);

	RayResult missed = physics::world_cast_ray_closest(scene.world, { -5.0f, 10.0f, 0.0f }, RAY_ALONG, physics::default_query_filter());
	assert(!missed.hit, "a ray 10 m above both boxes hit one");
	physics::destroy_world(scene.world);
}

fn void the_default_query_filter_sees_every_category() @test
{
	QueryFilter filter = physics::default_query_filter();
	ulong all_bits = ~(ulong)0;
	assert(filter.category_bits == all_bits && filter.mask_bits == all_bits, "the default filter is not all bits");
	assert(filter.id == 0 && filter.name == null, "the default filter is tagged");
}

fn void a_query_filter_sees_the_shapes_whose_categories_it_accepts() @test
{
	ShapeDef ground_def = physics::default_shape_def();
	ground_def.filter.category_bits = 0x2;
	ShapeDef prop_def = physics::default_shape_def();
	prop_def.filter.category_bits = 0x4;
	Scene scene = two_boxes(&ground_def, &prop_def);

	QueryFilter ground_only = physics::default_query_filter();
	ground_only.mask_bits = 0x2;
	RayResult ground = physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, ground_only);
	assert(ground.hit && physics_scene::same_shape(ground.shape_id, scene.first.shape), "a query for category 2 did not find the first box");

	QueryFilter props_only = physics::default_query_filter();
	props_only.mask_bits = 0x4;
	RayResult prop = physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, props_only);
	assert(prop.hit && physics_scene::same_shape(prop.shape_id, scene.second.shape), "a query for category 4 did not find the second box");
	assert(near(prop.fraction, SECOND_HIT), "a query for category 4 stopped at %f, short of the second box", prop.fraction);

	QueryFilter neither = physics::default_query_filter();
	neither.mask_bits = 0x8;
	assert(!physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, neither).hit, "a query for category 8 found a box");
	physics::destroy_world(scene.world);
}

fn void a_shape_that_masks_out_the_querys_category_is_not_seen() @test
{
	ShapeDef hidden_def = physics::default_shape_def();
	hidden_def.filter.mask_bits = 0x4;
	Scene scene = two_boxes(&hidden_def, null);
	QueryFilter filter = physics::default_query_filter();
	filter.category_bits = 0x1;
	RayResult closest = physics::world_cast_ray_closest(scene.world, RAY_START, RAY_ALONG, filter);
	assert(closest.hit && physics_scene::same_shape(closest.shape_id, scene.second.shape), "a shape whose mask excludes the query's category was hit");
	physics::destroy_world(scene.world);
}

// A sphere is one point and a radius; its point is placed relative to the origin given to the query, so the sphere's
// centre is at x 2: 1 from the first box's face at x 1 and 2 from the second's at x 4.
fn Found overlapped_by_sphere(Scene* scene, float radius, int stop_after = 0)
{
	Vec3[1] centre = { { 1.0f, 0.0f, 0.0f } };
	ShapeProxy sphere = { &centre, 1, radius };
	Found found = { .stop_after = stop_after };
	TreeStats stats = physics::world_overlap_shape(scene.world, { 1.0f, 0.0f, 0.0f }, &sphere, physics::default_query_filter(), &collect_shape, &found);
	assert(found.count == 0 || stats.leaf_visits > 0, "the overlap reports no leaf visited");
	return found;
}

fn void a_sphere_overlaps_the_shapes_it_reaches() @test
{
	Scene scene = two_boxes();
	Found none = overlapped_by_sphere(&scene, 0.5f);
	assert(none.count == 0, "a sphere of 0.5, 1 from the nearer box's face, overlaps %d shapes", none.count);

	Found near_only = overlapped_by_sphere(&scene, 1.5f);
	assert(near_only.count == 1 && physics_scene::same_shape(near_only.shape[0], scene.first.shape), "a sphere of 1.5 overlaps %d shapes, not the first box alone", near_only.count);

	Found both = overlapped_by_sphere(&scene, 2.5f);
	assert(both.count == 2, "a sphere of 2.5 overlaps %d shapes, not both", both.count);
	assert(!physics_scene::same_shape(both.shape[0], both.shape[1]), "the overlap names one shape twice");
	physics::destroy_world(scene.world);
}

fn void an_overlap_ends_when_its_callback_says_so() @test
{
	Scene scene = two_boxes();
	Found stopped = overlapped_by_sphere(&scene, 2.5f, 1);
	assert(stopped.count == 1, "an overlap that was told to stop at one went on to %d", stopped.count);
	physics::destroy_world(scene.world);
}
