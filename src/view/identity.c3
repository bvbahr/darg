// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a drive is made from, worded so that a feel note can say which build and which tuning it was about, and the drive
// repeated from it: the commit the game was built from, whether that tree was clean, content's git tree id, and (from the drive
// itself) the override in force, the start selected and the tuning as JSON. The build's three are given by the task that builds
// and runs the game (`mise run drive`), which asks git; the game only carries them, so the simulation knows none of them. A
// fact not given reads `unknown`, and is never guessed.
module darg::view::identity;

// Whether the tree the game was built from had changes that its commit does not hold.
enum Tree
{
	UNKNOWN,
	CLEAN,
	DIRTY,
}

// Borrowed strings; an empty one is a fact not given.
struct Build
{
	String commit;
	Tree tree;
	String content_tree;
}

const String UNKNOWN_WORD = "unknown";
const usz MIN_ID = 7;
// A git object name: 40 hexadecimal digits for SHA-1, 64 for SHA-256.
const usz MAX_ID = 64;
// How much of an id the overlay's narrow rows show; the printed block has all of it.
const usz SHORT_ID = 12;

// Whether `text` is a git object name, abbreviated or in full: lowercase hexadecimal digits, as git writes them.
fn bool is_id(String text)
{
	if (text.len < MIN_ID || text.len > MAX_ID) return false;
	foreach (c : text)
	{
		if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return false;
	}
	return true;
}

// The tree a word names, `clean` or `dirty`; a fault for any other.
fn Tree? tree_named(String word)
{
	if (word == "clean") return Tree.CLEAN;
	if (word == "dirty") return Tree.DIRTY;
	return NOT_A_TREE~;
}

faultdef NOT_A_TREE;

fn String Tree.word(self)
{
	switch (self)
	{
		case CLEAN:   return "clean";
		case DIRTY:   return "dirty";
		case UNKNOWN: return UNKNOWN_WORD;
	}
}

fn String id_word(String id) => id.len == 0 ? UNKNOWN_WORD : id;

// `id` cut to the length the overlay shows, or `unknown`.
fn String short_id(String id) => id.len > SHORT_ID ? id[:SHORT_ID] : id_word(id);

// The identity of a drive, as one block of lines in the temporary allocator: the build's three facts and the drive's own, the
// override's path (`none` when there is none), the start the car was placed at and the tuning in force as JSON. It is printed
// when the game starts and after each reload that is taken, and a feel note holds it as it was printed.
fn String block(Build* build, String tuning_override, String start, String tuning_json)
{
	return string::tformat(
		"darg identity\n  commit        %s\n  tree          %s\n  content tree  %s\n  override      %s\n  start         %s\n  tuning        %s",
		id_word(build.commit),
		build.tree.word(),
		id_word(build.content_tree),
		tuning_override.len == 0 ? "none" : tuning_override,
		start,
		tuning_json
	);
}
