// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Draws the scene the render contract describes (src/view): meshes uploaded once and drawn per placement, each with its
// own linear colour, mirrored placements that face their normals, and see-through draws after the opaque ones, farthest
// first. Light and blending are linear; the window's sRGB framebuffer encodes once on write (D-YWWE2DED6BWR7HIY). Nothing
// here reaches the simulation.
module darg::gl::renderer;

import darg::sim::frame;
import darg::view::camera;
import darg::view::colour;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import opengl::gl;
import sdl3;
import std::collections::list;
import std::io;
import std::math;

const int BYTES_PER_FLOAT = 4;
const int BYTES_PER_INDEX = 4;

const VERTEX_SHADER = `#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
uniform mat4 uModel;
uniform mat3 uNormalMatrix;
uniform mat4 uViewProj;
out vec3 vNormal;
out vec3 vWorld;
void main()
{
	vec4 world = uModel * vec4(aPos, 1.0);
	vWorld = world.xyz;
	vNormal = uNormalMatrix * aNormal;
	gl_Position = uViewProj * world;
}
`;

// Every colour arrives in linear light, decoded once on the CPU (view/colour.c3), and the shader writes linear light: the
// framebuffer encodes it once, so nothing here converts.
const FRAGMENT_SHADER = `#version 330 core
in vec3 vNormal;
in vec3 vWorld;
uniform vec4 uColor;
uniform vec3 uEye;
uniform vec3 uToward;
uniform vec3 uSky;
uniform vec2 uSpecular;
uniform vec2 uAmbient;
uniform vec3 uGridColor;
uniform vec2 uGrid;
uniform int uGridded;
uniform float uLogFar;
out vec4 fragColor;

// The share of a pixel covered by lines w wide on every multiple of s, along the coordinate p, over a footprint f of it
// (D-QA3UJYZJ32ROJGN7). The train is integrated whole over the footprint, neighbouring lines too, so the share's mean is
// the lines' at any footprint; a line under a footprint wide is drawn a footprint wide and as much fainter, and where
// lines come under two pixels apart the share eases to the cells' mean.
float lineCover(float p, float f, float s, float w)
{
	float u = p / s;
	float footprint = max(f / s, 1e-6);
	float width = w / s;
	float drawn = min(max(width, footprint), 1.0);
	// The lines repeat every cell, so u is taken within its cell first: far from the origin a float is too coarse to tell
	// a footprint's two ends apart.
	float start = fract(u) + 0.5 * (drawn - footprint);
	float end = start + footprint;
	float inside = (floor(end) - floor(start)) * drawn + min(fract(end), drawn) - min(fract(start), drawn);
	float sampled = inside / footprint * width / drawn;
	return mix(sampled, width, clamp(2.0 * footprint - 1.0, 0.0, 1.0));
}

void main()
{
	vec3 n = normalize(vNormal);
	vec3 base = uColor.rgb;
	if (uGridded != 0)
	{
		// How far each coordinate changes across one pixel: an isotropic stand-in for the pixel, neither the sum of the
		// derivatives, which is up to a root two wider on the diagonal, nor the integral over a square pixel turned
		// against the grid.
		vec2 footprint = vec2(length(vec2(dFdx(vWorld.x), dFdy(vWorld.x))), length(vec2(dFdx(vWorld.z), dFdy(vWorld.z))));
		// A line is a width on the surface, so its width along x or z is the width times how fast that coordinate changes
		// along the surface: 1 on flat ground, 0 on a face that lies in the axis's plane, which then has none of its lines.
		vec2 slope = vec2(length(n.yz), length(n.xy));
		float cx = lineCover(vWorld.x, footprint.x, uGrid.x, uGrid.y * slope.x);
		float cz = lineCover(vWorld.z, footprint.y, uGrid.x, uGrid.y * slope.y);
		base = mix(base, uGridColor, 1.0 - (1.0 - cx) * (1.0 - cz));
	}
	vec3 ambient = mix(vec3(1.0), uSky, uAmbient.y) * uAmbient.x;
	vec3 l = normalize(uToward);
	float diffuse = max(dot(n, l), 0.0);
	vec3 h = normalize(l + normalize(uEye - vWorld));
	float specular = pow(max(dot(n, h), 0.0), uSpecular.x) * uSpecular.y;
	vec3 lit = base * (ambient + (vec3(1.0) - ambient) * diffuse) + vec3(specular);
	fragColor = vec4(lit, uColor.a);
	// Logarithmic depth, 0 at the eye and 1 at the far plane: gl_FragCoord.w is 1 over the distance along the view axis.
	// A perspective depth buffer keeps its resolution near the eye and is some centimetres coarse at the course's
	// distances, where a marker 5 mm over its ground must still show; this keeps a fixed share of the distance everywhere
	// (D-3RN6KJZJFU64X2ZT). It is written per pixel, as the interpolated log of a vertex's depth is not the log of the
	// pixel's on a ground one triangle wide.
	gl_FragDepth = log2(1.0 / gl_FragCoord.w + 1.0) * uLogFar;
}
`;

