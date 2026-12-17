// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The reload (D-D27DHMNKZT2EEBU4): every document the drive is made of, read again, and the drive built from them beside the
// running one, swapped in only once every stage has succeeded. The stages run in an order in which each can be refused on its
// own: the tuning and its override, the look and the course read and checked whole, the vehicle assembled from the sources,
// the simulation built (a start the 4x4 does not fit is refused here), and the picture drawn and uploaded. A refusal at any
// stage frees what the stages before it built and leaves the running drive, and what the window shows of it, exactly as they
// were, so a reload never shows a picture that disagrees with what is simulated.
module darg::app::reload;

import darg::app::files;
import darg::app::picture;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;
import darg::view::identity;
import darg::view::look;
import darg::view::overlay;

// What a drive is made of, which a reload replaces whole. The picture borrows the car's models and the simulation's rig is
// its own, so they are swapped together, with the tuning, the look and the course they were made from.
struct Drive
{
	tuning::Tuning tuning;
	// The tuning in force as JSON, and the path of the override it was read with (empty for none): what the drive's identity
	// says of it. Both are the drive's own, so a refused reload, which leaves the drive, leaves them.
	String tuning_json;
	String tuning_override;
	look::Look look;
	course::Course course;
	files::Car car;
	sim::Sim sim;
	picture::Picture picture;
}

// The identity of the drive, as one block (src/view/build.c3): the build `build`, the override and start it was made with and
// the tuning in force.
fn String Drive.identity_block(&self, identity::Build* build)
{
	return identity::block(build, self.tuning_override, self.sim.tuning.vehicle.start.str(), self.tuning_json);
}

// What the game says of a reload: `said` is the line the overlay shows, and `printed` what goes to stderr, which is the same
// line and, for a reload taken, the identity of the drive it made. A reload refused prints only the refusal, and the drive
// whose identity it leaves is not asked.
struct Announcement
{
	String said;
	String printed;
}

// The announcement of a reload of `drive` that was taken (`taken`) or refused with `refusal`, in the temporary allocator.
fn Announcement announce(Drive* drive, identity::Build* build, bool taken, content::Refusal* refusal)
{
	if (!taken)
	{
		String said = overlay::refused(refusal.message());
		return { .said = said, .printed = said };
	}
	String said = overlay::reloaded(drive.sim.tuning.vehicle.start.str());
	return { .said = said, .printed = string::tformat("%s\n%s", said, drive.identity_block(build)) };
}

// Reads the documents of `directory`'s content (the tuning with `override_path` laid over it, unless that is empty) and builds
// the car and the simulation from them into `next`, which must be empty: every stage of a drive but its picture, which needs a
// GPU and which `Drive.draw` makes. False, with the reason in `refusal`, if any stage is refused; `next` is then empty and
// nothing is left allocated.
fn bool stage(Drive* next, String directory, String override_path, content::Refusal* refusal)
{
	*next = { };
	if (stage_documents(next, directory, override_path, refusal)) return true;
	free(next.tuning_json.ptr);
	free(next.tuning_override.ptr);
	*next = { };
	return false;
}

// The stages of `stage`, which leaves what the failed ones left allocated but the identity's two strings for it to free.
fn bool stage_documents(Drive* next, String directory, String override_path, content::Refusal* refusal)
{
	if (!files::read_tuning(directory, override_path, mem, &next.tuning, &next.tuning_json, refusal)) return false;
	if (override_path.len > 0) next.tuning_override = override_path.copy(mem);
	if (!files::read_look(directory, &next.look, refusal)) return false;
	if (!files::read_course_of(directory, &next.course, refusal))
	{
		next.course.free();
		return false;
	}
	if (!files::load_car(directory, &next.tuning, mem, &next.car, refusal))
	{
		next.course.free();
		return false;
	}
	sim::CarSource source = next.car.source();
	if (!sim::create(&next.tuning, &next.course, &source, &next.sim, refusal))
	{
		next.car.free(mem);
		next.course.free();
		return false;
	}
	return true;
}

// Draws and uploads the picture of the staged drive through `uploader`. False, with the reason in `refusal`, if the course
// cannot be drawn or a mesh cannot be uploaded; the drive is then as it was, its picture empty, and whatever was uploaded
// is released.
fn bool Drive.draw(&self, picture::Uploader* uploader, content::Refusal* refusal)
{
	return self.picture.build(uploader, &self.course, &self.car.driven, &self.sim, refusal);
}

// Lets what `self` holds go, the picture first (it borrows the car's models), and leaves it empty.
fn void Drive.free(&self, picture::Uploader* uploader)
{
	self.picture.free(uploader);
	self.free_staged();
}

// Lets go what `stage` built, a drive that has no picture.
fn void Drive.free_staged(&self)
{
	self.sim.destroy();
	self.car.free(mem);
	self.course.free();
	free(self.tuning_json.ptr);
	free(self.tuning_override.ptr);
	*self = { };
}

// The whole drive of `directory`'s content, picture included, into `next`, which must be empty. False, with the reason in
// `refusal`, if any stage is refused; `next` is then empty and nothing is left allocated or uploaded.
fn bool build(Drive* next, String directory, String override_path, picture::Uploader* uploader, content::Refusal* refusal)
{
	if (!stage(next, directory, override_path, refusal)) return false;
	if (!next.draw(uploader, refusal))
	{
		next.free_staged();
		return false;
	}
	return true;
}

// Lets the running drive go and puts `next`, which a build made, in its place; `next` is empty afterwards.
fn void Drive.replace(&self, Drive* next, picture::Uploader* uploader)
{
	self.free(uploader);
	*self = *next;
	*next = { };
}

// Rebuilds `drive` from the files as `build` does, and replaces it by the result. False, with the reason in `refusal`, leaves
// `drive` untouched.
fn bool reload(Drive* drive, String directory, String override_path, picture::Uploader* uploader, content::Refusal* refusal)
{
	Drive next;
	if (!stage(&next, directory, override_path, refusal)) return false;
	// The overlay's font is baked once, at start, at the size the running look gives; a reload that changes the size would
	// draw the old font in the new rows.
	float asked = next.look.overlay.font_pixels;
	if (asked != drive.look.overlay.font_pixels)
	{
		next.free_staged();
		(void)refusal.refuse("look: overlay.font_pixels is %g and was %g when the game started: the font is baked at start, so a change of it needs a restart", asked, drive.look.overlay.font_pixels);
		return false;
	}
	if (!next.draw(uploader, refusal))
	{
		next.free_staged();
		return false;
	}
	drive.replace(&next, uploader);
	return true;
}
