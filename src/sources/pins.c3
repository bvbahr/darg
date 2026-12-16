// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What toolchain/vehicle-sources.json pins, read as text: the digests the fetch (mise-tasks/vehicle-sources) verified
// each source against and kept it under. A path built from a digest can only hold the pinned bytes, so the game never
// searches for a source or takes whatever it finds.
module darg::sources::pins;

import darg::sim::content;

// The pin file, from the checkout's root.
const String PATH = "toolchain/vehicle-sources.json";
const usz DIGEST_LENGTH = 64;
const usz COMMIT_LENGTH = 40;
// More packs than the release has ever pinned here: a longer list is a change to read before it is accepted.
const usz MAX_PACKS = 16;

// A sha256 in lower-case hex.
struct Digest
{
	char[DIGEST_LENGTH] chars;
}

fn String Digest.str(&self) => (String)self.chars[:DIGEST_LENGTH];

// A pack of the skelly-assets release and the digest of its archive, which the fetch keeps its extracted tree under.
struct Pack
{
	char[content::KEY_CAPACITY] name_chars;
	usz name_len;
	Digest digest;
}

fn String Pack.name(&self) => (String)self.name_chars[:self.name_len];

struct Pins
{
	char[COMMIT_LENGTH] skelly_commit;
	Digest vehicles; // skelly's vehicles.json
	Digest manifest; // the release's manifest.json
	Pack[MAX_PACKS] packs;
	usz pack_count;
}

fn String Pins.commit(&self) => (String)self.skelly_commit[:COMMIT_LENGTH];

// Reads the pins in `text`. False, with the reason in `refusal`, leaves `pins` as it was.
fn bool read(String text, Pins* pins, content::Refusal* refusal)
{
	refusal.len = 0;
	content::Reader reader = { .document = PATH, .refusal = refusal };
	@pool()
	{
		Pins? read = parse(&reader, text);
		if (catch read) return false;
		*pins = read;
	};
	return true;
}

fn Pins? parse(content::Reader* reader, String text)
{
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.unique_keys(root, "")!;
	Pins pins;
	content::Node* skelly = reader.object(root, "", "skelly")!;
	reader.unique_keys(skelly, "skelly.")!;
	hex(reader, reader.member(skelly, "skelly.", "commit")!, "skelly.commit", pins.skelly_commit[..])!;
	content::Node* vehicles = reader.object(skelly, "skelly.", "vehicles")!;
	reader.unique_keys(vehicles, "skelly.vehicles.")!;
	hex(reader, reader.member(vehicles, "skelly.vehicles.", "sha256")!, "skelly.vehicles.sha256", pins.vehicles.chars[..])!;

	content::Node* assets = reader.object(root, "", "skelly_assets")!;
	reader.unique_keys(assets, "skelly_assets.")!;
	hex(reader, reader.member(assets, "skelly_assets.", "manifest")!, "skelly_assets.manifest", pins.manifest.chars[..])!;
	content::Node* packs = reader.object(assets, "skelly_assets.", "packs")!;
	reader.unique_keys(packs, "skelly_assets.packs.")!;
	foreach (member : packs.members)
	{
		if (pins.pack_count >= MAX_PACKS || member.key.len == 0 || member.key.len > content::KEY_CAPACITY)
		{
			return reader.refuse("skelly_assets.packs.%s is past what darg reads", content::shorten(member.key))~;
		}
		Pack* pack = &pins.packs[pins.pack_count++];
		pack.name_len = member.key.len;
		mem::copy(&pack.name_chars, member.key.ptr, member.key.len);
		hex(reader, member.value, string::tformat("skelly_assets.packs.%s", member.key), pack.digest.chars[..])!;
	}
	return pins;
}

// Copies the lower-case hex digits of `node`, as many as `into` holds.
fn void? hex(content::Reader* reader, content::Node* node, String what, char[] into)
{
	bool digits = node.kind == content::Kind.TEXT && node.text.len == into.len;
	if (digits)
	{
		foreach (c : node.text) digits = digits && (c.is_digit() || (c >= 'a' && c <= 'f'));
	}
	if (!digits) return reader.refuse("%s must be %d lower-case hex digits", what, into.len)~;
	mem::copy(into.ptr, node.text.ptr, into.len);
}
