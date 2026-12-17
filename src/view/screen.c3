// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The render contract's screen-space layer: what is drawn over the finished frame, in window pixels, with no depth and nothing
// of the world. The contract is plain data, the triangles of a layer as a vertex and index list, the runs of them that share a
// clip rectangle, and the one image they sample, so that what makes a layer (src/ui/panel.c3) and what draws it (src/gl) know
// nothing of each other. The window's own frame loop is the only place that draws a layer, after everything else; the simulation
// never sees one (D-F3G7J4PTL2L7V7IN). Colours are as authored on the screen (sRGB), and are written as they are.
module darg::view::screen;

// One corner of a triangle: where it is in window pixels, from the top left, where it samples the image (0 to 1), and its
// colour as four bytes, red first, which the image's texel is multiplied by.
struct Vertex
{
	float x;
	float y;
	float u;
	float v;
	char[4] colour;
}

// `elements` consecutive indices drawn within the clip rectangle at `x`, `y` (the top left, in window pixels), `width` by `height`.
struct Run
{
	uint elements;
	int x;
	int y;
	int width;
	int height;
}

// The image the layer samples: `width` by `height` texels of four bytes, red first, the first row at the top. Whoever holds the
// layer holds it, and a layer made again from the same panel names the same pixels: the renderer uploads them once.
struct Image
{
	int width;
	int height;
	char[] pixels;
}

// Triangles over the frame. `indices` index `vertices`; each run takes the next of them in order. All are borrowed, from the
// panel that made the layer, until it makes another.
struct Layer
{
	Image image;
	Vertex[] vertices;
	ushort[] indices;
	Run[] runs;
}

// How many triangles the layer draws.
fn usz Layer.triangles(&self)
{
	usz elements;
	foreach (run : self.runs) elements += run.elements;
	return elements / 3;
}
