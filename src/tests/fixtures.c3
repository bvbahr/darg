// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the tests read and mutate, embedded so that a test needs no working directory and no file access:
// the tests' own fixtures, which stay as they are, and the shipped content, which is only checked to load.
module darg::tests::fixtures;

import darg::sim::content;
import darg::sim::tuning;
import darg::view::look;

fn String tuning_text() => (String)$embed("../../fixtures/tuning.json");

fn String look_text() => (String)$embed("../../fixtures/look.json");

fn String shipped_tuning_text() => (String)$embed("../../content/tuning.json");

fn String shipped_look_text() => (String)$embed("../../content/look.json");

// The tests' tuning, which must load.
fn tuning::Tuning read_tuning()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(tuning_text(), &loaded, &refusal), "the fixture tuning: %s", refusal.message());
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
