// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Test-only C, compiled into the test target by the C compiler that builds Box3D's headers' consumers: it states what
// the C layout of every Box3D struct that crosses the binding is, so src/tests/physics_layout_tests.c3 can hold the C3
// mirrors in src/physics/types.c3 against figures the compiler computed and nobody typed. It is not an adapter: the
// game's binary links none of it.
//
// A type is listed with its fields in declaration order; the C3 test pairs fields by position and holds each pair's
// names to each other. The size, alignment and every field's offset and size are the compiler's own, and each name is
// one the compiler found in the struct. A field missing from a list that changes the size of its struct fails the test
// through the size; the list is therefore to be read against types.h on a Box3D bump.
#include "box3d/box3d.h"

#include <stddef.h>
#include <stdint.h>

#define FIELDS_b3Vec3( X ) X( b3Vec3, x ) X( b3Vec3, y ) X( b3Vec3, z )
#define FIELDS_b3Quat( X ) X( b3Quat, v ) X( b3Quat, s )
#define FIELDS_b3Transform( X ) X( b3Transform, p ) X( b3Transform, q )
#define FIELDS_b3Matrix3( X ) X( b3Matrix3, cx ) X( b3Matrix3, cy ) X( b3Matrix3, cz )
#define FIELDS_b3AABB( X ) X( b3AABB, lowerBound ) X( b3AABB, upperBound )
#define FIELDS_b3Plane( X ) X( b3Plane, normal ) X( b3Plane, offset )

#define FIELDS_b3WorldId( X ) X( b3WorldId, index1 ) X( b3WorldId, generation )
#define FIELDS_b3BodyId( X ) X( b3BodyId, index1 ) X( b3BodyId, world0 ) X( b3BodyId, generation )
#define FIELDS_b3ShapeId( X ) X( b3ShapeId, index1 ) X( b3ShapeId, world0 ) X( b3ShapeId, generation )
#define FIELDS_b3JointId( X ) X( b3JointId, index1 ) X( b3JointId, world0 ) X( b3JointId, generation )

#define FIELDS_b3Capacity( X )                                                                                         \
	X( b3Capacity, staticShapeCount ) X( b3Capacity, dynamicShapeCount ) X( b3Capacity, staticBodyCount )              \
	X( b3Capacity, dynamicBodyCount ) X( b3Capacity, contactCount )

#define FIELDS_b3WorldDef( X )                                                                                         \
	X( b3WorldDef, gravity ) X( b3WorldDef, restitutionThreshold ) X( b3WorldDef, hitEventThreshold )                  \
	X( b3WorldDef, contactHertz ) X( b3WorldDef, contactDampingRatio ) X( b3WorldDef, contactSpeed )                   \
	X( b3WorldDef, maximumLinearSpeed ) X( b3WorldDef, frictionCallback ) X( b3WorldDef, restitutionCallback )         \
	X( b3WorldDef, enableSleep ) X( b3WorldDef, enableContinuous ) X( b3WorldDef, workerCount )                        \
	X( b3WorldDef, enqueueTask ) X( b3WorldDef, finishTask ) X( b3WorldDef, userTaskContext )                          \
	X( b3WorldDef, userData ) X( b3WorldDef, createDebugShape ) X( b3WorldDef, destroyDebugShape )                     \
	X( b3WorldDef, userDebugShapeContext ) X( b3WorldDef, capacity ) X( b3WorldDef, internalValue )

#define FIELDS_b3MotionLocks( X )                                                                                      \
	X( b3MotionLocks, linearX ) X( b3MotionLocks, linearY ) X( b3MotionLocks, linearZ )                                \
	X( b3MotionLocks, angularX ) X( b3MotionLocks, angularY ) X( b3MotionLocks, angularZ )

#define FIELDS_b3BodyDef( X )                                                                                          \
	X( b3BodyDef, type ) X( b3BodyDef, position ) X( b3BodyDef, rotation ) X( b3BodyDef, linearVelocity )             \
	X( b3BodyDef, angularVelocity ) X( b3BodyDef, linearDamping ) X( b3BodyDef, angularDamping )                       \
	X( b3BodyDef, gravityScale ) X( b3BodyDef, sleepThreshold ) X( b3BodyDef, safetyFactor ) X( b3BodyDef, name )     \
	X( b3BodyDef, userData ) X( b3BodyDef, motionLocks ) X( b3BodyDef, enableSleep ) X( b3BodyDef, isAwake )          \
	X( b3BodyDef, isBullet ) X( b3BodyDef, isEnabled ) X( b3BodyDef, allowFastRotation )                               \
	X( b3BodyDef, enableContactRecycling ) X( b3BodyDef, internalValue )

