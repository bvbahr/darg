// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A bad course is refused whole at load, with a message naming the file, the record and the cause. The mutations are
// made to the tests' own fixture course, each first shown to have applied (`fixtures::replaced` fails a test whose
// text is not there); the shipped course is only checked to load, and for what the owner's rulings put in it.
module darg::tests::course_tests;

import darg::app::files;
import darg::sim::content;
import darg::sim::course;
import darg::sim::course_read;
import darg::sim::frame;
import darg::sim::target;
import darg::tests::fixtures;
import std::math;
import std::math::quaternion;

// A wide band around the shipped course's size: a check that every part loaded, not a pin on the layout.
const usz SHIPPED_MIN_ELEMENTS = 100;
const usz SHIPPED_MAX_ELEMENTS = 400;
const float TOLERANCE = 0.0001f;

const String SLAB_SIZE = "\"half_extents\": [20.0, 0.5, 20.0]";
const String SLAB_POSITION = "\"position\": [0.0, -0.5, 0.0]";
const String RAMP_SHAPE = "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] }";
const String MARKER_POSITION = "\"position\": [0.0, 0.0025, -5.0] }";
const String START_POSITION = "\"position\": [0.0, 0.0, -10.0]";
const String SECOND_WAYPOINT = ",\n        { \"position\": [-12.0, 0.52, 10.0], \"speed\": 2.0 }";
// The end of the first material; materials inserted here come before concrete, the ramp's.
const String DIRT_MATERIAL_END = "\"color\": [0.45, 0.33, 0.22] }";

// `texts` refused, with a message that mentions `mentions`; with a `file`, the message also opens by naming it.
fn void refuses_texts(String name, fixtures::CourseTexts texts, String mentions, String file = "")
{
	course::Course loaded;
	defer loaded.free();
	content::Refusal refusal;
	assert(!fixtures::load_course(texts, &loaded, &refusal), "%s: the course loaded", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	if (file.len > 0)
	{
		String opening = string::tformat("course: %s: ", file);
		assert(refusal.message().starts_with(opening), "%s: refused with '%s', which does not open with '%s'", name, refusal.message(), opening);
	}
	assert(loaded.elements.len() == 0 && loaded.materials.len() == 0, "%s: a refused course is left with records", name);
}

// The fixture course with `from` replaced by `to` in `file`, refused, the message naming `file` unless `refused_in`
// names the part that refuses it (a rule that holds across parts is refused in the part that comes later).
fn void refuses(String name, String file, String from, String to, String mentions, String refused_in = "")
{
	@pool()
	{
		refuses_texts(name, fixtures::fixture_course_texts().mutated(file, from, to), mentions, refused_in.len > 0 ? refused_in : file);
	};
}

// As `refuses`, with a second replacement in the same file that sets up what the first needs.
fn void refuses_both(String name, String file, String from, String to, String also_from, String also_to, String mentions)
{
	@pool()
	{
		refuses_texts(name, fixtures::fixture_course_texts().mutated(file, from, to).mutated(file, also_from, also_to), mentions, file);
	};
}

// The fixture course with `from` replaced by `to` in `file`, read into `course`.
fn void reads_mutated(course::Course* loaded, String file, String from, String to)
{
	content::Refusal refusal;
	assert(fixtures::load_course(fixtures::fixture_course_texts().mutated(file, from, to), loaded, &refusal), "%s", refusal.message());
}

fn bool at(frame::Vec3 point, float x, float y, float z) => math::abs(point.x - x) < TOLERANCE && math::abs(point.y - y) < TOLERANCE && math::abs(point.z - z) < TOLERANCE;

// --- what loads ---------------------------------------------------------------------------------------------------

fn void the_shipped_course_loads() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::shipped_course_texts(), &loaded);
		assert(loaded.elements.len() >= (sz)SHIPPED_MIN_ELEMENTS && loaded.elements.len() <= (sz)SHIPPED_MAX_ELEMENTS, "elements: %d", loaded.elements.len());
		assert(loaded.manifest.part_count == 8);
		assert(loaded.targets.len() > 0 && loaded.props.len() > 0 && loaded.starts.len() > 0);
	};
}

fn void the_lanes_and_the_turns_fixtures_load() @test
{
	@pool()
	{
		course::Course lanes;
		defer lanes.free();
		fixtures::read_course(fixtures::lanes_course_texts(), &lanes);
		assert(lanes.props.len() == 0 && lanes.elements.len() > 0);
		course::Course turns;
		defer turns.free();
		fixtures::read_course(fixtures::turns_course_texts(), &turns);
		assert(turns.targets.len() == 1 && turns.targets[0].path.count == 3);
	};
}

fn void the_fixture_reads_back() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
		course::Manifest* manifest = &loaded.manifest;
		assert(manifest.name.str() == "fixture");
		assert(at(manifest.envelope.min, -1.1f, 0.05f, -2.6f) && at(manifest.envelope.max, 1.1f, 2.0f, 2.2f));
		assert(at(manifest.camera.position, 0.0f, 20.0f, -30.0f) && math::abs(manifest.camera.pitch - (-25.0f * course::RADIANS_PER_DEGREE)) < TOLERANCE);
		assert(manifest.part_count == 1 && manifest.parts[0].str() == "ground.json");

		assert(loaded.materials.len() == 2 && loaded.materials[0].id.str() == "dirt");
		assert(loaded.materials[0].friction == 0.65f && at(loaded.materials[1].color, 0.7f, 0.7f, 0.68f));
		assert(loaded.elements.len() == 2 && loaded.elements[0].id.str() == "slab" && loaded.elements[1].id.str() == "ramp");
		assert(loaded.elements[0].material == 0 && loaded.elements[1].material == 1, "an element's material is resolved");
		assert(loaded.elements[0].shape.kind == BOX && loaded.elements[0].shape.count == 8, "a box is its 8 corners");
		assert(loaded.elements[1].shape.kind == PROFILE && loaded.elements[1].shape.count == 8, "a profile of n points is a hull of 2n");
		frame::Vec3[] ramp = loaded.points_of(loaded.elements[1].shape);
		assert(at(ramp[0], -2.0f, -0.5f, 0.0f) && at(ramp[6], 2.0f, 1.0f, 6.0f), "a profile spans x by its width, its points in (z, y)");
		assert(at(loaded.elements[1].transform.position, 10.0f, 0.0f, 0.0f));
		assert(loaded.markers.len() == 1 && loaded.markers[0].id.str() == "line");
		assert(loaded.starts.len() == 1 && loaded.starts[0].id.str() == "start" && at(loaded.starts[0].position, 0.0f, 0.0f, -10.0f) && loaded.starts[0].speed == 0.0f);
		assert(loaded.start_named("start")!! == 0 && !@ok(loaded.start_named("absent")));
		assert(loaded.targets.len() == 1 && loaded.targets[0].id.str() == "mover" && loaded.targets[0].path.mode == PINGPONG);
		assert(loaded.targets[0].path.count == 2 && loaded.targets[0].path.waypoints[1].speed == 2.0f && loaded.targets[0].collides);
		assert(loaded.place(loaded.elements[1].origin) == "ground.json: elements[1] \"ramp\"", "a record's origin names its file and path");
	};
}

