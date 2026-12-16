// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the showroom stands its vehicle on and looks at it through (content/showroom.json): which of skelly's blueprints
// to show, the orbit camera's tuning and the ground. None of it reaches the simulation. The ground's colour is picked on
// screen and decoded to linear light once, here, as the look's are (D-YWWE2DED6BWR7HIY).
module darg::view::stage;

import darg::sim::content;
import darg::sim::frame;
import darg::view::colour;
import darg::view::orbit;

struct Ground
{
	frame::Vec3 half_extents; // of the slab whose top face is the plane y = 0
	frame::Vec3 color;
}

struct Stage
{
	char[content::KEY_CAPACITY] vehicle_chars;
	usz vehicle_len;
	orbit::Tuning orbit;
	Ground ground;
}

// The blueprint to show, by its id in skelly's vehicles.json.
fn String Stage.vehicle(&self) => (String)self.vehicle_chars[:self.vehicle_len];

const String DOCUMENT = "showroom";
const String[] KEYS = { "vehicle", "orbit", "ground" };
const String[] GROUND_KEYS = { "half_extents", "color" };

// Validates `text` as the showroom document into `stage`. False, with the reason in `refusal`, if any key is unknown,
// missing, given twice or out of range.
fn bool load(String text, Stage* stage, content::Refusal* refusal)
{
	content::Reader reader = { .document = DOCUMENT, .refusal = refusal };
	refusal.len = 0;
	@pool()
	{
		if (catch parse(&reader, text, stage)) return false;
	};
	return true;
}

fn void? parse(content::Reader* reader, String text, Stage* stage)
{
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	Stage read;
	String vehicle = reader.name(root, "", "vehicle")!;
	mem::copy(&read.vehicle_chars, vehicle.ptr, vehicle.len);
	read.vehicle_len = vehicle.len;
	orbit::parse(reader, reader.object(root, "", "orbit")!, "orbit.", &read.orbit)!;

	content::Node* ground = reader.object(root, "", "ground")!;
	reader.only_keys(ground, "ground.", GROUND_KEYS)!;
	read.ground.half_extents = reader.positive_vector(ground, "ground.", "half_extents")!;
	read.ground.color = colour::vec3_to_linear(reader.color(ground, "ground.", "color")!);
	*stage = read;
}
