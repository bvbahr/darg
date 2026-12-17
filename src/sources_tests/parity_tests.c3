// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// skelly's registry and the release's manifest, placements and sidecars describe one vehicle twice, and the assembly trusts
// neither to stand alone: where the two disagree it refuses, naming what differs, and where a document says one thing two
// ways it refuses that too. Each case mutates one field of one record the pinned documents hold, found by reading the
// documents (the vehicle's first fitting, its site, its item and model, and the fitting that holds kit), and holds the
// assembly to refuse it by name. Each case first holds the unmutated documents to be accepted, so it is the mutation that
// is refused.
module darg::sources_tests::parity_tests;

import darg::sim::assembly;
import darg::sim::content;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;

// The records of the pinned documents that the cases mutate, read from the documents themselves.
struct Anchors
{
	content::Node* fitting; // the vehicle's first fitting, and the site, item and model of its part
	content::Node* site;
	content::Node* item;
	content::Node* model;
	content::Node* entry; // the manifest's entry for that model
	content::Node* body; // the model's body part
	String fitting_id;
	String part;
	String model_id;
	content::Node* kit_fitting; // the first fitting that holds kit, and its site
	content::Node* kit_site;
	content::Node* stowed;
	String kit_id;
	String slot_id;
	String kit_item;
	content::Node* owner_model; // the model of the part that holds the kit, its stowage and the slot's record
	content::Node* stowage;
	content::Node* slot;
	String owner_id;
}

// What every case reads of the release's manifest, which is 4.6 MB: it written compactly, and the entry of the model the
// cases mutate. Reading either takes a parse of the whole, the same for every case, so the first case reads them and
// the rest share the result. They are copied to the raw heap because the nodes of a parse live in a case's `@pool` and
// end with it, and the runner counts `mem` per test and would call a block that outlives its case a leak; `release`
// gives them back when the process exits. The assembly reads the manifest itself, in each case, and is the product's to
// keep as it is.
struct Manifest
{
	String compact;
	String model_id;
	String entry; // the entry of `model_id`, written compactly
}

Manifest shared;

LibcAllocator raw;

fn String kept(String text) => text.copy(&raw);

fn void forget(String text) => alloc::free(&raw, text.ptr);

fn void release() @finalizer
{
	forget(shared.compact);
	forget(shared.model_id);
	forget(shared.entry);
	shared = { };
}

// The manifest `text` written compactly.
fn String shared_manifest(String text)
{
	if (!shared.compact.len) shared.compact = kept(support::compact("manifest.json", text));
	return shared.compact;
}

// The manifest's entry for model `id`, parsed for this case.
fn content::Node* shared_entry(String id)
{
	if (shared.model_id != id)
	{
		forget(shared.model_id);
		forget(shared.entry);
		content::Node* models = support::get(support::parsed("manifest.json", shared.compact), "models");
		shared.model_id = kept(id);
		shared.entry = kept(support::formatted(support::element(models, id)));
	}
	return support::parsed("manifest.json", shared.entry);
}

// The pinned documents of the vehicle, written compactly, as the assembly is given them.
struct Case
{
	pins::Pins pins;
	cache::Cache sources;
	String vehicles;
	String manifest;
	String placements;
	assembly::Sidecar[] sidecars;
	Anchors a;
}

fn void Case.open(&self)
{
	support::open(&self.pins, &self.sources);
	assembly::Documents read;
	content::Refusal refusal;
	assert(vehicle_source::gather(&self.sources, support::VEHICLE, &read, &refusal), "the pinned documents are not gathered: %s", refusal.message());
	self.vehicles = support::compact("vehicles.json", read.vehicles);
	self.manifest = shared_manifest(read.manifest);
	self.placements = support::compact("placements", read.placements);
	self.sidecars = alloc::new_array(tmem, assembly::Sidecar, read.sidecars.len);
	foreach (i, sidecar : read.sidecars) self.sidecars[i] = { sidecar.id, support::compact(sidecar.id, sidecar.text) };
	assert(self.refusal() == "", "the pinned documents are refused as they are: %s", self.refusal());
	self.a = self.anchors();
}

fn void Case.close(&self) => self.sources.free();

