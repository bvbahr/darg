// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A vehicle assembled from the pinned sources as skelly builds it. skelly's blueprint (vehicles.json) says which parts
// make the vehicle and where; the release's placements, sidecars and manifest say what each part is. The two are read
// side by side and must agree, so a pin that moves one without the other is refused at load rather than built from two
// different cars.
//
// The build is skelly's dry one: the blueprint's fittings and the kit stowed in their slots. The release also places
// the vehicle's fluids, which are not skelly parts but vessel contents, and they are left out.
//
// Text goes in and values come out: the documents are given as text, and the files of a pack (the placements and the
// sidecars) are asked for by pack and path through `Documents.fetch`, so the simulation reads no file and the
// cache's layout is the caller's alone (src/sources). What a model's GLB holds is not read here: the simulation works
// from the sidecars' boxes and a model only says where its GLB is and which node of it is the body.
module darg::sim::assembly;

import darg::sim::content;
import darg::sim::mass;
import std::collections::list;
import std::math;

// The longest id of a part, model, site or pack, and the longest path inside a pack, in characters.
const usz ID_CAPACITY = content::KEY_CAPACITY;
const usz TEXT_CAPACITY = 128;
const String VEHICLES = "vehicles.json";
const String MANIFEST = "manifest.json";

// How far a manifest's model mass may stray from its sidecar's parts, summed in another order.
const double MASS_TOLERANCE = 0.001;
// How far a port frame's axes may stray from unit length and from square to each other.
const double AXIS_TOLERANCE = 0.0001;

// The keys each document may hold. A key outside these is refused, so a release or a skelly commit that adds one is
// seen rather than dropped; the ones darg does not use are named here on purpose.
const String[] FITTING_KEYS = { "id", "part", "at", "mirror", "spin", "stowed", "supportedBy", "drive", "finish" };
const String[] SITE_KEYS = { "id", "part", "at", "mirror", "stowed", "rides", "swing" };
const String[] SIDECAR_KEYS = { "id", "file", "parts", "anchors", "motion", "paintable", "stowage" };
const String[] PART_KEYS = { "node", "massKg", "centreOfMass", "collision", "voxelGrain", "ballast" };
const String[] FRAME_KEYS = { "position", "normal", "up" };
const String[] BOX_KEYS = { "min", "max" };
const String[] BLUEPRINT_KEYS = { "id", "name", "fittings" };
const String[] PLACEMENT_KEYS = { "sites" };
// What a blueprint's fitting and the release's site for it must say alike, and what skelly's registry and the release's
// sidecar must say alike of a model.
const String[] SITE_PARITY_KEYS = { "part", "at", "mirror", "stowed" };
const String[] MODEL_PARITY_KEYS = { "parts", "stowage", "file" };

const mass::Vec3[3] IDENTITY = { { 1.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 }, { 0.0, 0.0, 1.0 } };
const mass::Vec3[3] REFLECTION = { { -1.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 }, { 0.0, 0.0, 1.0 } };

// A pack file's bytes, in the temporary allocator, or a fault if the pack has no such file.
alias Fetch = fn char[]?(void* context, String pack, String path);

// What a vehicle is assembled from: skelly's registry and the release's manifest, as text, and where the pack files they
// name are to be had.
struct Documents
{
	String vehicles;
	String manifest;
	Fetch fetch;
	void* context;
}

// An id or a path, held where it is so that an assembly owns no string.
struct Text
{
	char[TEXT_CAPACITY] chars;
	usz len;
}

fn String Text.str(&self) => (String)self.chars[:self.len];

// `text`, which the caller has held to TEXT_CAPACITY.
fn Text text_of(String text)
{
	Text held;
	held.len = text.len;
	mem::copy(&held.chars, text.ptr, text.len);
	return held;
}

// A model of the release: where its GLB is, and its mass and boxes in its own frame.
struct Model
{
	Text id;
	Text pack;
	Text file; // the GLB, in the pack
	Text body_node; // the node of the GLB that is the model's body
	double mass;
	mass::Vec3 centre;
	usz first_box; // its boxes in `Assembly.model_boxes`
	usz box_count;
}

// A part fitted where the blueprint puts it. A mirrored fitting is the model reflected across x, then moved to `at`; any
// other is the model moved to `at`.
struct Fitting
{
	Text id;
	Text part; // skelly's item
	usz model;
	mass::Vec3 at;
	bool mirror;
	bool spin; // a road wheel: it turns on its own body
	mass::Body body; // in the vehicle's frame, its boxes in `Assembly.boxes`
}