fn void a_course_read_again_replaces_what_it_held() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
		fixtures::read_course(fixtures::turns_course_texts(), &loaded);
		assert(loaded.elements.len() == 1 && loaded.props.len() == 0 && loaded.manifest.name.str() == "turns");
	};
}

// --- the manifest and the parts handed in -------------------------------------------------------------------------

fn void the_manifest_names_the_parts_in_order() @test
{
	@pool()
	{
		fixtures::CourseTexts texts = fixtures::shipped_course_texts();
		course::Manifest manifest;
		content::Refusal refusal;
		assert(course_read::read_manifest(texts.root, &manifest, &refusal), "%s", refusal.message());
		assert(manifest.part_names().len == texts.parts.len);
		foreach (i, name : manifest.part_names()) assert(name.str() == texts.parts[i].name, "part %d is %s", i, name.str());
	};
}

fn void a_manifest_is_refused_with_its_file_in_the_message() @test
{
	@pool()
	{
		fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("course.json", "\"format\": 1", "\"format\": 2");
		course::Manifest manifest;
		content::Refusal refusal;
		assert(!course_read::read_manifest(texts.root, &manifest, &refusal));
		assert(refusal.message() == "course: course.json: format must be 1, got 2", "%s", refusal.message());
	};
}

fn void a_part_the_collection_lacks_is_refused() @test
{
	@pool()
	{
		fixtures::CourseTexts texts = fixtures::fixture_course_texts();
		texts.parts = texts.parts[1..];
		refuses_texts("a named part is not given", texts, "course: course.json: parts[0] \"ground.json\" was not given a text");
	};
}

fn void a_part_the_manifest_does_not_name_is_not_loaded() @test
{
	@pool()
	{
		fixtures::CourseTexts texts = fixtures::fixture_course_texts();
		course_read::PartText[] parts = mem::talloc_array(course_read::PartText, (sz)texts.parts.len + 1);
		parts[..texts.parts.len - 1] = texts.parts[..];
		parts[texts.parts.len] = { "stray.json", "this is not json" };
		texts.parts = parts;
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(texts, &loaded);
		assert(loaded.elements.len() == 2);
	};
}

fn void a_root_that_is_not_an_object_is_refused() @test
{
	@pool()
	{
		fixtures::CourseTexts texts = fixtures::fixture_course_texts();
		texts.root = "[]";
		refuses_texts("a root that is an array", texts, "course: course.json: the document must be an object");
		texts.root = "{";
		refuses_texts("a root that ends early", texts, "course: course.json: json:");
	};
}

// --- files, keys and types ----------------------------------------------------------------------------------------

fn void a_part_that_is_not_json_is_refused() @test
{
	refuses("a part that is not JSON", "ground.json", "\"materials\": [", "\"materials\": [[", "course: ground.json: json:");
	refuses("a root with more after it", "course.json", "{\n  \"format\": 1,", "[], {\n  \"format\": 1,", "course: course.json: json:");
	@pool()
	{
		refuses_texts("a part that is an array", fixtures::fixture_course_texts().rewritten("ground.json", "[]"), "course: ground.json: the document must be an object");
	};
	refuses("a record that is not an object", "ground.json", "\"markers\": [", "\"markers\": [7, ", "ground.json: markers[0] must be an object");
}

fn void an_unknown_key_is_refused() @test
{
	refuses("an unknown root key", "course.json", "\"name\": \"fixture\",", "\"name\": \"fixture\", \"version\": 2,", "course: course.json: version is not a known key");
	refuses("an unknown material key", "ground.json", "{ \"id\": \"dirt\", ", "{ \"id\": \"dirt\", \"grip\": 1.0, ", "ground.json: materials[0] \"dirt\".grip is not a known key");
	refuses("an unknown shape key", "ground.json", SLAB_SIZE, "\"half_extent\": [20.0, 0.5, 20.0]", "elements[0] \"slab\".shape.half_extent is not a known key");
	refuses("an unknown marker key", "ground.json", "\"color\": [0.95", "\"colour\": [0.95", "markers[0] \"line\".colour is not a known key");
	refuses("an unknown start key", "ground.json", "\"speed\": 0.0 }", "\"speed\": 0.0, \"sped\": 1.0 }", "starts[0] \"start\".sped is not a known key");
	refuses("an unknown target key", "ground.json", "\"mode\": \"pingpong\",", "\"mode\": \"pingpong\", \"loop\": true,", "targets[0] \"mover\".loop is not a known key");
	refuses("an unknown waypoint key", "ground.json", "\"speed\": 2.0 }", "\"speed\": 2.0, \"wait\": 1.0 }", "targets[0] \"mover\".waypoints[1].wait is not a known key");
	refuses("an unknown part key", "ground.json", "\"markers\": [", "\"decals\": [], \"markers\": [", "ground.json: decals is not a known key");
	refuses("an unknown envelope key", "course.json", "\"min\": [-1.1", "\"low\": [-1.1", "envelope.low is not a known key");
	refuses("a key a record may not have", "ground.json", "{ \"id\": \"slab\", ", "{ \"id\": \"slab\", \"collides\": false, ", "elements[0] \"slab\".collides is not a known key");
	refuses("a key given twice", "ground.json", "\"friction\": 0.65, ", "\"friction\": 0.65, \"friction\": 0.7, ", "materials[0] \"dirt\".friction is given 2 times");
}

