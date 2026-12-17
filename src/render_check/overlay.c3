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
// The least the panel may be, in pixels each way, for the probes inside it (a corner's inset, a clip) to have room.
const int PANEL_LEAST = 64;
// Pixels in glyph cells where the font is clear; a panel with text has at least this many.
const usz GAPS_AT_LEAST = 100;
// The narrowed clip of the clipping check: its inset into the panel and its width; its height is half of it.
const int CLIP_INSET = 8;
const int CLIP_SIZE = 96;
// The ink of the layer a narrowed clip lets through.
const usz CLIPPED_INK_AT_LEAST = 30;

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
		// Everything below samples inside the panel's rectangle: a frame that does not hold it cannot be read, so it is refused,
		// in floats and before anything is composed, whatever the look's figures are.
		float margin = look.overlay.margin_pixels;
		float panel_wide = look.overlay.width_pixels;
		float panel_high = panel::height_of(&look.overlay, lines.len);
		if (!(margin >= 0.0f && panel_wide >= (float)PANEL_LEAST && panel_high >= (float)PANEL_LEAST && margin + panel_wide <= (float)width && margin + panel_high <= (float)height))
		{
			io::eprintfn("render-check: the overlay panel, %g by %g at %g, %g, does not fit the %d by %d frame it is read from", panel_wide, panel_high, margin, margin, width, height);
			return false;
		}
		screen::Layer? composed = overlay_panel.compose(lines, &look.overlay);
		if (catch err = composed)
		{
			io::eprintfn("render-check: the panel could not be composed: %s", err);
			return false;
		}
		renderer.draw_from(blank, { }, 100.0f, look, nothing, width, height);
		layer.draw(&composed, width, height);
		readback::Pixels shown = readback::read(width, height);

		int left = (int)margin;
		int top = left;
		int panel_width = (int)panel_wide;
		int panel_height = (int)panel_high;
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

		// Blended: where the font is transparent inside a glyph's cell the window shows through, and an unblended layer draws the
		// atlas's colour there instead (Nuklear's atlas is white where it is clear).
		usz clear;
		usz stained = glyph_gaps_not_window(&overlay_panel, &composed, &shown, left, top, panel_width, panel_height, &clear);
		bool blended = clear >= GAPS_AT_LEAST && stained * 20 <= clear;
		io::printfn(
			"overlay shown: %d of %d pixels where the font is clear are not the window's colour, wanted at most 5%%, of at least %d: %s",
			stained,
			clear,
			GAPS_AT_LEAST,
			blended ? "pass" : "FAIL"
		);
		passed &= blended;

		// Clipped: the same layer, all of it as one run under a narrow clip, leaves the frame as the sky's everywhere outside the
		// clip and has its ink inside it.
		int clip_x = left + CLIP_INSET;
		int clip_y = top + CLIP_INSET;
		int clip_width = math::min(CLIP_SIZE, panel_width - 2 * CLIP_INSET);
		int clip_height = math::min(CLIP_SIZE / 2, panel_height - 2 * CLIP_INSET);
		screen::Run[1] one = { { (uint)composed.indices.len, clip_x, clip_y, clip_width, clip_height } };
		screen::Layer narrowed = composed;
		narrowed.runs = &one;
		renderer.draw_from(blank, { }, 100.0f, look, nothing, width, height);
		layer.draw(&narrowed, width, height);
		readback::Pixels clipped = readback::read(width, height);
		usz past = differing(&bare, &clipped, 0, 0, width, height) - differing(&bare, &clipped, clip_x, clip_y, clip_width, clip_height);
		usz within = differing(&bare, &clipped, clip_x, clip_y, clip_width, clip_height);
		bool scissored = past == 0 && within >= CLIPPED_INK_AT_LEAST;
		io::printfn(
			"overlay clipped: %d pixels differ from the sky outside the run's %d by %d clip, wanted 0, and %d inside it, wanted at least %d: %s",
			past,
			clip_width,
			clip_height,
			within,
			CLIPPED_INK_AT_LEAST,
			scissored ? "pass" : "FAIL"
		);
		passed &= scissored;
		return passed;
	};
}

// How many pixels inside the panel, in a glyph's cell where the font's image is clear (the texel and its neighbours have no
// alpha), are not the window's colour in `frame`; `clear` is how many such pixels there are.
fn usz glyph_gaps_not_window(panel::Panel* overlay_panel, screen::Layer* layer, readback::Pixels* frame, int left, int top, int w, int h, usz* clear)
{
	*clear = 0;
	usz stained;
	screen::Image image = layer.image;
	usz triangles = (usz)layer.indices.len / 3;
	usz triangle;
	while (triangle + 1 < triangles)
	{
		// A glyph is a quad, two triangles in a row, that samples the font and not the plain pixel.
		screen::Vertex[6] corners;
		bool glyph = true;
		for (usz k = 0; k < 6; k++)
		{
			corners[k] = layer.vertices[layer.indices[triangle * 3 + k]];
			glyph &= corners[k].u != overlay_panel.null_texture.uv.x || corners[k].v != overlay_panel.null_texture.uv.y;
		}
		if (!glyph)
		{
			triangle++;
			continue;
		}
		triangle += 2;
		screen::Vertex first = corners[0];
		screen::Vertex last = corners[0];
		foreach (corner : corners)
		{
			if (corner.x + corner.y < first.x + first.y) first = corner;
			if (corner.x + corner.y > last.x + last.y) last = corner;
		}
		if (last.x <= first.x || last.y <= first.y) continue;
		for (int row = (int)math::ceil(first.y); row < (int)last.y; row++)
		{
			for (int column = (int)math::ceil(first.x); column < (int)last.x; column++)
			{
				if (column < left + 4 || column >= left + w - 4 || row < top + 4 || row >= top + h - 4) continue;
				float u = first.u + (column + 0.5f - first.x) / (last.x - first.x) * (last.u - first.u);
				float v = first.v + (row + 0.5f - first.y) / (last.y - first.y) * (last.v - first.v);
				if (!clear_around(&image, (int)(u * image.width), (int)(v * image.height))) continue;
				*clear += 1;
				int[3] p = frame.at(column, row);
				bool same = true;
				foreach (channel : p) same &= math::abs(channel - WINDOW_GREY) <= TOLERANCE;
				if (!same) stained++;
			}
		}
	}
	return stained;
}

// Whether the texel at `x`, `y` of the image and the four beside it all have no alpha; one off the image is not clear.
fn bool clear_around(screen::Image* image, int x, int y)
{
	if (x < 1 || y < 1 || x >= image.width - 1 || y >= image.height - 1) return false;
	int[2][5] around = { { x, y }, { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } };
	foreach (at : around)
	{
		if (image.pixels[(at[1] * image.width + at[0]) * 4 + 3] != 0) return false;
	}
	return true;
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
	for (int row = math::max(y, 0); row < math::min(y + h, frame.height); row++)
	{
		for (int column = math::max(x, 0); column < math::min(x + w, frame.width); column++)
		{
			int[3] p = frame.at(column, row);
			bool same = true;
			foreach (channel : p) same &= math::abs(channel - grey) <= TOLERANCE;
			if (!same) count++;
		}
	}
	return count;
}
