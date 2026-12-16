// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The classic 4x4's chassis handed to Box3D from the pinned sources (D-S67DLKNZNYBBPKGY): its 742 boxes as hulls, and its
// mass data set last. Box3D hands back whatever mass data it is given, so a read-back alone passes with no shape on the body;
// the shapes are therefore proven apart from it, by their count and their corners, and the mass is proven from the shapes by
// a second body that weighs them by Box3D's own arithmetic. The expected corners and the expected centre come from the
// sidecars and the sites as this file reads and places them, written out here and not through the assembly's placing.
module darg::sources_tests::chassis_tests;

import darg::physics;
import darg::sim::assembly;
import darg::sim::chassis;
import darg::sim::content;
import darg::sim::mass;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import darg::sources_tests::vehicle_tests;
import std::collections::list;
import std::math;

alias Vec3 = physics::Vec3;

// The chassis partition's boxes, by the golden.
const usz CHASSIS_BOXES = 742;
// A hull's corner is a float of a position within a few metres of the origin, which a float holds to well under this; it is
// the golden's own tolerance on a centre, 0.001 mm.
const float CORNER_TOLERANCE = 0.000001f;
// The share of the chassis' mass that Box3D's float sum of 742 shape masses may miss the golden by on top of the golden's
// 0.001 kg: observed 1.1e-6 (0.0017 kg, 14 float steps at 1580 kg), where the same masses summed in doubles agree to 4e-12.
// The centre and the inertia sums fit within the golden's own tolerances (4.3e-7 m of 1e-6 m, 6.4e-7 of 1e-5).
// This is no proof that every box is there: the combined tolerance of 0.0042 kg would miss a box of 0.00038 kg, an
// instrument say. What guards a missing, misplaced or swapped box is the count of 742 shapes and each hull's own corners,
// held box by box against the sidecars and the sites, and this mass is of those same hulls.
const double F32_MASS_SHARE = 0.000002;
// What a box misplaced by one of the placings the representatives are chosen to expose would move a corner by, at the least.
const float MISPLACED_BY = 0.001f;

// One of the chassis' boxes where the test puts it, and the body of the build it weighs with.
struct Placed
{
	mass::Box box;
	mass::Box unmirrored; // where the box would be, were a mirrored fitting not mirrored; the box itself for any other
	usz part; // an index into `Expected.parts`
	bool mirrored;
	bool stowed;
}

// A body of the build: what it weighs and the volume of the boxes it is spread over, which are the placed ones.
struct Part
{
	double mass;
	double volume;
}

// The chassis as the test places it, boxes in the order the assembly weighs them: the fittings but the road wheels, then
// the stowed kit.
struct Expected
{
	List{Placed} boxes;
	List{Part} parts;
}

// A model's boxes in its own frame and what its parts weigh, read from its sidecar as it stands in the cache.
fn double sidecar_boxes(assembly::Documents* documents, String id, List{mass::Box}* boxes)
{
	foreach (sidecar : documents.sidecars)
	{
		if (sidecar.id != id) continue;
		content::Refusal refusal;
		content::Reader reader = { .document = id, .refusal = &refusal };
		content::Node* root = reader.parse(sidecar.text)!!;
		double total;
		foreach (part : reader.object(root, "", "parts")!!.members)
		{
			total += reader.wide(part.value, part.key, "massKg")!!;
			content::Node* collision = support::get(part.value, "collision");
			if (!collision) continue;
			foreach (box : collision.items) boxes.push({ .min = reader.wide_vector(box, part.key, "min")!!, .max = reader.wide_vector(box, part.key, "max")!! });
		}
		return total;
	}
	unreachable("no sidecar was gathered for the model");
}

// A box of a model moved by the site's `at`, after a reflection across x when the fitting is mirrored.
fn mass::Box at_site(mass::Box box, mass::Vec3 at, bool mirror)
{
	mass::Box out = { .min = box.min + at, .max = box.max + at };
	if (mirror)
	{
		out.min.x = at.x - box.max.x;
		out.max.x = at.x - box.min.x;
	}
	return out;
}