fn void a_missing_key_is_refused() @test
{
	refuses("a root key is missing", "course.json", "  \"envelope\": { \"min\": [-1.1, 0.05, -2.6], \"max\": [1.1, 2.0, 2.2] },\n", "", "envelope is missing");
	refuses(
		"a part array is missing",
		"ground.json",
		"  \"markers\": [\n    { \"id\": \"line\", \"color\": [0.95, 0.95, 0.95],\n      \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.0025, 0.1] },\n      \"position\": [0.0, 0.0025, -5.0] }\n  ],\n",
		"",
		"course: ground.json: markers is missing"
	);
	refuses("a material key is missing", "ground.json", "\"friction\": 0.65, ", "", "materials[0] \"dirt\".friction is missing");
	refuses("an element key is missing", "ground.json", ",\n      \"position\": [10.0, 0.0, 0.0] }", " }", "elements[1] \"ramp\".position is missing");
	refuses("a start key is missing", "ground.json", "\"note\": \"on the slab, facing +z\", ", "", "starts[0] \"start\".note is missing");
	refuses("a target key is missing", "ground.json", "\n      \"mode\": \"pingpong\",", "", "targets[0] \"mover\".mode is missing");
	refuses("an id is missing", "ground.json", "{ \"id\": \"slab\", ", "{ ", "elements[0].id is missing");
}

fn void a_value_of_the_wrong_type_is_refused() @test
{
	refuses("a number is text", "ground.json", "\"friction\": 0.65", "\"friction\": \"high\"", "materials[0] \"dirt\".friction must be a number");
	refuses("a name is a number", "course.json", "\"name\": \"fixture\"", "\"name\": 7", "name must be a text of 1 to 40 characters");
	refuses("a name is too long", "course.json", "\"name\": \"fixture\"", "\"name\": \"a name of more than forty characters, long\"", "name must be a text of 1 to 40 characters");
	refuses("a position has two numbers", "ground.json", SLAB_POSITION, "\"position\": [0.0, -0.5]", "elements[0] \"slab\".position must have 3 numbers, got 2");
	refuses("a number is beyond double", "ground.json", "\"speed\": 5.0", "\"speed\": 1e999", "targets[0] \"mover\".waypoints[0].speed is out of range, got 1e999");
	refuses("a number is beyond f32", "ground.json", "\"speed\": 5.0", "\"speed\": 1e40", "targets[0] \"mover\".waypoints[0].speed is out of range, got 1e+40");
	refuses("the format is another", "course.json", "\"format\": 1", "\"format\": 2", "format must be 1, got 2");
	refuses("the envelope is inside out", "course.json", "\"max\": [1.1, 2.0, 2.2]", "\"max\": [1.1, 0.0, 2.2]", "envelope.min must be below envelope.max on every axis");
	refuses("the camera looks straight down", "course.json", "\"pitch_deg\": -25.0", "\"pitch_deg\": -90.0", "camera.pitch_deg must be between -90 and 90, got -90");
	refuses("a flag is a number", "ground.json", "\"mode\": \"pingpong\",", "\"mode\": \"pingpong\", \"collides\": 0,", "targets[0] \"mover\".collides must be true or false");
}

// --- ids and parts ------------------------------------------------------------------------------------------------

fn void an_id_that_breaks_the_rule_or_repeats_is_refused() @test
{
	refuses("an id breaks the rule", "ground.json", "\"id\": \"slab\"", "\"id\": \"Slab 1\"", "elements[0].id \"Slab 1\" must match ^[a-z][a-z0-9_]{0,39}$");
	refuses("an id is too long", "ground.json", "\"id\": \"slab\"", "\"id\": \"a_very_long_id_that_goes_on_and_on_past_forty\"", "elements[0].id must be a text of 1 to 40 characters");
	refuses("an id is defined twice in a part", "ground.json", "\"id\": \"ramp\"", "\"id\": \"slab\"", "elements[1] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
	refuses("a marker takes an element's id", "ground.json", "\"id\": \"line\"", "\"id\": \"ramp\"", "markers[0] \"ramp\".id \"ramp\" is already defined in ground.json: elements[1] \"ramp\"");
	refuses(
		"an id is defined again in another part",
		"course.json",
		"[\"ground.json\"]",
		"[\"ground.json\", \"duplicate.json\"]",
		"course: duplicate.json: elements[0] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"",
		"duplicate.json"
	);
	refuses("a material is defined twice", "ground.json", "{ \"id\": \"concrete\"", "{ \"id\": \"dirt\"", "materials[1] \"dirt\".id \"dirt\" is already defined in ground.json: materials[0] \"dirt\"");
}

fn void a_part_name_that_breaks_the_rule_or_repeats_is_refused() @test
{
	refuses("a part is listed twice", "course.json", "[\"ground.json\"]", "[\"ground.json\", \"ground.json\"]", "parts: \"ground.json\" is listed twice");
	refuses("no part is listed", "course.json", "[\"ground.json\"]", "[]", "parts must have 1 to 32 elements, got 0");
	refuses("a part reaches out of the course's directory", "course.json", "[\"ground.json\"]", "[\"../ground.json\"]", "parts[0] \"../ground.json\" must match");
	refuses("a part is not a name", "course.json", "[\"ground.json\"]", "[7]", "parts[0] must be a text");
}

// --- materials ----------------------------------------------------------------------------------------------------

fn void a_material_that_is_undefined_or_out_of_range_is_refused() @test
{
	refuses(
		"a material is not defined",
		"ground.json",
		"\"id\": \"ramp\", \"material\": \"concrete\"",
		"\"id\": \"ramp\", \"material\": \"tarmak\"",
		"course: ground.json: elements[1] \"ramp\".material \"tarmak\" is not defined; defined: concrete, dirt"
	);
	refuses("friction is negative", "ground.json", "\"friction\": 0.65", "\"friction\": -1.0", "materials[0] \"dirt\".friction must be from 0 to 2, got -1");
	refuses("friction is beyond 2", "ground.json", "\"friction\": 0.65", "\"friction\": 3.0", "friction must be from 0 to 2, got 3");
	refuses(
		"rolling resistance is beyond 1",
		"ground.json",
		"\"rolling_resistance\": 0.0, \"color\": [0.45",
		"\"rolling_resistance\": 1.5, \"color\": [0.45",
		"materials[0] \"dirt\".rolling_resistance must be from 0 to 1, got 1.5"
	);
	refuses("restitution is beyond 1", "ground.json", "\"friction\": 0.65, \"restitution\": 0.0", "\"friction\": 0.65, \"restitution\": 1.5", "materials[0] \"dirt\".restitution must be from 0 to 1");
	refuses("a colour channel is beyond 1", "ground.json", "\"color\": [0.45, 0.33, 0.22]", "\"color\": [1.5, 0.33, 0.22]", "materials[0] \"dirt\".color must have every channel from 0 to 1");
}

// `count` materials, each with a comma before it, as JSON.
fn String many_materials(long count)
{
	String text = "";
	for (long i = 0; i < count; i++)
	{
		text = string::tformat("%s,\n    { \"id\": \"m%d\", \"friction\": 0.5, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.5, 0.5, 0.5] }", text, i);
	}
	return text;
}

// A paved region's mesh takes every material of the course, so the course is bound by what a mesh takes: as many as
// that load, with the last on an element, and one more is refused at load by name.
fn void a_course_of_255_materials_loads_and_one_of_256_is_refused() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", DIRT_MATERIAL_END, string::tformat("%s%s", DIRT_MATERIAL_END, many_materials(253)));
		assert(loaded.materials.len() == 255 && loaded.materials.len() == (sz)course::MAX_MESH_MATERIALS);
		assert(loaded.elements[1].material == 254, "the ramp is on the 255th material");
		refuses(
			"a material more than a mesh takes",
			"ground.json",
			DIRT_MATERIAL_END,
			string::tformat("%s%s", DIRT_MATERIAL_END, many_materials(254)),
			"course: ground.json: materials[255] \"concrete\".makes more than 255 materials in the course; a paved region's mesh takes at most that many"
		);
	};
}

