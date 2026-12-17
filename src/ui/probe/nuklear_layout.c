// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Test-only C, compiled into the test target by the C compiler that reads Nuklear's header with the flags the library is
// built with (vendor/nuklear.c3l/nuklear_config.h): it states what the C layout of every Nuklear struct that crosses the
// binding is, and the value of every constant the binding spells, so src/tests/nuklear_layout_tests.c3 can hold the C3 mirrors in
// vendor/nuklear.c3l/nuklear.c3i against figures the compiler computed and nobody typed. It is not an adapter: the game's
// binary links none of it.
//
// A struct that C3 mirrors field for field is listed with its fields in declaration order, and the C3 test pairs fields by
// position and holds each pair's names to each other. A struct C3 holds as storage only (the context, the font atlas, the
// buffer) is listed with no fields, for its size and alignment. A field missing from a list that changes the size of its struct
// fails the test through the size; the lists are therefore to be read against nuklear.h on a bump.
#include "nuklear_config.h"
#include "nuklear.h"

#include <stddef.h>

#define FIELDS_nk_context( X )
#define FIELDS_nk_font_atlas( X )
#define FIELDS_nk_buffer( X )
#define FIELDS_nk_vec2( X ) X( struct nk_vec2, x ) X( struct nk_vec2, y )
#define FIELDS_nk_rect( X ) X( struct nk_rect, x ) X( struct nk_rect, y ) X( struct nk_rect, w ) X( struct nk_rect, h )
#define FIELDS_nk_handle( X ) X( nk_handle, ptr ) X( nk_handle, id )
#define FIELDS_nk_draw_null_texture( X ) X( struct nk_draw_null_texture, texture ) X( struct nk_draw_null_texture, uv )
#define FIELDS_nk_draw_vertex_layout_element( X )                                                                      \
	X( struct nk_draw_vertex_layout_element, attribute ) X( struct nk_draw_vertex_layout_element, format )             \
	X( struct nk_draw_vertex_layout_element, offset )
#define FIELDS_nk_convert_config( X )                                                                                  \
	X( struct nk_convert_config, global_alpha ) X( struct nk_convert_config, line_AA )                                 \
	X( struct nk_convert_config, shape_AA ) X( struct nk_convert_config, circle_segment_count )                        \
	X( struct nk_convert_config, arc_segment_count ) X( struct nk_convert_config, curve_segment_count )               \
	X( struct nk_convert_config, tex_null ) X( struct nk_convert_config, vertex_layout )                               \
	X( struct nk_convert_config, vertex_size ) X( struct nk_convert_config, vertex_alignment )
#define FIELDS_nk_draw_command( X )                                                                                    \
	X( struct nk_draw_command, elem_count ) X( struct nk_draw_command, clip_rect ) X( struct nk_draw_command, texture )
#define FIELDS_nk_memory_status( X )                                                                                   \
	X( struct nk_memory_status, memory ) X( struct nk_memory_status, type ) X( struct nk_memory_status, size )         \
	X( struct nk_memory_status, allocated ) X( struct nk_memory_status, needed ) X( struct nk_memory_status, calls )

// Every struct the binding mirrors or holds the room of: the keyword that names it (none for the typedef of a union) and its name.
#define TYPES( T )                                                                                                     \
	T( struct, nk_context ) T( struct, nk_font_atlas ) T( struct, nk_buffer ) T( struct, nk_vec2 ) T( struct, nk_rect ) \
	T( , nk_handle ) T( struct, nk_draw_null_texture ) T( struct, nk_draw_vertex_layout_element )                 \
	T( struct, nk_convert_config ) T( struct, nk_draw_command ) T( struct, nk_memory_status )

// What the binding takes as a plain C type: the sizes of nk_size, nk_flags and the draw index, and a bool as an int.
_Static_assert( sizeof( nk_size ) == sizeof( size_t ), "the binding mirrors nk_size as usz" );
_Static_assert( sizeof( nk_flags ) == 4, "the binding passes nk_flags as a C unsigned int" );
_Static_assert( sizeof( nk_bool ) == sizeof( int ), "the binding returns nk_bool as a C int" );
_Static_assert( sizeof( enum nk_anti_aliasing ) == sizeof( int ), "the binding mirrors enums as C ints" );
_Static_assert( sizeof( nk_draw_index ) == 2, "the overlay's draw indices are 16 bits" );

