// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A content directory of a test's own, for a reload to read: the shipped tuning, look and vehicle tuning, a course of the
// test's texts and the override files it writes. It lies under DARG_OUT in a directory named for the process and the test, so
// two runs, or two checkouts, never share a file, and it is removed when the test closes it.
module darg::tests::content_dir;

import darg::sim::course_read;
import darg::tests::fixtures;
import std::io::file;
import std::io::path;
import std::os::env;
import std::os::posix;

struct Dir
{
	String root;
}

// The shipped documents a drive reads besides the course, copied beside it.
const String[3] SHIPPED = { "tuning.json", "look.json", "vehicle_tuning.json" };

// A directory for the test `tag`, holding the shipped documents and `course`.
fn Dir open(String tag, fixtures::CourseTexts course)
{
	String? out = env::tget_var("DARG_OUT");
	assert(!@catch(out), "DARG_OUT is not set: run the tests through mise");
	Dir dir = { .root = string::format(mem, "%s/reload-tests-%d-%s", out!!, posix::getpid(), tag) };
	assert(!@catch(path::mkdir(dir.root, true)), "cannot make %s", dir.root);
	foreach (name : SHIPPED)
	{
		char[]? shipped = file::load_temp(string::tformat("content/%s", name));
		assert(!@catch(shipped), "cannot read content/%s", name);
		dir.write(name, (String)shipped!!);
	}
	dir.set_course(course);
	return dir;
}

// The text of `course` as the course of the directory, in place of what it held.
fn void Dir.set_course(&self, fixtures::CourseTexts course)
{
	assert(!@catch(path::mkdir(string::tformat("%s/course", self.root), true)), "cannot make %s/course", self.root);
	self.write(string::tformat("course/%s", course_read::ROOT_FILE), course.root);
	foreach (part : course.parts) self.write(string::tformat("course/%s", part.name), part.text);
}

// Writes `text` as `name` under the directory, and returns its path.
fn String Dir.write(&self, String name, String text)
{
	String file = string::tformat("%s/%s", self.root, name);
	assert(!@catch(file::save(file, text)), "cannot write %s", file);
	return file;
}

// Removes the directory and all it holds.
fn void Dir.close(&self)
{
	path::Path? root = path::new(tmem, self.root);
	if (try root) (void)path::rmtree(root);
	free(self.root);
	*self = { };
}
