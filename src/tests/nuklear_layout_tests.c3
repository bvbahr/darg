// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The C3 mirrors of Nuklear's structs and the constants the binding spells (vendor/nuklear.c3l/nuklear.c3i) against the C
// compiler's own figures. src/ui/probe/nuklear_layout.c is compiled into the test target and reports the size, alignment and every
// field's offset and size as the C compiler computed them from Nuklear's header and the flags the library is built with, so
// none of the figures is typed here. A mirror whose struct has another size, another alignment or a field elsewhere fails by
// name, as does a constant that is another value in the header: a bump of Nuklear or a changed flag is seen here and not as a
// garbled panel.
module darg::tests::nuklear_layout_tests;

import nuklear;

extern fn CInt darg_nuklear_type_count();
extern fn ZString darg_nuklear_type_name(CInt type);
extern fn usz darg_nuklear_type_size(CInt type);
extern fn usz darg_nuklear_type_alignment(CInt type);
extern fn CInt darg_nuklear_field_count(CInt type);
extern fn usz darg_nuklear_field_offset(CInt type, CInt field);
extern fn usz darg_nuklear_field_size(CInt type, CInt field);
extern fn ZString darg_nuklear_field_name(CInt type, CInt field);
extern fn usz darg_nuklear_font_handle_offset();
extern fn CInt darg_nuklear_constant_count();
extern fn ZString darg_nuklear_constant_name(CInt constant);
extern fn long darg_nuklear_constant_value(CInt constant);

// How many mirrors check_layout has been asked for, so a struct the probe lists and no test checks is seen.
int checked_types;

fn CInt find(String c_name)
{
	for (CInt type = 0; type < darg_nuklear_type_count(); type++)
	{
		if (darg_nuklear_type_name(type).str_view() == c_name) return type;
	}
	return -1;
}

// The C3 name of a C field: the binding spells them in lower case.
fn String c3_field_name(String c_field)
{
	DString name = dstring::temp();
	foreach (letter : c_field) name.append_char(letter >= 'A' && letter <= 'Z' ? letter - 'A' + 'a' : letter);
	return name.str_view();
}

// What differs between a mirror and the C struct, or an empty string when nothing does: the size, the alignment, the number of
// fields and, field by field in declaration order, the name, offset and size.
macro String layout_problem($Type, String c_name)
{
	CInt type = find(c_name);
	if (type < 0) return string::tformat("the layout probe lists no %s", c_name);
	if ($Type::size != darg_nuklear_type_size(type)) return string::tformat("%s: C3 size %d, C size %d", c_name, $Type::size, darg_nuklear_type_size(type));
	if ($Type::alignment < darg_nuklear_type_alignment(
		type
	) || $Type::alignment % darg_nuklear_type_alignment(type) != 0) return string::tformat("%s: C3 alignment %d, C alignment %d", c_name, $Type::alignment, darg_nuklear_type_alignment(type));
	if ($Type::members.len != darg_nuklear_field_count(type)) return string::tformat("%s: C3 has %d fields, C has %d", c_name, $Type::members.len, darg_nuklear_field_count(type));
	CInt field = 0;
	$foreach $member : $Type::members:
		{
			String wanted = c3_field_name(darg_nuklear_field_name(type, field).str_view());
			if ($member.name != wanted) return string::tformat("%s field %d: C3 calls it %s, C calls it %s", c_name, field, $member.name, wanted);
			if ($member.offset != darg_nuklear_field_offset(
				type,
				field
			)) return string::tformat("%s.%s: C3 offset %d, C offset %d", c_name, $member.name, $member.offset, darg_nuklear_field_offset(type, field));
			if ($member.size != darg_nuklear_field_size(type, field)) return string::tformat("%s.%s: C3 size %d, C size %d", c_name, $member.name, $member.size, darg_nuklear_field_size(type, field));
			field++;
		}
	$endforeach
	return "";
}

macro check_layout($Type, String c_name)
{
	checked_types++;
	String problem = layout_problem($Type, c_name);
	assert(problem.len == 0, "%s", problem);
}

// Storage the size of a C struct whose fields C3 never reaches: only the size, and an alignment its pointers can be placed at.
macro String storage_problem($Type, String c_name)
{
	CInt type = find(c_name);
	if (type < 0) return string::tformat("the layout probe lists no %s", c_name);
	if ($Type::size != darg_nuklear_type_size(type)) return string::tformat("%s: the storage is %d bytes, the struct %d", c_name, $Type::size, darg_nuklear_type_size(type));
	if ($Type::alignment % darg_nuklear_type_alignment(
		type
	) != 0) return string::tformat("%s: the storage is aligned to %d, the struct to %d", c_name, $Type::alignment, darg_nuklear_type_alignment(type));
	return "";
}

macro check_storage($Type, String c_name)
{
	checked_types++;
	String problem = storage_problem($Type, c_name);
	assert(problem.len == 0, "%s", problem);
}

// Two fields of one type in the other's places are the same size, alignment and offsets as the C struct, and only their names tell
// them from it.
struct SwappedRect
{
	float y;
	float x;
	float w;
	float h;
}

struct ShortHandle
{
	void* ptr;
}

