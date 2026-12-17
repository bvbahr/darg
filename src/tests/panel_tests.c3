// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The overlay's panel (src/ui/panel.c3) as the triangles it makes, read with no window: Nuklear lays the lines out and converts
// them on the CPU, so where the text lands, whether the last row is cut, whether a line of the look's columns fits the panel and
// what a panel too large for its memory does are all read from the vertices. A glyph's corners sample the font's own texels and
// the window's shapes the one white texel Nuklear bakes beside them, which tells the text from the window.
module darg::tests::panel_tests;

import darg::tests::fixtures;
import darg::ui::panel;
import darg::view::look;
import darg::view::screen;
import std::math;

// The width of the anti-aliasing fringe Nuklear draws a border with, outside the edge it is given.
const float FRINGE = 2.0f;
// What Nuklear's default style puts between a window's edge and its first row, which `panel::height_of` is built on.
const float INSET = 2.0f + 4.0f;

fn look::Overlay shipped() => fixtures::read_look().overlay;

// Makes the panel in `into`, the caller's own storage: a panel must not move once it is made.
fn void make(panel::Panel* into)
{
	look::Overlay look = shipped();
	assert(!@catch(into.init(fixtures::shipped_font(), look.font_pixels)), "the shipped font did not bake");
}

// The box round the vertices drawn from the font (`glyphs`) or from the window's own shapes.
struct Extent
{
	float left;
	float top;
	float right;
	float bottom;
	usz count;
}

fn Extent extent(panel::Panel* panel, screen::Layer* layer, bool glyphs)
{
	Extent box = { 1.0e30f, 1.0e30f, -1.0e30f, -1.0e30f, 0 };
	foreach (vertex : layer.vertices)
	{
		bool plain = vertex.u == panel.null_texture.uv.x && vertex.v == panel.null_texture.uv.y;
		if (plain == glyphs) continue;
		box.left = math::min(box.left, vertex.x);
		box.top = math::min(box.top, vertex.y);
		box.right = math::max(box.right, vertex.x);
		box.bottom = math::max(box.bottom, vertex.y);
		box.count++;
	}
	return box;
}

// The layout Nuklear is told to convert to is the struct the renderer reads.
fn void the_vertex_layout_is_the_screen_contracts_vertex() @test
{
	assert(screen::Vertex::size == 20 && screen::Vertex::alignment == 4, "the vertex is %d bytes aligned to %d", screen::Vertex::size, screen::Vertex::alignment);
	usz found;
	$foreach $member : screen::Vertex::members:
		if ($member.name == "x")
		{
			assert($member.offset == panel::POSITION_AT, "x is at %d", $member.offset);
			found++;
		}
		if ($member.name == "u")
		{
			assert($member.offset == panel::TEXCOORD_AT, "u is at %d", $member.offset);
			found++;
		}
		if ($member.name == "colour")
		{
			assert($member.offset == panel::COLOUR_AT, "colour is at %d", $member.offset);
			found++;
		}
	$endforeach
	assert(found == 3, "found %d of the three", found);
}

fn void the_font_bakes_to_an_image_with_ink_in_it() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	@pool()
	{
		screen::Layer layer = panel.compose({ "speed" }, &&shipped())!!;
		assert(layer.image.width > 0 && layer.image.height > 0, "the image is %d by %d", layer.image.width, layer.image.height);
		assert(layer.image.pixels.len == (usz)layer.image.width * (usz)layer.image.height * 4, "the image holds %d bytes", layer.image.pixels.len);
		usz inked;
		for (usz at = 3; at < layer.image.pixels.len; at += 4) inked += layer.image.pixels[at] > 0 ? 1 : 0;
		assert(inked > 100 && inked < layer.image.pixels.len / 4, "%d texels of %d are inked", inked, layer.image.pixels.len / 4);
	};
}