// An item seated in a slot of a fitting: its model turned by `rotation` (columns) and moved by `translation`, which is
// never a reflection, as stowed kit is a real thing.
struct Stowed
{
	usz owner;
	Text slot;
	Text item;
	usz model;
	mass::Vec3[3] rotation;
	mass::Vec3 translation;
	mass::Body body;
}

struct Assembly
{
	Text vehicle;
	List{Model} models;
	List{mass::Box} model_boxes; // each model's boxes in its own frame
	List{Fitting} fittings;
	List{Stowed} stowed;
	List{mass::Box} boxes; // every body's boxes in the vehicle's frame
}

// Returns what `assemble` allocated.
fn void Assembly.free(&self)
{
	self.models.free();
	self.model_boxes.free();
	self.fittings.free();
	self.stowed.free();
	self.boxes.free();
	*self = { };
}

// This assembly's lists, held again in `allocator`.
fn Assembly Assembly.held(&self, Allocator allocator)
{
	Assembly held = { .vehicle = self.vehicle };
	held.models.init_with_array(allocator, self.models.array_view());
	held.model_boxes.init_with_array(allocator, self.model_boxes.array_view());
	held.fittings.init_with_array(allocator, self.fittings.array_view());
	held.stowed.init_with_array(allocator, self.stowed.array_view());
	held.boxes.init_with_array(allocator, self.boxes.array_view());
	return held;
}

// The whole build: every fitting and the kit stowed in them.
fn mass::Properties Assembly.whole(&self) => self.properties(true);

// The body the road wheels turn on: everything but them, the stowed kit included.
fn mass::Properties Assembly.chassis(&self) => self.properties(false);

fn mass::Properties Assembly.properties(&self, bool wheels)
{
	@pool()
	{
		List{mass::Body} bodies;
		bodies.tinit();
		foreach (&fitting : self.fittings)
		{
			if (wheels || !fitting.spin) bodies.push(fitting.body);
		}
		foreach (&kit : self.stowed) bodies.push(kit.body);
		return mass::assembled(bodies.array_view(), self.boxes.array_view());
	};
}

// A road wheel's rolling radius: its axle's height above its lowest point, as skelly's `rollingRadius`.
fn double Assembly.rolling_radius(&self, Fitting* wheel) => rolling_radius(wheel, self.boxes.array_view());

fn double rolling_radius(Fitting* wheel, mass::Box[] boxes)
{
	double lowest = math::DOUBLE_MAX;
	for (usz i = 0; i < wheel.body.count; i++) lowest = math::min(lowest, boxes[wheel.body.first + i].min.y);
	return wheel.at.y - lowest;
}

// Assembles `vehicle` of skelly's registry into `assembly`, in `allocator`. False, with the reason in `refusal` naming the
// document and the field it refuses, leaves `assembly` as it was and allocates nothing that stays: the vehicle is read
// aside and only copied into `allocator`, whole, once it has been read.
fn bool assemble(Allocator allocator, Documents* documents, String vehicle, Assembly* assembly, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		Assembly? staged = stage(documents, vehicle, refusal);
		if (catch staged) return false;
		*assembly = staged.held(allocator);
	};
	return true;
}

// What reading the vehicle holds while it is read: the documents' parsed nodes, and what has been built so far.
struct Builder
{
	Documents* documents;
	content::Refusal* refusal;
	content::Reader vehicles;
	content::Reader manifest;
	content::Reader placements;
	content::Node* items;
	content::Node* models;
	content::Node* manifest_models;
	content::Node* sites;
	List{Model} built_models;
	List{mass::Box} built_model_boxes;
	List{Fitting} fittings;
	List{Stowed} stowed;
	List{mass::Box} boxes;
}

