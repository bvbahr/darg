// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// skelly's registry and the release's manifest and placements describe one vehicle twice, and the assembly trusts neither
// to stand alone: where the two disagree it refuses, naming what differs. Each case here mutates one anchor of one pinned
// document, written compactly, and holds the assembly to refuse it by the name of that anchor.
module darg::sources_tests::parity_tests;

import darg::sim::assembly;
import darg::sim::content;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources_tests::support;

const String PACK = "skelly.ground-vehicles";
const String PLACEMENTS = "vehicles/classic_4x4.placements.json";

// The pinned documents of the classic 4x4, as the assembly is given them.
struct Documents
{
	String vehicles;
	String manifest;
	String placements;
}

enum Which
{
	VEHICLES,
	MANIFEST,
	PLACEMENTS_FILE,
}

// A way to the pack's files that holds the placements as the case has them.
struct Substitute
{
	cache::Cache* sources;
	String placements;
}

fn char[]? substituted(void* context, String pack, String path)
{
	Substitute* substitute = context;
	if (path == PLACEMENTS) return (char[])substitute.placements;
	return substitute.sources.read_pack(pack, path);
}

fn Documents pinned(cache::Cache* sources)
{
	return {
		.vehicles = support::compact("vehicles.json", (String)sources.read_vehicles()!!),
		.manifest = support::compact("manifest.json", (String)sources.read_manifest()!!),
		.placements = support::compact(PLACEMENTS, (String)sources.read_pack(PACK, PLACEMENTS)!!),
	};
}

// What assembling the vehicle from `documents` is refused with, or "" if it is not.
fn String refusal_of(cache::Cache* sources, Documents* documents)
{
	Substitute substitute = { sources, documents.placements };
	assembly::Documents given = { .vehicles = documents.vehicles, .manifest = documents.manifest, .fetch = &substituted, .context = &substitute };
	assembly::Assembly assembly;
	content::Refusal refusal;
	if (assembly::assemble(mem, &given, support::VEHICLE, &assembly, &refusal))
	{
		assembly.free();
		return "";
	}
	return string::tformat("%s", refusal.message());
}

// Replaces the one `from` of the pinned `which` by `to`, and holds the assembly to refuse the result with `expected` in
// its message. The documents unchanged are held to be accepted, so that it is the replacement that is refused.
fn void refuses(Which which, String from, String to, String expected)
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		Documents documents = pinned(&sources);
		assert(refusal_of(&sources, &documents) == "", "the pinned documents are refused as they are");
		switch (which)
		{
			case VEHICLES:        documents.vehicles = support::replaced_once(documents.vehicles, from, to);
			case MANIFEST:        documents.manifest = support::replaced_once(documents.manifest, from, to);
			case PLACEMENTS_FILE: documents.placements = support::replaced_once(documents.placements, from, to);
		}
		String refusal = refusal_of(&sources, &documents);
		assert(refusal.contains(expected), "expected a refusal naming '%s', got '%s'", expected, refusal);
	};
}

const String SHELL = `{"at":[0,0,0],"finish":"paint-sand","id":"shell","part":"classic_4x4_shell","supportedBy":["chassis"]}`;
const String SHELL_SITE = `{"at":[0,0,0],"id":"shell","part":"classic_4x4_shell"}`;
const String SHELL_ENTRY = `"id":"classic_4x4_shell","title":"Classic 4x4 shell","kind":"item","pack":"skelly.ground-vehicles","path":"assets/models/classic_4x4_shell.glb"`;

fn void a_fitting_that_names_another_part_than_its_site_is_refused() @test
{
	refuses(VEHICLES, `"id":"shell","part":"classic_4x4_shell"`, `"id":"shell","part":"classic_4x4_windscreen"`, "fittings[shell].part differs");
}

fn void a_fitting_that_sits_elsewhere_than_its_site_is_refused() @test
{
	refuses(VEHICLES, SHELL, `{"at":[0,0,1],"finish":"paint-sand","id":"shell","part":"classic_4x4_shell","supportedBy":["chassis"]}`, "fittings[shell].at differs");
}

fn void a_fitting_mirrored_unlike_its_site_is_refused() @test
{
	refuses(VEHICLES, SHELL, `{"at":[0,0,0],"finish":"paint-sand","id":"shell","mirror":true,"part":"classic_4x4_shell","supportedBy":["chassis"]}`, "fittings[shell].mirror differs");
}

fn void a_fitting_that_holds_kit_its_site_does_not_is_refused() @test
{
	refuses(VEHICLES, SHELL, `{"at":[0,0,0],"finish":"paint-sand","id":"shell","part":"classic_4x4_shell","stowed":{},"supportedBy":["chassis"]}`, "fittings[shell].stowed differs");
}

fn void a_fitting_given_twice_is_refused() @test
{
	refuses(VEHICLES, SHELL, string::tformat("%s,%s", SHELL, SHELL), "fittings[shell].id is given twice");
}

fn void a_fitting_without_a_site_is_refused() @test
{
	refuses(PLACEMENTS_FILE, SHELL_SITE, `{"at":[0,0,0],"id":"shell_elsewhere","part":"classic_4x4_shell"}`, "sites has no shell");
}

fn void a_site_given_twice_is_refused() @test
{
	refuses(PLACEMENTS_FILE, SHELL_SITE, string::tformat("%s,%s", SHELL_SITE, SHELL_SITE), "sites[shell] is given twice");
}

fn void a_site_of_a_skelly_part_that_no_fitting_holds_is_refused() @test
{
	refuses(PLACEMENTS_FILE, `{"sites":[`, `{"sites":[{"at":[0,0,0],"id":"unfitted","part":"classic_4x4_shell"},`, "sites[unfitted].part classic_4x4_shell is a skelly part");
}

fn void a_model_whose_file_the_registry_and_the_sidecar_differ_on_is_refused() @test
{
	refuses(VEHICLES, `"file":"assets/models/classic_4x4_shell.glb"`, `"file":"assets/models/classic_4x4_other.glb"`, "models[classic_4x4_shell].file differs");
}

fn void a_model_whose_parts_the_registry_and_the_sidecar_differ_on_is_refused() @test
{
	refuses(VEHICLES, `"massKg":250.90000000000001`, `"massKg":250.5`, "models[classic_4x4_shell].parts differs");
}

fn void a_model_whose_path_the_manifest_and_the_sidecar_differ_on_is_refused() @test
{
	refuses(
		MANIFEST,
		SHELL_ENTRY,
		`"id":"classic_4x4_shell","title":"Classic 4x4 shell","kind":"item","pack":"skelly.ground-vehicles","path":"assets/models/classic_4x4_other.glb"`,
		"models[classic_4x4_shell].path differs"
	);
}

fn void a_model_whose_mass_the_manifest_and_the_sidecar_differ_on_is_refused() @test
{
	refuses(MANIFEST, `"massKg":250.9,"volumeM3":1.75823974609375`, `"massKg":251.5,"volumeM3":1.75823974609375`, "models[classic_4x4_shell].massKg differs");
}