#define FIELDS_b3MassData( X ) X( b3MassData, mass ) X( b3MassData, center ) X( b3MassData, inertia )

#define FIELDS_b3Filter( X ) X( b3Filter, categoryBits ) X( b3Filter, maskBits ) X( b3Filter, groupIndex )

#define FIELDS_b3SurfaceMaterial( X )                                                                                  \
	X( b3SurfaceMaterial, friction ) X( b3SurfaceMaterial, restitution ) X( b3SurfaceMaterial, rollingResistance )     \
	X( b3SurfaceMaterial, tangentVelocity ) X( b3SurfaceMaterial, userMaterialId )                                     \
	X( b3SurfaceMaterial, customColor ) X( b3SurfaceMaterial, padding )

#define FIELDS_b3ShapeDef( X )                                                                                         \
	X( b3ShapeDef, name ) X( b3ShapeDef, userData ) X( b3ShapeDef, materials ) X( b3ShapeDef, materialCount )         \
	X( b3ShapeDef, baseMaterial ) X( b3ShapeDef, density ) X( b3ShapeDef, explosionScale ) X( b3ShapeDef, filter )    \
	X( b3ShapeDef, enableCustomFiltering ) X( b3ShapeDef, isSensor ) X( b3ShapeDef, enableSensorEvents )              \
	X( b3ShapeDef, enableContactEvents ) X( b3ShapeDef, enableHitEvents ) X( b3ShapeDef, enablePreSolveEvents )        \
	X( b3ShapeDef, invokeContactCreation ) X( b3ShapeDef, updateBodyMass ) X( b3ShapeDef, enableSpeculativeContact )  \
	X( b3ShapeDef, internalValue )

#define FIELDS_b3Sphere( X ) X( b3Sphere, center ) X( b3Sphere, radius )
#define FIELDS_b3Capsule( X ) X( b3Capsule, center1 ) X( b3Capsule, center2 ) X( b3Capsule, radius )

#define FIELDS_b3HullData( X )                                                                                         \
	X( b3HullData, version ) X( b3HullData, hash ) X( b3HullData, aabb ) X( b3HullData, surfaceArea )                  \
	X( b3HullData, volume ) X( b3HullData, innerRadius ) X( b3HullData, center ) X( b3HullData, centralInertia )       \
	X( b3HullData, vertexCount ) X( b3HullData, vertexOffset ) X( b3HullData, pointOffset )                            \
	X( b3HullData, edgeCount ) X( b3HullData, edgeOffset ) X( b3HullData, faceCount ) X( b3HullData, planeOffset )    \
	X( b3HullData, faceOffset ) X( b3HullData, soaVertexOffset ) X( b3HullData, soaNormalOffset )                      \
	X( b3HullData, byteCount )

#define FIELDS_b3HullVertex( X ) X( b3HullVertex, edge )
#define FIELDS_b3HullHalfEdge( X )                                                                                     \
	X( b3HullHalfEdge, next ) X( b3HullHalfEdge, twin ) X( b3HullHalfEdge, origin ) X( b3HullHalfEdge, face )
#define FIELDS_b3HullFace( X ) X( b3HullFace, edge )

#define FIELDS_b3BoxHull( X )                                                                                          \
	X( b3BoxHull, base ) X( b3BoxHull, boxVertices ) X( b3BoxHull, boxPoints ) X( b3BoxHull, boxEdges )               \
	X( b3BoxHull, boxPlanes ) X( b3BoxHull, boxFaces ) X( b3BoxHull, padding ) X( b3BoxHull, vx ) X( b3BoxHull, vy ) \
	X( b3BoxHull, vz ) X( b3BoxHull, nx ) X( b3BoxHull, ny ) X( b3BoxHull, nz )

