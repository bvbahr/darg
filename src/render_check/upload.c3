// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The upload's failure path (D-D27DHMNKZT2EEBU4): a reload uploads a whole picture beside the one that is drawn, and a GPU
// that refuses a mesh must leave the renderer as it was. Forced here with a mesh whose buffer is larger than any GL can
// allocate and holds no client memory, which the GL must refuse with an error of its own (GL_OUT_OF_MEMORY); the headless tests
// force the same refusal through a fake GPU (src/tests/fake_gpu.c3). Then the real picture of the shipped course and 4x4 is
// uploaded through the renderer and released, and the renderer holds what it held.
module darg::render_check::upload;

import darg::app::files;
import darg::app::gpu;
import darg::app::picture;
import darg::gl::renderer;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::view::mesh;
import opengl::gl;
import std::io;

// A buffer of this many floats is beyond what any driver can allocate (about 4 EiB).
const usz IMPOSSIBLE_FLOATS = (usz)1 << 60;

// Whether the renderer's refusal of an upload is clean, and the picture of `car` on `proving_ground`, built into it and given
// back, leaves it as it was. False, after saying why on stderr, if not.
fn bool check(renderer::Renderer* renderer, course::Course* proving_ground, files::Car* car, sim::Sim* simulation)
{
	bool passed = true;
	usz held = renderer.live();
	sz length = renderer.meshes.len();

	// A mesh the GL cannot hold is refused, and nothing of it is left.
	mesh::Mesh cube = mesh::unit_cube();
	mesh::Mesh huge = cube;
	// Handed to the GL as a null pointer, which glBufferData takes to mean "allocate, copy nothing", so no client memory is read
	// whatever the driver does; the GL's own rule (GL_OUT_OF_MEMORY: no data store of that size can be made) is the refusal.
	huge.vertices = ((float*)null)[:IMPOSSIBLE_FLOATS];
	usz? refused = renderer.try_upload(&huge);
	if (catch err = refused)
	{
		if (err != renderer::UPLOAD_REFUSED)
		{
			io::eprintfn("render-check: an impossible mesh was refused as %s, not as UPLOAD_REFUSED", err);
			passed = false;
		}
	}
	else
	{
		// Given back, and no more checks: the rest assume the refusal, and would only fail again on what this left.
		io::eprintfn("render-check: a mesh of 2^60 floats was uploaded as mesh %d; the failure path cannot be forced on this driver", refused);
		renderer.release(refused);
		return false;
	}
	if (renderer.live() != held || renderer.meshes.len() != length)
	{
		io::eprintfn("render-check: a refused upload left the renderer with %d meshes of %d, from %d of %d", renderer.live(), renderer.meshes.len(), held, length);
		passed = false;
	}
	// And the renderer still takes meshes and numbers them from where it was.
	usz? next = renderer.try_upload(&cube);
	if (catch err = next)
	{
		io::eprintfn("render-check: the renderer takes no mesh after a refused one: %s", err);
		return false;
	}
	if (next != (usz)length)
	{
		io::eprintfn("render-check: the mesh after a refused one is %d, not %d", next, length);
		passed = false;
	}
	renderer.release(next);
	if (renderer.live() != held || renderer.meshes.len() != length)
	{
		io::eprintfn("render-check: a released mesh left the renderer with %d meshes of %d, from %d of %d", renderer.live(), renderer.meshes.len(), held, length);
		passed = false;
	}

	// The real picture, through the renderer's uploader.
	picture::Uploader uploader = gpu::uploader(renderer);
	picture::Picture shown;
	content::Refusal refusal;
	if (!shown.build(&uploader, proving_ground, &car.driven, simulation, &refusal))
	{
		io::eprintfn("render-check: the picture of the shipped course was refused: %s", refusal.message());
		return false;
	}
	if (renderer.live() != held + shown.uploaded.len)
	{
		io::eprintfn("render-check: the renderer holds %d meshes, not the %d it held and the picture's %d", renderer.live(), held, shown.uploaded.len);
		passed = false;
	}
	shown.free(&uploader);
	if (renderer.live() != held || renderer.meshes.len() != length)
	{
		io::eprintfn("render-check: a freed picture left the renderer with %d meshes of %d, from %d of %d", renderer.live(), renderer.meshes.len(), held, length);
		passed = false;
	}
	if (gl::getError() != gl::GL_NO_ERROR)
	{
		io::eprintfn("render-check: the GL reports an error after the uploads");
		passed = false;
	}
	return passed;
}