#define OFFSET( type, field ) offsetof( type, field ),
#define SIZE( type, field ) sizeof( ( (type*)0 )->field ),
#define NAME( type, field ) #field,

#define DECLARE( keyword, type )                                                                                       \
	static const size_t offsets_##type[] = { 0, FIELDS_##type( OFFSET ) };                                             \
	static const size_t sizes_##type[] = { 0, FIELDS_##type( SIZE ) };                                                 \
	static const char* const names_##type[] = { "", FIELDS_##type( NAME ) };
TYPES( DECLARE )

#define ROW( keyword, type )                                                                                           \
	{ #type, sizeof( keyword type ), _Alignof( keyword type ),                                                         \
	  (int)( sizeof offsets_##type / sizeof offsets_##type[0] ) - 1, offsets_##type + 1, sizes_##type + 1,             \
	  names_##type + 1 },

static const struct
{
	const char* name;
	size_t size;
	size_t alignment;
	int fieldCount;
	const size_t* offsets;
	const size_t* sizes;
	const char* const* names;
} rows[] = { TYPES( ROW ) };

#define ROW_COUNT ( (int)( sizeof rows / sizeof rows[0] ) )

// The scalar views of the table, so no struct crosses to read what a struct's layout is.
int darg_nuklear_type_count( void )
{
	return ROW_COUNT;
}

const char* darg_nuklear_type_name( int type )
{
	return rows[type].name;
}

size_t darg_nuklear_type_size( int type )
{
	return rows[type].size;
}

size_t darg_nuklear_type_alignment( int type )
{
	return rows[type].alignment;
}

int darg_nuklear_field_count( int type )
{
	return rows[type].fieldCount;
}

size_t darg_nuklear_field_offset( int type, int field )
{
	return rows[type].offsets[field];
}

size_t darg_nuklear_field_size( int type, int field )
{
	return rows[type].sizes[field];
}

// The field's name in the C struct, as the X-macro lists it: the compiler has checked that the struct has the field.
const char* darg_nuklear_field_name( int type, int field )
{
	return rows[type].names[field];
}

// Where the `nk_user_font` that a context draws text with sits in an `nk_font`.
size_t darg_nuklear_font_handle_offset( void )
{
	return offsetof( struct nk_font, handle );
}

// The constants the binding spells, by name, so the C3 test can pair each with the value it declares.
#define CONSTANT( name ) { #name, (long)( name ) },
static const struct
{
	const char* name;
	long value;
} constants[] = {
	CONSTANT( NK_ANTI_ALIASING_OFF ) CONSTANT( NK_ANTI_ALIASING_ON ) CONSTANT( NK_FONT_ATLAS_ALPHA8 )
	CONSTANT( NK_FONT_ATLAS_RGBA32 ) CONSTANT( NK_VERTEX_POSITION ) CONSTANT( NK_VERTEX_COLOR )
	CONSTANT( NK_VERTEX_TEXCOORD ) CONSTANT( NK_VERTEX_ATTRIBUTE_COUNT ) CONSTANT( NK_FORMAT_FLOAT )
	CONSTANT( NK_FORMAT_R8G8B8A8 ) CONSTANT( NK_FORMAT_COUNT ) CONSTANT( NK_WINDOW_BORDER )
	CONSTANT( NK_WINDOW_NO_SCROLLBAR ) CONSTANT( NK_WINDOW_TITLE ) CONSTANT( NK_WINDOW_NO_INPUT )
	CONSTANT( NK_TEXT_LEFT ) CONSTANT( NK_CONVERT_SUCCESS ) CONSTANT( NK_CONVERT_INVALID_PARAM )
	CONSTANT( NK_CONVERT_COMMAND_BUFFER_FULL ) CONSTANT( NK_CONVERT_VERTEX_BUFFER_FULL )
	CONSTANT( NK_CONVERT_ELEMENT_BUFFER_FULL )
};

int darg_nuklear_constant_count( void )
{
	return (int)( sizeof constants / sizeof constants[0] );
}

const char* darg_nuklear_constant_name( int constant )
{
	return constants[constant].name;
}

long darg_nuklear_constant_value( int constant )
{
	return constants[constant].value;
}