fn void a_panel_is_triangles_that_index_what_they_hold() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	@pool()
	{
		screen::Layer layer = panel.compose({ "speed  36.0 km/h", "gear   3" }, &&shipped())!!;
		assert(layer.vertices.len > 20, "%d vertices", layer.vertices.len);
		assert(layer.indices.len % 3 == 0, "%d indices are not whole triangles", layer.indices.len);
		foreach (index : layer.indices) assert(index < layer.vertices.len, "index %d of %d vertices", index, layer.vertices.len);
		usz drawn;
		foreach (run : layer.runs) drawn += run.elements;
		assert(drawn == layer.indices.len, "the runs draw %d of %d indices", drawn, layer.indices.len);
		assert(layer.triangles() == layer.indices.len / 3, "the layer counts %d triangles", layer.triangles());
	};
}

fn void the_window_stands_at_the_margin_and_the_width_of_the_look() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	look::Overlay look = shipped();
	@pool()
	{
		screen::Layer layer = panel.compose({ "speed  36.0 km/h", "gear   3" }, &look)!!;
		Extent window = extent(&panel, &layer, false);
		float height = panel::height_of(&look, 2);
		// The overlay's own height, a score of rows, where an error in the gap between two of them is a score of pixels.
		String[18] rows;
		foreach (&row : rows) *row = "";
		rows[17] = "WWWWWWWWWW";
		screen::Layer tall = panel.compose(&rows, &look)!!;
		// The window holds its rows by Nuklear's own style, counted here by hand (the border and padding, the rows, four between).
		Extent tall_window = extent(&panel, &tall, false);
		float held = look.margin_pixels + 2.0f * INSET + 18.0f * look.row_pixels + 17.0f * 4.0f;
		assert(math::abs(tall_window.bottom - held) < FRINGE, "the window of %d rows ends at %g, where its rows end at %g", rows.len, tall_window.bottom, held);
		Extent last = extent(&panel, &tall, true);
		float last_top = look.margin_pixels + INSET + 17.0f * (look.row_pixels + 4.0f);
		assert(last.count >= 10 * 4 && last.top >= last_top - 1.0f
			&& last.bottom <= last_top + look.row_pixels
				+ 1.0f, "the last of %d rows has %d corners spanning %g to %g, its row %g to %g", rows.len, last.count, last.top, last.bottom, last_top, last_top + look.row_pixels);
		assert(math::abs(
			window.left - look.margin_pixels
		) < FRINGE && math::abs(window.top - look.margin_pixels) < FRINGE, "the window starts at %g, %g, not the margin %g", window.left, window.top, look.margin_pixels);
		assert(math::abs(window.right - (look.margin_pixels + look.width_pixels)) < FRINGE, "the window ends at %g, not %g", window.right, look.margin_pixels + look.width_pixels);
		assert(math::abs(window.bottom - (look.margin_pixels + height)) < FRINGE, "the window ends at %g, not %g", window.bottom, look.margin_pixels + height);
	};
}

// Rows are drawn where the look puts them, the last one too: Nuklear leaves out a widget the window does not hold, so a window
// too short for its rows would show fewer of them.
fn void the_last_row_is_drawn_in_its_place_and_not_cut() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	look::Overlay look = shipped();
	@pool()
	{
		screen::Layer none = panel.compose({ "", "", "", "" }, &look)!!;
		assert(extent(&panel, &none, true).count == 0, "four blank rows have text");
		screen::Layer words = panel.compose({ "", "", "", "WWWWWWWWWW" }, &look)!!;
		Extent text = extent(&panel, &words, true);
		assert(text.count >= 10 * 4, "ten letters are %d corners", text.count);
		float row_top = look.margin_pixels + INSET + 3.0f * (look.row_pixels + 4.0f);
		float row_bottom = row_top + look.row_pixels;
		assert(text.top >= row_top - 1.0f && text.bottom <= row_bottom + 1.0f, "the last row's text spans %g to %g, its row %g to %g", text.top, text.bottom, row_top, row_bottom);
		assert(text.bottom - text.top > look.font_pixels * 0.5f, "the last row's text is %g pixels high of a %g pixel font", text.bottom - text.top, look.font_pixels);
	};
}