fn Assembly? stage(Documents* documents, String vehicle, content::Refusal* refusal)
{
	Builder b = { .documents = documents, .refusal = refusal, .vehicles = { VEHICLES, refusal }, .manifest = { MANIFEST, refusal } };
	b.built_models.tinit();
	b.built_model_boxes.tinit();
	b.fittings.tinit();
	b.stowed.tinit();
	b.boxes.tinit();
	if (vehicle.len == 0 || vehicle.len > ID_CAPACITY) return b.vehicles.refuse("the vehicle's id must be of 1 to %d characters", ID_CAPACITY)~;

	content::Node* registry = b.vehicles.parse(documents.vehicles)!;
	b.vehicles.require_object(registry)!;
	content::Node* release = b.manifest.parse(documents.manifest)!;
	b.manifest.require_object(release)!;
	b.items = b.array(&b.vehicles, registry, "", "items")!;
	b.models = b.array(&b.vehicles, registry, "", "models")!;
	b.manifest_models = b.array(&b.manifest, release, "", "models")!;

	// Where the release says the vehicle's placements are, read as a document of their own.
	content::Node* listed = b.by_id(&b.manifest, b.array(&b.manifest, release, "", "vehicles")!, "vehicles", vehicle, "the vehicle names")!;
	String listed_scope = string::tformat("vehicles[%s].", vehicle);
	String pack = b.name(&b.manifest, listed, listed_scope, "pack")!;
	String path = b.relative(&b.manifest, listed, listed_scope, "path")!;
	String placements_text = (String)b.read(pack, path)!;
	b.placements = { string::tformat("%s/%s", pack, path), refusal };
	content::Node* placed = b.placements.parse(placements_text)!;
	b.placements.require_object(placed)!;
	b.placements.only_keys(placed, "", PLACEMENT_KEYS)!;
	b.sites = b.array(&b.placements, placed, "", "sites")!;

	content::Node* blueprints = b.array(&b.vehicles, registry, "", "vehicleBlueprints")!;
	content::Node* blueprint = b.by_id(&b.vehicles, blueprints, "vehicleBlueprints", vehicle, "the vehicle names")!;
	String blueprint_scope = string::tformat("vehicleBlueprints[%s].", vehicle);
	b.vehicles.only_keys(blueprint, blueprint_scope, BLUEPRINT_KEYS)!;
	content::Node* fittings = b.array(&b.vehicles, blueprint, blueprint_scope, "fittings")!;
	foreach (i, fitting : fittings.items) b.fit(fitting, blueprint_scope, (usz)i)!;
	foreach (site : b.sites.items) b.check_site(site)!;

	return {
		.vehicle = text_of(vehicle),
		.models = b.built_models,
		.model_boxes = b.built_model_boxes,
		.fittings = b.fittings,
		.stowed = b.stowed,
		.boxes = b.boxes,
	};
}

// --- fittings ---------------------------------------------------------------------------------------------------

fn void? Builder.fit(&self, content::Node* fitting, String blueprint_scope, usz index)
{
	String id = self.name(&self.vehicles, fitting, string::tformat("%sfittings[%d].", blueprint_scope, index), "id")!;
	String scope = string::tformat("%sfittings[%s].", blueprint_scope, id);
	self.vehicles.only_keys(fitting, scope, FITTING_KEYS)!;
	foreach (&other : self.fittings)
	{
		if (other.id.str() == id) return self.vehicles.refuse("%sid is given twice", scope)~;
	}
	String part = self.name(&self.vehicles, fitting, scope, "part")!;
	mass::Vec3 at = self.vehicles.wide_vector(fitting, scope, "at")!;
	bool mirror = self.flag(&self.vehicles, fitting, scope, "mirror")!;
	bool spin = self.flag(&self.vehicles, fitting, scope, "spin")!;

	// The release must place the same part at the same point, mirrored alike, holding the same kit.
	content::Node* site = self.by_id(&self.placements, self.sites, "sites", id, string::tformat("%s fits", scope))!;
	foreach (key : SITE_PARITY_KEYS)
	{
		if (!same(self.vehicles.optional(site, key), self.vehicles.optional(fitting, key)))
		{
			return self.vehicles.refuse("%s%s differs from the release's site in %s", scope, key, self.placements.document)~;
		}
	}

	content::Node* item = self.by_id(&self.vehicles, self.items, "items", part, string::tformat("%spart names", scope))!;
	String model_id = self.name(&self.vehicles, item, string::tformat("items[%s].", part), "model")!;
	usz model = self.model(model_id)!;

	mass::Vec3[3] columns = mirror ? REFLECTION : IDENTITY;
	Model* source = &self.built_models[(sz)model];
	usz first = (usz)self.boxes.len();
	for (usz i = 0; i < source.box_count; i++) self.boxes.push(mass::placed(self.built_model_boxes[(sz)(source.first_box + i)], columns, at));
	self.fittings.push(
		{
			.id = text_of(id),
			.part = text_of(part),
			.model = model,
			.at = at,
			.mirror = mirror,
			.spin = spin,
			.body = { .mass = source.mass, .centre = mass::posed(columns, at, source.centre), .first = first, .count = source.box_count },
		}
	);
	usz fitted = (usz)self.fittings.len() - 1;
	if (spin && !(rolling_radius(&self.fittings[(sz)fitted], self.boxes.array_view()) > 0.0))
	{
		return self.vehicles.refuse("%sspin: the part's collision does not reach below its axle, so it cannot roll", scope)~;
	}
	if (self.vehicles.optional(fitting, "stowed"))
	{
		self.stow(fitted, self.vehicles.object(fitting, scope, "stowed")!, string::tformat("%sstowed.", scope))!;
	}
}

