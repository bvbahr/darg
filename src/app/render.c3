// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Draws the scene with OpenGL: a lit stand-in cube on a gridded ground, seen through the follow camera. The scene is
// a list of lit unit cubes each drawn with a model matrix (view/transform.c3), so the vehicle's parts and the course
// come to the same contract. Nothing here reaches the simulation.
module darg::app::render;

import darg::sim::frame;
import darg::sim::pose;
import darg::view::camera;
import darg::view::look;
import darg::view::transform;
import opengl::gl;
import sdl3;
import std::io;
import std::math;

// The stand-in's own colours and sizes, until the vehicle and the course bring theirs (the look holds the light and the
// grid, which are the world's).
const frame::Vec3 BODY_COLOR = { 0.85f, 0.35f, 0.2f };
const frame::Vec3 GROUND_COLOR = { 0.35f, 0.55f, 0.35f };
const frame::Vec3 BODY_SIZE = { 1.0f, 1.0f, 1.0f };
const frame::Vec3 GROUND_SIZE = { 400.0f, 0.1f, 400.0f };
const float GROUND_TOP = 0.0f;

// Position xyz, normal xyz; the six faces of a unit cube centred on the origin.
const float[*] CUBE = {
	0.5f, -0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, 0.5f, 1, 0, 0,    0.5f, -0.5f, 0.5f, 1, 0, 0,
	-0.5f, -0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, -0.5f, -1, 0, 0, -0.5f, -0.5f, -0.5f, -1, 0, 0,
	-0.5f, 0.5f, -0.5f, 0, 1, 0,    -0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, -0.5f, 0, 1, 0,
	-0.5f, -0.5f, 0.5f, 0, -1, 0,   -0.5f, -0.5f, -0.5f, 0, -1, 0, 0.5f, -0.5f, -0.5f, 0, -1, 0,  0.5f, -0.5f, 0.5f, 0, -1, 0,
	-0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, 0.5f, 0.5f, 0, 0, 1,    -0.5f, 0.5f, 0.5f, 0, 0, 1,
	0.5f, -0.5f, -0.5f, 0, 0, -1,   -0.5f, -0.5f, -0.5f, 0, 0, -1, -0.5f, 0.5f, -0.5f, 0, 0, -1, 0.5f, 0.5f, -0.5f, 0, 0, -1,
};
const int CUBE_INDICES = 36;
const int FLOATS_PER_VERTEX = 6;
const int BYTES_PER_FLOAT = 4;

const VERTEX_SHADER = `#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
uniform mat4 uModel;
uniform mat4 uViewProj;
out vec3 vNormal;
out vec3 vWorld;
void main()
{
	vec4 world = uModel * vec4(aPos, 1.0);
	vWorld = world.xyz;
	vNormal = mat3(uModel) * aNormal;
	gl_Position = uViewProj * world;
}
`;

const FRAGMENT_SHADER = `#version 330 core
in vec3 vNormal;
in vec3 vWorld;
uniform vec3 uColor;
uniform vec3 uEye;
uniform vec3 uToward;
uniform vec3 uAmbient;
uniform vec3 uGridColor;
uniform vec2 uGrid;
uniform int uGridded;
out vec4 fragColor;
void main()
{
	vec3 base = uColor;
	if (uGridded != 0)
	{
		vec2 cell = uGrid.x * abs(fract(vWorld.xz / uGrid.x + 0.5) - 0.5);
		if (min(cell.x, cell.y) < 0.5 * uGrid.y) base = uGridColor;
	}
	vec3 n = normalize(vNormal);
	vec3 l = normalize(uToward);
	float diffuse = max(dot(n, l), 0.0);
	vec3 h = normalize(l + normalize(uEye - vWorld));
	float specular = pow(max(dot(n, h), 0.0), 48.0) * 0.3;
	vec3 lit = base * (uAmbient + (vec3(1.0) - uAmbient) * diffuse) + vec3(specular);
	fragColor = vec4(lit, 1.0);
}
`;