// The records, read from the documents as they are now.
fn Anchors Case.anchors(&self)
{
	content::Node* registry = support::parsed("vehicles.json", self.vehicles);
	content::Node* sites = support::get(support::parsed("placements", self.placements), "sites");
	content::Node* items = support::get(registry, "items");
	content::Node* models = support::get(registry, "models");
	content::Node* fittings = support::get(support::element(support::get(registry, "vehicleBlueprints"), support::VEHICLE), "fittings");
	Anchors a;
	a.fitting = fittings.items[0];
	a.fitting_id = support::get(a.fitting, "id").text;
	a.part = support::get(a.fitting, "part").text;
	a.site = support::element(sites, a.fitting_id);
	a.item = support::element(items, a.part);
	a.model_id = support::get(a.item, "model").text;
	a.model = support::element(models, a.model_id);
	a.body = support::get(support::get(a.model, "parts"), "body");
	a.entry = shared_entry(a.model_id);

	foreach (fitting : fittings.items)
	{
		if (support::get(fitting, "stowed"))
		{
			a.kit_fitting = fitting;
			break;
		}
	}
	assert(a.kit_fitting != null, "no fitting holds kit");
	a.kit_id = support::get(a.kit_fitting, "id").text;
	a.kit_site = support::element(sites, a.kit_id);
	a.stowed = support::get(a.kit_fitting, "stowed");
	a.slot_id = a.stowed.members[0].key;
	a.kit_item = a.stowed.members[0].value.text;
	a.owner_id = support::get(support::element(items, support::get(a.kit_fitting, "part").text), "model").text;
	a.owner_model = support::element(models, a.owner_id);
	a.stowage = support::get(a.owner_model, "stowage");
	a.slot = support::element(support::get(a.stowage, "slots"), a.slot_id);
	return a;
}

// What assembling the vehicle from the documents is refused with, or "" if it is not.
fn String Case.refusal(&self)
{
	assembly::Documents given = { .vehicles = self.vehicles, .manifest = self.manifest, .placements = self.placements, .sidecars = self.sidecars };
	assembly::Assembly assembly;
	content::Refusal refusal;
	if (assembly::assemble(mem, &given, support::VEHICLE, &assembly, &refusal))
	{
		assembly.free();
		return "";
	}
	return string::tformat("%s", refusal.message());
}

// Holds the assembly to refuse the documents as they are now, with `expected` in its message.
fn void Case.refuses(&self, String expected)
{
	String refusal = self.refusal();
	assert(refusal.contains(expected), "expected a refusal naming '%s', got '%s'", expected, refusal);
}

// Each swaps the record `from`, which the document holds once, for the text `to`.
fn void Case.swap_vehicles(&self, content::Node* from, String to) => self.vehicles = support::replaced_once(self.vehicles, support::formatted(from), to);
fn void Case.swap_manifest(&self, content::Node* from, String to) => self.manifest = support::replaced_once(self.manifest, support::formatted(from), to);
fn void Case.swap_placements(&self, content::Node* from, String to) => self.placements = support::replaced_once(self.placements, support::formatted(from), to);

fn void Case.swap_sidecar(&self, String id, content::Node* from, String to)
{
	foreach (&sidecar : self.sidecars)
	{
		if (sidecar.id == id) sidecar.text = support::replaced_once(sidecar.text, support::formatted(from), to);
	}
}

// The sidecar of model `id`, parsed.
fn content::Node* Case.sidecar(&self, String id)
{
	foreach (sidecar : self.sidecars)
	{
		if (sidecar.id == id) return support::parsed(id, sidecar.text);
	}
	unreachable("the case holds no such sidecar");
}

macro void @case(; @body(Case* c, Anchors* a))
{
	@pool()
	{
		Case c;
		c.open();
		defer c.close();
		Anchors a = c.a;
		@body(&c, &a);
	};
}

const String OTHER_GLB = `"assets/models/other.glb"`;

// --- a fitting and its site ---------------------------------------------------------------------------------------

fn void a_fitting_that_names_another_part_than_its_site_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.fitting, support::record_with(a.fitting, "part", support::quoted(string::tformat("%s_other", a.part))));
		c.refuses(string::tformat("fittings[%s].part differs", a.fitting_id));
	};
}

fn void a_fitting_that_sits_elsewhere_than_its_site_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		content::Node* at = support::get(a.fitting, "at");
		String moved = string::tformat("[%g,%g,%g]", at.items[0].number + 1.0, at.items[1].number, at.items[2].number);
		c.swap_vehicles(a.fitting, support::record_with(a.fitting, "at", moved));
		c.refuses(string::tformat("fittings[%s].at differs", a.fitting_id));
	};
}