// A site of the release that the blueprint does not fit must name no skelly part: the fluids, which skelly counts as
// vessel contents. One that names a part is a fitting the two sources disagree on. With each fitting compared with its own
// site, and a site found by id refused when two have it, fittings and skelly's sites pair one to one.
fn void? Builder.check_site(&self, content::Node* site)
{
	String id = self.placements_text(site, "a site's ", "id")!;
	String scope = string::tformat("sites[%s].", id);
	self.placements.only_keys(site, scope, SITE_KEYS)!;
	foreach (&fitting : self.fittings)
	{
		if (fitting.id.str() == id) return;
	}
	String part = self.placements_text(site, scope, "part")!;
	if (self.count_ids(self.items, part) > 0)
	{
		return self.placements.refuse("%spart %s is a skelly part, but vehicles.json's blueprint does not fit it", scope, part)~;
	}
}

// --- stowed kit -------------------------------------------------------------------------------------------------

// A stowage port's frame: its point, the normal out of its surface, and its up.
struct Frame
{
	mass::Vec3 position;
	mass::Vec3 normal;
	mass::Vec3 up;
}

// Seats each item `stowed` names in its slot of fitting `owner`, as skelly's `seatedPose` does: the item's seat meets the
// slot as ports mate, its normal against the slot's and its up along the slot's.
fn void? Builder.stow(&self, usz owner, content::Node* stowed, String scope)
{
	Fitting fitting = self.fittings[(sz)owner];
	String owner_id = self.built_models[(sz)fitting.model].id.str();
	foreach (entry : stowed.members)
	{
		String slot_id = entry.key;
		if (entry.value.kind != content::Kind.TEXT) return self.vehicles.refuse("%s%s must be a text", scope, slot_id)~;
		String item_id = entry.value.text;
		content::Node* owner_model = self.registered_model(owner_id)!;
		content::Node* slot = self.port(owner_model, "slots", "id", slot_id, owner_id)!;
		content::Node* item = self.by_id(&self.vehicles, self.items, "items", item_id, string::tformat("%s%s names", scope, slot_id))!;
		usz model = self.model(self.name(&self.vehicles, item, string::tformat("items[%s].", item_id), "model")!)!;
		String model_id = self.built_models[(sz)model].id.str();
		content::Node* seat = self.accepted_seat(self.registered_model(model_id)!, slot, model_id, slot_id)!;

		Frame slot_frame = self.frame(slot, string::tformat("models[%s].stowage.slots[%s].", owner_id, slot_id))!;
		if (fitting.mirror) slot_frame = far(slot_frame);
		Frame seat_frame = self.frame(seat, string::tformat("models[%s].stowage.seats[%s's].", model_id, slot_id))!;
		mass::Vec3[3] into = { -slot_frame.normal, slot_frame.up, -slot_frame.normal.cross(slot_frame.up) };
		mass::Vec3[3] from = { seat_frame.normal, seat_frame.up, seat_frame.normal.cross(seat_frame.up) };
		mass::Vec3[3] rotation = {
			into[0] * from[0].x + into[1] * from[1].x + into[2] * from[2].x,
			into[0] * from[0].y + into[1] * from[1].y + into[2] * from[2].y,
			into[0] * from[0].z + into[1] * from[1].z + into[2] * from[2].z,
		};
		mass::Vec3 translation = slot_frame.position - mass::posed(rotation, { }, seat_frame.position) + fitting.at;

		Model* source = &self.built_models[(sz)model];
		usz first = (usz)self.boxes.len();
		for (usz i = 0; i < source.box_count; i++) self.boxes.push(mass::placed(self.built_model_boxes[(sz)(source.first_box + i)], rotation, translation));
		self.stowed.push(
			{
				.owner = owner,
				.slot = text_of(slot_id),
				.item = text_of(item_id),
				.model = model,
				.rotation = rotation,
				.translation = translation,
				.body = { .mass = source.mass, .centre = mass::posed(rotation, translation, source.centre), .first = first, .count = source.box_count },
			}
		);
	}
}