#define FIELDS_b3JointDef( X )                                                                                         \
	X( b3JointDef, userData ) X( b3JointDef, bodyIdA ) X( b3JointDef, bodyIdB ) X( b3JointDef, localFrameA )           \
	X( b3JointDef, localFrameB ) X( b3JointDef, forceThreshold ) X( b3JointDef, torqueThreshold )                      \
	X( b3JointDef, constraintHertz ) X( b3JointDef, constraintDampingRatio ) X( b3JointDef, drawScale )                \
	X( b3JointDef, collideConnected ) X( b3JointDef, internalValue )

#define FIELDS_b3WheelJointDef( X )                                                                                    \
	X( b3WheelJointDef, base ) X( b3WheelJointDef, enableSuspensionSpring ) X( b3WheelJointDef, suspensionHertz )      \
	X( b3WheelJointDef, suspensionDampingRatio ) X( b3WheelJointDef, enableSuspensionLimit )                           \
	X( b3WheelJointDef, lowerSuspensionLimit ) X( b3WheelJointDef, upperSuspensionLimit )                              \
	X( b3WheelJointDef, enableSpinMotor ) X( b3WheelJointDef, maxSpinTorque ) X( b3WheelJointDef, spinSpeed )          \
	X( b3WheelJointDef, enableSteering ) X( b3WheelJointDef, steeringHertz )                                           \
	X( b3WheelJointDef, steeringDampingRatio ) X( b3WheelJointDef, targetSteeringAngle )                               \
	X( b3WheelJointDef, maxSteeringTorque ) X( b3WheelJointDef, enableSteeringLimit )                                  \
	X( b3WheelJointDef, lowerSteeringLimit ) X( b3WheelJointDef, upperSteeringLimit )

#define FIELDS_b3MeshDef( X )                                                                                          \
	X( b3MeshDef, vertices ) X( b3MeshDef, stride ) X( b3MeshDef, indices ) X( b3MeshDef, materialIndices )           \
	X( b3MeshDef, weldTolerance ) X( b3MeshDef, vertexCount ) X( b3MeshDef, triangleCount )                            \
	X( b3MeshDef, weldVertices ) X( b3MeshDef, useMedianSplit ) X( b3MeshDef, identifyEdges )                          \
	X( b3MeshDef, clockWiseWinding )

#define FIELDS_b3MeshData( X )                                                                                         \
	X( b3MeshData, version ) X( b3MeshData, hash ) X( b3MeshData, byteCount ) X( b3MeshData, bounds )                  \
	X( b3MeshData, surfaceArea ) X( b3MeshData, treeHeight ) X( b3MeshData, degenerateCount )                          \
	X( b3MeshData, nodeOffset ) X( b3MeshData, nodeCount ) X( b3MeshData, vertexOffset ) X( b3MeshData, vertexCount ) \
	X( b3MeshData, triangleOffset ) X( b3MeshData, triangleCount ) X( b3MeshData, materialOffset )                     \
	X( b3MeshData, materialCount ) X( b3MeshData, flagsOffset ) X( b3MeshData, padding )

#define FIELDS_b3QueryFilter( X )                                                                                      \
	X( b3QueryFilter, categoryBits ) X( b3QueryFilter, maskBits ) X( b3QueryFilter, id ) X( b3QueryFilter, name )

#define FIELDS_b3RayResult( X )                                                                                        \
	X( b3RayResult, shapeId ) X( b3RayResult, point ) X( b3RayResult, normal ) X( b3RayResult, userMaterialId )        \
	X( b3RayResult, fraction ) X( b3RayResult, triangleIndex ) X( b3RayResult, childIndex )                            \
	X( b3RayResult, nodeVisits ) X( b3RayResult, leafVisits ) X( b3RayResult, hit )

#define FIELDS_b3ShapeProxy( X ) X( b3ShapeProxy, points ) X( b3ShapeProxy, count ) X( b3ShapeProxy, radius )

#define FIELDS_b3TreeStats( X ) X( b3TreeStats, nodeVisits ) X( b3TreeStats, leafVisits )

#define FIELDS_b3ContactId( X )                                                                                        \
	X( b3ContactId, index1 ) X( b3ContactId, world0 ) X( b3ContactId, padding ) X( b3ContactId, generation )