fn void a_fitting_mirrored_unlike_its_site_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		content::Node* mirror = support::get(a.fitting, "mirror");
		String flipped = mirror && mirror.text == "true" ? "false" : "true";
		c.swap_vehicles(a.fitting, support::record_with(a.fitting, "mirror", flipped));
		c.refuses(string::tformat("fittings[%s].mirror differs", a.fitting_id));
	};
}

fn void a_fitting_that_holds_kit_its_site_does_not_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.fitting, support::record_with(a.fitting, "stowed", "{}"));
		c.refuses(string::tformat("fittings[%s].stowed differs", a.fitting_id));
	};
}

fn void a_fitting_that_holds_other_kit_than_its_site_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String other = support::record_with(a.stowed, a.slot_id, support::quoted(string::tformat("%s_other", a.kit_item)));
		c.swap_vehicles(a.kit_fitting, support::record_with(a.kit_fitting, "stowed", other));
		c.refuses(string::tformat("fittings[%s].stowed differs", a.kit_id));
	};
}

fn void a_fitting_given_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String twice = string::tformat("%s,%s", support::formatted(a.fitting), support::formatted(a.fitting));
		c.swap_vehicles(a.fitting, twice);
		c.refuses(string::tformat("fittings[%s].id is given twice", a.fitting_id));
	};
}

fn void a_fitting_without_a_site_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_placements(a.site, support::record_with(a.site, "id", support::quoted(string::tformat("%s_elsewhere", a.fitting_id))));
		c.refuses(string::tformat("sites has no %s", a.fitting_id));
	};
}

fn void a_site_given_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_placements(a.site, string::tformat("%s,%s", support::formatted(a.site), support::formatted(a.site)));
		c.refuses(string::tformat("sites[%s] is given twice", a.fitting_id));
	};
}

fn void a_site_of_a_skelly_part_that_no_fitting_holds_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String unfitted = support::record_with(a.site, "id", `"unfitted"`);
		c.swap_placements(a.site, string::tformat("%s,%s", unfitted, support::formatted(a.site)));
		c.refuses(string::tformat("sites[unfitted].part %s is a skelly part", a.part));
	};
}

// --- a model: skelly's registry against the release's sidecar and manifest ------------------------------------------

fn void a_model_whose_file_the_registry_and_the_sidecar_differ_on_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.model, support::record_with(a.model, "file", OTHER_GLB));
		c.refuses(string::tformat("models[%s].file differs", a.model_id));
	};
}

fn void a_model_whose_parts_the_registry_and_the_sidecar_differ_on_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		content::Node* parts = support::get(a.model, "parts");
		String lighter = support::record_with(parts, "body", support::record_with(a.body, "massKg", "0.5"));
		c.swap_vehicles(a.model, support::record_with(a.model, "parts", lighter));
		c.refuses(string::tformat("models[%s].parts differs", a.model_id));
	};
}

fn void a_model_whose_stowage_the_registry_and_the_sidecar_differ_on_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.owner_model, support::record_with(a.owner_model, "stowage", "null"));
		c.refuses(string::tformat("models[%s].stowage differs", a.owner_id));
	};
}

fn void a_model_whose_path_the_manifest_and_the_sidecar_differ_on_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_manifest(a.entry, support::record_with(a.entry, "path", OTHER_GLB));
		c.refuses(string::tformat("models[%s].path differs", a.model_id));
	};
}

fn void a_model_whose_mass_the_manifest_and_the_sidecar_differ_on_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_manifest(a.entry, support::record_with(a.entry, "massKg", "0.5"));
		c.refuses(string::tformat("models[%s].massKg differs", a.model_id));
	};
}

fn void a_model_whose_sidecar_was_not_given_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		assembly::Sidecar[] others = alloc::new_array(tmem, assembly::Sidecar, c.sidecars.len - 1);
		usz kept;
		foreach (sidecar : c.sidecars)
		{
			if (sidecar.id != a.model_id) others[kept++] = sidecar;
		}
		c.sidecars = others;
		c.refuses(string::tformat("models[%s]: its sidecar was not given", a.model_id));
	};
}

fn void a_model_whose_sidecar_is_given_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		assembly::Sidecar[] more = alloc::new_array(tmem, assembly::Sidecar, c.sidecars.len + 1);
		foreach (i, sidecar : c.sidecars) more[i] = sidecar;
		more[c.sidecars.len] = more[0];
		c.sidecars = more;
		c.refuses(string::tformat("models[%s]: its sidecar is given twice", c.sidecars[0].id));
	};
}

