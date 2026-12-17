// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the tests read and mutate, embedded so that a test needs no working directory and no file access:
// the tests' own fixtures, which stay as they are, and the shipped content, which is only checked to load.
module darg::tests::fixtures;

import darg::sim::content;
import darg::sim::course;
import darg::sim::course_read;
import darg::sim::tuning;
import darg::view::look;

fn String tuning_text() => (String)$embed("../../fixtures/tuning.json");

fn String look_text() => (String)$embed("../../fixtures/look.json");

fn String showroom_text() => (String)$embed("../../fixtures/showroom.json");

// The hand-made glTF of one body node of one triangle (the GLB tests assemble its container).
fn String triangle_text() => (String)$embed("../../fixtures/triangle.gltf.json");

// The hand-made cart: skelly's registry in miniature, one blueprint of eleven fittings with a drive, a split and two kinds of
// suspension, which the typed vehicle's roles and refusals are tested on.
fn String cart_text() => (String)$embed("../../fixtures/cart.json");

// The tests' own vehicle tuning, citing a commit of its own so that no test depends on the vehicle sources' pin.
fn String vehicle_tuning_text() => (String)$embed("../../fixtures/vehicle_tuning.json");

fn String shipped_tuning_text() => (String)$embed("../../content/tuning.json");

fn String shipped_look_text() => (String)$embed("../../content/look.json");

fn String shipped_showroom_text() => (String)$embed("../../content/showroom.json");

// The font the overlay is baked from, as shipped.
fn char[] shipped_font() => $embed("../../content/fonts/ProggyClean.ttf");

// The tests' own tuning, whose values differ from the game's on purpose (its step rate among them), so that a test of
// what is read or configured cannot pass by the shipped numbers.
fn tuning::Tuning read_tuning()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(tuning_text(), &loaded, &refusal), "the fixture tuning: %s", refusal.message());
	return loaded;
}

// The game's tuning as shipped, the one entry through which a test of the game's step takes its rate and its numbers
// (D-WLIIH7NBQGAYV46D): such a test derives its counts and expectations from what this holds, and copies none of it.
fn tuning::Tuning read_game_tuning()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(shipped_tuning_text(), &loaded, &refusal), "the shipped tuning: %s", refusal.message());
	return loaded;
}

fn look::Look read_look()
{
	look::Look loaded;
	content::Refusal refusal;
	assert(look::load(look_text(), &loaded, &refusal), "the fixture look: %s", refusal.message());
	return loaded;
}

// `text` with its first `from` replaced by `to`; the temporary allocator holds it. A `from` the text lacks is a bug in
// the test, so it fails the test.
fn String replaced(String text, String from, String to)
{
	sz at = text.index_of(from)!!;
	return string::tformat("%s%s%s", text[:at], to, text[at + from.len..]);
}

// A course as the app hands it to the loader: its root document and the part files it lists, as text. The tests build
// it from embedded documents, so they read no file at run time.
struct CourseTexts
{
	String root;
	course_read::PartText[] parts;
}

// The same texts with `from` replaced by `to` in the file named `file`, whose root document is `course.json`.
fn CourseTexts CourseTexts.mutated(&self, String file, String from, String to)
{
	if (file == course_read::ROOT_FILE) return { .root = replaced(self.root, from, to), .parts = self.parts };
	course_read::PartText[] parts = mem::talloc_array(course_read::PartText, (sz)self.parts.len);
	foreach (i, part : self.parts)
	{
		parts[i] = { .name = part.name, .text = part.name == file ? replaced(part.text, from, to) : part.text };
	}
	return { .root = self.root, .parts = parts };
}

// The same texts with the whole text of the file `file` replaced by `text`.
fn CourseTexts CourseTexts.rewritten(&self, String file, String text)
{
	if (file == course_read::ROOT_FILE) return { .root = text, .parts = self.parts };
	course_read::PartText[] parts = mem::talloc_array(course_read::PartText, (sz)self.parts.len);
	foreach (i, part : self.parts) parts[i] = { .name = part.name, .text = part.name == file ? text : part.text };
	return { .root = self.root, .parts = parts };
}