#define FIELDS_b3ManifoldPoint( X )                                                                                    \
	X( b3ManifoldPoint, anchorA ) X( b3ManifoldPoint, anchorB ) X( b3ManifoldPoint, separation )                       \
	X( b3ManifoldPoint, baseSeparation ) X( b3ManifoldPoint, normalImpulse ) X( b3ManifoldPoint, totalNormalImpulse )  \
	X( b3ManifoldPoint, normalVelocity ) X( b3ManifoldPoint, featureId ) X( b3ManifoldPoint, triangleIndex )           \
	X( b3ManifoldPoint, persisted )

#define FIELDS_b3Manifold( X )                                                                                         \
	X( b3Manifold, points ) X( b3Manifold, normal ) X( b3Manifold, twistImpulse ) X( b3Manifold, frictionImpulse )     \
	X( b3Manifold, rollingImpulse ) X( b3Manifold, pointCount )

#define FIELDS_b3ContactData( X )                                                                                      \
	X( b3ContactData, contactId ) X( b3ContactData, shapeIdA ) X( b3ContactData, shapeIdB )                            \
	X( b3ContactData, manifolds ) X( b3ContactData, manifoldCount )

// Every struct the binding mirrors.
#define TYPES( T )                                                                                                     \
	T( b3Vec3 ) T( b3Quat ) T( b3Transform ) T( b3Matrix3 ) T( b3AABB ) T( b3Plane ) T( b3WorldId ) T( b3BodyId )      \
	T( b3ShapeId ) T( b3JointId ) T( b3Capacity ) T( b3WorldDef ) T( b3MotionLocks ) T( b3BodyDef ) T( b3MassData )    \
	T( b3Filter ) T( b3SurfaceMaterial ) T( b3ShapeDef ) T( b3Sphere ) T( b3Capsule ) T( b3HullData )                  \
	T( b3HullVertex ) T( b3HullHalfEdge ) T( b3HullFace ) T( b3BoxHull ) T( b3JointDef ) T( b3WheelJointDef )     \
	T( b3MeshDef ) T( b3MeshData ) T( b3QueryFilter ) T( b3RayResult ) T( b3ShapeProxy ) T( b3TreeStats ) \
	T( b3ContactId ) T( b3ManifoldPoint ) T( b3Manifold ) T( b3ContactData )

// The mirrors state the single-precision types and a four-byte enum; a Box3D built or configured otherwise fails here.
_Static_assert( sizeof( b3Pos ) == sizeof( b3Vec3 ), "the binding mirrors b3Pos as b3Vec3: single precision" );
_Static_assert( sizeof( b3WorldTransform ) == sizeof( b3Transform ), "the binding mirrors b3WorldTransform as b3Transform" );
_Static_assert( sizeof( b3BodyType ) == 4, "the binding mirrors b3BodyType as a C int" );

#define OFFSET( type, field ) offsetof( type, field ),
#define SIZE( type, field ) sizeof( ( (type*)0 )->field ),
#define NAME( type, field ) #field,

#define DECLARE( type )                                                                                                \
	static const size_t offsets_##type[] = { FIELDS_##type( OFFSET ) };                                                \
	static const size_t sizes_##type[] = { FIELDS_##type( SIZE ) };                                                    \
	static const char* const names_##type[] = { FIELDS_##type( NAME ) };
TYPES( DECLARE )

#define ROW( type )                                                                                                    \
	{ #type, sizeof( type ), _Alignof( type ), (int)( sizeof offsets_##type / sizeof offsets_##type[0] ), offsets_##type, \
	  sizes_##type, names_##type },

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
int darg_layout_type_count( void )
{
	return ROW_COUNT;
}

const char* darg_layout_type_name( int type )
{
	return rows[type].name;
}

size_t darg_layout_type_size( int type )
{
	return rows[type].size;
}

size_t darg_layout_type_alignment( int type )
{
	return rows[type].alignment;
}

int darg_layout_field_count( int type )
{
	return rows[type].fieldCount;
}

size_t darg_layout_field_offset( int type, int field )
{
	return rows[type].offsets[field];
}

size_t darg_layout_field_size( int type, int field )
{
	return rows[type].sizes[field];
}

// The field's name in the C struct, as the X-macro lists it: the compiler has checked that the struct has the field.
const char* darg_layout_field_name( int type, int field )
{
	return rows[type].names[field];
}