fn void a_mirror_with_two_like_fields_swapped_or_a_field_short_is_refused() @test
{
	assert(layout_problem(nuklear::Rect, "nk_rect").len == 0, "the real mirror of the rectangle is refused");
	String swapped = layout_problem(SwappedRect, "nk_rect");
	assert(swapped.len > 0 && swapped.contains("y"), "a rectangle with its x and y swapped passes: %s", swapped);
	String shorter = layout_problem(ShortHandle, "nk_handle");
	assert(shorter.len > 0 && shorter.contains("fields"), "a handle without its id passes: %s", shorter);
	assert(storage_problem(char[10], "nk_buffer").len > 0, "storage of the wrong size passes");
}

fn void every_mirror_has_the_layout_of_its_c_struct() @test
{
	checked_types = 0;
	check_storage(nuklear::Context, "nk_context");
	check_storage(nuklear::FontAtlas, "nk_font_atlas");
	check_storage(nuklear::Buffer, "nk_buffer");
	check_layout(nuklear::Vec2, "nk_vec2");
	check_layout(nuklear::Rect, "nk_rect");
	check_layout(nuklear::Handle, "nk_handle");
	check_layout(nuklear::DrawNullTexture, "nk_draw_null_texture");
	check_layout(nuklear::DrawVertexLayoutElement, "nk_draw_vertex_layout_element");
	check_layout(nuklear::ConvertConfig, "nk_convert_config");
	check_layout(nuklear::DrawCommand, "nk_draw_command");
	check_layout(nuklear::MemoryStatus, "nk_memory_status");
	// A struct the probe lists that no check above names would leave this short.
	assert(checked_types == darg_nuklear_type_count(), "the probe lists %d structs, the test checks %d", darg_nuklear_type_count(), checked_types);
}

fn void the_font_handle_is_where_nuklear_keeps_it() @test
{
	assert(nuklear::FONT_HANDLE_OFFSET == darg_nuklear_font_handle_offset(), "C puts the user font at %d of a font, the binding at %d", darg_nuklear_font_handle_offset(), nuklear::FONT_HANDLE_OFFSET);
}

struct Constant
{
	String name;
	long value;
}

// c3fmt off
const Constant[*] BOUND = {
	{ "NK_ANTI_ALIASING_OFF", nuklear::ANTI_ALIASING_OFF },
	{ "NK_ANTI_ALIASING_ON", nuklear::ANTI_ALIASING_ON },
	{ "NK_FONT_ATLAS_ALPHA8", nuklear::FONT_ATLAS_ALPHA8 },
	{ "NK_FONT_ATLAS_RGBA32", nuklear::FONT_ATLAS_RGBA32 },
	{ "NK_VERTEX_POSITION", nuklear::VERTEX_POSITION },
	{ "NK_VERTEX_COLOR", nuklear::VERTEX_COLOR },
	{ "NK_VERTEX_TEXCOORD", nuklear::VERTEX_TEXCOORD },
	{ "NK_VERTEX_ATTRIBUTE_COUNT", nuklear::VERTEX_ATTRIBUTE_COUNT },
	{ "NK_FORMAT_FLOAT", nuklear::FORMAT_FLOAT },
	{ "NK_FORMAT_R8G8B8A8", nuklear::FORMAT_R8G8B8A8 },
	{ "NK_FORMAT_COUNT", nuklear::FORMAT_COUNT },
	{ "NK_WINDOW_BORDER", nuklear::WINDOW_BORDER },
	{ "NK_WINDOW_NO_SCROLLBAR", nuklear::WINDOW_NO_SCROLLBAR },
	{ "NK_WINDOW_TITLE", nuklear::WINDOW_TITLE },
	{ "NK_WINDOW_NO_INPUT", nuklear::WINDOW_NO_INPUT },
	{ "NK_TEXT_LEFT", nuklear::TEXT_LEFT },
	{ "NK_CONVERT_SUCCESS", nuklear::CONVERT_SUCCESS },
	{ "NK_CONVERT_INVALID_PARAM", nuklear::CONVERT_INVALID_PARAM },
	{ "NK_CONVERT_COMMAND_BUFFER_FULL", nuklear::CONVERT_COMMAND_BUFFER_FULL },
	{ "NK_CONVERT_VERTEX_BUFFER_FULL", nuklear::CONVERT_VERTEX_BUFFER_FULL },
	{ "NK_CONVERT_ELEMENT_BUFFER_FULL", nuklear::CONVERT_ELEMENT_BUFFER_FULL },
};
// c3fmt on

fn void every_constant_is_the_value_the_header_gives() @test
{
	assert(darg_nuklear_constant_count() == BOUND.len, "the probe holds %d constants, the test %d", darg_nuklear_constant_count(), BOUND.len);
	for (CInt i = 0; i < darg_nuklear_constant_count(); i++)
	{
		String name = darg_nuklear_constant_name(i).str_view();
		long value = darg_nuklear_constant_value(i);
		bool found;
		foreach (bound : BOUND)
		{
			if (bound.name != name) continue;
			found = true;
			assert(bound.value == value, "%s is %d in the header and %d in the binding", name, value, bound.value);
		}
		assert(found, "the probe holds %s, which the test does not pair", name);
	}
}