fn course_read::PartText[] part_list(course_read::PartText ...texts)
{
	course_read::PartText[] kept = mem::talloc_array(course_read::PartText, (sz)texts.len);
	kept[..] = texts[..];
	return kept;
}

// The tests' own course: one slab, a ramp, a marker, a start, a target and three props, and a second part that
// repeats the slab's id.
fn CourseTexts fixture_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/course/course.json"),
		.parts = part_list({ "ground.json", (String)$embed("../../fixtures/course/ground.json") }, { "duplicate.json", (String)$embed("../../fixtures/course/duplicate.json") }),
	};
}

// The lanes fixture, a base with a lane of each material and the kickers over them.
fn CourseTexts lanes_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/lanes/course.json"),
		.parts = part_list({ "lanes.json", (String)$embed("../../fixtures/lanes/lanes.json") }),
	};
}

// The slide fixture: a slab of dirt with a 50 degree ramp and a 20 degree one, for what holds a cube and what lets it go.
fn CourseTexts slide_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/slide/course.json"),
		.parts = part_list({ "ground.json", (String)$embed("../../fixtures/slide/ground.json") }),
	};
}

// The turns fixture, a target turning at its waypoints.
fn CourseTexts turns_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/turns/course.json"),
		.parts = part_list({ "ground.json", (String)$embed("../../fixtures/turns/ground.json") }),
	};
}

// The paving fixtures: the ramps (a rise at a region's corner, a descent narrower than its slab), a ring of seven tiles,
// slabs upright, rolled over and on their side, and those with a profile spanning two of them.
fn CourseTexts ramps_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/paving/ramps.json"),
		.parts = part_list({ "ramps_slabs.json", (String)$embed("../../fixtures/paving/ramps_slabs.json") }),
	};
}

fn CourseTexts ring_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/paving/ring.json"),
		.parts = part_list({ "ring_tiles.json", (String)$embed("../../fixtures/paving/ring_tiles.json") }),
	};
}

fn CourseTexts turned_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/paving/turned.json"),
		.parts = part_list({ "turned_slabs.json", (String)$embed("../../fixtures/paving/turned_slabs.json") }),
	};
}

fn CourseTexts turned_spanning_course_texts()
{
	return {
		.root = (String)$embed("../../fixtures/paving/turned_spanning.json"),
		.parts = part_list({ "turned_slabs.json", (String)$embed("../../fixtures/paving/turned_slabs.json") }, { "spanning_ramp.json", (String)$embed("../../fixtures/paving/spanning_ramp.json") }),
	};
}

// The proving ground as shipped, every part its root document lists.
fn CourseTexts shipped_course_texts()
{
	return {
		.root = (String)$embed("../../content/course/course.json"),
		.parts = part_list(
			{ "surfaces.json", (String)$embed("../../content/course/surfaces.json") },
			{ "road.json", (String)$embed("../../content/course/road.json") },
			{ "handling.json", (String)$embed("../../content/course/handling.json") },
			{ "jumps.json", (String)$embed("../../content/course/jumps.json") },
			{ "rough.json", (String)$embed("../../content/course/rough.json") },
			{ "grades.json", (String)$embed("../../content/course/grades.json") },
			{ "rollover.json", (String)$embed("../../content/course/rollover.json") },
			{ "arena.json", (String)$embed("../../content/course/arena.json") }
		),
	};
}

// `texts` read into `course`: the one entry through which a test loads a course, so a refusal is told with its message.
fn bool load_course(CourseTexts texts, course::Course* course, content::Refusal* refusal) => course_read::load(texts.root, texts.parts, course, refusal);

// `texts` read into `course`, which must load.
fn void read_course(CourseTexts texts, course::Course* course)
{
	content::Refusal refusal;
	assert(load_course(texts, course, &refusal), "the course: %s", refusal.message());
}