// The limit is on the course, not on a part: 255 materials in one part and one more in the next are refused at the one
// that makes the 256th, by file and record.
fn void materials_across_parts_count_together() @test
{
	@pool()
	{
		fixtures::CourseTexts both = fixtures::fixture_course_texts().mutated("course.json", "[\"ground.json\"]", "[\"ground.json\", \"duplicate.json\"]")
			.mutated("duplicate.json", "\"id\": \"slab\"", "\"id\": \"slab_again\"");
		fixtures::CourseTexts full = both.mutated("ground.json", DIRT_MATERIAL_END, string::tformat("%s%s", DIRT_MATERIAL_END, many_materials(253)));
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(full, &loaded);
		assert(loaded.materials.len() == 255);
		fixtures::CourseTexts over = full.mutated(
			"duplicate.json",
			"\"materials\": []",
			"\"materials\": [{ \"id\": \"one_more\", \"friction\": 0.5, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.5, 0.5, 0.5] }]"
		);
		refuses_texts("a material in a second part past the limit", over, "course: duplicate.json: materials[0] \"one_more\".makes more than 255 materials in the course");
	};
}

// Sixteen legal ids of 40 bytes, and a reference to none of them: the message lists what fits and counts the rest.
fn void a_refusal_listing_many_long_material_ids_fits_its_message() @test
{
	@pool()
	{
		String ids = "";
		for (long i = 0; i < 16; i++) ids = string::tformat(
			"%s,\n    { \"id\": \"material_%02d_of_the_longest_ids_it_may_be\", \"friction\": 0.5, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.5, 0.5, 0.5] }",
			ids,
			i
		);
		fixtures::CourseTexts texts = fixtures::fixture_course_texts().mutated("ground.json", DIRT_MATERIAL_END, string::tformat("%s%s", DIRT_MATERIAL_END, ids))
			.mutated("ground.json", "\"material\": \"concrete\",\n", "\"material\": \"none_of_them\",\n");
		refuses_texts("an undefined material among many long ids", texts, "defined: concrete, dirt, material_00_of_the_longest_ids_it_may_be, ");
		refuses_texts("the same, counting the rest", texts, ", and ");
	};
}

// The limit on bodies is on the course too, and names the record that goes past it.
fn void a_course_of_more_than_2000_bodies_is_refused_at_the_record_that_passes_it() @test
{
	@pool()
	{
		String markers = "";
		for (long i = 0; i < 11; i++)
		{
			markers = string::tformat(
				"%s{ \"id\": \"m%d\", \"color\": [0.9, 0.9, 0.9], \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.0025, 0.1] }, \"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 200, \"step\": [0.0, 0.0, 0.1] } },\n    ",
				markers,
				i
			);
		}
		refuses(
			"more bodies than the course holds",
			"ground.json",
			"\"markers\": [\n    { \"id\": \"line\"",
			string::tformat("\"markers\": [\n    %s{ \"id\": \"line\"", markers),
			"markers[9] \"m9\".makes more than 2000 elements, markers, targets and props in the course"
		);
	};
}

// --- shapes -------------------------------------------------------------------------------------------------------

// `count` distinct points on a ring, as JSON.
fn String many_points(long count)
{
	String text = "";
	for (long i = 0; i < count; i++)
	{
		double angle = 2.0 * math::PI * (double)i / (double)count;
		text = string::tformat("%s%s[%.4f, %d, %.4f]", text, i > 0 ? ", " : "", math::cos(angle), i % 2, math::sin(angle));
	}
	return text;
}

