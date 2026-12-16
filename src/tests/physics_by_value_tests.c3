// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Box3D's small structs crossing by value, in both directions and among other arguments. physics/probe/by_value.c is
// compiled into the test target: its functions return what they are given, so a struct that reaches C3 changed was
// changed by a call, and a sum of weighted fields that disagrees names an argument that landed in the wrong place.
// Box3D's own by-value calls are then held against C's reading of the same defaults.
module darg::tests::physics_by_value_tests;

import darg::physics;
import std::core::mem;

extern fn Vec3 darg_echo_vec3(Vec3 value);
extern fn Quat darg_echo_quat(Quat value);
extern fn Transform darg_echo_transform(Transform value);
extern fn Matrix3 darg_echo_matrix3(Matrix3 value);
extern fn MassData darg_echo_mass_data(MassData value);
extern fn WorldId darg_echo_world_id(WorldId value);
extern fn BodyId darg_echo_body_id(BodyId value);
extern fn ShapeId darg_echo_shape_id(ShapeId value);
extern fn JointId darg_echo_joint_id(JointId value);
extern fn float darg_sum_mixed(float scale, BodyId body, Vec3 vector, CInt count, Transform transform, WorldId world);

extern fn void darg_copy_default_world_def(void* out);
extern fn void darg_copy_default_body_def(void* out);
extern fn void darg_copy_default_shape_def(void* out);
extern fn void darg_copy_default_wheel_joint_def(void* out);

// Same bytes. The structs under test have no padding, so a byte compare is a field compare.
macro bool same(a, b) => mem::equals(&a, &b, (sz)$Typeof(a)::size);

const Vec3 VECTOR = { 1.5f, -2.25f, 3.125f };
const Quat QUATERNION = { { 0.25f, -0.5f, 0.75f }, -1.0f };
const Transform TRANSFORM = { { 10.0f, 20.0f, 30.0f }, { { 0.125f, 0.25f, 0.375f }, 0.5f } };
const Matrix3 MATRIX = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 } };
const MassData MASS = { 12.5f, { 0.5f, -0.5f, 1.5f }, { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 } } };

fn void vectors_quaternions_and_transforms_round_trip() @test
{
	assert(same(darg_echo_vec3(VECTOR), VECTOR), "a 12-byte vector of floats");
	assert(same(darg_echo_quat(QUATERNION), QUATERNION), "a 16-byte quaternion");
	assert(same(darg_echo_transform(TRANSFORM), TRANSFORM), "a 28-byte transform, which C passes in memory");
	assert(same(darg_echo_matrix3(MATRIX), MATRIX), "a 36-byte matrix");
	assert(same(darg_echo_mass_data(MASS), MASS), "a 52-byte mass data");
}

fn void ids_round_trip() @test
{
	WorldId world = { 7, 9 };
	BodyId body = { 11, 3, 5 };
	ShapeId shape = { 12, 4, 6 };
	JointId joint = { 13, 5, 7 };
	assert(same(darg_echo_world_id(world), world), "a world id");
	assert(same(darg_echo_body_id(body), body), "a body id, an int and two shorts");
	assert(same(darg_echo_shape_id(shape), shape), "a shape id");
	assert(same(darg_echo_joint_id(joint), joint), "a joint id");
}

// Structs of the three kinds C sorts them into, between scalars: the weighted sum is C's own arithmetic on the fields
// as C received them.
fn void structs_among_other_arguments_arrive_in_place() @test
{
	BodyId body = { 11, 3, 5 };
	WorldId world = { 7, 9 };
	float got = darg_sum_mixed(0.5f, body, VECTOR, 4, TRANSFORM, world);
	float want = 0.5f * 4;
	want += 11.0f + 10.0f * 3 + 100.0f * 5;
	want += VECTOR.x + 2.0f * VECTOR.y + 3.0f * VECTOR.z;
	want += TRANSFORM.p.x + 2.0f * TRANSFORM.p.y + 3.0f * TRANSFORM.p.z;
	want += 4.0f * TRANSFORM.q.v.x + 5.0f * TRANSFORM.q.v.y + 6.0f * TRANSFORM.q.v.z + 7.0f * TRANSFORM.q.s;
	want += 7.0f + 10.0f * 9;
	assert(got == want, "the weighted sum is %g, C3 expected %g", got, want);
}

// Every field of two structs holds the same bytes, nested structs by their own fields: the bytes between fields are
// padding, which a by-value copy need not carry, and are not compared.
macro bool same_fields(a, b)
{
	$foreach $member : $Typeof(a)::members:
		$if @kindof(a.$member) == STRUCT:
			if (!same_fields(a.$member, b.$member)) return false;
		$else
			if (!mem::equals(&a.$member, &b.$member, (sz)$member.size)) return false;
		$endif
	$endforeach
	return true;
}

// A definition Box3D returns by value, which C returns through a hidden pointer as it is larger than registers carry,
// equals what C reads from the same call. Both copies are read through one mirror, so this shows the return crosses
// whole; that the mirror's fields are Box3D's, in name and place, is for the layout tests.
macro check_default($Type, String name, default_value, copy_default)
{
	$Type from_c3 = default_value;
	$Type from_c;
	copy_default(&from_c);
	assert(same_fields(from_c3, from_c), "%s: what C3 received differs from what C read", name);
}

fn void box3d_defaults_cross_by_value_whole() @test
{
	check_default(WorldDef, "b3WorldDef", physics::default_world_def(), &darg_copy_default_world_def);
	check_default(BodyDef, "b3BodyDef", physics::default_body_def(), &darg_copy_default_body_def);
	check_default(ShapeDef, "b3ShapeDef", physics::default_shape_def(), &darg_copy_default_shape_def);
	check_default(WheelJointDef, "b3WheelJointDef", physics::default_wheel_joint_def(), &darg_copy_default_wheel_joint_def);
}

// What the defaults hold is Box3D's, read through the mirrors: values a bump would change.
fn void the_defaults_hold_box3ds_values() @test
{
	WorldDef world = physics::default_world_def();
	assert(world.gravity.y == -10.0f, "the default gravity is -10 along y, got %g", world.gravity.y);
	assert(world.friction_callback == null, "the default world mixes friction by Box3D's own rule");
	BodyDef body = physics::default_body_def();
	assert(body.body_type == BodyType.STATIC, "a body is static until it is made dynamic");
	assert(body.rotation.s == 1.0f, "the default rotation is the identity, scalar last");
	ShapeDef shape = physics::default_shape_def();
	assert(shape.base_material.friction == 0.6f, "the default friction is 0.6, got %g", shape.base_material.friction);
	assert(shape.density == 1000.0f, "the default density is that of water, 1000 kg/m3, got %g", shape.density);
}
