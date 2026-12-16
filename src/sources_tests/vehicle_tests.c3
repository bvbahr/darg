// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The classic 4x4 assembled from the pinned sources against the golden skelly's own code gives at the pin
// (tools/skelly-golden), with every GLB it draws read through the GLB reader.
module darg::sources_tests::vehicle_tests;

import darg::sim::assembly;
import darg::sim::content;
import darg::sim::mass;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import std::math;

// The golden's tolerances: a change of 2 cm to one box moves the inertia by more than any of them.
const double MASS_TOLERANCE = 0.001; // kg
const double CENTRE_TOLERANCE = 0.000001; // m, which is 0.001 mm
const double INERTIA_SHARE = 0.00001; // of an inertia entry, which is 0.001 %

// The classic 4x4's partitions, from the golden, and the models its parts come from, counted from the blueprint's parts and
// the kit stowed on it at the pin.
const usz MODELS = 56;

// The golden, read as skelly gave it.
struct Golden
{
	content::Reader reader;
	content::Node* root;
}

fn Golden read_golden(content::Refusal* refusal)
{
	Golden golden = { .reader = { .document = "classic_4x4_golden.json", .refusal = refusal } };
	golden.root = golden.reader.parse(support::golden_text())!!;
	return golden;
}

// The partition of the golden called `name` ("whole" or "chassis").
fn content::Node* Golden.partition(&self, String name) => self.reader.object(self.root, "", name)!!;

fn void matches(Golden* golden, String name, mass::Properties actual)
{
	content::Node* expected = golden.partition(name);
	double mass = golden.reader.wide(expected, name, "massKg")!!;
	assert(math::abs(actual.mass - mass) < MASS_TOLERANCE, "the %s weighs %g kg, skelly's %g", name, actual.mass, mass);
	mass::Vec3 centre = golden.reader.wide_vector(expected, name, "centreOfMass")!!;
	assert((actual.centre
		- centre).length() < CENTRE_TOLERANCE, "the %s's centre is (%g, %g, %g), skelly's (%g, %g, %g)", name, actual.centre.x, actual.centre.y, actual.centre.z, centre.x, centre.y, centre.z);
	mass::Vec3 inertia = golden.reader.wide_vector(expected, name, "inertiaDiagonal")!!;
	for (usz axis = 0; axis < 3; axis++)
	{
		assert(math::abs(actual.inertia[axis] - inertia[axis]) < inertia[axis] * INERTIA_SHARE, "the %s's inertia about axis %d is %g, skelly's %g", name, axis, actual.inertia[axis], inertia[axis]);
	}
}

fn usz integer(Golden* golden, String partition, String key) => (usz)golden.reader.integer(golden.partition(partition), partition, key)!!;

fn void the_classic_4x4_loads_from_the_pinned_sources_and_every_glb_it_draws_reads() @test
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		content::Refusal refusal;
		vehicle_source::Loaded loaded;
		assert(vehicle_source::load(mem, &sources, support::VEHICLE, &loaded, &refusal), "the classic 4x4 is refused: %s", refusal.message());
		defer loaded.free(mem);

		// The pack files the vehicle leads to are the ones it draws: a sidecar for each model, and no other.
		assembly::Documents gathered;
		assert(vehicle_source::gather(&sources, support::VEHICLE, &gathered, &refusal), "%s", refusal.message());
		assert(gathered.sidecars.len == MODELS);
		foreach (&model : loaded.assembly.models)
		{
			bool given;
			foreach (sidecar : gathered.sidecars) given = given || sidecar.id == model.id.str();
			assert(given, "no sidecar was gathered for %s", model.id.str());
		}
		assert((usz)loaded.assembly.models.len() == MODELS, "the 4x4 draws %d models, not %d", loaded.assembly.models.len(), MODELS);
		assert(loaded.meshes.len == (usz)loaded.assembly.models.len());
		foreach (i, &mesh : loaded.meshes)
		{
			String id = loaded.assembly.models[i].id.str();
			assert(mesh.primitives.len > 0, "the model %s has no primitive", id);
			foreach (&primitive : mesh.primitives)
			{
				assert(primitive.indices.len > 0 && primitive.indices.len % 3 == 0, "the model %s has %d indices", id, primitive.indices.len);
				foreach (index : primitive.indices) assert(index < primitive.vertices.len, "the model %s indexes past its vertices", id);
			}
		}
	};
}

