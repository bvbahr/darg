// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the box car is made of, embedded so that a test needs no working directory and no file access, and the
// readings of them that every scenario starts from. The game's own content is read as shipped, so that no scenario holds a
// copy of a figure of it.
module darg::box_car::documents;

import darg::box_car::fenders;
import darg::box_car::spec;
import darg::sim::content;
import darg::sim::tuning;
import darg::sim::vehicle_tuning;

// The surface of the ground the scenarios stand on unless one says otherwise: the course's dry asphalt.
const String GROUND_SURFACE = "asphalt_dry";

// The classic 4x4 as skelly's own code gave it at the pin (tools/skelly-golden).
fn String golden_text() => (String)$embed("../../fixtures/classic_4x4_golden.json");

// The figures the box car adds to the golden's, each citing where it comes from.
fn String box_car_text() => (String)$embed("../../fixtures/box_car.json");

// The fender probes the tests carry on the box car's chassis.
fn String fender_probes_text() => (String)$embed("../../fixtures/fender_probes.json");

fn String game_tuning_text() => (String)$embed("../../content/tuning.json");

fn String game_vehicle_tuning_text() => (String)$embed("../../content/vehicle_tuning.json");

fn String surfaces_text() => (String)$embed("../../content/course/surfaces.json");

// The game's tuning as shipped.
fn tuning::Tuning game_tuning()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(game_tuning_text(), &loaded, &refusal), "the shipped tuning: %s", refusal.message());
	return loaded;
}

// The stand-ins of skelly's code as the game ships them. They must cite the commit the golden was produced at, which is how
// this reads them without the pin: the sources' own tests hold the golden to the pin.
fn vehicle_tuning::VehicleTuning cited_tuning()
{
	content::Refusal refusal;
	tuning::Name commit;
	assert(spec::produced_at(golden_text(), &commit, &refusal), "the golden: %s", refusal.message());
	vehicle_tuning::VehicleTuning cited;
	assert(vehicle_tuning::load(game_vehicle_tuning_text(), commit.str(), &cited, &refusal), "the vehicle tuning: %s", refusal.message());
	return cited;
}

// The box car as the documents give it.
fn spec::Spec the_spec()
{
	content::Refusal refusal;
	tuning::Tuning game = game_tuning();
	vehicle_tuning::VehicleTuning cited = cited_tuning();
	spec::Spec spec;
	assert(spec::read(golden_text(), box_car_text(), &game, &cited, &spec, &refusal), "the box car: %s", refusal.message());
	return spec;
}

// The fender probes as their document gives them.
fn fenders::Fenders the_fenders()
{
	content::Refusal refusal;
	fenders::Fenders probes;
	assert(fenders::read(fender_probes_text(), &probes, &refusal), "the fender probes: %s", refusal.message());
	return probes;
}

// The friction of the surface a scenario's ground has by default, as the course's materials give it.
fn float ground_friction()
{
	content::Refusal refusal;
	content::Reader reader = { .document = "surfaces.json", .refusal = &refusal };
	@pool()
	{
		content::Node* root = reader.parse(surfaces_text())!!;
		content::Node* materials = reader.array(root, "", "materials", 1, 64)!!;
		foreach (material : materials.items)
		{
			if (reader.name(material, "materials.", "id")!! == GROUND_SURFACE) return reader.number(material, GROUND_SURFACE, "friction")!!;
		}
	};
	unreachable("the course's surfaces have no %s", GROUND_SURFACE);
}