// The smallest axis-aligned box holding a box turned by the matrix of `columns` and moved by `move`.
fn mass::Box turned(mass::Box box, mass::Vec3[3] columns, mass::Vec3 move)
{
	mass::Box out = { .min = { math::DOUBLE_MAX, math::DOUBLE_MAX, math::DOUBLE_MAX }, .max = { -math::DOUBLE_MAX, -math::DOUBLE_MAX, -math::DOUBLE_MAX } };
	for (int x = 0; x < 2; x++) for (int y = 0; y < 2; y++) for (int z = 0; z < 2; z++)
	{
		mass::Vec3 corner = columns[0] * (x == 0 ? box.min.x : box.max.x) + columns[1] * (y == 0 ? box.min.y : box.max.y) + columns[2] * (z == 0 ? box.min.z : box.max.z) + move;
		out.min = { math::min(out.min.x, corner.x), math::min(out.min.y, corner.y), math::min(out.min.z, corner.z) };
		out.max = { math::max(out.max.x, corner.x), math::max(out.max.y, corner.y), math::max(out.max.z, corner.z) };
	}
	return out;
}

fn double volume_of(mass::Box box)
{
	mass::Vec3 size = box.max - box.min;
	return size.x * size.y * size.z;
}

// Where a model is seated: at a fitting's site, reflected across x if the fitting is mirrored, or in a slot of one, turned
// by `rotation` (columns) and moved by `translation`.
struct Seat
{
	bool stowed;
	bool mirror;
	mass::Vec3 at;
	mass::Vec3[3] rotation;
}

// The box of a model, in the model's frame, seated.
fn mass::Box Seat.place(&self, mass::Box box, bool as_mirrored = true)
{
	if (self.stowed) return turned(box, self.rotation, self.at);
	return at_site(box, self.at, self.mirror && as_mirrored);
}

// Adds the model's boxes, seated, as one part of the chassis.
fn void Expected.add(&self, assembly::Documents* documents, String model, Seat seat)
{
	List{mass::Box} local;
	local.tinit();
	Part part = { .mass = sidecar_boxes(documents, model, &local) };
	usz index = (usz)self.parts.len();
	foreach (box : local)
	{
		Placed placed = { .box = seat.place(box), .unmirrored = seat.place(box, false), .part = index, .mirrored = seat.mirror, .stowed = seat.stowed };
		part.volume += volume_of(placed.box);
		self.boxes.push(placed);
	}
	self.parts.push(part);
}

fn Expected expected_chassis(assembly::Assembly* car, assembly::Documents* documents)
{
	Expected expected;
	expected.boxes.tinit();
	expected.parts.tinit();
	foreach (&fitting : car.fittings)
	{
		if (fitting.spin) continue;
		expected.add(documents, car.models[(sz)fitting.model].id.str(), { .mirror = fitting.mirror, .at = fitting.at });
	}
	content::Refusal refusal;
	content::Reader registry = { .document = "vehicles.json", .refusal = &refusal };
	content::Node* root = registry.parse(documents.vehicles)!!;
	foreach (&kit : car.stowed)
	{
		assembly::Fitting* owner = &car.fittings[(sz)kit.owner];
		String owner_model = car.models[(sz)owner.model].id.str();
		String kit_model = car.models[(sz)kit.model].id.str();
		expected.add(documents, kit_model, seated(&registry, root, owner_model, owner.mirror, owner.at, kit.slot.str(), kit_model));
	}
	return expected;
}

// A port's frame, which the registry holds as a point and two unit axes.
struct Frame
{
	mass::Vec3 position;
	mass::Vec3 normal;
	mass::Vec3 up;
}

fn Frame frame_of(content::Reader* registry, content::Node* port)
{
	content::Node* frame = registry.object(port, "", "frame")!!;
	return {
		.position = registry.wide_vector(frame, "frame", "position")!!,
		.normal = registry.wide_vector(frame, "frame", "normal")!!,
		.up = registry.wide_vector(frame, "frame", "up")!!,
	};
}

fn mass::Vec3 cross_of(mass::Vec3 a, mass::Vec3 b) => { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x };

// The model of the registry called `id`.
fn content::Node* registered(content::Reader* registry, content::Node* root, String id) => support::element(registry.member(root, "", "models")!!, id);