// The frame of `port`, which `scope` names.
fn Frame? Builder.frame(&self, content::Node* port, String port_scope)
{
	content::Node* held = self.vehicles.object(port, port_scope, "frame")!;
	String scope = string::tformat("%sframe.", port_scope);
	self.vehicles.only_keys(held, scope, FRAME_KEYS)!;
	Frame frame = {
		.position = self.vehicles.wide_vector(held, scope, "position")!,
		.normal = self.vehicles.wide_vector(held, scope, "normal")!,
		.up = self.vehicles.wide_vector(held, scope, "up")!,
	};
	if (!(math::abs(frame.normal.length() - 1.0) < AXIS_TOLERANCE && math::abs(frame.up.length() - 1.0) < AXIS_TOLERANCE && math::abs(frame.normal.dot(frame.up)) < AXIS_TOLERANCE))
	{
		return self.vehicles.refuse("%snormal and up must be unit length and square to each other", scope)~;
	}
	return frame;
}

// A far-side twin's slot: its point reflected across x, its axes turned half a turn about y.
fn Frame far(
	Frame frame
) => {
	.position = { -frame.position.x, frame.position.y, frame.position.z },
	.normal = { -frame.normal.x, frame.normal.y, -frame.normal.z },
	.up = { -frame.up.x, frame.up.y, -frame.up.z },
};

// The port of `kind` ("slots" or "seats") whose `key` is `value` in a model's stowage, as skelly's registry has the model.
fn content::Node*? Builder.port(&self, content::Node* model, String kind, String key, String value, String model_id)
{
	String scope = string::tformat("models[%s].stowage.", model_id);
	content::Node* stowage = self.vehicles.object(model, string::tformat("models[%s].", model_id), "stowage")!;
	content::Node* ports = self.vehicles.member(stowage, scope, kind)!;
	foreach (port : ports.items)
	{
		content::Node* found = self.vehicles.optional(port, key);
		if (found && found.kind == content::Kind.TEXT && found.text == value) return port;
	}
	return self.vehicles.refuse("%s%s has none with %s %s", scope, kind, key, value)~;
}

// The first of the item model's seats whose standard the slot accepts.
fn content::Node*? Builder.accepted_seat(&self, content::Node* model, content::Node* slot, String model_id, String slot_id)
{
	String scope = string::tformat("models[%s].stowage.", model_id);
	content::Node* stowage = self.vehicles.object(model, string::tformat("models[%s].", model_id), "stowage")!;
	content::Node* seats = self.vehicles.member(stowage, scope, "seats")!;
	content::Node* accepts = self.vehicles.member(slot, string::tformat("slot %s.", slot_id), "accepts")!;
	foreach (seat : seats.items)
	{
		content::Node* standard = self.vehicles.optional(seat, "standard");
		if (!standard || standard.kind != content::Kind.TEXT) continue;
		foreach (word : accepts.items)
		{
			if (word.kind == content::Kind.TEXT && word.text == standard.text) return seat;
		}
	}
	return self.vehicles.refuse("%sseats has none that slot %s accepts", scope, slot_id)~;
}

// --- models -----------------------------------------------------------------------------------------------------

