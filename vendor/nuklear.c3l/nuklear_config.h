// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What Nuklear is built with, which decides the layout of what the C3 binding (nuklear.c3i) mirrors. The implementation
// (nuklear_impl.c) and the test-only probe that states the layout (src/ui/probe/nuklear_layout.c) both include this, so the layout
// the probe reports is the one the library has.
//
// On: the standard fixed-width types, malloc for the allocator, the vertex buffer output that nk_convert fills, and the
// baking of a TrueType font (the font is content, baked at start). Off: the default font, standard IO, varargs formats,
// command userdata and 32-bit draw indices, none of which the overlay uses.
#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