fn void a_box_or_a_hull_that_is_malformed_is_refused() @test
{
	refuses("a box has a zero half extent", "ground.json", SLAB_SIZE, "\"half_extents\": [20.0, 0.0, 20.0]", "elements[0] \"slab\".shape.half_extents must be greater than 0 on every axis");
	refuses(
		"an element is thinner than 0.2 m",
		"ground.json",
		SLAB_SIZE,
		"\"half_extents\": [20.0, 0.05, 20.0]",
		"elements[0] \"slab\".shape.smallest size 0.1 m is under 0.2 m (it could be tunnelled; bury it deeper)"
	);
	refuses(
		"a shape is of an unknown kind",
		"ground.json",
		"\"kind\": \"box\", \"half_extents\": [20.0",
		"\"kind\": \"cylinder\", \"half_extents\": [20.0",
		"shape.kind must be box, hull or profile, got \"cylinder\""
	);
	refuses(
		"a marker is not a box",
		"ground.json",
		"\"kind\": \"box\", \"half_extents\": [2.0",
		"\"kind\": \"hull\", \"half_extents\": [2.0",
		"markers[0] \"line\".shape.kind must be box for a marker"
	);
	refuses(
		"a hull has 3 points",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]] }",
		"elements[1] \"ramp\".shape.points must have 4 to 128 elements, got 3"
	);
	refuses("a hull has 129 points", "ground.json", RAMP_SHAPE, string::tformat("{ \"kind\": \"hull\", \"points\": [%s] }", many_points(129)), "shape.points must have 4 to 128 elements, got 129");
	refuses(
		"a hull point has two numbers",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0]] }",
		"elements[1] \"ramp\".shape.points[3] must have 3 numbers, got 2"
	);
	refuses(
		"a hull is flat",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [1.0, 0.0, 1.0]] }",
		"elements[1] \"ramp\".shape.smallest size"
	);
}

fn void a_hull_of_128_points_loads() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", RAMP_SHAPE, string::tformat("{ \"kind\": \"hull\", \"points\": [%s] }", many_points(128)));
		assert(loaded.elements[1].shape.kind == HULL && loaded.elements[1].shape.count == 128);
	};
}

fn void a_profile_that_is_malformed_is_refused() @test
{
	refuses(
		"a profile is clockwise",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, 0.0], [6.0, 1.0], [6.0, -0.5], [0.0, -0.5]] }",
		"elements[1] \"ramp\".shape.profile must be convex and counter-clockwise (turn at point 0"
	);
	refuses(
		"a profile is concave",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [3.0, 0.0], [0.0, 0.0]] }",
		"profile must be convex and counter-clockwise (turn at point 3 goes the wrong way)"
	);
	refuses(
		"a profile repeats a point",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] }",
		"profile must be convex and counter-clockwise (turn at point 1 goes the wrong way)"
	);
	refuses(
		"a profile winds round twice",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, 0.0], [6.0, 0.0], [1.0, 4.0], [3.0, -2.0], [5.0, 4.0]] }",
		"profile must be convex and counter-clockwise (it winds round more than once)"
	);
	refuses(
		"a profile has two points a hair apart",
		"ground.json",
		RAMP_SHAPE,
		"{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, 0.0], [0.0005, 0.0], [0.0005, 0.0005]] }",
		"profile points 0 and 1 are closer than 0.001 m"
	);
	refuses("a profile is too narrow", "ground.json", "\"width\": 4.0", "\"width\": 0.1", "elements[1] \"ramp\".shape.width must be at least 0.2, got 0.1");
	refuses("a profile has 2 points", "ground.json", RAMP_SHAPE, "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5]] }", "shape.points must have 3 to 32 elements, got 2");
	refuses("a profile point has three numbers", "ground.json", "[6.0, 1.0]", "[6.0, 1.0, 0.0]", "elements[1] \"ramp\".shape.points[2] must have 2 numbers, got 3");
}

// --- placements ---------------------------------------------------------------------------------------------------

fn void a_record_beyond_the_extent_or_repeated_badly_is_refused() @test
{
	refuses("an element reaches 600 m out", "ground.json", SLAB_POSITION, "\"position\": [600.0, -0.5, 0.0]", "elements[0] \"slab\".reaches 620.3");
	refuses("an element beyond 500 m names the limit", "ground.json", SLAB_POSITION, "\"position\": [600.0, -0.5, 0.0]", "the course must stay within 500 m");
	refuses(
		"a repeat of one",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 1, \"step\": [0.0, 0.0, 1.0] } }",
		"markers[0] \"line\".repeat.count must be from 2 to 200, got 1"
	);
	refuses(
		"a repeat of 201",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 201, \"step\": [0.0, 0.0, 1.0] } }",
		"repeat.count must be from 2 to 200, got 201"
	);
	refuses(
		"a repeat of 2.5",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 2.5, \"step\": [0.0, 0.0, 1.0] } }",
		"markers[0] \"line\".repeat.count must be an integer"
	);
	refuses(
		"a repeat of 1e300",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 1e300, \"step\": [0.0, 0.0, 1.0] } }",
		"markers[0] \"line\".repeat.count must be an integer"
	);
	refuses(
		"a repeat that does not move",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 0.0] } }",
		"markers[0] \"line\".repeat.step must not be zero"
	);
	refuses_both(
		"a repeat's instance takes another's id",
		"ground.json",
		"\"id\": \"ramp\"",
		"\"id\": \"line_02\"",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 1.0] } }",
		"markers[0] \"line\".id \"line_02\" is already defined in ground.json: elements[1] \"line_02\""
	);
	refuses(
		"a repeat steps out past 500 m",
		"ground.json",
		MARKER_POSITION,
		"\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 300.0] } }",
		"markers[0] \"line\".reaches"
	);
}

fn void a_repeat_gives_numbered_instances_a_step_apart() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", MARKER_POSITION, "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 12, \"step\": [0.0, 0.0, 1.0] } }");
		assert(loaded.markers.len() == 12 && loaded.markers[0].id.str() == "line_01" && loaded.markers[11].id.str() == "line_12");
		assert(at(loaded.markers[11].transform.position, 0.0f, 0.0025f, 6.0f));
		assert(loaded.markers[0].origin.text.str() == "markers[0] \"line\"", "every instance names its record");
	};
}

fn void a_rotation_is_roll_then_pitch_then_yaw() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", MARKER_POSITION, "\"position\": [0.0, 0.0025, -5.0], \"rotation_deg\": [10.0, 90.0, 0.0] }");
		Quat turned = loaded.markers[0].transform.rotation;
		frame::Vec3 x = turned.rotate_vec3({ 1.0f, 0.0f, 0.0f });
		frame::Vec3 z = turned.rotate_vec3({ 0.0f, 0.0f, 1.0f });
		assert(math::abs(x.z + 1.0f) < TOLERANCE, "yaw 90 turns +x to -z: %s", x);
		assert(math::abs(z.y + math::sin(10.0f * course::RADIANS_PER_DEGREE)) < TOLERANCE, "the pitch is applied first: %s", z);
	};
}

