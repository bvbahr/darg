// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The chassis body's collision and mass, handed to Box3D from the assembly's chassis partition (the build less its four
// road wheels, the stowed kit included). Box3D recomputes a body's mass from its shapes whenever a shape is added with the
// update on, and skelly's centre is not the shapes' centroid, so each box is added with the update off and the assembly's
// own figures are set last (L-6JJLEMEGT4QHZDLX). The simulation reads no file: the assembly is given whole.
module darg::sim::chassis;

import darg::physics;
import darg::sim::assembly;
import darg::sim::mass;
import std::collections::list;

faultdef SHAPE_REFUSED;

// The assembly's chassis boxes as offset box hulls on `body`, in the order the assembly weighs them, each with the mass
// update off, and then the chassis' mass, centre and inertia as `mass_data` gives them. `shape_def` is what every shape is
// made from, its mass update forced off; null for Box3D's defaults. The body is a dynamic one the caller made, and the
// shapes are the caller's to destroy with it. Gives how many shapes it attached, or SHAPE_REFUSED, with no mass set, when
// Box3D makes none for a box: when the world is locked (inside one of its callbacks) or holds its most shapes, 4194304,
// with no freed id to reuse.
fn usz? attach(BodyId body, assembly::Assembly* car, ShapeDef* shape_def = null)
{
	usz count = add_boxes(body, car, shape_def)!;
	set_mass(body, car);
	return count;
}

// `attach`'s first half: the hulls alone, which leave the body's mass data as it was. The mass is set after them
// (`set_mass`) because setting it takes the body's extents, which sleep and continuous collision use, from the shapes the
// body holds then, and a shape added with the update off does not refresh them.
fn usz? add_boxes(BodyId body, assembly::Assembly* car, ShapeDef* shape_def = null)
{
	ShapeDef def = shape_def ? *shape_def : physics::default_shape_def();
	def.update_body_mass = false;
	usz count;
	@pool()
	{
		foreach (box : boxes(car))
		{
			BoxHull hull = box_hull(box);
			ShapeId shape = physics::create_hull_shape(body, &def, &hull.base);
			if (shape.index1 == 0) return SHAPE_REFUSED~;
			count++;
		}
	};
	return count;
}

// The boxes `add_boxes` attaches, in the order it does, in the temporary allocator: what a query of the car's volume is made of.
fn mass::Box[] boxes(assembly::Assembly* car)
{
	List{mass::Body} bodies;
	bodies.tinit();
	car.collect(false, &bodies);
	List{mass::Box} chosen;
	chosen.tinit();
	foreach (part : bodies)
	{
		for (usz i = 0; i < part.count; i++) chosen.push(car.boxes[(sz)(part.first + i)]);
	}
	return chosen.array_view();
}

// `attach`'s second half: the chassis' own figures as the body's mass data, replacing whatever the shapes gave it.
fn void set_mass(BodyId body, assembly::Assembly* car)
{
	physics::body_set_mass_data(body, mass_data(car.chassis()));
}

// The box as Box3D holds one: half extents about the box's centre, rounded to floats once.
fn BoxHull box_hull(mass::Box box)
{
	mass::Vec3 half = (box.max - box.min) * 0.5;
	mass::Vec3 centre = (box.min + box.max) * 0.5;
	return physics::make_offset_box_hull((float)half.x, (float)half.y, (float)half.z, { (float)centre.x, (float)centre.y, (float)centre.z });
}

// What a body's mass, centre and diagonal inertia are for Box3D, rounded to floats once.
fn MassData mass_data(mass::Properties properties)
{
	return {
		.mass = (float)properties.mass,
		.center = { (float)properties.centre.x, (float)properties.centre.y, (float)properties.centre.z },
		.inertia = {
			.cx = { (float)properties.inertia.x, 0.0f, 0.0f },
			.cy = { 0.0f, (float)properties.inertia.y, 0.0f },
			.cz = { 0.0f, 0.0f, (float)properties.inertia.z },
		},
	};
}