// Where a model seats in a slot of its owner, from the registry's own frames and not from the assembly's seating: the slot
// of the owner (as seen from the far side when the owner is mirrored: its point reflected across x, its axes turned half
// a turn about y), the first seat of the kit whose standard the slot accepts, and the turn that carries the seat's frame
// onto the slot's with its normal against the slot's, written as the sum of the slot's axes over the seat's.
fn Seat seated(content::Reader* registry, content::Node* root, String owner_model, bool owner_mirrored, mass::Vec3 owner_at, String slot_id, String kit_model)
{
	content::Node* owner_stowage = registry.object(registered(registry, root, owner_model), "", "stowage")!!;
	content::Node* slot = support::element(registry.member(owner_stowage, "stowage", "slots")!!, slot_id);
	Frame onto = frame_of(registry, slot);
	if (owner_mirrored)
	{
		onto.position.x = -onto.position.x;
		onto.normal = { -onto.normal.x, onto.normal.y, -onto.normal.z };
		onto.up = { -onto.up.x, onto.up.y, -onto.up.z };
	}
	content::Node* accepts = registry.member(slot, "slot", "accepts")!!;
	content::Node* kit_stowage = registry.object(registered(registry, root, kit_model), "", "stowage")!!;
	content::Node* seat = null;
	foreach (candidate : registry.member(kit_stowage, "stowage", "seats")!!.items)
	{
		content::Node* standard = support::get(candidate, "standard");
		foreach (word : accepts.items)
		{
			if (!seat && word.text == standard.text) seat = candidate;
		}
	}
	assert(seat, "no seat of %s fits the slot %s", kit_model, slot_id);
	Frame from = frame_of(registry, seat);
	mass::Vec3[3] into = { -onto.normal, onto.up, -cross_of(onto.normal, onto.up) };
	mass::Vec3[3] seat_axes = { from.normal, from.up, cross_of(from.normal, from.up) };
	// The turn of a vector v is the sum of into[i] times the seat's axis i dotted with v; its columns are the turn of each axis.
	mass::Vec3[3] columns;
	for (usz k = 0; k < 3; k++)
	{
		mass::Vec3 axis = { k == 0 ? 1.0 : 0.0, k == 1 ? 1.0 : 0.0, k == 2 ? 1.0 : 0.0 };
		columns[k] = into[0] * seat_axes[0].dot(axis) + into[1] * seat_axes[1].dot(axis) + into[2] * seat_axes[2].dot(axis);
	}
	mass::Vec3 turned_seat = columns[0] * from.position.x + columns[1] * from.position.y + columns[2] * from.position.z;
	return { .stowed = true, .at = onto.position - turned_seat + owner_at, .rotation = columns };
}

// What a test of the chassis works from: the 4x4 as the cache gives it, and the chassis as this file places it.
struct Fixture
{
	pins::Pins pins;
	cache::Cache sources;
	vehicle_source::Loaded loaded;
	assembly::Documents documents;
	Expected expected;
	vehicle_tests::Golden golden;
	content::Refusal refusal;
}

fn void Fixture.open(&self)
{
	support::open(&self.pins, &self.sources);
	assert(vehicle_source::load(mem, &self.sources, support::VEHICLE, &self.loaded, &self.refusal), "the classic 4x4 is refused: %s", self.refusal.message());
	assert(vehicle_source::gather(&self.sources, support::VEHICLE, &self.documents, &self.refusal), "%s", self.refusal.message());
	self.expected = expected_chassis(&self.loaded.assembly, &self.documents);
	self.golden = vehicle_tests::read_golden(&self.refusal);
}

fn void Fixture.close(&self)
{
	self.loaded.free(mem);
	self.sources.free();
}

fn BodyId dynamic_body(WorldId world)
{
	BodyDef def = physics::default_body_def();
	def.body_type = BodyType.DYNAMIC;
	return physics::create_body(world, &def);
}

// The body's shapes in the order they were made in (Box3D lists the newest first).
fn ShapeId[] shapes_made_in_order(BodyId body)
{
	CInt count = physics::body_get_shape_count(body);
	ShapeId[] shapes = mem::talloc_array(ShapeId, (usz)count);
	assert(physics::body_get_shapes(body, shapes.ptr, count) == count, "Box3D lists fewer shapes than it counts");
	for (usz i = 0; i < shapes.len / 2; i++)
	{
		ShapeId held = shapes[i];
		shapes[i] = shapes[shapes.len - 1 - i];
		shapes[shapes.len - 1 - i] = held;
	}
	return shapes;
}

