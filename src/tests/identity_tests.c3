// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The build and tuning identity (src/view/identity.c3, question 6 of the slice's design): the facts the build task gives, the
// block the game prints and the lines the overlay shows. A fact not given reads `unknown`; an id that is not a git object name
// is not taken. The overlay's rows are held for a given build and for none. What a reload does to the identity is in
// reload_tests.
module darg::tests::identity_tests;

import darg::tests::fixtures;
import darg::tests::sim_scene;
import darg::view::identity;
import darg::view::overlay;

const String COMMIT = "0123456789abcdef0123456789abcdef01234567";
const String CONTENT_TREE = "fedcba9876543210fedcba9876543210fedcba98";

fn void a_git_object_name_is_seven_to_sixty_four_lowercase_hex_digits() @test
{
	assert(identity::is_id(COMMIT), "a full SHA-1 is an id");
	assert(identity::is_id("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"), "a full SHA-256 is an id");
	assert(identity::is_id("abcdef0"), "seven digits, the shortest git abbreviates to, are an id");
	assert(!identity::is_id("abcdef"), "six digits are too few");
	assert(!identity::is_id(""), "nothing is no id");
	assert(!identity::is_id("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef0"), "sixty-five digits are too many");
	assert(!identity::is_id("ABCDEF0"), "git writes lowercase");
	assert(!identity::is_id("abcdefg"), "g is not a digit");
	assert(!identity::is_id("abc def"), "a space is not a digit");
	assert(!identity::is_id("HEAD"), "a name is not an id");
}

fn void a_tree_is_clean_or_dirty_and_nothing_else() @test
{
	assert(identity::tree_named("clean")!! == identity::Tree.CLEAN, "clean");
	assert(identity::tree_named("dirty")!! == identity::Tree.DIRTY, "dirty");
	assert(@catch(identity::tree_named("Clean")), "the word is lowercase");
	assert(@catch(identity::tree_named("unknown")), "unknown is what is not given, never what is");
	assert(@catch(identity::tree_named("")), "nothing is not a tree");
}

// The printed block, as it is held on the feel sheet: the build's three facts, then the override, the start and the tuning.
fn void the_block_words_every_fact_of_the_drive_in_order() @test
{
	identity::Build build = { .commit = COMMIT, .tree = identity::Tree.CLEAN, .content_tree = CONTENT_TREE };
	String block = identity::block(&build, "content/scripts/corner.tuning.json", "s5a_skidpad_r15", "{\"step_hz\":240}");
	String wanted = "darg identity\n"
		"  commit        0123456789abcdef0123456789abcdef01234567\n"
		"  tree          clean\n"
		"  content tree  fedcba9876543210fedcba9876543210fedcba98\n"
		"  override      content/scripts/corner.tuning.json\n"
		"  start         s5a_skidpad_r15\n"
		"  tuning        {\"step_hz\":240}";
	assert(block == wanted, "the block is\n%s", block);
}

fn void a_fact_not_given_reads_unknown_and_no_override_reads_none() @test
{
	identity::Build none;
	String block = identity::block(&none, "", "start", "{}");
	assert(block.contains("commit        unknown\n") && block.contains("tree          unknown\n") && block.contains("content tree  unknown\n"), "the build's facts are not unknown in\n%s", block);
	assert(block.contains("override      none\n"), "no override does not read none in\n%s", block);
	identity::Build dirty = { .commit = COMMIT, .tree = identity::Tree.DIRTY };
	block = identity::block(&dirty, "", "start", "{}");
	assert(block.contains("tree          dirty\n") && block.contains("content tree  unknown\n"), "a dirty tree with no content tree reads wrong in\n%s", block);
}

fn String row_with(String[] lines, String needle)
{
	foreach (line : lines) if (line.contains(needle)) return line;
	return "";
}

// The overlay shows the commit and the content's tree cut to the width of a row, the tree's state beside the commit, and what
// is not given as unknown.
fn void the_overlay_shows_the_build_and_the_start() @test
{
	@pool()
	{
		sim_scene::Scene scene;
		scene.open(fixtures::fixture_course_texts());
		defer scene.close();
		overlay::Facts facts = { .build = { .commit = COMMIT, .tree = identity::Tree.DIRTY, .content_tree = CONTENT_TREE }, .tuning_override = "over.json" };
		String[] lines = overlay::lines(&scene.sim, &facts, 52);
		assert(row_with(lines, "build   ") == "build   0123456789ab  tree dirty", "the build row is '%s'", row_with(lines, "build   "));
		assert(row_with(lines, "content tree") == "content tree fedcba987654", "the content tree row is '%s'", row_with(lines, "content tree"));
		assert(row_with(lines, "start   ") == "start   \"start\"", "the start row is '%s'", row_with(lines, "start   "));
		assert(row_with(lines, "override ") == "override over.json", "the override row is '%s'", row_with(lines, "override "));
		String[] unknown = overlay::lines(&scene.sim, &&(overlay::Facts) { }, 52);
		assert(row_with(unknown, "build   ") == "build   unknown  tree unknown", "an unknown build reads '%s'", row_with(unknown, "build   "));
		assert(row_with(unknown, "content tree") == "content tree unknown", "an unknown content tree reads '%s'", row_with(unknown, "content tree"));
		identity::Build clean = { .commit = "abcdef0", .tree = identity::Tree.CLEAN };
		String[] short_id = overlay::lines(&scene.sim, &&(overlay::Facts) { .build = clean }, 52);
		assert(row_with(short_id, "build   ") == "build   abcdef0  tree clean", "a short id is shown whole: '%s'", row_with(short_id, "build   "));
	};
}
