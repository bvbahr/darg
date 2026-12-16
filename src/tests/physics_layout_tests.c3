// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The C3 mirrors of Box3D's structs against the C compiler's own layout of them. physics/probe/layout.c is compiled
// into the test target and reports the size, alignment and every field's offset and size as the C compiler computed
// them from Box3D's headers, so none of the figures is typed here. C3 gives each mirror's figures from its own
// declaration; a mirror whose struct has another size, another alignment or a field elsewhere fails by name.
module darg::tests::physics_layout_tests;

import darg::physics;

extern fn CInt darg_layout_type_count();
extern fn ZString darg_layout_type_name(CInt type);
extern fn usz darg_layout_type_size(CInt type);
extern fn usz darg_layout_type_alignment(CInt type);
extern fn CInt darg_layout_field_count(CInt type);
extern fn usz darg_layout_field_offset(CInt type, CInt field);
extern fn usz darg_layout_field_size(CInt type, CInt field);

// How many mirrors check_layout has been asked for, so a struct the probe lists and no test checks is seen.
int checked_types;

fn CInt find(String c_name)
{
	for (CInt type = 0; type < darg_layout_type_count(); type++)
	{
		if (darg_layout_type_name(type).str_view() == c_name) return type;
	}
	return -1;
}

// The mirror's size, alignment and, field by field in declaration order, offset and size equal the C struct's.
macro check_layout($Type, String c_name)
{
	CInt type = find(c_name);
	assert(type >= 0, "the layout probe lists no %s", c_name);
	checked_types++;
	assert($Type::size == darg_layout_type_size(type), "%s: C3 size %d, C size %d", c_name, $Type::size, darg_layout_type_size(type));
	assert($Type::alignment == darg_layout_type_alignment(type), "%s: C3 alignment %d, C alignment %d", c_name, $Type::alignment, darg_layout_type_alignment(type));
	assert($Type::members.len == darg_layout_field_count(type), "%s: C3 has %d fields, C has %d", c_name, $Type::members.len, darg_layout_field_count(type));
	CInt field = 0;
	$foreach $member : $Type::members:
		assert($member.offset == darg_layout_field_offset(type, field), "%s field %d: C3 offset %d, C offset %d", c_name, field, $member.offset, darg_layout_field_offset(type, field));
		assert($member.size == darg_layout_field_size(type, field), "%s field %d: C3 size %d, C size %d", c_name, field, $member.size, darg_layout_field_size(type, field));
		field++;
	$endforeach
}

fn void every_mirror_has_the_layout_of_its_c_struct() @test
{
	checked_types = 0;
	check_layout(Vec3, "b3Vec3");
	check_layout(Quat, "b3Quat");
	check_layout(Transform, "b3Transform");
	check_layout(Matrix3, "b3Matrix3");
	check_layout(Aabb, "b3AABB");
	check_layout(Plane, "b3Plane");

	check_layout(WorldId, "b3WorldId");
	check_layout(BodyId, "b3BodyId");
	check_layout(ShapeId, "b3ShapeId");
	check_layout(JointId, "b3JointId");

	check_layout(Capacity, "b3Capacity");
	check_layout(WorldDef, "b3WorldDef");
	check_layout(MotionLocks, "b3MotionLocks");
	check_layout(BodyDef, "b3BodyDef");
	check_layout(MassData, "b3MassData");

	check_layout(Filter, "b3Filter");
	check_layout(SurfaceMaterial, "b3SurfaceMaterial");
	check_layout(ShapeDef, "b3ShapeDef");
	check_layout(Sphere, "b3Sphere");
	check_layout(Capsule, "b3Capsule");
	check_layout(HullData, "b3HullData");
	check_layout(HullVertex, "b3HullVertex");
	check_layout(HullHalfEdge, "b3HullHalfEdge");
	check_layout(HullFace, "b3HullFace");
	check_layout(BoxHull, "b3BoxHull");

	check_layout(JointDef, "b3JointDef");
	check_layout(WheelJointDef, "b3WheelJointDef");

	// A struct the probe lists that no check above names would leave this short.
	assert(checked_types == darg_layout_type_count(), "the probe lists %d structs, the test checks %d", darg_layout_type_count(), checked_types);
}

// The body type is an int in C, and the enum mirrors it so a definition's field is as wide.
fn void the_body_type_is_a_c_int() @test
{
	assert(BodyType::size == CInt::size, "BodyType is %d bytes, a C int is %d", BodyType::size, CInt::size);
	assert(BodyType.DYNAMIC.ordinal == 2, "b3_dynamicBody is 2");
}