fn void the_classic_4x4_weighs_turns_and_sits_as_skelly_assembles_it() @test
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		content::Refusal refusal;
		vehicle_source::Loaded loaded;
		assert(vehicle_source::load(mem, &sources, support::VEHICLE, &loaded, &refusal), "the classic 4x4 is refused: %s", refusal.message());
		defer loaded.free(mem);
		assembly::Assembly* car = &loaded.assembly;
		Golden golden = read_golden(&refusal);

		content::Node* produced = golden.reader.object(golden.root, "", "produced")!!;
		assert(golden.reader.name(produced, "produced.", "skelly_commit")!! == pins.commit(), "the golden was not taken at the pinned skelly commit");

		matches(&golden, "whole", car.whole());
		matches(&golden, "chassis", car.chassis());

		// The partitions, as the golden counts them.
		usz chassis_fittings;
		usz chassis_boxes;
		foreach (&fitting : car.fittings)
		{
			if (fitting.spin) continue;
			chassis_fittings++;
			chassis_boxes += fitting.body.count;
		}
		foreach (&kit : car.stowed) chassis_boxes += kit.body.count;
		assert((usz)car.fittings.len() == integer(&golden, "whole", "fittings"), "%d fittings", car.fittings.len());
		assert((usz)car.stowed.len() == integer(&golden, "whole", "stowed"), "%d stowed", car.stowed.len());
		assert((usz)car.boxes.len() == integer(&golden, "whole", "boxes"), "%d boxes", car.boxes.len());
		assert(chassis_fittings == integer(&golden, "chassis", "fittings"), "%d chassis fittings", chassis_fittings);
		assert(chassis_boxes == integer(&golden, "chassis", "boxes"), "%d chassis boxes", chassis_boxes);

		// Each road wheel, whole, and the spare it carries.
		content::Node* wheels = golden.reader.member(golden.root, "", "wheels")!!;
		assert(wheels.items.len() == 4);
		foreach (expected : wheels.items)
		{
			String id = golden.reader.name(expected, "wheels.", "id")!!;
			assembly::Fitting* found = null;
			foreach (&fitting : car.fittings)
			{
				if (fitting.id.str() == id) found = fitting;
			}
			assert(found && found.spin, "%s is not a road wheel", id);
			assert(math::abs(found.body.mass - golden.reader.wide(expected, id, "massKg")!!) < MASS_TOLERANCE, "road wheel %s weighs %g kg", id, found.body.mass);
			mass::Vec3 centre = golden.reader.wide_vector(expected, id, "centreOfMass")!!;
			assert((found.body.centre - centre).length() < CENTRE_TOLERANCE, "road wheel %s sits at (%g, %g, %g)", id, found.body.centre.x, found.body.centre.y, found.body.centre.z);
			double radius = golden.reader.wide(expected, id, "rollingRadius")!!;
			assert(math::abs(car.rolling_radius(found) - radius) < CENTRE_TOLERANCE, "road wheel %s rolls on %g m, skelly's %g", id, car.rolling_radius(found), radius);
		}
		content::Node* stowed = golden.reader.member(golden.root, "", "stowed")!!;
		assert(stowed.items.len() == 1 && car.stowed.len() == 1);
		content::Node* spare = stowed.items[0];
		assert(car.stowed[0].item.str() == golden.reader.name(spare, "stowed.", "item")!!, "the stowed kit is %s", car.stowed[0].item.str());
		assert(math::abs(car.stowed[0].body.mass - golden.reader.wide(spare, "stowed.", "massKg")!!) < MASS_TOLERANCE);
		mass::Vec3 seat = golden.reader.wide_vector(spare, "stowed.", "centreOfMass")!!;
		assert((car.stowed[0].body.centre - seat).length() < CENTRE_TOLERANCE, "the spare sits at (%g, %g, %g)", car.stowed[0].body.centre.x, car.stowed[0].body.centre.y, car.stowed[0].body.centre.z);
	};
}