// The index of model `id`, read from its pack the first time a fitting names it.
fn usz? Builder.model(&self, String id)
{
	foreach (i, &built : self.built_models)
	{
		if (built.id.str() == id) return (usz)i;
	}
	content::Node* entry = self.by_id(&self.manifest, self.manifest_models, "models", id, "a part's model names")!;
	String entry_scope = string::tformat("models[%s].", id);
	String pack = self.name(&self.manifest, entry, entry_scope, "pack")!;
	String sidecar_path = string::tformat("things/%s.model.json", id);
	String where = string::tformat("%s/%s", pack, sidecar_path);
	content::Reader reader = { where, self.refusal };
	content::Node* sidecar = reader.parse((String)self.read(pack, sidecar_path)!)!;
	reader.require_object(sidecar)!;
	reader.only_keys(sidecar, "", SIDECAR_KEYS)!;
	if (self.name(&reader, sidecar, "", "id")! != id) return reader.refuse("id is not %s", id)~;

	// skelly's registry carries the release's sidecar; the two must be one model.
	content::Node* registered = self.registered_model(id)!;
	foreach (key : MODEL_PARITY_KEYS)
	{
		if (!same(reader.optional(sidecar, key), self.vehicles.optional(registered, key)))
		{
			return self.vehicles.refuse("models[%s].%s differs from the release's %s", id, key, where)~;
		}
	}
	String file = self.relative(&reader, sidecar, "", "file")!;
	if (!same(self.manifest.optional(entry, "path"), reader.optional(sidecar, "file")))
	{
		return self.manifest.refuse("%spath differs from the release's %s", entry_scope, where)~;
	}

	Model model = { .id = text_of(id), .pack = text_of(pack), .file = text_of(file), .first_box = (usz)self.built_model_boxes.len() };
	mass::Vec3 moment = { };
	content::Node* parts = reader.object(sidecar, "", "parts")!;
	foreach (part : parts.members)
	{
		String scope = string::tformat("parts.%s.", part.key);
		reader.only_keys(part.value, scope, PART_KEYS)!;
		double part_mass = reader.wide(part.value, scope, "massKg")!;
		if (!(part_mass > 0.0)) return reader.refuse("%smassKg must be greater than 0, got %g", scope, part_mass)~;
		model.mass += part_mass;
		moment += reader.wide_vector(part.value, scope, "centreOfMass")! * part_mass;
		if (part.key == "body") model.body_node = text_of(reader.name(part.value, scope, "node")!);
		if (!reader.optional(part.value, "collision")) continue;
		content::Node* collision = reader.member(part.value, scope, "collision")!;
		if (collision.kind != content::Kind.ARRAY) return reader.refuse("%scollision must be an array", scope)~;
		foreach (b, box : collision.items)
		{
			String box_scope = string::tformat("%scollision[%d].", scope, b);
			reader.only_keys(box, box_scope, BOX_KEYS)!;
			mass::Vec3 low = reader.wide_vector(box, box_scope, "min")!;
			mass::Vec3 high = reader.wide_vector(box, box_scope, "max")!;
			if (!(low.x <= high.x && low.y <= high.y && low.z <= high.z)) return reader.refuse("%smin must not be past max", box_scope)~;
			self.built_model_boxes.push({ .min = low, .max = high });
		}
	}
	if (!(model.mass > 0.0)) return reader.refuse("parts must weigh something")~;
	if (model.body_node.len == 0) return reader.refuse("parts.body is missing: the model has no body to draw")~;
	model.centre = moment / model.mass;
	model.box_count = (usz)self.built_model_boxes.len() - model.first_box;
	if (!(math::abs(self.manifest.wide(entry, entry_scope, "massKg")! - model.mass) <= MASS_TOLERANCE))
	{
		return self.manifest.refuse("%smassKg differs from the parts of %s", entry_scope, where)~;
	}
	self.built_models.push(model);
	return (usz)self.built_models.len() - 1;
}

fn content::Node*? Builder.registered_model(&self, String id) => self.by_id(&self.vehicles, self.models, "models", id, "the part's model names");

// --- reading ----------------------------------------------------------------------------------------------------

// The file of a pack, which the caller's `fetch` finds.
fn char[]? Builder.read(&self, String pack, String path)
{
	char[]? bytes = self.documents.fetch(self.documents.context, pack, path);
	if (catch bytes) return self.vehicles.refuse("cannot read %s/%s", pack, path)~;
	return bytes;
}

// The array at `key` of `parent`.
fn content::Node*? Builder.array(&self, content::Reader* reader, content::Node* parent, String scope, String key)
{
	content::Node* node = reader.member(parent, scope, key)!;
	if (node.kind != content::Kind.ARRAY) return reader.refuse("%s%s must be an array", scope, key)~;
	return node;
}

// How many of `array`'s elements have the text `id` for their "id".
fn usz Builder.count_ids(&self, content::Node* array, String id)
{
	usz found = 0;
	foreach (element : array.items)
	{
		content::Node* held = self.vehicles.optional(element, "id");
		if (held && held.kind == content::Kind.TEXT && held.text == id) found++;
	}
	return found;
}

