// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The shipped course as the game has it for a check to draw: built into a simulation, its drawing made and every part uploaded
// to the renderer once.
module darg::render_check::world;

import darg::gl::renderer;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;
import darg::view::course_drawing;
import darg::view::mesh;
import darg::view::scene;
import std::io;

struct World
{
	sim::Sim simulation;
	course_drawing::Drawing drawing;
	usz[] ids; // the renderer's mesh of each part of the drawing
}

// Builds `proving_ground` under `tuning`, the 4x4 of `car` standing on it, and uploads the course's drawing to `renderer`
// (the 4x4 is no part of what a check draws); false, after saying why on stderr, if the course is refused. The course and
// the car outlive the world.
fn bool World.open(&self, renderer::Renderer* renderer, tuning::Tuning* tuning, course::Course* proving_ground, sim::CarSource* car)
{
	content::Refusal refusal;
	if (!sim::create(tuning, proving_ground, car, &self.simulation, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return false;
	}
	if (!course_drawing::build(proving_ground, &self.drawing, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		self.simulation.destroy();
		return false;
	}
	self.ids = mem::new_array(usz, self.drawing.parts.len());
	foreach (i, &part : self.drawing.parts)
	{
		mesh::Mesh uploaded = part.triangles.mesh();
		self.ids[i] = renderer.upload(&uploaded);
	}
	return true;
}

fn void World.close(&self)
{
	free(self.ids);
	self.drawing.free();
	self.simulation.destroy();
}

// Where the course's prop `index` is among the drawing's parts, and so among its draws.
fn usz World.prop_slot(&self, usz index)
{
	foreach (slot, &part : self.drawing.parts)
	{
		if (part.follows == course_drawing::Follows.PROP && part.index == (sz)index) return (usz)slot;
	}
	unreachable("the course has no prop %d", index);
}

// The part of the drawing that is the course's prop `index`.
fn course_drawing::Part* World.prop_part(&self, usz index) => &self.drawing.parts[(sz)self.prop_slot(index)];

// The frame's draws at `alpha` of the way between the simulation's last two steps, without the part `left_out` if it is one,
// in the temporary allocator.
fn scene::Draw[] World.draws(&self, float alpha, course_drawing::Part* left_out = null)
{
	scene::Draw[] all = self.drawing.draws(&self.simulation, alpha, self.ids);
	if (!left_out) return all;
	scene::Draw[] kept = mem::talloc_array(scene::Draw, all.len - 1);
	usz count;
	foreach (i, &part : self.drawing.parts)
	{
		if (part != left_out) kept[count++] = all[i];
	}
	return kept;
}