// One mesh as the GPU holds it.
struct GpuMesh
{
	uint vao;
	uint vbo;
	uint ebo;
	int index_count;
}

struct Renderer
{
	uint program;
	int u_model;
	int u_normal_matrix;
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
	int u_log_far;
	List{GpuMesh} meshes;
	List{mesh::Bounds} bounds;
}

faultdef SHADER_REFUSED, PROGRAM_REFUSED, UPLOAD_REFUSED;

// Builds what the scene draws with. GL must be loaded (`Context.open`).
fn void? Renderer.init(&self)
{
	// The lists are the heap's from the start: a list left empty takes the temporary allocator at its first push, whichever
	// `@pool` that falls in, and would be freed with it. `free` frees them.
	self.meshes.init(mem);
	self.bounds.init(mem);
	uint vertex = compile(gl::GL_VERTEX_SHADER, VERTEX_SHADER)!;
	uint fragment = compile(gl::GL_FRAGMENT_SHADER, FRAGMENT_SHADER)!;
	self.program = gl::createProgram();
	gl::attachShader(self.program, vertex);
	gl::attachShader(self.program, fragment);
	gl::linkProgram(self.program);
	int linked;
	gl::getProgramiv(self.program, gl::GL_LINK_STATUS, &linked);
	if (!linked) return PROGRAM_REFUSED~;

	self.u_model = gl::getUniformLocation(self.program, "uModel");
	self.u_normal_matrix = gl::getUniformLocation(self.program, "uNormalMatrix");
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
	self.u_log_far = gl::getUniformLocation(self.program, "uLogFar");
	// The window's framebuffer is sRGB (`Context.open` verified it): it encodes what is written and blends in linear light.
	gl::enable(gl::GL_FRAMEBUFFER_SRGB);
	gl::enable(gl::GL_DEPTH_TEST);
	gl::enable(gl::GL_CULL_FACE);
	gl::blendFunc(gl::GL_SRC_ALPHA, gl::GL_ONE_MINUS_SRC_ALPHA);
}

