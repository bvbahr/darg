// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The reload (D-D27DHMNKZT2EEBU4): the drive's tuning, car, simulation and picture built again from the files, beside the
// running ones, and swapped in only once every stage has succeeded. The stages run in an order in which each can be refused
// on its own: the tuning and its override read and checked whole, the vehicle assembled from the sources, the simulation
// built (a start the 4x4 does not fit is refused here), and the picture drawn and uploaded. A refusal at any stage frees what
// the stages before it built and leaves the running drive, and what the window shows of it, exactly as they were, so a
// reload never shows a picture that disagrees with what is simulated.
module darg::app::reload;

import darg::app::files;
import darg::app::picture;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;

// What a drive is made of, which a reload replaces whole. The picture borrows the car's models and the simulation's rig is
// its own, so the four are swapped together. The course is the drive's too, but a reload leaves it as it was read.
struct Drive
{
	tuning::Tuning tuning;
	files::Car car;
	sim::Sim sim;
	picture::Picture picture;
}

// Builds the drive of `directory`'s content (the tuning with `override_path` laid over it, unless that is empty) on `course`
// into `next`, which must be empty, and its picture through `uploader`. False, with the reason in `refusal`, if any stage is
// refused; `next` is then empty and nothing is left allocated or uploaded.
fn bool build(Drive* next, String directory, String override_path, course::Course* course, picture::Uploader* uploader, content::Refusal* refusal)
{
	*next = { };
	if (!files::read_tuning(directory, override_path, &next.tuning, refusal)) return false;
	if (!files::load_car(directory, &next.tuning, mem, &next.car, refusal)) return false;
	sim::CarSource source = next.car.source();
	if (!sim::create(&next.tuning, course, &source, &next.sim, refusal))
	{
		next.car.free(mem);
		*next = { };
		return false;
	}
	if (!next.picture.build(uploader, course, &next.car.driven, &next.sim, refusal))
	{
		next.sim.destroy();
		next.car.free(mem);
		*next = { };
		return false;
	}
	return true;
}

// Lets the running drive go, the picture first (it borrows the car's models), and puts `next`, which a build made, in its
// place; `next` is empty afterwards.
fn void Drive.replace(&self, Drive* next, picture::Uploader* uploader)
{
	self.picture.free(uploader);
	self.sim.destroy();
	self.car.free(mem);
	*self = *next;
	*next = { };
}

// Rebuilds `drive` from the files as `build` does, and replaces it by the result. False, with the reason in `refusal`, leaves
// `drive` untouched.
fn bool reload(Drive* drive, String directory, String override_path, course::Course* course, picture::Uploader* uploader, content::Refusal* refusal)
{
	Drive next;
	if (!build(&next, directory, override_path, course, uploader, refusal)) return false;
	drive.replace(&next, uploader);
	return true;
}
