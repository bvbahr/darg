// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the tests of the pinned sources share: the golden skelly's own code gave at the pin (embedded, so a test needs no
// working directory for it), the cache they read, and the pinned documents written compactly so that a case can mutate
// one anchor of one document and say so.
module darg::sources_tests::support;

import darg::sim::content;
import darg::sources::cache;
import darg::sources::pins;
import std::collections::list;

const String VEHICLE = "classic_4x4";

// The classic 4x4 as skelly's own code assembles it at the pinned commit (tools/skelly-golden).
fn String golden_text() => (String)$embed("../../fixtures/classic_4x4_golden.json");

// The pins and the cache the environment names, as `mise run test-sources` leaves them verified.
fn void open(pins::Pins* pins, cache::Cache* sources)
{
	content::Refusal refusal;
	assert(cache::locate(mem, pins, sources, &refusal), "the cache does not open: %s", refusal.message());
}

// The document at `text`, written again compactly (no space, every key as given), so that a part of it is one string that
// occurs once and a case can replace it.
fn String compact(String document, String text)
{
	content::Refusal refusal;
	content::Reader reader = { .document = document, .refusal = &refusal };
	content::Node* root = reader.parse(text)!!;
	List{char} out;
	out.tinit();
	write(root, &out);
	return (String)out.array_view();
}

fn void write(content::Node* node, List{char}* out)
{
	switch (node.kind)
	{
		case NUMBER:
			put(out, node.text);
		case TEXT:
			out.push('"');
			put(out, node.text);
			out.push('"');
		case FLAG:
			put(out, node.flag ? "true" : "false");
		case NOTHING:
			put(out, "null");
		case ARRAY:
			out.push('[');
			foreach (i, item : node.items)
			{
				if (i > 0) out.push(',');
				write(item, out);
			}
			out.push(']');
		case OBJECT:
			out.push('{');
			foreach (i, member : node.members)
			{
				if (i > 0) out.push(',');
				out.push('"');
				put(out, member.key);
				put(out, "\":");
				write(member.value, out);
			}
			out.push('}');
	}
}

fn void put(List{char}* out, String text)
{
	foreach (c : text) out.push(c);
}

// `text` with `from`, which it must hold exactly once, replaced by `to`: a case that changed nothing, or something other
// than the one place it means to, would prove nothing.
fn String replaced_once(String text, String from, String to)
{
	sz at = text.index_of(from)!!;
	assert(!text[at + 1..].contains(from), "the anchor %s occurs more than once", from);
	return string::tformat("%s%s%s", text[:at], to, text[at + from.len..]);
}

// The document `node` was read from, written compactly.
fn String formatted(content::Node* node)
{
	List{char} out;
	out.tinit();
	write(node, &out);
	return (String)out.array_view();
}
