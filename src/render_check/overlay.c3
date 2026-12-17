// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The screen-space layer (D-F3G7J4PTL2L7V7IN's other side, src/gl/screen_layer.c3): the overlay's panel drawn over a frame of
// nothing but sky is found where the look puts it and nowhere else, in the colours Nuklear gives it and not the framebuffer's
// encoding of them, and a frame the layer is not drawn on has none of it. The headless tests hold the panel's geometry; what
// only a GL context shows, that the geometry is drawn, clipped, blended and left in display space, is read here.
module darg::render_check::overlay;

import darg::app::files;
import darg::gl::renderer;
import darg::gl::screen_layer;
import darg::render_check::readback;
import darg::sim::content;
import darg::sim::sim;
import darg::ui::panel;
import darg::view::look;
import darg::view::overlay;
import darg::view::scene;
import darg::view::screen;
import std::io;
import std::math;

// How far a channel may be from the panel's colour, in 8-bit steps: the blend of the window's colour over the sky, and its
// own alpha.
const int TOLERANCE = 3;
// Nuklear's window background, 8-bit, drawn as given on the screen. Encoded as the scene's colours are it would read near
// (115, 115, 115).
const int WINDOW_GREY = 45;
// How many of the overlay's rows the check draws.
const usz SHOWN_ROWS = 5;
// The fringe the border's anti-aliasing draws outside the panel's rectangle, in pixels.
const int FRINGE = 3;
// Pixels of a glyph and of the border differ from the window's grey; a panel with text has at least this many.
const usz INK_AT_LEAST = 200;

// Whether the panel drawn over the frame of the sky is where the look puts it: its background in display colours inside,
// text ink inside, nothing outside, and a frame without the layer untouched. False, after saying why on stderr, if not.
fn bool check(renderer::Renderer* renderer, String content_directory, sim::Sim* simulation, look::Look* look, int width, int height)
{
	char[] font;
	content::Refusal refusal;
	if (!files::read_font(content_directory, &font, &refusal))
	{
		io::eprintfn("render-check: %s", refusal.message());
		return false;
	}
	defer free(font.ptr);
	panel::Panel overlay_panel;
	if (catch err = overlay_panel.init(font, look.overlay.font_pixels))
	{
		io::eprintfn("render-check: the overlay's font could not be baked: %s", err);
		return false;
	}
	defer overlay_panel.free();
	screen_layer::ScreenLayer layer;
	defer layer.free();
	if (catch err = layer.init())
	{
		io::eprintfn("render-check: the screen layer could not start: %s", err);
		return false;
	}

	bool passed = true;
	@pool()
	{
		scene::Draw[] nothing = { };
		Matrix4f blank = { };
		// The frame of the sky alone, the layer not drawn: what the panel must leave everywhere it is not.
		renderer.draw_from(blank, { }, 100.0f, look, nothing, width, height);
		readback::Pixels bare = readback::read(width, height);
		renderer.draw_from(blank, { }, 100.0f, look, nothing, width, height);
		readback::Pixels again = readback::read(width, height);
		usz hidden = differing(&bare, &again, 0, 0, width, height);
		io::printfn("overlay hidden: %d pixels differ from the frame of the sky alone, wanted 0: %s", hidden, hidden == 0 ? "pass" : "FAIL");
		passed &= hidden == 0;

		overlay::Facts facts = { .content = content_directory };
		// Its first rows only: a panel that reached the frame's foot would be inside its clip whichever end the clip counts from.
		String[] lines = overlay::lines(simulation, &facts, (usz)look.overlay.columns)[:SHOWN_ROWS];
		screen::Layer? composed = overlay_panel.compose(lines, &look.overlay);
		if (catch err = composed)
		{
			io::eprintfn("render-check: the panel could not be composed: %s", err);
			return false;
		}
		renderer.draw_from(blank, { }, 100.0f, look, nothing, width, height);
		layer.draw(&composed, width, height);
		readback::Pixels shown = readback::read(width, height);

		int left = (int)look.overlay.margin_pixels;
		int top = left;
		int panel_width = (int)look.overlay.width_pixels;
		int panel_height = (int)panel::height_of(&look.overlay, lines.len);
		// Inside the panel, past where any line of text reaches, in the first row: the window's own colour, as Nuklear gives it.
		int[3] inside = shown.at(left + panel_width - 12, top + 12);
		bool grey = true;
		foreach (channel : inside) grey &= math::abs(channel - WINDOW_GREY) <= TOLERANCE;
		io::printfn(
			"overlay shown: the window reads (%d, %d, %d), wanted (%d, %d, %d) within %d (display colours): %s",
			inside[0],
			inside[1],
			inside[2],
			WINDOW_GREY,
			WINDOW_GREY,
			WINDOW_GREY,
			TOLERANCE,
			grey ? "pass" : "FAIL"
		);
		passed &= grey;

		usz ink = differing_from(&shown, left + 4, top + 4, panel_width - 8, panel_height - 8, WINDOW_GREY);
		io::printfn("overlay shown: %d pixels of the panel are not the window's colour (text and rules), wanted at least %d: %s", ink, INK_AT_LEAST, ink >= INK_AT_LEAST ? "pass" : "FAIL");
		passed &= ink >= INK_AT_LEAST;

		// Everywhere but the panel and its fringe, the frame is the sky's.
		usz outside = differing(&bare, &shown, 0, 0, width, height) - differing(&bare, &shown, left - FRINGE, top - FRINGE, panel_width + 2 * FRINGE, panel_height + 2 * FRINGE);
		io::printfn("overlay shown: %d pixels outside the panel's rectangle differ from the sky, wanted 0: %s", outside, outside == 0 ? "pass" : "FAIL");
		passed &= outside == 0;
		return passed;
	};
}

// How many pixels of the rectangle `x`, `y`, `w` by `h` differ between two frames in any channel.
fn usz differing(readback::Pixels* a, readback::Pixels* b, int x, int y, int w, int h)
{
	usz count;
	for (int row = math::max(y, 0); row < math::min(y + h, a.height); row++)
	{
		for (int column = math::max(x, 0); column < math::min(x + w, a.width); column++)
		{
			int[3] p = a.at(column, row);
			int[3] q = b.at(column, row);
			if (p != q) count++;
		}
	}
	return count;
}

// How many pixels of the rectangle are not `grey` in all three channels, within the tolerance.
fn usz differing_from(readback::Pixels* frame, int x, int y, int w, int h, int grey)
{
	usz count;
	for (int row = y; row < y + h; row++)
	{
		for (int column = x; column < x + w; column++)
		{
			int[3] p = frame.at(column, row);
			bool same = true;
			foreach (channel : p) same &= math::abs(channel - grey) <= TOLERANCE;
			if (!same) count++;
		}
	}
	return count;
}
