// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the window shows of a drive: the course's drawing and the 4x4's meshes, with the renderer's mesh of every one. It is
// built from the course and the car of one simulation and is that simulation's picture (D-NMXYRBUR76OZSFEW), so a reload
// builds a new one beside the shown one and swaps it in only once it has succeeded, and a build that fails at any stage, an
// upload's included, gives back what it uploaded and leaves nothing behind. The renderer is behind an `Uploader`, so that
// the stages are held without a window.
module darg::app::picture;

import darg::model::glb;
import darg::sim::content;
import darg::sim::course;
import darg::sim::pose;
import darg::sim::rig;
import darg::sim::sim;
import darg::sources::vehicle_source;
import darg::view::car_drawing;
import darg::view::course_drawing;
import darg::view::mesh;
import darg::view::model_mesh;
import darg::view::scene;
import darg::view::subject;

// How a mesh reaches the GPU and leaves it again.
alias Upload = fn usz?(void* context, mesh::Mesh* mesh);
alias Release = fn void(void* context, usz mesh);

struct Uploader
{
	void* context;
	Upload upload;
	Release release;
}

struct Picture
{
	course_drawing::Drawing drawing;
	// The renderer's mesh of every upload, the course's parts first and then every primitive of every model.
	usz[] uploaded;
	// The first of `uploaded` that is a part's, in the drawing's order: a slice of it.
	usz[] part_meshes;
	// For each model of the car, the renderer's mesh of its first primitive, the rest following it.
	usz[] first_primitive;
	subject::Subject subject;
	car_drawing::Mounted[] mounted;
	// The car's models, which are the car's, not the picture's.
	glb::Model[] models;
}

// Builds the picture of `course` and of `driven`, the 4x4 of `sim` (whose rig places the parts), into `self`, which must be
// empty, and uploads it. False, with the reason in `refusal`, if the course cannot be drawn or a mesh cannot be uploaded;
// `self` is then empty, whatever was uploaded is released and nothing is left allocated. The car must outlive the picture.
fn bool Picture.build(&self, Uploader* uploader, course::Course* course, vehicle_source::Driven* driven, sim::Sim* sim, content::Refusal* refusal)
{
	course_drawing::Drawing drawing;
	if (!course_drawing::build(course, &drawing, refusal)) return false;
	glb::Model[] models = driven.loaded.meshes;
	sz total = drawing.parts.len();
	foreach (&model : models) total += (sz)model.primitives.len;
	usz[] uploaded = mem::new_array(usz, total);
	usz[] first_primitive = mem::new_array(usz, (sz)models.len);
	usz count;
	foreach (&part : drawing.parts)
	{
		mesh::Mesh mesh = part.triangles.mesh();
		usz? id = uploader.upload(uploader.context, &mesh);
		if (catch id) return refuse_upload(uploader, "the course", &drawing, uploaded, count, first_primitive, refusal);
		uploaded[count++] = id;
	}
	foreach (i, &model : models)
	{
		foreach (j, &primitive : model.primitives)
		{
			usz? id = upload_primitive(uploader, primitive);
			if (catch id) return refuse_upload(uploader, "the 4x4", &drawing, uploaded, count, first_primitive, refusal);
			if (j == 0) first_primitive[i] = id;
			uploaded[count++] = id;
		}
	}
	subject::Subject subject = subject::of(mem, &driven.loaded.assembly);
	*self = {
		.drawing = drawing,
		.uploaded = uploaded,
		.part_meshes = uploaded[:drawing.parts.len()],
		.first_primitive = first_primitive,
		.subject = subject,
		.mounted = car_drawing::mounted(mem, &subject, &sim.car.rig),
		.models = models,
	};
	return true;
}

fn usz? upload_primitive(Uploader* uploader, glb::Primitive* primitive)
{
	@pool()
	{
		mesh::Mesh mesh = model_mesh::of(primitive);
		return uploader.upload(uploader.context, &mesh);
	};
}

// Gives back the first `count` of `uploaded`, last first, and what the build allocated, and says what could not be uploaded.
fn bool refuse_upload(Uploader* uploader, String what, course_drawing::Drawing* drawing, usz[] uploaded, usz count, usz[] first_primitive, content::Refusal* refusal)
{
	for (usz i = count; i > 0; i--) uploader.release(uploader.context, uploaded[i - 1]);
	free(uploaded);
	free(first_primitive);
	drawing.free();
	(void)refusal.refuse("picture: the GPU refused a mesh of %s", what);
	return false;
}

// Releases every mesh the picture uploaded, and frees it. The picture is empty afterwards.
fn void Picture.free(&self, Uploader* uploader)
{
	for (usz i = self.uploaded.len; i > 0; i--) uploader.release(uploader.context, self.uploaded[i - 1]);
	free(self.uploaded);
	free(self.first_primitive);
	free(self.mounted.ptr);
	self.subject.free(mem);
	self.drawing.free();
	*self = { };
}

// The frame's draws, in the temporary allocator: the course's parts and then the 4x4's, each piece of it at the pose of the
// body that carries it, `alpha` of the way between the simulation's last two steps; the course's alone without the car.
fn scene::Draw[] Picture.draws(&self, sim::Sim* sim, float alpha, bool with_car = true)
{
	scene::Draw[] course = self.drawing.draws(sim, alpha, self.part_meshes);
	if (!with_car) return course;
	pose::Transform[rig::CORNERS] wheels;
	foreach (i, &wheel : sim.wheels) wheels[i] = wheel.between(alpha);
	scene::Draw[] car = car_drawing::draws(self.mounted, self.models, self.first_primitive, sim.body.between(alpha), wheels);
	scene::Draw[] draws = mem::talloc_array(scene::Draw, course.len + car.len);
	draws[:course.len] = course[..];
	draws[course.len:car.len] = car[..];
	return draws;
}