// How far the hull's corners are from the box's, the most on any axis.
fn double corners_apart(HullData* hull, mass::Box box)
{
	Aabb bounds = physics::hull_bounds(hull);
	mass::Vec3 low = { bounds.lower_bound.x, bounds.lower_bound.y, bounds.lower_bound.z };
	mass::Vec3 high = { bounds.upper_bound.x, bounds.upper_bound.y, bounds.upper_bound.z };
	double apart;
	for (usz axis = 0; axis < 3; axis++) apart = math::max(apart, math::max(math::abs(low[axis] - box.min[axis]), math::abs(high[axis] - box.max[axis])));
	return apart;
}

// What a box scores for being one a misplacing would show, given the chassis' centre.
alias Score = fn double(Placed, mass::Vec3);

// The index of the box that scores most.
fn usz Expected.most(&self, Score score, mass::Vec3 centre)
{
	usz best;
	double highest = -math::DOUBLE_MAX;
	foreach (i, placed : self.boxes)
	{
		double scored = score(placed, centre);
		if (scored > highest)
		{
			highest = scored;
			best = (usz)i;
		}
	}
	return best;
}

fn double mirrored_moves(Placed placed, mass::Vec3 centre) => placed.mirrored ? math::abs(placed.box.min.x - placed.unmirrored.min.x) : 0.0;

fn double far_from(Placed placed, mass::Vec3 centre) => ((placed.box.min + placed.box.max) * 0.5 - centre).length();

fn double stowed_first(Placed placed, mass::Vec3 centre) => placed.stowed ? 1.0 : 0.0;

fn double off_the_centreline(Placed placed, mass::Vec3 centre) => placed.mirrored || placed.stowed ? 0.0 : math::abs((placed.box.min.x + placed.box.max.x) * 0.5);

fn void the_chassis_holds_742_hulls_at_the_corners_the_sidecars_and_sites_give() @test
{
	@pool()
	{
		Fixture f;
		f.open();
		defer f.close();
		assert((usz)f.expected.boxes.len() == CHASSIS_BOXES, "the test places %d boxes, not the golden's %d", f.expected.boxes.len(), CHASSIS_BOXES);

		WorldId world = support::game_world();
		defer physics::destroy_world(world);
		BodyId body = dynamic_body(world);
		assert(chassis::attach(body, &f.loaded.assembly)!! == CHASSIS_BOXES, "the hand-off attached another number of shapes than the 742 boxes");
		assert((usz)physics::body_get_shape_count(body) == CHASSIS_BOXES, "Box3D counts %d shapes on the chassis", physics::body_get_shape_count(body));
		ShapeId[] shapes = shapes_made_in_order(body);

		// Every box, in the order the chassis weighs them, observed to within 1.2e-7 m.
		foreach (i, placed : f.expected.boxes)
		{
			double apart = corners_apart(physics::shape_get_hull(shapes[i]), placed.box);
			assert(apart <= CORNER_TOLERANCE, "box %d: the hull's corners are %g m from the ones the sidecar and the site give", i, apart);
		}

		// The representatives, each shown to be one a misplacing would move: a mirrored box that a missing mirror would
		// put elsewhere, the stowed spare, the box farthest from the centre and one off the centreline.
		mass::Vec3 centre = f.loaded.assembly.chassis().centre;
		usz mirrored = f.expected.most(&mirrored_moves, centre);
		usz spare = f.expected.most(&stowed_first, centre);
		usz farthest = f.expected.most(&far_from, centre);
		usz off_centre = f.expected.most(&off_the_centreline, centre);
		assert(f.expected.boxes[(sz)mirrored].mirrored && math::abs(
			f.expected.boxes[(sz)mirrored].box.min.x - f.expected.boxes[(sz)mirrored].unmirrored.min.x
		) > MISPLACED_BY, "no mirrored box sits elsewhere than unmirrored");
		assert(f.expected.boxes[(sz)spare].stowed, "the build stows nothing on the chassis");
		foreach (usz index : { mirrored, spare, farthest, off_centre })
		{
			Placed placed = f.expected.boxes[(sz)index];
			HullData* hull = physics::shape_get_hull(shapes[index]);
			assert(corners_apart(hull, placed.box) <= CORNER_TOLERANCE, "the representative box %d is misplaced", index);
		}
		// The mirrored representative's hull is not where the unmirrored placing would put it.
		assert(corners_apart(physics::shape_get_hull(shapes[mirrored]), f.expected.boxes[(sz)mirrored].unmirrored) > MISPLACED_BY, "the mirrored box's hull is where an unmirrored placing puts it");
	};
}

