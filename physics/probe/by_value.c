// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Test-only C for the binding's by-value tests (src/tests/physics_by_value_tests.c3): C functions that take and
// return Box3D's small structs by value, call a function pointer, and watch the threads that call into them, so a
// struct that crosses between C3 and C is proved to arrive as it was sent, in both directions and in company with
// other arguments. It is not an adapter: the game's binary links none of it.
#include "box3d/box3d.h"

#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

// ---- C to C3 and back: each returns what it was given ----

b3Vec3 darg_echo_vec3( b3Vec3 value ) { return value; }
b3Quat darg_echo_quat( b3Quat value ) { return value; }
b3Transform darg_echo_transform( b3Transform value ) { return value; }
b3Matrix3 darg_echo_matrix3( b3Matrix3 value ) { return value; }
b3MassData darg_echo_mass_data( b3MassData value ) { return value; }
b3WorldId darg_echo_world_id( b3WorldId value ) { return value; }
b3BodyId darg_echo_body_id( b3BodyId value ) { return value; }
b3ShapeId darg_echo_shape_id( b3ShapeId value ) { return value; }
b3JointId darg_echo_joint_id( b3JointId value ) { return value; }

// Structs of three register classes and the stack, mixed with scalars: the one number that comes back is a weighted
// sum, so a field that landed in the wrong place changes it.
float darg_sum_mixed( float scale, b3BodyId body, b3Vec3 vector, int count, b3Transform transform, b3WorldId world )
{
	float sum = scale * (float)count;
	sum += (float)body.index1 + 10.0f * (float)body.world0 + 100.0f * (float)body.generation;
	sum += vector.x + 2.0f * vector.y + 3.0f * vector.z;
	sum += transform.p.x + 2.0f * transform.p.y + 3.0f * transform.p.z;
	sum += 4.0f * transform.q.v.x + 5.0f * transform.q.v.y + 6.0f * transform.q.v.z + 7.0f * transform.q.s;
	sum += (float)world.index1 + 10.0f * (float)world.generation;
	return sum;
}

// ---- Box3D's defaults, as C reads them, copied byte for byte ----

void darg_copy_default_world_def( void* out ) { b3WorldDef value = b3DefaultWorldDef(); memcpy( out, &value, sizeof value ); }
void darg_copy_default_body_def( void* out ) { b3BodyDef value = b3DefaultBodyDef(); memcpy( out, &value, sizeof value ); }
void darg_copy_default_shape_def( void* out ) { b3ShapeDef value = b3DefaultShapeDef(); memcpy( out, &value, sizeof value ); }
void darg_copy_default_wheel_joint_def( void* out )
{
	b3WheelJointDef value = b3DefaultWheelJointDef();
	memcpy( out, &value, sizeof value );
}

// ---- C calls a C3 function through a pointer ----

float darg_call_friction( b3FrictionCallback* callback, float frictionA, uint64_t materialA, float frictionB, uint64_t materialB )
{
	return callback( frictionA, materialA, frictionB, materialB );
}

// ---- the threads a callback is called on ----

#define THREADS_MOST 64

static _Atomic uintptr_t threads[THREADS_MOST];

void darg_threads_reset( void )
{
	for ( int i = 0; i < THREADS_MOST; ++i )
	{
		atomic_store( threads + i, 0 );
	}
}

// Notes the calling thread in the first free slot, or finds it already there.
void darg_threads_note( void )
{
	uintptr_t self = (uintptr_t)pthread_self();
	for ( int i = 0; i < THREADS_MOST; ++i )
	{
		uintptr_t seen = atomic_load( threads + i );
		if ( seen == 0 && atomic_compare_exchange_strong( threads + i, &seen, self ) )
		{
			return;
		}
		if ( seen == self )
		{
			return;
		}
	}
}

int darg_threads_count( void )
{
	int count = 0;
	for ( int i = 0; i < THREADS_MOST; ++i )
	{
		count += atomic_load( threads + i ) != 0;
	}
	return count;
}