struct Renderer
{
	uint program;
	uint vao;
	uint vbo;
	uint ebo;
	int u_model;
	int u_view_projection;
	int u_color;
	int u_eye;
	int u_toward;
	int u_ambient;
	int u_grid_color;
	int u_grid;
	int u_gridded;
}

faultdef SHADER_REFUSED, PROGRAM_REFUSED, GL_LOADER_REFUSED;

// Loads GL through SDL's loader, which needs the context current, and builds what the scene draws with.
fn void? Renderer.init(&self)
{
	if (catch opengl::init((GLLoadFn)&sdlgl::getProcAddress)) return GL_LOADER_REFUSED~;
	uint vertex = compile(gl::GL_VERTEX_SHADER, VERTEX_SHADER)!;
	uint fragment = compile(gl::GL_FRAGMENT_SHADER, FRAGMENT_SHADER)!;
	self.program = gl::createProgram();
	gl::attachShader(self.program, vertex);
	gl::attachShader(self.program, fragment);
	gl::linkProgram(self.program);
	int linked;
	gl::getProgramiv(self.program, gl::GL_LINK_STATUS, &linked);
	if (!linked) return PROGRAM_REFUSED~;

	uint[1] vao, vbo, ebo;
	gl::genVertexArrays(1, &vao);
	gl::genBuffers(1, &vbo);
	gl::genBuffers(1, &ebo);
	self.vao = vao[0];
	self.vbo = vbo[0];
	self.ebo = ebo[0];
	gl::bindVertexArray(self.vao);
	gl::bindBuffer(gl::GL_ARRAY_BUFFER, self.vbo);
	gl::bufferData(gl::GL_ARRAY_BUFFER, CUBE.len * BYTES_PER_FLOAT, &CUBE, gl::GL_STATIC_DRAW);
	ushort[CUBE_INDICES] indices;
	for (int face = 0; face < 6; face++)
	{
		ushort base = (ushort)(face * 4);
		ushort[6] quad = { base, (ushort)(base + 1), (ushort)(base + 2), base, (ushort)(base + 2), (ushort)(base + 3) };
		for (int i = 0; i < 6; i++) indices[face * 6 + i] = quad[i];
	}
	gl::bindBuffer(gl::GL_ELEMENT_ARRAY_BUFFER, self.ebo);
	gl::bufferData(gl::GL_ELEMENT_ARRAY_BUFFER, indices.len * 2, &indices, gl::GL_STATIC_DRAW);
	gl::vertexAttribPointer(0, 3, gl::GL_FLOAT, 0, FLOATS_PER_VERTEX * BYTES_PER_FLOAT, (void*)0);
	gl::enableVertexAttribArray(0);
	gl::vertexAttribPointer(1, 3, gl::GL_FLOAT, 0, FLOATS_PER_VERTEX * BYTES_PER_FLOAT, (void*)(uptr)12);
	gl::enableVertexAttribArray(1);

	self.u_model = gl::getUniformLocation(self.program, "uModel");
	self.u_view_projection = gl::getUniformLocation(self.program, "uViewProj");
	self.u_color = gl::getUniformLocation(self.program, "uColor");
	self.u_eye = gl::getUniformLocation(self.program, "uEye");
	self.u_toward = gl::getUniformLocation(self.program, "uToward");
	self.u_ambient = gl::getUniformLocation(self.program, "uAmbient");
	self.u_grid_color = gl::getUniformLocation(self.program, "uGridColor");
	self.u_grid = gl::getUniformLocation(self.program, "uGrid");
	self.u_gridded = gl::getUniformLocation(self.program, "uGridded");
	gl::enable(gl::GL_DEPTH_TEST);
	gl::enable(gl::GL_CULL_FACE);
}