fn void a_line_of_the_looks_columns_fits_the_panel() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	look::Overlay look = shipped();
	@pool()
	{
		DString widest;
		widest.tinit();
		for (int i = 0; i < look.columns; i++) widest.append_char('W');
		screen::Layer full = panel.compose({ widest.str_view() }, &look)!!;
		Extent text = extent(&panel, &full, true);
		float edge = look.margin_pixels + look.width_pixels - INSET;
		assert(text.right <= edge, "a line of %d columns reaches %g, past the panel's inner edge %g", look.columns, text.right, edge);
		// What the look's width rule assumes of this font and of the panel's chrome (look::OVERLAY_ADVANCE_PER_PIXEL, _CHROME_PIXELS).
		float advance = (text.right - text.left) / (float)look.columns;
		assert(advance <= look.font_pixels
			* look::OVERLAY_ADVANCE_PER_PIXEL, "the font's widest advance is %g of a %g pixel font, past the look's rule of %g", advance, look.font_pixels, look::OVERLAY_ADVANCE_PER_PIXEL);
		assert(look::OVERLAY_CHROME_PIXELS == 2.0f * INSET, "the look takes %g pixels of chrome, the panel's is %g", look::OVERLAY_CHROME_PIXELS, 2.0f * INSET);
		// The look's columns are not a loose bound: a few more would not fit.
		DString wider;
		wider.tinit();
		for (int i = 0; i < look.columns + 8; i++) wider.append_char('W');
		screen::Layer over = panel.compose({ wider.str_view() }, &look)!!;
		assert(extent(&panel, &over, true).right > edge, "%d columns still fit, so the look's %d are well short of the panel", look.columns + 8, look.columns);
	};
}

// Each of the look's figures within its bound and their rows past Nuklear's 16 bits: refused before Nuklear sees it, and the
// next, smaller panel is made (the frame loop hides the overlay on a refusal and goes on, as it does for a panel too large).
fn void a_panel_past_nuklears_coordinates_is_refused_before_nuklear_and_the_next_one_is_made() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	look::Overlay look = shipped();
	look.row_pixels = 8192.0f;
	@pool()
	{
		String[] rows = mem::talloc_array(String, 16);
		foreach (&line : rows) *line = "speed";
		screen::Layer? refused = panel.compose(rows, &look);
		assert(@catch(refused) == panel::PANEL_OUT_OF_RANGE, "16 rows of 8192 pixels, 131144 high, were not refused as out of range");
		look = shipped();
		look.margin_pixels = 8192.0f;
		look.width_pixels = 8192.0f;
		String[] few = { "speed" };
		assert(!@catch(panel.compose(few, &look)), "a panel of the least rows at the largest margin and width, 16384 across, was refused");
		look = shipped();
		screen::Layer again = panel.compose({ "speed" }, &look)!!;
		assert(again.vertices.len > 0, "the panel made nothing after a refusal");
	};
}

fn void a_panel_too_large_for_its_memory_is_refused_and_the_next_one_is_made() @test
{
	panel::Panel panel;
	make(&panel);
	defer panel.free();
	look::Overlay look = shipped();
	// Rows of 8 pixels, so that the window stays within Nuklear's coordinates and what is refused is the panel's memory.
	look.row_pixels = 8.0f;
	@pool()
	{
		String[] many = mem::talloc_array(String, 2500);
		foreach (&line : many) *line = "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW";
		screen::Layer? refused = panel.compose(many, &look);
		assert(@catch(refused) == panel::PANEL_TOO_LARGE, "a panel of 2500 full rows was not refused");
		screen::Layer again = panel.compose({ "speed" }, &look)!!;
		assert(again.vertices.len > 0, "the panel made nothing after a refusal");
	};
}