fn mass::Vec3 vec(Vec3 v) => { v.x, v.y, v.z };

// The golden's chassis: mass, centre and the inertia diagonal about the centre.
struct Reference
{
	double mass;
	mass::Vec3 centre;
	mass::Vec3 inertia;
}

fn Reference chassis_golden(Fixture* f)
{
	content::Node* expected = f.golden.partition("chassis");
	return {
		.mass = f.golden.reader.wide(expected, "chassis", "massKg")!!,
		.centre = f.golden.reader.wide_vector(expected, "chassis", "centreOfMass")!!,
		.inertia = f.golden.reader.wide_vector(expected, "chassis", "inertiaDiagonal")!!,
	};
}

// The diagonal of a body's inertia, which the mass data gives about its own centre, taken about the point `to`: the parallel
// axis, adding M (|d|^2 E - d d^T) for d the offset from `to` to the centre.
fn mass::Vec3 moved_inertia(MassData data, mass::Vec3 to)
{
	mass::Vec3 d = vec(data.center) - to;
	double m = data.mass;
	double length_squared = d.dot(d);
	return {
		data.inertia.cx.x + m * (length_squared - d.x * d.x),
		data.inertia.cy.y + m * (length_squared - d.y * d.y),
		data.inertia.cz.z + m * (length_squared - d.z * d.z),
	};
}

fn void the_hulls_alone_weigh_the_golden_mass_about_their_own_centroid_and_turn_as_its_inertia() @test
{
	@pool()
	{
		Fixture f;
		f.open();
		defer f.close();
		Reference golden = chassis_golden(&f);
		WorldId world = support::game_world();
		defer physics::destroy_world(world);
		BodyId chassis_body = dynamic_body(world);
		chassis::add_boxes(chassis_body, &f.loaded.assembly)!!;
		assert(physics::body_get_mass(chassis_body) == 0.0f, "the hulls alone weighed the chassis body: the mass update was on");
		ShapeId[] attached = shapes_made_in_order(chassis_body);
		BodyId body = dynamic_body(world);

		// The hulls the chassis holds, each copied from its shape on the chassis body and not rebuilt from the expected boxes,
		// at the density that spreads its part's mass over the part's boxes by volume, as skelly's rule has it, and each
		// added with the update on: Box3D's own arithmetic weighs them. Densities and the centroid are summed here, from the
		// sidecars and the sites, in doubles.
		assert(attached.len == f.expected.boxes.len(), "the chassis holds %d shapes", attached.len);
		double total;
		mass::Vec3 moment;
		foreach (i, placed : f.expected.boxes)
		{
			Part part = f.expected.parts[(sz)placed.part];
			double density = part.mass / part.volume;
			ShapeDef def = physics::default_shape_def();
			def.density = (float)density;
			def.update_body_mass = true;
			physics::create_hull_shape(body, &def, physics::shape_get_hull(attached[i]));
			double box_mass = density * volume_of(placed.box);
			total += box_mass;
			moment += (placed.box.min + placed.box.max) * 0.5 * box_mass;
		}
		mass::Vec3 centroid = moment / total;
		MassData weighed = physics::body_get_mass_data(body);

		double mass_apart = math::abs(weighed.mass - golden.mass);
		double centre_apart = (vec(weighed.center) - centroid).length();
		mass::Vec3 inertia = moved_inertia(weighed, golden.centre);
		// The golden's centre is skelly's, which a part's boxes need not balance on: the references differ, so the centre is
		// held to the centroid and not to the golden's.
		assert((centroid - golden.centre).length() > vehicle_tests::CENTRE_TOLERANCE, "the box-mass centroid is the golden's centre, so the test holds nothing apart");
		// The densities and volumes summed in doubles are the golden's mass at its own tolerance, so what Box3D's float sum of
		// 742 masses misses by is its rounding and not a box left out or misplaced.
		assert(math::abs(total - golden.mass) < vehicle_tests::MASS_TOLERANCE, "the boxes weigh %g kg in doubles, the golden's chassis %g", total, golden.mass);
		assert(mass_apart < vehicle_tests::MASS_TOLERANCE + golden.mass * F32_MASS_SHARE, "the hulls weigh %g kg, the golden's chassis %g", weighed.mass, golden.mass);
		assert(centre_apart < vehicle_tests::CENTRE_TOLERANCE, "the hulls balance at (%g, %g, %g), not at the box-mass centroid (%g, %g, %g)", weighed.center.x, weighed.center.y, weighed.center.z, centroid.x, centroid.y, centroid.z);
		for (usz axis = 0; axis < 3; axis++)
		{
			assert(math::abs(
				inertia[axis] - golden.inertia[axis]
			) < golden.inertia[axis]
				* vehicle_tests::INERTIA_SHARE, "about axis %d the hulls turn as %g, moved to the golden's centre, and the golden's is %g", axis, inertia[axis], golden.inertia[axis]);
		}
	};
}