// --- a document that says one thing two ways -----------------------------------------------------------------------

fn void a_registered_model_that_gives_a_key_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.model, support::record_with(a.model, "file", OTHER_GLB, true));
		c.refuses(string::tformat("models[%s].file is given 2 times", a.model_id));
	};
}

fn void a_registered_item_that_gives_a_key_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.item, support::record_with(a.item, "model", support::quoted(a.model_id), true));
		c.refuses(string::tformat("items[%s].model is given 2 times", a.part));
	};
}

fn void a_manifest_entry_that_gives_a_key_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_manifest(a.entry, support::record_with(a.entry, "path", OTHER_GLB, true));
		c.refuses(string::tformat("models[%s].path is given 2 times", a.model_id));
	};
}

fn void a_sidecar_that_gives_a_key_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		content::Node* sidecar = c.sidecar(a.model_id);
		c.swap_sidecar(a.model_id, sidecar, support::record_with(sidecar, "file", OTHER_GLB, true));
		c.refuses("file is given 2 times");
	};
}

fn void a_site_that_gives_a_key_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_placements(a.site, support::record_with(a.site, "at", "[0,0,0]", true));
		c.refuses(string::tformat("sites[%s].at is given 2 times", a.fitting_id));
	};
}

fn void a_stowed_map_that_gives_a_slot_twice_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String twice = support::record_with(a.stowed, a.slot_id, support::quoted(a.kit_item), true);
		c.swap_vehicles(a.kit_fitting, support::record_with(a.kit_fitting, "stowed", twice));
		c.swap_placements(a.kit_site, support::record_with(a.kit_site, "stowed", twice));
		c.refuses(string::tformat("stowed.%s is given 2 times", a.slot_id));
	};
}

fn void a_model_with_two_slots_of_one_id_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String twice = string::tformat("%s,%s", support::formatted(a.slot), support::formatted(a.slot));
		c.swap_vehicles(a.slot, twice);
		content::Node* sidecar = c.sidecar(a.owner_id);
		content::Node* slot = support::element(support::get(support::get(sidecar, "stowage"), "slots"), a.slot_id);
		c.swap_sidecar(a.owner_id, slot, twice);
		c.refuses(string::tformat("slots has more than one with id %s", a.slot_id));
	};
}

// An extra record whose first "id" is another and whose second is the selected one, put beside the selected record.
fn String with_decoy(content::Node* selected, String selected_id)
{
	return string::tformat("%s,{\"id\":\"unused\",\"id\":%s}", support::formatted(selected), support::quoted(selected_id));
}

fn void an_extra_item_whose_second_id_is_the_selected_one_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		c.swap_vehicles(a.item, with_decoy(a.item, a.part));
		c.refuses("items[].id is given 2 times");
	};
}

fn void an_extra_slot_whose_second_id_is_the_selected_one_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String decoy = with_decoy(a.slot, a.slot_id);
		c.swap_vehicles(a.slot, decoy);
		content::Node* sidecar = c.sidecar(a.owner_id);
		content::Node* slot = support::element(support::get(support::get(sidecar, "stowage"), "slots"), a.slot_id);
		c.swap_sidecar(a.owner_id, slot, decoy);
		c.refuses("slots[].id is given 2 times");
	};
}

// --- an id too long to hold ----------------------------------------------------------------------------------------

fn String long_id()
{
	char[] chars = alloc::new_array(tmem, char, 200);
	foreach (&c : chars) *c = 'a';
	return (String)chars;
}

fn void kit_stowed_in_a_slot_whose_id_is_too_long_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String long_slot = string::tformat("{\"%s\":%s}", long_id(), support::quoted(a.kit_item));
		c.swap_vehicles(a.kit_fitting, support::record_with(a.kit_fitting, "stowed", long_slot));
		c.swap_placements(a.kit_site, support::record_with(a.kit_site, "stowed", long_slot));
		c.refuses("must be an id of up to 64");
	};
}

fn void kit_stowed_as_an_item_whose_id_is_too_long_is_refused() @test
{
	@case(; Case* c, Anchors* a)
	{
		String long_item = string::tformat("{\"%s\":%s}", a.slot_id, support::quoted(long_id()));
		c.swap_vehicles(a.kit_fitting, support::record_with(a.kit_fitting, "stowed", long_item));
		c.swap_placements(a.kit_site, support::record_with(a.kit_site, "stowed", long_item));
		c.refuses("must be an id of up to 64");
	};
}