// --- starts -------------------------------------------------------------------------------------------------------

fn void a_start_that_is_malformed_is_refused() @test
{
	refuses("a start is too fast", "ground.json", "\"yaw_deg\": 0.0, \"speed\": 0.0", "\"yaw_deg\": 0.0, \"speed\": 80.0", "starts[0] \"start\".speed must be from 0 to 60, got 80");
	refuses("a start's note is empty", "ground.json", "\"note\": \"on the slab, facing +z\"", "\"note\": \"\"", "starts[0] \"start\".note must be a text of 1 to 80 characters");
	refuses(
		"a start is defined twice",
		"ground.json",
		"\"starts\": [\n    { \"id\": \"start\"",
		"\"starts\": [\n    { \"id\": \"start\", \"note\": \"n\", \"position\": [0.0, 0.0, -15.0], \"yaw_deg\": 0.0, \"speed\": 0.0 },\n    { \"id\": \"start\"",
		"starts[1] \"start\".id \"start\" is already defined in ground.json: starts[0] \"start\""
	);
	refuses(
		"the course has no start",
		"ground.json",
		"    { \"id\": \"start\", \"note\": \"on the slab, facing +z\", \"position\": [0.0, 0.0, -10.0], \"yaw_deg\": 0.0, \"speed\": 0.0 }\n",
		"",
		"course: course.json: the course has no start in any of its 1 parts",
		"course.json"
	);
	refuses("a start is 600 m out", "ground.json", START_POSITION, "\"position\": [0.0, 0.0, -600.0]", "starts[0] \"start\".reaches 600.0 m");
}

// --- targets ------------------------------------------------------------------------------------------------------

fn void a_target_that_is_malformed_is_refused() @test
{
	refuses("a target has one waypoint", "ground.json", SECOND_WAYPOINT, "", "targets[0] \"mover\".waypoints must have 2 to 64 elements, got 1");
	refuses("a target's waypoints are one point", "ground.json", "[-12.0, 0.52, 10.0]", "[-12.0, 0.52, -10.0]", "targets[0] \"mover\".waypoints[1] is the same point as waypoints[0]");
	refuses("a target stands still", "ground.json", "\"speed\": 5.0", "\"speed\": 0.0", "targets[0] \"mover\".waypoints[0].speed must be above 0 and at most 60, got 0");
	refuses("a target is too fast", "ground.json", "\"speed\": 5.0", "\"speed\": 61.0", "waypoints[0].speed must be above 0 and at most 60, got 61");
	refuses("a target bounces", "ground.json", "\"mode\": \"pingpong\"", "\"mode\": \"bounce\"", "targets[0] \"mover\".mode must be once, loop or pingpong, got \"bounce\"");
	refuses_both(
		"a looping target ends where it starts",
		"ground.json",
		"\"mode\": \"pingpong\"",
		"\"mode\": \"loop\"",
		SECOND_WAYPOINT,
		",\n        { \"position\": [-14.0, 0.52, 0.0], \"speed\": 5.0 },\n        { \"position\": [-12.0, 0.52, -10.0], \"speed\": 5.0 }",
		"targets[0] \"mover\".waypoints[0] is the same point as waypoints[2]"
	);
	refuses("a target is thin", "ground.json", "\"half_extents\": [0.5, 0.5, 1.0]", "\"half_extents\": [0.5, 0.05, 1.0]", "targets[0] \"mover\".shape.smallest size");
	refuses(
		"a target's material is not defined",
		"ground.json",
		"\"id\": \"mover\", \"material\": \"concrete\"",
		"\"id\": \"mover\", \"material\": \"steel\"",
		"targets[0] \"mover\".material \"steel\" is not defined"
	);
	refuses("a target drives off the course", "ground.json", "[-12.0, 0.52, 10.0]", "[-12.0, 0.52, 499.9]", "targets[0] \"mover\".reaches");
	refuses("a target takes an element's id", "ground.json", "\"id\": \"mover\"", "\"id\": \"slab\"", "targets[0] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
}

fn void a_target_may_be_made_not_to_collide() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", "\"mode\": \"pingpong\",", "\"mode\": \"pingpong\", \"collides\": false,");
		assert(!loaded.targets[0].collides, "a target says it does not collide");
		course::Course kept;
		defer kept.free();
		reads_mutated(&kept, "ground.json", "\"mode\": \"pingpong\",", "\"mode\": \"pingpong\", \"collides\": true,");
		assert(kept.targets[0].collides, "a target says it does");
		assert(loaded.targets[0].path.mode == kept.targets[0].path.mode && loaded.targets[0].path.count == kept.targets[0].path.count, "its motion is the same");
	};
}

// --- props --------------------------------------------------------------------------------------------------------

fn void props_are_read() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
		assert(loaded.props.len() == 3 && loaded.props[0].id.str() == "crate");
		assert(loaded.props[0].material == 0 && loaded.props[1].material == 1);
		assert(at(loaded.props[0].transform.position, -12.0f, 0.3f, 0.0f));
		assert(loaded.props[0].mass == 20.0f && loaded.props[0].density == 0.0f && loaded.props[1].mass == 0.0f
			&& loaded.props[1].density == 400.0f, "a prop's weight is the one of mass and density it gave");
		assert(loaded.place(loaded.props[1].origin) == "ground.json: props[1] \"cone\"");
		assert(loaded.props[2].shape.kind == PROFILE);
	};
}

fn void a_repeated_prop_is_numbered_instances_a_step_apart() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		reads_mutated(&loaded, "ground.json", "\"position\": [-5.0, 0.0, 8.0]", "\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 3, \"step\": [1.0, 0.0, 0.0] }");
		assert(loaded.props.len() == 5 && loaded.props[1].id.str() == "cone_01" && loaded.props[3].id.str() == "cone_03");
		assert(at(loaded.props[3].transform.position, -3.0f, 0.0f, 8.0f));
	};
}