// Frees what the renderer holds on the host's side: its lists of meshes. The GL objects are the context's, and go when it
// closes (`Context.close`). Safe on a renderer whose `init` failed.
fn void Renderer.free(&self)
{
	self.meshes.free();
	self.bounds.free();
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

// Uploads `mesh` once and returns its index, which a `scene::Draw` names. For what is uploaded as the program starts, where a
// mesh the GL refuses leaves nothing to do but stop; a mesh that may be refused with a drive to keep is `try_upload`'s.
fn usz Renderer.upload(&self, mesh::Mesh* mesh) => self.try_upload(mesh)!!;

// Uploads `mesh` once and returns its index, which a `scene::Draw` names; or, if the GL reports an error of its own for it
// (it cannot hold it), UPLOAD_REFUSED, with the mesh's objects deleted and the renderer as it was.
fn usz? Renderer.try_upload(&self, mesh::Mesh* mesh)
{
	// What an earlier call left in the error flag is not this upload's.
	while (gl::getError() != gl::GL_NO_ERROR)
	{
	}
	GpuMesh gpu = { .index_count = (int)mesh.indices.len };
	uint[1] vao, vbo, ebo;
	gl::genVertexArrays(1, &vao);
	gl::genBuffers(1, &vbo);
	gl::genBuffers(1, &ebo);
	gpu.vao = vao[0];
	gpu.vbo = vbo[0];
	gpu.ebo = ebo[0];
	gl::bindVertexArray(gpu.vao);
	gl::bindBuffer(gl::GL_ARRAY_BUFFER, gpu.vbo);
	gl::bufferData(gl::GL_ARRAY_BUFFER, (sz)(mesh.vertices.len * BYTES_PER_FLOAT), mesh.vertices.ptr, gl::GL_STATIC_DRAW);
	gl::bindBuffer(gl::GL_ELEMENT_ARRAY_BUFFER, gpu.ebo);
	gl::bufferData(gl::GL_ELEMENT_ARRAY_BUFFER, (sz)(mesh.indices.len * BYTES_PER_INDEX), mesh.indices.ptr, gl::GL_STATIC_DRAW);
	int stride = (int)(mesh::FLOATS_PER_VERTEX * BYTES_PER_FLOAT);
	gl::vertexAttribPointer(0, 3, gl::GL_FLOAT, 0, stride, (void*)0);
	gl::enableVertexAttribArray(0);
	gl::vertexAttribPointer(1, 3, gl::GL_FLOAT, 0, stride, (void*)(uptr)(3 * BYTES_PER_FLOAT));
	gl::enableVertexAttribArray(1);
	if (gl::getError() != gl::GL_NO_ERROR)
	{
		delete_objects(&gpu);
		return UPLOAD_REFUSED~;
	}
	self.meshes.push(gpu);
	self.bounds.push(mesh.bounds);
	return (usz)(self.meshes.len() - 1);
}

// Deletes mesh `id`'s objects from the GPU and gives its index up: no draw may name it again, and no other upload takes
// it. A mesh at the end of the list takes with it the given-up ones before it, so that the uploads of a failed batch,
// released in turn, leave the renderer as it was.
fn void Renderer.release(&self, usz id)
{
	delete_objects(&self.meshes[(sz)id]);
	self.meshes[(sz)id] = { };
	self.bounds[(sz)id] = { };
	while (self.meshes.len() > 0 && self.meshes[self.meshes.len() - 1].vao == 0)
	{
		self.meshes.pop()!!;
		self.bounds.pop()!!;
	}
}

// How many meshes the renderer holds, the given-up ones not counted.
fn usz Renderer.live(&self)
{
	usz count;
	foreach (&mesh : self.meshes) count += mesh.vao != 0 ? 1 : 0;
	return count;
}

fn void delete_objects(GpuMesh* gpu)
{
	uint[1] vao = { gpu.vao };
	uint[1] vbo = { gpu.vbo };
	uint[1] ebo = { gpu.ebo };
	gl::deleteVertexArrays(1, &vao);
	gl::deleteBuffers(1, &vbo);
	gl::deleteBuffers(1, &ebo);
}

// Draws `draws` as `camera` sees them, lit by `look`'s light, into a surface `width` by `height` pixels. The clear colour
// is the look's sky, which is linear light like every colour, so the frame's encode returns it as authored.
fn void Renderer.draw(&self, camera::Camera* camera, look::Look* look, scene::Draw[] draws, int width, int height)
{
	self.draw_from(camera.view_projection((float)width / (float)height), camera.eye, camera.tuning.far, look, draws, width, height);
}

// As `draw`, through any camera: `view_projection` takes the world to clip space for a surface of this width and height,
// `eye` is where the camera stands, which the draw order and the specular light read, and `far` is the projection's far
// plane, the distance at which the depth the frame keeps reaches its end.
fn void Renderer.draw_from(&self, Matrix4f view_projection, frame::Vec3 eye, float far, look::Look* look, scene::Draw[] draws, int width, int height)
{
	gl::viewport(0, 0, width, height);
	frame::Vec3 sky = look.light.sky;
	gl::depthMask(gl::GL_TRUE);
	gl::clearColor(sky.x, sky.y, sky.z, 1.0f);
	gl::clear(gl::GL_COLOR_BUFFER_BIT | gl::GL_DEPTH_BUFFER_BIT);
	gl::useProgram(self.program);

	gl::uniformMatrix4fv(self.u_view_projection, 1, 0, &view_projection.m);
	gl::uniform3f(self.u_eye, eye.x, eye.y, eye.z);
	gl::uniform1f(self.u_log_far, 1.0f / math::log2(far + 1.0f));
	frame::Vec3 toward = look.light.toward;
	gl::uniform3f(self.u_toward, toward.x, toward.y, toward.z);
	// The ambient light leans from white towards the sky's colour by the look's tint.
	gl::uniform3f(self.u_sky, sky.x, sky.y, sky.z);
	gl::uniform2f(self.u_ambient, look.light.ambient, look.light.sky_tint);
	gl::uniform2f(self.u_specular, look.light.specular_power, look.light.specular_strength);
	frame::Vec3 grid = look.grid.color;
	gl::uniform3f(self.u_grid_color, grid.x, grid.y, grid.z);
	gl::uniform2f(self.u_grid, look.grid.spacing, look.grid.line_width);

	@pool()
	{
		usz[] order = scene::order(draws, self.bounds.array_view(), eye);
		bool blending;
		foreach (index : order)
		{
			scene::Draw* draw = &draws[index];
			// The see-through draws are all after the opaque ones: from the first, blend and stop writing depth.
			if (draw.blend && !blending)
			{
				gl::enable(gl::GL_BLEND);
				gl::depthMask(gl::GL_FALSE);
				blending = true;
			}
			self.place(draw);
			GpuMesh* mesh = &self.meshes[(sz)draw.mesh];
			gl::bindVertexArray(mesh.vao);
			gl::drawElements(gl::GL_TRIANGLES, mesh.index_count, gl::GL_UNSIGNED_INT, null);
		}
	};
	gl::disable(gl::GL_BLEND);
	gl::depthMask(gl::GL_TRUE);
}

// Sets what one draw differs by: its matrices, which side of a triangle is its front, and its colour (whose alpha counts
// only for a see-through draw).
fn void Renderer.place(&self, scene::Draw* draw)
{
	Matrix4f model = transform::model(draw.placement);
	Matrix3f normal = transform::normal_matrix(model);
	gl::uniformMatrix4fv(self.u_model, 1, 0, &model.m);
	gl::uniformMatrix3fv(self.u_normal_matrix, 1, 0, &normal.m);
	// A reflected placement winds its triangles the other way round on screen, so the front is the clockwise side.
	gl::frontFace(transform::flips_winding(model) ? gl::GL_CW : gl::GL_CCW);
	colour::Colour c = draw.colour;
	gl::uniform4f(self.u_color, c.r, c.g, c.b, draw.blend ? c.a : 1.0f);
	gl::uniform1i(self.u_gridded, draw.gridded ? 1 : 0);
}

const int BYTES_PER_PIXEL = 4;

// What was drawn, as RGBA bytes with the top row first, in the temporary allocator. The read is made with the framebuffer's
// encode off, since whether a read converts is a driver's reading of the specification: the bytes are the screen's values
// as the encode wrote them.
fn char[] read_frame(int width, int height)
{
	sz row = (sz)width * BYTES_PER_PIXEL;
	char[] pixels = mem::talloc_array(char, row * height);
	char[] flipped = mem::talloc_array(char, row * height);
	gl::disable(gl::GL_FRAMEBUFFER_SRGB);
	gl::readPixels(0, 0, width, height, gl::GL_RGBA, gl::GL_UNSIGNED_BYTE, pixels.ptr);
	gl::enable(gl::GL_FRAMEBUFFER_SRGB);
	// GL rows start at the bottom.
	sz rows = height;
	for (sz y = 0; y < rows; y++) mem::copy(&flipped[y * row], &pixels[(rows - 1 - y) * row], row);
	return flipped;
}

// Saves what was drawn as a BMP, which SDL 3.2 can write (it has no PNG writer; L-TT4KOVHUOS4ALAVL).
fn bool save_bmp(String path, int width, int height)
{
	@pool()
	{
		char[] pixels = read_frame(width, height);
		SdlSurface* surface = sdl3::createSurfaceFrom(width, height, SdlPixelFormat.RGBA32, pixels.ptr, width * BYTES_PER_PIXEL);
		if (!surface) return false;
		bool saved = sdl3::saveBMP(surface, path.zstr_tcopy());
		sdl3::destroySurface(surface);
		return saved;
	};
}
