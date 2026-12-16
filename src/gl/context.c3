// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The window and the GL context every windowed entry (the game, the render check) draws into, and the check that the
// frame is encoded to sRGB exactly once: the window's own framebuffer must be sRGB-encoded, and a start that does not get
// one is refused, so no entry draws into a frame whose encoding it has not seen (D-YWWE2DED6BWR7HIY). The window does not
// ask for an sRGB-capable visual: SDL 3.2.10's X11 window then fails to create under Xvfb with Mesa 25.0 (CI's
// container), while the default visual is granted sRGB there, which the start check reads.
module darg::gl::context;

import opengl;
import sdl3;
import std::io;

const int CONTEXT_MAJOR = 3;
const int CONTEXT_MINOR = 3;
const int DEPTH_BITS = 24;

faultdef SDL_REFUSED, WINDOW_REFUSED, CONTEXT_REFUSED, GL_LOADER_REFUSED, FRAMEBUFFER_NOT_SRGB, ENCODING_UNREADABLE;

struct Context
{
	SdlWindow* window;
	SdlGLContext context;
}

// Starts SDL's `subsystems` (video as well), opens a window `width` by `height` with a GL 3.3 core context, loads GL
// through SDL's loader (which needs the context current), and verifies the framebuffer's encoding. Says why on stderr when
// it refuses, and prints one start line, on stdout, naming GL_VERSION (Mesa gives a newer context than asked,
// L-TT4KOVHUOS4ALAVL) and the encoding.
fn void? Context.open(&self, String title, int width, int height, SdlInitFlags subsystems)
{
	subsystems.video = true;
	if (!sdl3::init(subsystems))
	{
		io::eprintfn("SDL_Init failed: %s", (ZString)sdl3::getError());
		return SDL_REFUSED~;
	}
	if (!request_attributes())
	{
		io::eprintfn("SDL_GL_SetAttribute failed: %s", (ZString)sdl3::getError());
		return SDL_REFUSED~;
	}
	self.window = sdl3::createWindow(title.zstr_tcopy(), width, height, { .opengl = true, .resizable = true });
	if (!self.window)
	{
		io::eprintfn("createWindow failed: %s", (ZString)sdl3::getError());
		return WINDOW_REFUSED~;
	}
	self.context = sdlgl::createContext(self.window);
	if (!self.context)
	{
		io::eprintfn("createContext failed: %s", (ZString)sdl3::getError());
		return CONTEXT_REFUSED~;
	}
	// Without vertical sync the loop still runs, only unpaced and tearing: said, not fatal.
	if (!sdlgl::setSwapInterval(1)) io::eprintfn("no vertical sync: %s", (ZString)sdl3::getError());
	if (catch opengl::init((GLLoadFn)&sdlgl::getProcAddress)) return GL_LOADER_REFUSED~;
	verify_encoding()!;
}

fn void Context.close(&self)
{
	if (self.context) sdlgl::destroyContext(self.context);
	if (self.window) sdl3::destroyWindow(self.window);
	self.context = (SdlGLContext)null;
	self.window = null;
	sdl3::quit();
}

// The GL 3.3 core context with a 24-bit depth buffer, and double buffering, which the renderer draws with.
fn bool request_attributes()
{
	// c3fmt off
	return sdlgl::setAttribute(SdlGLAttr.CONTEXT_MAJOR_VERSION, CONTEXT_MAJOR)
		&& sdlgl::setAttribute(SdlGLAttr.CONTEXT_MINOR_VERSION, CONTEXT_MINOR)
		&& sdlgl::setAttribute(SdlGLAttr.CONTEXT_PROFILE_MASK, (int)sdlgl::CONTEXT_PROFILE_CORE)
		&& sdlgl::setAttribute(SdlGLAttr.DEPTH_SIZE, DEPTH_BITS)
		&& sdlgl::setAttribute(SdlGLAttr.DOUBLEBUFFER, 1);
	// c3fmt on
}

// Reads the back buffer's colour encoding and requires sRGB: with GL_FRAMEBUFFER_SRGB enabled (the renderer does), what
// the shader writes is then encoded once on write and blended in linear light. A framebuffer that reports linear would
// show the scene unencoded, and a driver that grants no sRGB visual is refused at the window above or here.
fn void? verify_encoding()
{
	String version = ((ZString)gl::getString(gl::GL_VERSION)).str_view();
	int encoding;
	gl::getFramebufferAttachmentParameteriv(gl::GL_FRAMEBUFFER, gl::GL_BACK_LEFT, gl::GL_FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING, &encoding);
	if (gl::getError() != gl::GL_NO_ERROR)
	{
		io::eprintfn("the framebuffer's encoding cannot be read (GL_VERSION %s)", version);
		return ENCODING_UNREADABLE~;
	}
	String name = encoding == (int)gl::GL_SRGB ? "SRGB" : encoding == (int)gl::GL_LINEAR ? "LINEAR" : "unknown";
	io::printfn("GL_VERSION %s; framebuffer encoding %s", version, name);
	if (encoding != (int)gl::GL_SRGB)
	{
		io::eprintfn("the window's framebuffer is not sRGB (%s): the frame would not be encoded", name);
		return FRAMEBUFFER_NOT_SRGB~;
	}
}