fn void a_prop_that_is_malformed_is_refused() @test
{
	refuses("a prop with both a mass and a density", "ground.json", "\"mass\": 20.0,", "\"mass\": 20.0, \"density\": 5.0,", "props[0] \"crate\".give exactly one of mass and density, got both");
	refuses("a prop with neither", "ground.json", "\"mass\": 20.0,", "", "props[0] \"crate\".give exactly one of mass and density, got neither");
	refuses("a prop that weighs nothing", "ground.json", "\"mass\": 20.0", "\"mass\": 0.0", "props[0] \"crate\".mass must be from 0.05 to 5000, got 0");
	refuses("a prop made of nothing", "ground.json", "\"density\": 400.0", "\"density\": 5.0", "props[1] \"cone\".density must be from 10 to 20000, got 5");
	refuses("a prop's mass is not a number", "ground.json", "\"mass\": 20.0", "\"mass\": \"heavy\"", "props[0] \"crate\".mass must be a number");
	refuses("an unknown prop key", "ground.json", "\"mass\": 20.0,", "\"mass\": 20.0, \"bounce\": 1.0,", "props[0] \"crate\".bounce is not a known key");
	refuses(
		"a prop's material is not defined",
		"ground.json",
		"\"id\": \"crate\", \"material\": \"dirt\"",
		"\"id\": \"crate\", \"material\": \"steel\"",
		"props[0] \"crate\".material \"steel\" is not defined"
	);
	refuses("a prop is thin", "ground.json", "\"half_extents\": [0.3, 0.3, 0.3]", "\"half_extents\": [0.3, 0.05, 0.3]", "props[0] \"crate\".shape.smallest size");
	refuses(
		"a prop's hull is flat",
		"ground.json",
		"[-0.1, 0.6, -0.1], [0.1, 0.6, -0.1], [-0.1, 0.6, 0.1], [0.1, 0.6, 0.1]",
		"[-0.1, 0.0, -0.1], [0.1, 0.0, -0.1], [-0.1, 0.0, 0.1], [0.1, 0.0, 0.1]",
		"props[1] \"cone\".shape.smallest size"
	);
	refuses("a prop is off the course", "ground.json", "\"position\": [-12.0, 0.3, 0.0]", "\"position\": [-612.0, 0.3, 0.0]", "props[0] \"crate\".reaches");
	refuses("a prop takes an element's id", "ground.json", "\"id\": \"crate\"", "\"id\": \"slab\"", "props[0] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
	refuses("a prop takes a target's id", "ground.json", "\"id\": \"crate\"", "\"id\": \"mover\"", "props[0] \"mover\".id \"mover\" is already defined in ground.json: targets[0] \"mover\"");
	refuses("a prop takes another prop's id", "ground.json", "\"id\": \"cone\"", "\"id\": \"crate\"", "props[1] \"crate\".id \"crate\" is already defined in ground.json: props[0] \"crate\"");
}

// The bounds themselves, and a hair inside them, are weights a prop may have.
fn void a_prop_at_the_edge_of_its_weight_range_is_read() @test
{
	String[] masses = { "0.05", "0.0500000005", "5000.0", "4999.9999" };
	foreach (mass : masses)
	{
		@pool()
		{
			course::Course loaded;
			defer loaded.free();
			content::Refusal refusal;
			bool read = fixtures::load_course(fixtures::fixture_course_texts().mutated("ground.json", "\"mass\": 20.0", string::tformat("\"mass\": %s", mass)), &loaded, &refusal);
			assert(read, "a mass of %s: %s", mass, refusal.message());
		};
	}
	String[] densities = { "10.0", "10.0000001", "20000.0", "19999.999" };
	foreach (density : densities)
	{
		@pool()
		{
			course::Course loaded;
			defer loaded.free();
			content::Refusal refusal;
			bool read = fixtures::load_course(fixtures::fixture_course_texts().mutated("ground.json", "\"density\": 400.0", string::tformat("\"density\": %s", density)), &loaded, &refusal);
			assert(read, "a density of %s: %s", density, refusal.message());
		};
	}
}

fn void a_prop_with_a_weight_out_of_range_is_refused() @test
{
	refuses("a prop that weighs a ship", "ground.json", "\"mass\": 20.0", "\"mass\": 5001.0", "props[0] \"crate\".mass must be from 0.05 to 5000, got 5001");
	// Just past a bound is past it, though it rounds onto the bound as a float.
	refuses("a prop a hair over the most", "ground.json", "\"mass\": 20.0", "\"mass\": 5000.0001", "props[0] \"crate\".mass must be from 0.05 to 5000");
	refuses("a prop a hair under the least", "ground.json", "\"mass\": 20.0", "\"mass\": 0.0499999999", "props[0] \"crate\".mass must be from 0.05 to 5000");
	refuses("a prop a hair too dense", "ground.json", "\"density\": 400.0", "\"density\": 20000.0005", "props[1] \"cone\".density must be from 10 to 20000");
	refuses("a prop a hair too thin", "ground.json", "\"density\": 400.0", "\"density\": 9.9999999", "props[1] \"cone\".density must be from 10 to 20000");
	refuses("a prop that weighs under the least", "ground.json", "\"mass\": 20.0", "\"mass\": 0.04", "props[0] \"crate\".mass must be from 0.05 to 5000, got 0.04");
	refuses("a prop denser than a lump of lead", "ground.json", "\"density\": 400.0", "\"density\": 20001.0", "props[1] \"cone\".density must be from 10 to 20000, got 20001");
	refuses("a prop's density is not a number", "ground.json", "\"density\": 400.0", "\"density\": true", "props[1] \"cone\".density must be a number");
}

fn void a_prop_record_that_is_incomplete_or_repeated_badly_is_refused() @test
{
	refuses("a prop is no object", "ground.json", "\"props\": [", "\"props\": [7, ", "ground.json: props[0] must be an object");
	refuses("a prop has no id", "ground.json", "{ \"id\": \"crate\", ", "{ ", "props[0].id is missing");
	refuses("a prop's id breaks the rule", "ground.json", "\"id\": \"crate\"", "\"id\": \"Crate\"", "props[0].id \"Crate\" must match");
	refuses("a prop has no material", "ground.json", "\"material\": \"dirt\", \"mass\": 20.0", "\"mass\": 20.0", "props[0] \"crate\".material is missing");
	refuses(
		"a prop has no shape",
		"ground.json",
		"\"shape\": { \"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3] },\n      \"position\": [-12.0, 0.3, 0.0]",
		"\"position\": [-12.0, 0.3, 0.0]",
		"props[0] \"crate\".shape is missing"
	);
	refuses("a prop has no position", "ground.json", ",\n      \"position\": [-12.0, 0.3, 0.0] }", " }", "props[0] \"crate\".position is missing");
	refuses("a prop is turned by a word", "ground.json", "\"position\": [-12.0, 0.3, 0.0]", "\"position\": [-12.0, 0.3, 0.0], \"rotation_deg\": \"left\"", "props[0] \"crate\".rotation_deg must");
	refuses(
		"a prop's shape is of no kind",
		"ground.json",
		"\"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3]",
		"\"kind\": \"ball\", \"half_extents\": [0.3, 0.3, 0.3]",
		"props[0] \"crate\".shape.kind"
	);
	refuses(
		"a prop repeated once",
		"ground.json",
		"\"position\": [-5.0, 0.0, 8.0]",
		"\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 1, \"step\": [1.0, 0.0, 0.0] }",
		"props[1] \"cone\".repeat.count must be from 2 to 200, got 1"
	);
	refuses(
		"a prop repeated in place",
		"ground.json",
		"\"position\": [-5.0, 0.0, 8.0]",
		"\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 0.0] }",
		"props[1] \"cone\".repeat.step must not be zero"
	);
	refuses_both(
		"a prop's instance takes another's id",
		"ground.json",
		"\"id\": \"crate\"",
		"\"id\": \"cone_02\"",
		"\"position\": [-5.0, 0.0, 8.0]",
		"\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 3, \"step\": [1.0, 0.0, 0.0] }",
		"props[1] \"cone\".id \"cone_02\" is already defined in ground.json: props[0] \"cone_02\""
	);
	refuses(
		"a prop repeated off the course",
		"ground.json",
		"\"position\": [-5.0, 0.0, 8.0]",
		"\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 3, \"step\": [300.0, 0.0, 0.0] }",
		"props[1] \"cone\".reaches"
	);
	refuses_texts("props is no array", fixtures::fixture_course_texts()
		.rewritten(
			"ground.json",
			"{ \"materials\": [], \"elements\": [], \"markers\": [], \"starts\": [], \"targets\": [], \"props\": 3 }"
		), "course: ground.json: props must be an array", "ground.json");
	refuses_both(
		"more props than a course holds",
		"ground.json",
		"\"position\": [-12.0, 0.3, 0.0]",
		"\"position\": [-12.0, 0.3, 0.0], \"repeat\": { \"count\": 200, \"step\": [0.0, 0.0, 0.1] }",
		"\"position\": [-5.0, 0.0, 8.0]",
		"\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 57, \"step\": [0.1, 0.0, 0.0] }",
		"props[1] \"cone\".would make the course have more than 256 props"
	);
}

// --- what the owner's rulings put in the shipped course -------------------------------------------------------------

// The shipped course has a wholly dry reference circle on the skid pad: R 20 about (125, 0), its ticks every 15 degrees
// and a start at its west point (S3's divergence 1).
fn void the_shipped_course_has_its_dry_reference_circle() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::shipped_course_texts(), &loaded);
		usz? start = loaded.start_named("s5a_skidpad_dry_r20");
		assert(@ok(start), "the dry circle has its start");
		course::Start dry = loaded.starts[(sz)start!!];
		assert(at(dry.position, 105.0f, 0.02f, 0.0f), "it starts at the circle's west point");
		usz ticks;
		foreach (marker : loaded.markers)
		{
			if (!marker.id.str().starts_with("pad_r20_")) continue;
			ticks++;
			float across = math::sqrt((marker.transform.position.x - 125.0f) * (marker.transform.position.x - 125.0f) + marker.transform.position.z * marker.transform.position.z);
			assert(math::abs(across - 20.0f) < 0.001f, "%s is %g m from the centre", marker.id.str(), across);
		}
		assert(ticks == 24, "a tick every 15 degrees: %d", ticks);
	};
}

