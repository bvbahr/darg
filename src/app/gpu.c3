// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The renderer as a picture's uploader (picture.c3): meshes go to the GPU through the renderer, and come back off it.
module darg::app::gpu;

import darg::app::picture;
import darg::gl::renderer;
import darg::view::mesh;

fn usz? upload(void* context, mesh::Mesh* mesh) => ((renderer::Renderer*)context).try_upload(mesh);

fn void release(void* context, usz mesh) => ((renderer::Renderer*)context).release(mesh);

// The uploader that sends meshes to `renderer`.
fn picture::Uploader uploader(renderer::Renderer* renderer) => { .context = renderer, .upload = &upload, .release = &release };
