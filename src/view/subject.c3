// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the showroom shows of an assembled vehicle: the parts the assembly weighed, each a model at the placement the
// assembly gave it, so that the car on the screen is the car whose mass, centre and boxes the simulation will use
// (D-5JO7DWGY6YPT64RZ, D-S67DLKNZNYBBPKGY). That is every fitting, the road wheels among them, and the kit stowed in
// them: the fluids the release also places are not parts and are not drawn. One list serves the upload, the draw and the
// check of what the frame shows. Pure, so it is tested without a window.
module darg::view::subject;

import darg::sim::assembly;
import darg::sim::frame;
import darg::sim::mass;
import darg::sim::pose;
import darg::view::mesh;
import darg::view::transform;
import std::math;
import std::math::quaternion;

// One model at one placement. `model` indexes the assembly's models (and the meshes read for them).
struct Part
{
	usz model;
	transform::Placement placement;
	bool road_wheel;
}

// Which of the parts a frame is drawn with: all of them, only the four road wheels, or none. The last two are for showing
// that the check of a frame refuses what lacks the parts.
enum Selection
{
	ALL,
	ROAD_WHEELS,
	NONE,
}

struct Subject
{
	Part[] parts;
	// How far the vehicle is raised so that its lowest road wheel stands on the ground, y = 0.
	float lift;
	// The middle of the vehicle's boxes, as raised: what the orbit turns about.
	frame::Vec3 centre;
}

// Returns what `of` allocated.
fn void Subject.free(&self, Allocator allocator)
{
	alloc::free(allocator, self.parts.ptr);
	*self = { };
}

// The subject of `assembly`, its parts in `allocator`: the fittings in the blueprint's order, then the stowed kit.
fn Subject of(Allocator allocator, assembly::Assembly* assembly)
{
	float lift = -lowest_wheel(assembly);
	frame::Vec3 raise = { 0.0f, lift, 0.0f };
	Part[] parts = alloc::new_array(allocator, Part, (usz)(assembly.fittings.len() + assembly.stowed.len()));
	usz count;
	foreach (&fitting : assembly.fittings)
	{
		pose::Transform pose = pose::IDENTITY;
		pose.position = narrowed(fitting.at) + raise;
		parts[count++] = { fitting.model, { .pose = pose, .scale = { 1.0f, 1.0f, 1.0f }, .mirror = fitting.mirror }, fitting.spin };
	}
	foreach (&kit : assembly.stowed)
	{
		// Stowed kit is a real thing, never a reflection.
		pose::Transform pose = { .position = narrowed(kit.translation) + raise, .rotation = turn(kit.rotation) };
		parts[count++] = { kit.model, transform::plain(pose, { 1.0f, 1.0f, 1.0f }), false };
	}
	return { .parts = parts, .lift = lift, .centre = middle(assembly.boxes.array_view()) + raise };
}

// The parts `selection` draws, in the temporary allocator.
fn Part[] Subject.select(&self, Selection selection)
{
	Part[] chosen = mem::talloc_array(Part, self.parts.len);
	usz count;
	foreach (part : self.parts)
	{
		if (selection == ALL || (selection == ROAD_WHEELS && part.road_wheel)) chosen[count++] = part;
	}
	return chosen[:count];
}

// The lowest point of any road wheel's boxes, in the vehicle's frame; of every box where it has no road wheel.
fn float lowest_wheel(assembly::Assembly* assembly)
{
	double lowest = math::DOUBLE_MAX;
	mass::Box[] boxes = assembly.boxes.array_view();
	foreach (&fitting : assembly.fittings)
	{
		if (!fitting.spin) continue;
		for (usz i = 0; i < fitting.body.count; i++) lowest = math::min(lowest, boxes[fitting.body.first + i].min.y);
	}
	if (lowest == math::DOUBLE_MAX)
	{
		foreach (box : boxes) lowest = math::min(lowest, box.min.y);
	}
	return (float)lowest;
}

// The middle of `boxes`' extent.
fn frame::Vec3 middle(mass::Box[] boxes)
{
	mass::Vec3 low = { double::max, double::max, double::max };
	mass::Vec3 high = { -double::max, -double::max, -double::max };
	foreach (box : boxes)
	{
		low = math::min(low, box.min);
		high = math::max(high, box.max);
	}
	return narrowed((low + high) * 0.5);
}

fn frame::Vec3 narrowed(mass::Vec3 v) => { (float)v[0], (float)v[1], (float)v[2] };

// The rotation whose matrix has `columns` for its columns (the images of x, y and z), as a unit quaternion: the largest
// of the four components is found first and the rest follow from it, so that none is divided by a number near zero.
fn Quat turn(mass::Vec3[3] columns)
{
	// m(row, column)
	double xx = columns[0][0];
	double yx = columns[0][1];
	double zx = columns[0][2];
	double xy = columns[1][0];
	double yy = columns[1][1];
	double zy = columns[1][2];
	double xz = columns[2][0];
	double yz = columns[2][1];
	double zz = columns[2][2];
	double trace = xx + yy + zz;
	double x;
	double y;
	double z;
	double w;
	if (trace > 0.0)
	{
		double s = math::sqrt(trace + 1.0) * 2.0;
		w = 0.25 * s;
		x = (zy - yz) / s;
		y = (xz - zx) / s;
		z = (yx - xy) / s;
	}
	else if (xx > yy && xx > zz)
	{
		double s = math::sqrt(1.0 + xx - yy - zz) * 2.0;
		w = (zy - yz) / s;
		x = 0.25 * s;
		y = (xy + yx) / s;
		z = (xz + zx) / s;
	}
	else if (yy > zz)
	{
		double s = math::sqrt(1.0 + yy - xx - zz) * 2.0;
		w = (xz - zx) / s;
		x = (xy + yx) / s;
		y = 0.25 * s;
		z = (yz + zy) / s;
	}
	else
	{
		double s = math::sqrt(1.0 + zz - xx - yy) * 2.0;
		w = (yx - xy) / s;
		x = (xz + zx) / s;
		y = (yz + zy) / s;
		z = 0.25 * s;
	}
	return { .v = { (float)x, (float)y, (float)z, (float)w } };
}

// The eight corners of each part's model bounds (`model_bounds[part.model]`) as the part places them, the mirror included,
// in the temporary allocator: what the part can cover of a frame lies within their projection.
fn frame::Vec3[] corners(Part[] parts, mesh::Bounds[] model_bounds)
{
	frame::Vec3[] points = mem::talloc_array(frame::Vec3, parts.len * 8);
	foreach (i, part : parts)
	{
		Matrix4f model = transform::model(part.placement);
		mesh::Bounds bounds = model_bounds[part.model];
		for (usz corner = 0; corner < 8; corner++)
		{
			frame::Vec3 at = {
				(corner & 1) != 0 ? bounds.max.x : bounds.min.x,
				(corner & 2) != 0 ? bounds.max.y : bounds.min.y,
				(corner & 4) != 0 ? bounds.max.z : bounds.min.z,
			};
			points[(usz)i * 8 + corner] = transform::apply(model, at);
		}
	}
	return points;
}