fn uint? compile(uint kind, String source)
{
	uint shader = gl::createShader(kind);
	char* text = source.ptr;
	int length = (int)source.len;
	gl::shaderSource(shader, 1, &text, &length);
	gl::compileShader(shader);
	int compiled;
	gl::getShaderiv(shader, gl::GL_COMPILE_STATUS, &compiled);
	if (!compiled)
	{
		char[1024] log;
		gl::getShaderInfoLog(shader, 1024, null, &log);
		io::eprintfn("shader refused: %s", (ZString)&log);
		return SHADER_REFUSED~;
	}
	return shader;
}

// Draws the scene as `camera` sees it, with the body at `body`, into a surface `width` by `height` pixels.
fn void Renderer.draw(&self, camera::Camera* camera, look::Look* look, pose::Transform body, int width, int height)
{
	gl::viewport(0, 0, width, height);
	frame::Vec3 sky = look.light.sky;
	gl::clearColor(sky.x, sky.y, sky.z, 1.0f);
	gl::clear(gl::GL_COLOR_BUFFER_BIT | gl::GL_DEPTH_BUFFER_BIT);
	gl::useProgram(self.program);

	Matrix4f view_projection = camera.view_projection((float)width / (float)height);
	gl::uniformMatrix4fv(self.u_view_projection, 1, 0, &view_projection.m);
	gl::uniform3f(self.u_eye, camera.eye.x, camera.eye.y, camera.eye.z);
	frame::Vec3 toward = look.light.toward;
	gl::uniform3f(self.u_toward, toward.x, toward.y, toward.z);
	// The ambient light leans from white towards the sky's colour by the look's tint.
	frame::Vec3 white = { 1.0f, 1.0f, 1.0f };
	frame::Vec3 ambient = (white + (look.light.sky - white) * look.light.sky_tint) * look.light.ambient;
	gl::uniform3f(self.u_ambient, ambient.x, ambient.y, ambient.z);
	gl::uniform3f(self.u_grid_color, look.grid.color.x, look.grid.color.y, look.grid.color.z);
	gl::uniform2f(self.u_grid, look.grid.spacing, look.grid.line_width);

	// The ground's top face is the plane y = 0.
	pose::Transform ground = pose::IDENTITY;
	ground.position.y = GROUND_TOP - GROUND_SIZE.y * 0.5f;
	self.cube(ground, GROUND_SIZE, GROUND_COLOR, true);
	self.cube(body, BODY_SIZE, BODY_COLOR, false);
}

fn void Renderer.cube(&self, pose::Transform at, frame::Vec3 size, frame::Vec3 color, bool gridded)
{
	Matrix4f model = transform::model(at, size);
	gl::uniformMatrix4fv(self.u_model, 1, 0, &model.m);
	gl::uniform3f(self.u_color, color.x, color.y, color.z);
	gl::uniform1i(self.u_gridded, gridded ? 1 : 0);
	gl::drawElements(gl::GL_TRIANGLES, CUBE_INDICES, gl::GL_UNSIGNED_SHORT, null);
}

// Saves what was drawn as a BMP, which SDL 3.2 can write (it has no PNG writer; L-TT4KOVHUOS4ALAVL).
fn bool Renderer.save_bmp(&self, String path, int width, int height)
{
	@pool()
	{
		sz bytes = (sz)width * (sz)height * 4;
		char[] pixels = mem::talloc_array(char, bytes);
		char[] flipped = mem::talloc_array(char, bytes);
		gl::readPixels(0, 0, width, height, gl::GL_RGBA, gl::GL_UNSIGNED_BYTE, pixels.ptr);
		// GL rows start at the bottom.
		for (int y = 0; y < height; y++)
		{
			mem::copy(&flipped[y * width * 4], &pixels[(height - 1 - y) * width * 4], (sz)width * 4);
		}
		SdlSurface* surface = sdl3::createSurfaceFrom(width, height, SdlPixelFormat.RGBA32, flipped.ptr, width * 4);
		if (!surface) return false;
		bool saved = sdl3::saveBMP(surface, path.zstr_tcopy());
		sdl3::destroySurface(surface);
		return saved;
	};
}
