// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the game draws of the 4x4: the parts the showroom shows (view/subject.c3), each carried by the body that carries it in
// the world. A part is the chassis's or a wheel's: a road wheel's fitting and nothing else rides its wheel's body, which turns
// with the tyre and steers with it, and every other part, the kit stowed in the car among them, rides the chassis. So what
// is drawn is what the world collides, each piece at the pose its own body has, interpolated between steps as every body is.
// Pure, so it is tested without a window.
module darg::view::car_drawing;

import darg::model::glb;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::rig;
import darg::view::model_mesh;
import darg::view::scene;
import darg::view::subject;
import darg::view::transform;

// A part, with where it is in the frame of the body that carries it.
struct Mounted
{
	usz model;
	// The part's place in its body's frame, which is the vehicle's frame for the chassis and the wheel's own for a wheel
	// (the wheel's body is at its hub, which is the wheel's site).
	transform::Placement local;
	// The corner of the rig whose wheel carries it, or CHASSIS.
	int carrier;
}

const int CHASSIS = -1;

// The parts of `subject`, as the world carries them, in `allocator`. The subject raises the vehicle to stand on y = 0 for the
// showroom (`lift`), which the world does not: its frame's origin is where the chassis's body is.
fn Mounted[] mounted(Allocator allocator, subject::Subject* subject, rig::Rig* rig)
{
	Mounted[] parts = alloc::new_array(allocator, Mounted, subject.parts.len);
	foreach (i, part : subject.parts)
	{
		transform::Placement local = part.placement;
		local.pose.position.y -= subject.lift;
		int carrier = CHASSIS;
		foreach (corner, &c : rig.corners)
		{
			if ((usz)c.fitting != (usz)i) continue;
			carrier = (int)corner;
			local.pose.position -= c.wheel.site;
		}
		parts[i] = { part.model, local, carrier };
	}
	return parts;
}

// Where `part` is in the world, its chassis at `chassis` and its wheels at `wheels`, in the rig's corner order.
fn transform::Placement placed(Mounted* part, pose::Transform chassis, pose::Transform[rig::CORNERS] wheels)
{
	pose::Transform body = part.carrier == CHASSIS ? chassis : wheels[part.carrier];
	transform::Placement world = part.local;
	world.pose.position = body.position + body.rotation.rotate_vec3(part.local.pose.position);
	world.pose.rotation = body.rotation * part.local.pose.rotation;
	return world;
}

// The draws of every primitive of every part, in the temporary allocator: `first_primitive[model]` is the renderer's mesh of
// the model's first primitive, the rest following it.
fn scene::Draw[] draws(Mounted[] parts, glb::Model[] models, usz[] first_primitive, pose::Transform chassis, pose::Transform[rig::CORNERS] wheels)
{
	sz count;
	foreach (part : parts) count += models[part.model].primitives.len;
	scene::Draw[] all = mem::talloc_array(scene::Draw, count);
	usz at;
	foreach (&part : parts)
	{
		transform::Placement world = placed(part, chassis, wheels);
		glb::Model* model = &models[part.model];
		foreach (j, &primitive : model.primitives)
		{
			all[at++] = {
				.mesh = first_primitive[part.model] + (usz)j,
				.placement = world,
				.colour = model_mesh::colour_of(primitive),
				.blend = primitive.material.blend,
			};
		}
	}
	return all;
}