// The one element of `array` whose "id" is `id`; `what` names the array and `wanted_by` the field that named the id.
// One found twice is refused: a lookup that took the first of two would leave the other unread, however it differed.
fn content::Node*? Builder.by_id(&self, content::Reader* reader, content::Node* array, String what, String id, String wanted_by)
{
	content::Node* found = null;
	usz count = 0;
	foreach (element : array.items)
	{
		content::Node* held = reader.optional(element, "id");
		if (!held || held.kind != content::Kind.TEXT || held.text != id) continue;
		found = element;
		count++;
	}
	if (count == 0) return reader.refuse("%s has no %s, which %s", what, id, wanted_by)~;
	if (count > 1) return reader.refuse("%s[%s] is given twice", what, id)~;
	return found;
}

// An id that names a file or a record: letters, digits, '_', '-' and '.', not starting with '.', so a path built from it
// stays in its folder.
fn String? Builder.name(&self, content::Reader* reader, content::Node* parent, String scope, String key)
{
	String value = self.text(reader, parent, scope, key)!;
	bool ok = value.len > 0 && value.len <= ID_CAPACITY && value[0] != '.';
	foreach (c : value) ok = ok && plain(c);
	if (!ok) return reader.refuse("%s%s must be an id of up to %d letters, digits, _, - and .", scope, key, ID_CAPACITY)~;
	return value;
}

// A path inside a pack: '/'-separated names, none of them "." or "..".
fn String? Builder.relative(&self, content::Reader* reader, content::Node* parent, String scope, String key)
{
	String value = self.text(reader, parent, scope, key)!;
	bool ok = value.len > 0 && value.len <= TEXT_CAPACITY;
	usz start = 0;
	for (usz i = 0; i <= value.len; i++)
	{
		if (i < value.len && value[i] != '/')
		{
			ok = ok && plain(value[i]);
			continue;
		}
		String segment = value[start:i - start];
		ok = ok && segment.len > 0 && segment != "." && segment != "..";
		start = i + 1;
	}
	if (!ok) return reader.refuse("%s%s must be a path inside its pack", scope, key)~;
	return value;
}

fn bool plain(char c) => c.is_alnum() || c == '_' || c == '-' || c == '.';

fn String? Builder.text(&self, content::Reader* reader, content::Node* parent, String scope, String key)
{
	content::Node* node = reader.member(parent, scope, key)!;
	if (node.kind != content::Kind.TEXT) return reader.refuse("%s%s must be a string", scope, key)~;
	return node.text;
}

fn String? Builder.placements_text(&self, content::Node* parent, String scope, String key) => self.text(&self.placements, parent, scope, key);

// An optional boolean: absent is false.
fn bool? Builder.flag(&self, content::Reader* reader, content::Node* parent, String scope, String key)
{
	content::Node* node = reader.optional(parent, key);
	if (!node) return false;
	if (node.kind != content::Kind.FLAG) return reader.refuse("%s%s must be true or false", scope, key)~;
	return node.flag;
}

// Whether two values are equal: numbers by value, objects whatever the order of their members. Two absent values are
// equal.
fn bool same(content::Node* a, content::Node* b)
{
	if (!a || !b) return !a && !b;
	if (a.kind != b.kind) return false;
	switch (a.kind)
	{
		case NUMBER:
			if (a.representable != b.representable) return false;
			return a.representable ? a.number == b.number : a.text == b.text;
		case TEXT:
			return a.text == b.text;
		case FLAG:
			return a.flag == b.flag;
		case NOTHING:
			return true;
		case ARRAY:
			if (a.items.len() != b.items.len()) return false;
			foreach (i, element : a.items)
			{
				if (!same(element, b.items[i])) return false;
			}
			return true;
		case OBJECT:
			if (a.members.len() != b.members.len()) return false;
			foreach (member : a.members)
			{
				if (occurrences(a, member.key) != occurrences(b, member.key)) return false;
				if (!same(member.value, find(b, member.key))) return false;
			}
			return true;
	}
}

fn usz occurrences(content::Node* object, String key)
{
	usz found = 0;
	foreach (member : object.members) found += member.key == key ? 1 : 0;
	return found;
}

fn content::Node* find(content::Node* object, String key)
{
	foreach (member : object.members)
	{
		if (member.key == key) return member.value;
	}
	return null;
}
