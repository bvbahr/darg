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
extern fn ZString darg_layout_field_name(CInt type, CInt field);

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

// The C3 name of a C field: camel case becomes snake case, as the binding names every field. One field is named
// otherwise on purpose, `type` of a body definition, which C3 spells `body_type` since `type` is a keyword there.
fn String c3_field_name(String c_type, String c_field)
{
	if (c_type == "b3BodyDef" && c_field == "type") return "body_type";
	DString name = dstring::temp();
	foreach (letter : c_field)
	{
		if (letter >= 'A' && letter <= 'Z')
		{
			name.append_char('_');
			name.append_char(letter - 'A' + 'a');
		}
		else
		{
			name.append_char(letter);
		}
	}
	return name.str_view();
}

fn String wanted_name(CInt type, String c_name, CInt field) => c3_field_name(c_name, darg_layout_field_name(type, field).str_view());

// What differs between the mirror and the C struct, or an empty string when nothing does: the size, the alignment,
// the number of fields and, field by field in declaration order, the name, offset and size.
macro String layout_problem($Type, String c_name)
{
	CInt type = find(c_name);
	if (type < 0) return string::tformat("the layout probe lists no %s", c_name);
	if ($Type::size != darg_layout_type_size(type)) return string::tformat("%s: C3 size %d, C size %d", c_name, $Type::size, darg_layout_type_size(type));
	if ($Type::alignment != darg_layout_type_alignment(type)) return string::tformat("%s: C3 alignment %d, C alignment %d", c_name, $Type::alignment, darg_layout_type_alignment(type));
	if ($Type::members.len != darg_layout_field_count(type)) return string::tformat("%s: C3 has %d fields, C has %d", c_name, $Type::members.len, darg_layout_field_count(type));
	CInt field = 0;
	$foreach $member : $Type::members:
		if ($member.name != wanted_name(type, c_name, field)) return string::tformat("%s field %d: C3 calls it %s, C calls it %s", c_name, field, $member.name, wanted_name(type, c_name, field));
		if ($member.offset != darg_layout_field_offset(
			type,
			field
		)) return string::tformat("%s.%s: C3 offset %d, C offset %d", c_name, $member.name, $member.offset, darg_layout_field_offset(type, field));
		if ($member.size != darg_layout_field_size(type, field)) return string::tformat("%s.%s: C3 size %d, C size %d", c_name, $member.name, $member.size, darg_layout_field_size(type, field));
		field++;
	$endforeach
	return "";
}

macro check_layout($Type, String c_name)
{
	checked_types++;
	String problem = layout_problem($Type, c_name);
	assert(problem.len == 0, "%s", problem);
}

// Two fields of one type in the other's places are the same size, alignment and offsets as the C struct, and only their
// names tell them from it.
struct SwappedCapsule
{
	Vec3 center2;
	Vec3 center1;
	float radius;
}

struct WrongNameCapsule
{
	Vec3 center1;
	Vec3 centre2;
	float radius;
}

fn void a_mirror_with_two_like_fields_swapped_is_refused() @test
{
	assert(layout_problem(Capsule, "b3Capsule").len == 0, "the real mirror of the capsule is refused");
	String swapped = layout_problem(SwappedCapsule, "b3Capsule");
	assert(swapped.len > 0 && swapped.contains("center1"), "a capsule with its centres swapped passes: %s", swapped);
	String misnamed = layout_problem(WrongNameCapsule, "b3Capsule");
	assert(misnamed.len > 0 && misnamed.contains("center2"), "a capsule with a field misnamed passes: %s", misnamed);
}

fn void c_names_become_the_names_the_binding_uses() @test
{
	assert(c3_field_name("b3WorldDef", "restitutionThreshold") == "restitution_threshold", "camel case");
	assert(c3_field_name("b3JointDef", "bodyIdA") == "body_id_a", "a letter at the end");
	assert(c3_field_name("b3Capsule", "center1") == "center1", "a digit");
	assert(c3_field_name("b3BodyDef", "type") == "body_type", "the body type");
	assert(c3_field_name("b3Filter", "type") == "type", "only the body definition's type is renamed");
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

	check_layout(MeshDef, "b3MeshDef");
	check_layout(MeshData, "b3MeshData");
	check_layout(QueryFilter, "b3QueryFilter");
	check_layout(RayResult, "b3RayResult");
	check_layout(ShapeProxy, "b3ShapeProxy");
	check_layout(TreeStats, "b3TreeStats");

	check_layout(ContactId, "b3ContactId");
	check_layout(ManifoldPoint, "b3ManifoldPoint");
	check_layout(Manifold, "b3Manifold");
	check_layout(ContactData, "b3ContactData");

	// A struct the probe lists that no check above names would leave this short.
	assert(checked_types == darg_layout_type_count(), "the probe lists %d structs, the test checks %d", darg_layout_type_count(), checked_types);
}

// The body type is an int in C, and the enum mirrors it so a definition's field is as wide.
fn void the_body_type_is_a_c_int() @test
{
	assert(BodyType::size == CInt::size, "BodyType is %d bytes, a C int is %d", BodyType::size, CInt::size);
	assert(BodyType.DYNAMIC.ordinal == 2, "b3_dynamicBody is 2");
}
