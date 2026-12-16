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

// The ground is a slab whose top face is the plane y = 0; its thickness is never seen, only that it is not zero.
const float GROUND_THICKNESS = 0.1f;

// Position xyz, normal xyz; the six faces of a unit cube centred on the origin, a vertex to a group.
// c3fmt off
const float[*] CUBE = {
	0.5f, -0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, -0.5f, 1, 0, 0,    0.5f, 0.5f, 0.5f, 1, 0, 0,    0.5f, -0.5f, 0.5f, 1, 0, 0,
	-0.5f, -0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, 0.5f, -1, 0, 0,   -0.5f, 0.5f, -0.5f, -1, 0, 0, -0.5f, -0.5f, -0.5f, -1, 0, 0,
	-0.5f, 0.5f, -0.5f, 0, 1, 0,    -0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, 0.5f, 0, 1, 0,    0.5f, 0.5f, -0.5f, 0, 1, 0,
	-0.5f, -0.5f, 0.5f, 0, -1, 0,   -0.5f, -0.5f, -0.5f, 0, -1, 0, 0.5f, -0.5f, -0.5f, 0, -1, 0,  0.5f, -0.5f, 0.5f, 0, -1, 0,
	-0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, -0.5f, 0.5f, 0, 0, 1,    0.5f, 0.5f, 0.5f, 0, 0, 1,    -0.5f, 0.5f, 0.5f, 0, 0, 1,
	0.5f, -0.5f, -0.5f, 0, 0, -1,   -0.5f, -0.5f, -0.5f, 0, 0, -1, -0.5f, 0.5f, -0.5f, 0, 0, -1, 0.5f, 0.5f, -0.5f, 0, 0, -1,
};
// c3fmt on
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

// Colours arrive as authored, on screen (sRGB), are decoded to linear light for the lighting, and are encoded once at
// the end; the framebuffer is written as plain values, so the encode is not done twice (D-YWWE2DED6BWR7HIY).
const FRAGMENT_SHADER = `#version 330 core
in vec3 vNormal;
in vec3 vWorld;
uniform vec3 uColor;
uniform vec3 uEye;
uniform vec3 uToward;
uniform vec3 uSky;
uniform vec2 uSpecular;
uniform vec2 uAmbient;
uniform vec3 uGridColor;
uniform vec2 uGrid;
uniform int uGridded;
out vec4 fragColor;

vec3 toLinear(vec3 c)
{
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 toSrgb(vec3 c)
{
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

// The area under lines of width w centred on every multiple of s, from -s/2 to x.
float lineArea(float x, float s, float w)
{
	float t = x + 0.5 * s;
	return floor(t / s) * w + clamp(mod(t, s) - 0.5 * s, -0.5 * w, 0.5 * w) + 0.5 * w;
}

// The share of the pixel's footprint, f wide around p, that the lines cover: the box filter of the line train, exact
// at any footprint, and the mean w/s once the footprint spans many lines.
float lineCover(float p, float f, float s, float w)
{
	f = max(f, 1e-4);
	return (lineArea(p + 0.5 * f, s, w) - lineArea(p - 0.5 * f, s, w)) / f;
}

void main()
{
	vec3 n = normalize(vNormal);
	vec3 base = toLinear(uColor);
	if (uGridded != 0)
	{
		vec2 footprint = abs(dFdx(vWorld.xz)) + abs(dFdy(vWorld.xz));
		// A face that lies along an axis has no lines of that axis's train on it.
		float cx = abs(n.x) > 0.99 ? 0.0 : lineCover(vWorld.x, footprint.x, uGrid.x, uGrid.y);
		float cz = abs(n.z) > 0.99 ? 0.0 : lineCover(vWorld.z, footprint.y, uGrid.x, uGrid.y);
		base = mix(base, toLinear(uGridColor), 1.0 - (1.0 - cx) * (1.0 - cz));
	}
	vec3 ambient = mix(vec3(1.0), toLinear(uSky), uAmbient.y) * uAmbient.x;
	vec3 l = normalize(uToward);
	float diffuse = max(dot(n, l), 0.0);
	vec3 h = normalize(l + normalize(uEye - vWorld));
	float specular = pow(max(dot(n, h), 0.0), uSpecular.x) * uSpecular.y;
	vec3 lit = base * (ambient + (vec3(1.0) - ambient) * diffuse) + vec3(specular);
	fragColor = vec4(toSrgb(lit), 1.0);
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
	int u_sky;
	int u_ambient;
	int u_specular;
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
	self.u_sky = gl::getUniformLocation(self.program, "uSky");
	self.u_ambient = gl::getUniformLocation(self.program, "uAmbient");
	self.u_specular = gl::getUniformLocation(self.program, "uSpecular");
	self.u_grid_color = gl::getUniformLocation(self.program, "uGridColor");
	self.u_grid = gl::getUniformLocation(self.program, "uGrid");
	self.u_gridded = gl::getUniformLocation(self.program, "uGridded");
	// The shader encodes sRGB itself; a framebuffer that did so too would encode twice.
	gl::disable(gl::GL_FRAMEBUFFER_SRGB);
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

// Draws the scene as `camera` sees it, with the body at `body` and `body_half_extent` from its centre to each face (the
// extent the simulation collides with), into a surface `width` by `height` pixels. The clear colour is the sky as
// authored, already on screen's encoding.
fn void Renderer.draw(&self, camera::Camera* camera, look::Look* look, pose::Transform body, float body_half_extent, int width, int height)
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
	gl::uniform3f(self.u_sky, sky.x, sky.y, sky.z);
	gl::uniform2f(self.u_ambient, look.light.ambient, look.light.sky_tint);
	gl::uniform2f(self.u_specular, look.light.specular_power, look.light.specular_strength);
	gl::uniform3f(self.u_grid_color, look.grid.color.x, look.grid.color.y, look.grid.color.z);
	gl::uniform2f(self.u_grid, look.grid.spacing, look.grid.line_width);

	pose::Transform ground = pose::IDENTITY;
	ground.position.y = -GROUND_THICKNESS * 0.5f;
	self.cube(ground, { look.ground.size, GROUND_THICKNESS, look.ground.size }, look.ground.color, true);
	float side = 2.0f * body_half_extent;
	self.cube(body, { side, side, side }, look.stand_in.color, false);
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
