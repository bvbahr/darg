// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Draws the render contract's screen-space layer (src/view/screen.c3) over a finished frame: window pixels in, no depth, each
// run of triangles within its own clip rectangle, the colours as authored on the screen. The window's framebuffer is sRGB and
// encodes what the scene writes in linear light; a screen colour is already what the screen shows, so the encode is off while
// the layer is drawn and on again after it. It is the last thing a frame draws, and the window's own frame loop the only place
// that does. Nothing here reaches the simulation.
module darg::gl::screen_layer;

import darg::gl::renderer;
import darg::view::screen;
import opengl::gl;

const VERTEX_SHADER = `#version 330 core
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
layout(location = 2) in vec4 aColor;
uniform vec2 uWindow;
out vec2 vUv;
out vec4 vColor;
void main()
{
	vUv = aUv;
	vColor = aColor;
	gl_Position = vec4(aPos.x / uWindow.x * 2.0 - 1.0, 1.0 - aPos.y / uWindow.y * 2.0, 0.0, 1.0);
}
`;

const FRAGMENT_SHADER = `#version 330 core
in vec2 vUv;
in vec4 vColor;
uniform sampler2D uImage;
out vec4 fragColor;
void main()
{
	fragColor = vColor * texture(uImage, vUv);
}
`;

const int BYTES_PER_INDEX = 2;

struct ScreenLayer
{
	uint program;
	int u_window;
	int u_image;
	uint vao;
	uint vbo;
	uint ebo;
	uint texture;
	// The pixels the texture holds, by where they are and how many: a layer made again from the same panel names the same
	// image, which is then not uploaded again.
	char* uploaded;
	usz uploaded_bytes;
}

// Builds what a layer draws with. GL must be loaded (`Context.open`).
fn void? ScreenLayer.init(&self)
{
	*self = { };
	uint vertex = renderer::compile(gl::GL_VERTEX_SHADER, VERTEX_SHADER)!;
	uint fragment = renderer::compile(gl::GL_FRAGMENT_SHADER, FRAGMENT_SHADER)!;
	self.program = gl::createProgram();
	gl::attachShader(self.program, vertex);
	gl::attachShader(self.program, fragment);
	gl::linkProgram(self.program);
	int linked;
	gl::getProgramiv(self.program, gl::GL_LINK_STATUS, &linked);
	if (!linked) return renderer::PROGRAM_REFUSED~;
	self.u_window = gl::getUniformLocation(self.program, "uWindow");
	self.u_image = gl::getUniformLocation(self.program, "uImage");

	uint[1] vao, vbo, ebo, texture;
	gl::genVertexArrays(1, &vao);
	gl::genBuffers(1, &vbo);
	gl::genBuffers(1, &ebo);
	gl::genTextures(1, &texture);
	self.vao = vao[0];
	self.vbo = vbo[0];
	self.ebo = ebo[0];
	self.texture = texture[0];
	gl::bindVertexArray(self.vao);
	gl::bindBuffer(gl::GL_ARRAY_BUFFER, self.vbo);
	gl::bindBuffer(gl::GL_ELEMENT_ARRAY_BUFFER, self.ebo);
	int stride = (int)screen::Vertex::size;
	gl::vertexAttribPointer(0, 2, gl::GL_FLOAT, 0, stride, (void*)0);
	gl::enableVertexAttribArray(0);
	gl::vertexAttribPointer(1, 2, gl::GL_FLOAT, 0, stride, (void*)(uptr)8);
	gl::enableVertexAttribArray(1);
	gl::vertexAttribPointer(2, 4, gl::GL_UNSIGNED_BYTE, 1, stride, (void*)(uptr)16);
	gl::enableVertexAttribArray(2);
}

