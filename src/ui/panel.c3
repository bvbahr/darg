// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The overlay's panel: lines of text laid out by Nuklear (vendor/nuklear.c3l) in a window of one row for each line, and
// converted on the CPU to the render contract's screen layer (src/view/screen.c3). Nuklear never touches a device or the GPU
// here: it is given a font baked from a TrueType file in memory and no input at all, so the panel is a pure function from lines
// and the look's panel to triangles, and is tested with no window. What draws the triangles is src/gl's.
module darg::ui::panel;

import darg::view::look;
import darg::view::screen;
import nuklear;
import std::core::mem;

// The memory the converted panel is held in, fixed so that nothing is allocated for a frame: a panel of a few dozen rows is
// some thousands of vertices. A panel that does not fit is refused, never cut.
const usz VERTEX_BYTES = 256 * 1024;
const usz ELEMENT_BYTES = 128 * 1024;
const usz COMMAND_BYTES = 64 * 1024;
const usz MOST_RUNS = 64;

// What Nuklear draws a curve or a circle with, in segments; the panel has few and small ones.
const CUInt SEGMENTS = 22;

// Nuklear's default style, which the panel is laid out in: the gap round a window's rows and between them. Held here because
// the height of the window is the rows' and these.
const float WINDOW_PADDING = 4.0f;
const float ROW_SPACING = 4.0f;
const float BORDER = 2.0f;

// The farthest a window's edge may be from the frame's corner: Nuklear narrows a window's height to 16 bits unsigned and its
// coordinates to 16 bits signed (nuklear.h, nk_begin_titled and nk_panel_begin), so past this a panel is drawn wrong, not clipped.
const double MOST_EDGE = 32767.0;

faultdef FONT_REFUSED, CONTEXT_REFUSED, PANEL_TOO_LARGE, PANEL_OUT_OF_RANGE;

struct Panel
{
	nuklear::Context context;
	nuklear::FontAtlas atlas;
	nuklear::DrawNullTexture null_texture;
	screen::Image image;
	char[] vertex_memory;
	char[] element_memory;
	char[] command_memory;
	screen::Run[MOST_RUNS] runs;
	bool ready;
}

// Where the screen contract's `Vertex` keeps its position, its texture coordinates and its colour (held by panel_tests against
// the struct itself).
const usz POSITION_AT = 0;
const usz TEXCOORD_AT = 8;
const usz COLOUR_AT = 16;

// The vertex layout Nuklear converts to, ended by its marker.
nuklear::DrawVertexLayoutElement[4] layout = {
	{ nuklear::VERTEX_POSITION, nuklear::FORMAT_FLOAT, POSITION_AT },
	{ nuklear::VERTEX_TEXCOORD, nuklear::FORMAT_FLOAT, TEXCOORD_AT },
	{ nuklear::VERTEX_COLOR, nuklear::FORMAT_R8G8B8A8, COLOUR_AT },
	{ nuklear::VERTEX_ATTRIBUTE_COUNT, nuklear::FORMAT_COUNT, 0 },
};

// Bakes `font` (the bytes of a TrueType file) at `pixels` pixels high and makes a context that draws with it. The bytes need
// only be there for this call. The panel must not move once it is made. FONT_REFUSED if the font does not bake.
fn void? Panel.init(&self, char[] font, float pixels)
{
	*self = { };
	nuklear::font_atlas_init_default(&self.atlas);
	nuklear::font_atlas_begin(&self.atlas);
	nuklear::Font* made = nuklear::font_atlas_add_from_memory(&self.atlas, font.ptr, font.len, pixels, null);
	if (!made)
	{
		nuklear::font_atlas_clear(&self.atlas);
		return FONT_REFUSED~;
	}
	CInt width;
	CInt height;
	char* baked = nuklear::font_atlas_bake(&self.atlas, &width, &height, nuklear::FONT_ATLAS_RGBA32);
	if (!baked || width <= 0 || height <= 0)
	{
		nuklear::font_atlas_clear(&self.atlas);
		return FONT_REFUSED~;
	}
	// `font_atlas_end` frees the atlas's pixels, so the image is the panel's own copy.
	usz bytes = (usz)width * (usz)height * 4;
	char[] texels = mem::new_array(char, (sz)bytes);
	texels[..] = baked[:bytes];
	self.image = { .width = width, .height = height, .pixels = texels };
	nuklear::Handle texture = { .id = 0 };
	nuklear::font_atlas_end(&self.atlas, texture, &self.null_texture);
	nuklear::UserFont* user = (nuklear::UserFont*)((char*)made + nuklear::FONT_HANDLE_OFFSET);
	if (!nuklear::init_default(&self.context, user))
	{
		nuklear::font_atlas_clear(&self.atlas);
		free(self.image.pixels);
		*self = { };
		return CONTEXT_REFUSED~;
	}
	self.vertex_memory = mem::new_array(char, (sz)VERTEX_BYTES);
	self.element_memory = mem::new_array(char, (sz)ELEMENT_BYTES);
	self.command_memory = mem::new_array(char, (sz)COMMAND_BYTES);
	self.ready = true;
}