// tgt_orbit crosses the skid pad's circles, so it is made not to collide (S3's divergence 2).
fn void the_shipped_orbit_target_does_not_collide() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::shipped_course_texts(), &loaded);
		bool found;
		foreach (moving : loaded.targets)
		{
			if (moving.id.str() == "tgt_orbit")
			{
				found = true;
				assert(!moving.collides, "tgt_orbit does not collide");
			}
			else
			{
				assert(moving.collides, "%s collides", moving.id.str());
			}
		}
		assert(found);
	};
}

// The app's own reading of the shipped course from its files, which is the one place the part names are taken from the
// manifest and paired with the texts: every part is found, in the order the manifest lists them. The tests run from the
// checkout, where `content` is.
fn void the_app_reads_every_part_of_the_shipped_course_from_its_files() @test
{
	@pool()
	{
		course::Course from_files;
		defer from_files.free();
		content::Refusal refusal;
		assert(files::read_course("content/course", &from_files, &refusal), "%s", refusal.message());
		course::Course embedded;
		defer embedded.free();
		fixtures::read_course(fixtures::shipped_course_texts(), &embedded);
		assert(from_files.manifest.part_count == 8);
		assert(from_files.elements.len() == embedded.elements.len() && from_files.markers.len() == embedded.markers.len());
		assert(from_files.targets.len() == embedded.targets.len() && from_files.props.len() == embedded.props.len());
		assert(from_files.starts.len() == embedded.starts.len() && from_files.materials.len() == embedded.materials.len());
		foreach (i, element : from_files.elements) assert(from_files.place(element.origin) == embedded.place(embedded.elements[i].origin), "element %d", i);
		assert(!files::read_course("content/absent", &from_files, &refusal) && refusal.message().contains("cannot read content/absent/course.json"), "%s", refusal.message());
	};
}
