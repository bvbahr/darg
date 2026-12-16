// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the showroom shows of the classic 4x4 from the pinned sources: the parts the mass came from, each placed where its
// boxes are.
module darg::sources_tests::subject_tests;

import darg::model::glb;
import darg::sim::assembly;
import darg::sim::content;
import darg::sim::frame;
import darg::sim::mass;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::sources_tests::support;
import darg::view::mesh;
import darg::view::model_mesh;
import darg::view::subject;
import std::io;
import std::math;

// The collision boxes are the models' own bounds to within an f32's rounding of a position in metres, which is far under
// the voxel grain a looser tolerance would allow.
const float PLACEMENT_TOLERANCE = 0.00001f;

fn void the_showroom_shows_the_parts_the_mass_came_from() @test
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
		subject::Subject shown = subject::of(mem, car);
		defer shown.free(mem);

		// The 71 fittings and the stowed spare, no more: the fluids the release places are not parts.
		usz fittings = (usz)car.fittings.len();
		assert(fittings == 71 && car.stowed.len() == 1, "%d fittings and %d stowed", fittings, car.stowed.len());
		assert(shown.parts.len == fittings + 1, "the showroom shows %d parts", shown.parts.len);
		assert(shown.select(subject::Selection.ALL).len == shown.parts.len);
		assert(shown.select(subject::Selection.NONE).len == 0);
		usz wheels;
		foreach (part : shown.select(subject::Selection.ROAD_WHEELS))
		{
			assert(part.road_wheel);
			wheels++;
		}
		assert(wheels == 4, "%d road wheels are shown", wheels);

		// A fitting is drawn mirrored as the assembly places it mirrored, and the stowed kit never is.
		usz mirrored;
		foreach (i, &fitting : car.fittings)
		{
			assert(shown.parts[i].placement.mirror == fitting.mirror, "%s is mirrored differently", fitting.id.str());
			assert(shown.parts[i].model == fitting.model);
			if (fitting.mirror) mirrored++;
		}
		assert(mirrored > 0, "the 4x4 has no mirrored part, so this proves nothing of them");
		assert(!shown.parts[fittings].placement.mirror && shown.parts[fittings].model == car.stowed[0].model);

		// Each part's model, placed, lies where the part's own boxes are: a mirror, a turn or a seat that the drawing took
		// differently from the weighing would put a part elsewhere. The boxes are voxels of the model, so they bound it to
		// within a grain.
		mesh::Bounds[] bounds = mem::talloc_array(mesh::Bounds, loaded.meshes.len);
		foreach (i, &model : loaded.meshes) bounds[i] = model_mesh::bounds_of(model);
		float worst;
		for (usz i = 0; i < shown.parts.len; i++)
		{
			subject::Part part = shown.parts[i];
			mass::Body body = i < fittings ? car.fittings[(sz)i].body : car.stowed[(sz)(i - fittings)].body;
			frame::Vec3[] corners = subject::corners({ part }, bounds);
			frame::Vec3 low = corners[0];
			frame::Vec3 high = corners[0];
			foreach (corner : corners)
			{
				low = math::min(low, corner);
				high = math::max(high, corner);
			}
			mass::Vec3 box_low = { double::max, double::max, double::max };
			mass::Vec3 box_high = { -double::max, -double::max, -double::max };
			for (usz b = 0; b < body.count; b++)
			{
				mass::Box box = car.boxes[(sz)(body.first + b)];
				box_low = math::min(box_low, box.min);
				box_high = math::max(box_high, box.max);
			}
			for (usz axis = 0; axis < 3; axis++)
			{
				worst = math::max(worst, math::abs(low[axis] - shown.lift * (axis == 1 ? 1.0f : 0.0f) - (float)box_low[axis]));
				worst = math::max(worst, math::abs(high[axis] - shown.lift * (axis == 1 ? 1.0f : 0.0f) - (float)box_high[axis]));
			}
		}
		assert(worst < PLACEMENT_TOLERANCE, "a part's model is %g m from its boxes", worst);

		// The vehicle stands on its lowest road wheel: no road wheel's model reaches below the ground, and the lowest touches it.
		float lowest = float::max;
		foreach (part : shown.select(subject::Selection.ROAD_WHEELS))
		{
			foreach (corner : subject::corners({ part }, bounds)) lowest = math::min(lowest, corner.y);
		}
		assert(math::abs(lowest) < PLACEMENT_TOLERANCE, "the lowest road wheel is at y = %g", lowest);
	};
}
