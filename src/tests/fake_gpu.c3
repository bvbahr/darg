// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A GPU for the tests of a picture and of a reload (src/app/picture.c3): it keeps count of what is uploaded and released,
// refuses an upload on request, and names a mesh it is asked to release twice or never held. The real one is the render
// check's (src/render_check).
module darg::tests::fake_gpu;

import darg::app::picture;
import darg::view::mesh;

faultdef REFUSED;

// More meshes than any picture here uploads.
const usz MAX_MESHES = 8192;

struct Gpu
{
	// Every upload asked for, those refused included.
	usz attempts;
	// The attempt (counted from 1 at the start of the run) that is refused, or 0 for none.
	usz refused_attempt;
	usz uploaded;
	usz released;
	usz live;
	bool[MAX_MESHES] held;
}

// Refuses the `n`th upload from now on (1 the next one), and no other.
fn void Gpu.refuse_the_next(&self, usz n) => self.refused_attempt = self.attempts + n;

fn usz? upload(void* context, mesh::Mesh* mesh)
{
	Gpu* gpu = context;
	gpu.attempts++;
	if (gpu.attempts == gpu.refused_attempt) return REFUSED~;
	assert(mesh.vertices.len > 0 && mesh.indices.len > 0, "an empty mesh was uploaded");
	assert(gpu.uploaded < MAX_MESHES, "the fake GPU holds %d meshes", MAX_MESHES);
	usz id = gpu.uploaded++;
	gpu.held[id] = true;
	gpu.live++;
	return id;
}

fn void release(void* context, usz mesh)
{
	Gpu* gpu = context;
	assert(mesh < gpu.uploaded && gpu.held[mesh], "mesh %d was released and is not held", mesh);
	gpu.held[mesh] = false;
	gpu.live--;
	gpu.released++;
}

fn picture::Uploader Gpu.uploader(&self) => { .context = self, .upload = &upload, .release = &release };