// Frees what the panel holds. Safe on a panel whose `init` failed or that is already free.
fn void Panel.free(&self)
{
	if (!self.ready) return;
	nuklear::free(&self.context);
	nuklear::font_atlas_clear(&self.atlas);
	free(self.image.pixels);
	free(self.vertex_memory);
	free(self.element_memory);
	free(self.command_memory);
	*self = { };
}

// The size of the window that holds `rows` rows of the look's height: its rows, the gaps between them, the padding round them
// and the border.
fn float height_of(look::Overlay* look, usz rows)
{
	float count = (float)rows;
	return count * look.row_pixels + (count > 0 ? count - 1.0f : 0.0f) * ROW_SPACING + 2.0f * WINDOW_PADDING + 2.0f * BORDER;
}

// The panel with `lines` as its rows, in the top left corner of the window at the look's margin, as a layer of triangles. The
// layer is the panel's until it makes another. PANEL_TOO_LARGE, with the panel left to make another, if the triangles do not
// fit the panel's memory or its runs, and PANEL_OUT_OF_RANGE, before Nuklear is given anything, if an edge of the window would
// be past what Nuklear holds (the look bounds each of its figures, not the rows the overlay's lines make of them, and the
// lines grow with the paths and the reload report, so only here are the whole window's edges known).
fn screen::Layer? Panel.compose(&self, String[] lines, look::Overlay* look)
{
	assert(self.ready, "composing with a panel that was not made");
	double right = (double)look.margin_pixels + (double)look.width_pixels;
	double bottom = (double)look.margin_pixels + (double)lines.len * (double)look.row_pixels + (double)(lines.len > 0 ? lines.len - 1 : 0) * ROW_SPACING + 2.0 * WINDOW_PADDING + 2.0 * BORDER;
	if (!(right <= MOST_EDGE && bottom <= MOST_EDGE)) return PANEL_OUT_OF_RANGE~;
	nuklear::Rect bounds = { look.margin_pixels, look.margin_pixels, look.width_pixels, height_of(look, lines.len) };
	if (nuklear::begin(&self.context, "overlay", bounds, nuklear::WINDOW_BORDER | nuklear::WINDOW_NO_SCROLLBAR | nuklear::WINDOW_NO_INPUT))
	{
		@pool()
		{
			foreach (line : lines)
			{
				nuklear::layout_row_dynamic(&self.context, look.row_pixels, 1);
				nuklear::label(&self.context, line.zstr_tcopy(), nuklear::TEXT_LEFT);
			}
		};
	}
	nuklear::end(&self.context);

	nuklear::Buffer commands;
	nuklear::Buffer vertices;
	nuklear::Buffer elements;
	nuklear::buffer_init_fixed(&commands, self.command_memory.ptr, self.command_memory.len);
	nuklear::buffer_init_fixed(&vertices, self.vertex_memory.ptr, self.vertex_memory.len);
	nuklear::buffer_init_fixed(&elements, self.element_memory.ptr, self.element_memory.len);
	nuklear::ConvertConfig config = {
		.global_alpha = 1.0f,
		.line_aa = nuklear::ANTI_ALIASING_ON,
		.shape_aa = nuklear::ANTI_ALIASING_ON,
		.circle_segment_count = SEGMENTS,
		.arc_segment_count = SEGMENTS,
		.curve_segment_count = SEGMENTS,
		.tex_null = self.null_texture,
		.vertex_layout = &layout,
		.vertex_size = screen::Vertex::size,
		.vertex_alignment = screen::Vertex::alignment,
	};
	CUInt converted = nuklear::convert(&self.context, &commands, &vertices, &elements, &config);
	if (converted != nuklear::CONVERT_SUCCESS)
	{
		nuklear::clear(&self.context);
		return PANEL_TOO_LARGE~;
	}
	nuklear::MemoryStatus vertex_status;
	nuklear::MemoryStatus element_status;
	nuklear::buffer_info(&vertex_status, &vertices);
	nuklear::buffer_info(&element_status, &elements);
	usz run_count;
	bool fits = true;
	for (nuklear::DrawCommand* command = nuklear::draw_begin(&self.context, &commands); command; command = nuklear::draw_next(command, &commands, &self.context))
	{
		if (command.elem_count == 0) continue;
		if (run_count == MOST_RUNS)
		{
			fits = false;
			break;
		}
		nuklear::Rect clip = command.clip_rect;
		self.runs[run_count++] = { command.elem_count, (int)clip.x, (int)clip.y, (int)clip.w, (int)clip.h };
	}
	nuklear::clear(&self.context);
	if (!fits) return PANEL_TOO_LARGE~;
	return {
		.image = self.image,
		.vertices = ((screen::Vertex*)self.vertex_memory.ptr)[:vertex_status.allocated / screen::Vertex::size],
		.indices = ((ushort*)self.element_memory.ptr)[:element_status.allocated / ushort::size],
		.runs = self.runs[:run_count],
	};
}