// Draws `layer` over what the window shows, `width` by `height` pixels. The state the scene draws in is as it was after.
fn void ScreenLayer.draw(&self, screen::Layer* layer, int width, int height)
{
	if (layer.runs.len == 0) return;
	if (self.uploaded != layer.image.pixels.ptr || self.uploaded_bytes != layer.image.pixels.len) self.upload(&layer.image);
	gl::disable(gl::GL_DEPTH_TEST);
	gl::disable(gl::GL_CULL_FACE);
	gl::disable(gl::GL_FRAMEBUFFER_SRGB);
	gl::enable(gl::GL_BLEND);
	gl::enable(gl::GL_SCISSOR_TEST);
	gl::viewport(0, 0, width, height);
	gl::useProgram(self.program);
	gl::uniform2f(self.u_window, (float)width, (float)height);
	gl::activeTexture(gl::GL_TEXTURE0);
	gl::bindTexture(gl::GL_TEXTURE_2D, self.texture);
	gl::uniform1i(self.u_image, 0);
	gl::bindVertexArray(self.vao);
	gl::bindBuffer(gl::GL_ARRAY_BUFFER, self.vbo);
	gl::bufferData(gl::GL_ARRAY_BUFFER, (sz)(layer.vertices.len * screen::Vertex::size), layer.vertices.ptr, gl::GL_STREAM_DRAW);
	gl::bindBuffer(gl::GL_ELEMENT_ARRAY_BUFFER, self.ebo);
	gl::bufferData(gl::GL_ELEMENT_ARRAY_BUFFER, (sz)(layer.indices.len * BYTES_PER_INDEX), layer.indices.ptr, gl::GL_STREAM_DRAW);
	usz first;
	foreach (run : layer.runs)
	{
		// GL's origin is the window's bottom left and the layer's its top left.
		gl::scissor(run.x, height - (run.y + run.height), run.width, run.height);
		gl::drawElements(gl::GL_TRIANGLES, (int)run.elements, gl::GL_UNSIGNED_SHORT, (void*)(uptr)(first * BYTES_PER_INDEX));
		first += run.elements;
	}
	gl::disable(gl::GL_SCISSOR_TEST);
	gl::disable(gl::GL_BLEND);
	gl::enable(gl::GL_CULL_FACE);
	gl::enable(gl::GL_DEPTH_TEST);
	gl::enable(gl::GL_FRAMEBUFFER_SRGB);
}

fn void ScreenLayer.upload(&self, screen::Image* image)
{
	gl::bindTexture(gl::GL_TEXTURE_2D, self.texture);
	gl::pixelStorei(gl::GL_UNPACK_ALIGNMENT, 1);
	gl::texParameteri(gl::GL_TEXTURE_2D, gl::GL_TEXTURE_MIN_FILTER, gl::GL_NEAREST);
	gl::texParameteri(gl::GL_TEXTURE_2D, gl::GL_TEXTURE_MAG_FILTER, gl::GL_NEAREST);
	gl::texParameteri(gl::GL_TEXTURE_2D, gl::GL_TEXTURE_WRAP_S, gl::GL_CLAMP_TO_EDGE);
	gl::texParameteri(gl::GL_TEXTURE_2D, gl::GL_TEXTURE_WRAP_T, gl::GL_CLAMP_TO_EDGE);
	gl::texImage2D(gl::GL_TEXTURE_2D, 0, (int)gl::GL_RGBA8, image.width, image.height, 0, gl::GL_RGBA, gl::GL_UNSIGNED_BYTE, image.pixels.ptr);
	self.uploaded = image.pixels.ptr;
	self.uploaded_bytes = image.pixels.len;
}

// Deletes what the layer made on the GPU. Safe on one whose `init` failed.
fn void ScreenLayer.free(&self)
{
	if (self.program == 0) return;
	uint[1] vao = { self.vao };
	uint[1] vbo = { self.vbo };
	uint[1] ebo = { self.ebo };
	uint[1] texture = { self.texture };
	gl::deleteVertexArrays(1, &vao);
	gl::deleteBuffers(1, &vbo);
	gl::deleteBuffers(1, &ebo);
	gl::deleteTextures(1, &texture);
	gl::deleteProgram(self.program);
	*self = { };
}
