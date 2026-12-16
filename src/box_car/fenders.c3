// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The fender probes (the owner's ruling on W's question 2a): a box above each wheel on the box car's chassis that a tyre
// reaches at full bump, so that a wheel which collided with its chassis would show at once. They carry no mass and belong to
// no spec, the tests' own, which the 4x4 will not have. W6 holds that a tyre's sphere overlaps one at full bump and that no
// contact comes of it, which is what proves the joint's wheel-and-chassis filter has work to do (D-L4XFPUD4MV7OZTA5).
module darg::box_car::fenders;

import darg::box_car::maths;
import darg::box_car::spec;
import darg::physics;
import darg::sim::content;
import std::math;

const String[] KEYS = { "source", "half", "x", "height" };

// The most characters of the sentence that says where the figures come from.
const usz MAX_SOURCE = 1000;

struct Fenders
{
	float[<3>] half; // half extents of a probe
	float x; // its distance from the midline
	float height; // its centre's height in the vehicle's frame
}

// Reads the probes' document, false with the reason in `refusal` where it is wrong.
fn bool read(String text, Fenders* fenders, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		if (catch parse(text, fenders, refusal)) return false;
	};
	return true;
}

fn void? parse(String text, Fenders* fenders, content::Refusal* refusal)
{
	content::Reader reader = { .document = "fender_probes.json", .refusal = refusal };
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	reader.text(root, "", "source", MAX_SOURCE)!;
	*fenders = {
		.half = reader.positive_vector(root, "", "half")!,
		.x = reader.positive(root, "", "x")!,
		.height = reader.positive(root, "", "height")!,
	};
}

// The probe above corner `corner`, its centre in the vehicle's frame: over the corner's axle, on its side.
fn float[<3>] Fenders.centre(&self, spec::Spec* spec, sz corner)
{
	float side = spec.wheels[corner].hub.x > 0.0f ? 1.0f : -1.0f;
	return { side * self.x, self.height, spec.wheels[corner].hub.z };
}

// Puts a probe above each wheel on `chassis`, with the chassis's friction and no mass: the chassis's mass was set from the
// golden and must stay.
fn void Fenders.attach(&self, BodyId chassis, spec::Spec* spec)
{
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = spec.chassis_friction;
	shape_def.update_body_mass = false;
	for (sz corner = 0; corner < spec::WHEELS; corner++)
	{
		BoxHull hull = physics::make_offset_box_hull(self.half.x, self.half.y, self.half.z, maths::plain(self.centre(spec, corner)));
		physics::create_hull_shape(chassis, &shape_def, &hull.base);
	}
}

// How far a sphere of `radius` centred at `point` is inside the box of half extents `half` centred at `centre`: positive when
// its surface is, and the centre's depth when the centre is inside.
fn float sphere_depth_in_box(float[<3>] centre, float[<3>] half, float[<3>] point, float radius)
{
	float[<3>] off = { math::abs(point.x - centre.x) - half.x, math::abs(point.y - centre.y) - half.y, math::abs(point.z - centre.z) - half.z };
	float[<3>] outside = { math::max(off.x, 0.0f), math::max(off.y, 0.0f), math::max(off.z, 0.0f) };
	float inside = math::min(math::max(off.x, math::max(off.y, off.z)), 0.0f);
	return radius - (outside.length() + inside);
}

// How far the tyre of corner `corner`, its centre `local` in the chassis's frame, is inside its probe.
fn float Fenders.depth(&self, spec::Spec* spec, sz corner, float[<3>] local) => sphere_depth_in_box(self.centre(spec, corner), self.half, local, spec.tyre_radius);