fn void the_figures_set_last_read_back_as_given_and_agree_with_the_golden_until_a_shape_replaces_them() @test
{
	@pool()
	{
		Fixture f;
		f.open();
		defer f.close();
		Reference golden = chassis_golden(&f);
		mass::Properties set = f.loaded.assembly.chassis();
		WorldId world = support::game_world();
		defer physics::destroy_world(world);
		BodyId body = dynamic_body(world);
		chassis::attach(body, &f.loaded.assembly)!!;

		// Exactly the floats it was given, rounded from the doubles once, and no product of inertia.
		MassData held = physics::body_get_mass_data(body);
		assert(held.mass == (float)set.mass, "the body reads back %g kg, given %g", held.mass, (float)set.mass);
		assert(held.center.x == (float)set.centre.x && held.center.y == (float)set.centre.y && held.center.z == (float)set.centre.z, "the body reads back a centre it was not given");
		assert(held.inertia.cx.x == (float)set.inertia.x && held.inertia.cy.y == (float)set.inertia.y && held.inertia.cz.z == (float)set.inertia.z, "the body reads back an inertia it was not given");
		assert(held.inertia.cx.y == 0.0f && held.inertia.cx.z == 0.0f && held.inertia.cy.x == 0.0f && held.inertia.cy.z == 0.0f && held.inertia.cz.x == 0.0f
			&& held.inertia.cz.y == 0.0f, "the inertia has products");

		// And those floats are the golden's, within its own tolerances, about the golden's own centre.
		mass::Vec3 inertia = { held.inertia.cx.x, held.inertia.cy.y, held.inertia.cz.z };
		assert(math::abs(held.mass - golden.mass) < vehicle_tests::MASS_TOLERANCE, "the body weighs %g kg, the golden's %g", held.mass, golden.mass);
		assert((vec(held.center) - golden.centre).length() < vehicle_tests::CENTRE_TOLERANCE, "the body's centre is (%g, %g, %g)", held.center.x, held.center.y, held.center.z);
		for (usz axis = 0; axis < 3; axis++)
		{
			assert(math::abs(
				inertia[axis] - golden.inertia[axis]
			) < golden.inertia[axis] * vehicle_tests::INERTIA_SHARE, "about axis %d the body turns as %g, the golden's %g", axis, inertia[axis], golden.inertia[axis]);
		}

		// The control: one shape added with the update on, and the body weighs its shapes instead.
		ShapeDef def = physics::default_shape_def();
		def.update_body_mass = true;
		BoxHull extra = physics::make_box_hull(0.1f, 0.1f, 0.1f);
		physics::create_hull_shape(body, &def, &extra.base);
		MassData replaced = physics::body_get_mass_data(body);
		assert(math::abs(replaced.mass - held.mass) > 1.0f, "the body still weighs %g kg", replaced.mass);
		assert((vec(replaced.center) - vec(held.center)).length() > vehicle_tests::CENTRE_TOLERANCE, "the body still balances at its centre");
		assert(math::abs(replaced.inertia.cx.x - held.inertia.cx.x) > 1.0f, "the body still turns as it did");
	};
}
