// Test-only C for the binding's layout test: it asks C what Box3D's definitions look like, so the pomar mirrors
// in box3d.pmr can be compared with it. It is not the adapter; the binding calls none of it.
//
// Each definition is a list of its leaves in declaration order: X(path) for a number or flag, P(path) for a pointer.
// For every list the probe reports the struct's size, the leaf values of Box3D's own default (read in C), and the
// leaf values of a struct pomar hands it (read in C by field name), all as doubles in list order. The pomar test
// lists the same leaves in the same order.
#include "box3d/box3d.h"

#include <stddef.h>
#include <stdint.h>

#define WORLD_DEF_LEAVES( X, P )                                                                                       \
	X( gravity.x ) X( gravity.y ) X( gravity.z ) X( restitutionThreshold ) X( hitEventThreshold ) X( contactHertz )    \
	X( contactDampingRatio ) X( contactSpeed ) X( maximumLinearSpeed ) P( frictionCallback ) P( restitutionCallback )  \
	X( enableSleep ) X( enableContinuous ) X( workerCount ) P( enqueueTask ) P( finishTask ) P( userTaskContext )      \
	P( userData ) P( createDebugShape ) P( destroyDebugShape ) P( userDebugShapeContext ) X( capacity.staticShapeCount ) \
	X( capacity.dynamicShapeCount ) X( capacity.staticBodyCount ) X( capacity.dynamicBodyCount )                      \
	X( capacity.contactCount ) X( internalValue )

#define BODY_DEF_LEAVES( X, P )                                                                                        \
	X( type ) X( position.x ) X( position.y ) X( position.z ) X( rotation.v.x ) X( rotation.v.y ) X( rotation.v.z )    \
	X( rotation.s ) X( linearVelocity.x ) X( linearVelocity.y ) X( linearVelocity.z ) X( angularVelocity.x )          \
	X( angularVelocity.y ) X( angularVelocity.z ) X( linearDamping ) X( angularDamping ) X( gravityScale )            \
	X( sleepThreshold ) X( safetyFactor ) P( name ) P( userData ) X( motionLocks.linearX ) X( motionLocks.linearY )   \
	X( motionLocks.linearZ ) X( motionLocks.angularX ) X( motionLocks.angularY ) X( motionLocks.angularZ )            \
	X( enableSleep ) X( isAwake ) X( isBullet ) X( isEnabled ) X( allowFastRotation ) X( enableContactRecycling )     \
	X( internalValue )

#define SHAPE_DEF_LEAVES( X, P )                                                                                       \
	P( name ) P( userData ) P( materials ) X( materialCount ) X( baseMaterial.friction ) X( baseMaterial.restitution ) \
	X( baseMaterial.rollingResistance ) X( baseMaterial.tangentVelocity.x ) X( baseMaterial.tangentVelocity.y )       \
	X( baseMaterial.tangentVelocity.z ) X( baseMaterial.userMaterialId ) X( baseMaterial.customColor )                \
	X( baseMaterial.padding ) X( density ) X( explosionScale ) X( filter.categoryBits ) X( filter.maskBits )          \
	X( filter.groupIndex ) X( enableCustomFiltering ) X( isSensor ) X( enableSensorEvents ) X( enableContactEvents )  \
	X( enableHitEvents ) X( enablePreSolveEvents ) X( invokeContactCreation ) X( updateBodyMass )                     \
	X( enableSpeculativeContact ) X( internalValue )

#define FRAME_LEAVES( X, frame )                                                                                       \
	X( frame.p.x ) X( frame.p.y ) X( frame.p.z ) X( frame.q.v.x ) X( frame.q.v.y ) X( frame.q.v.z ) X( frame.q.s )

#define WHEEL_JOINT_DEF_LEAVES( X, P )                                                                                 \
	P( base.userData ) X( base.bodyIdA.index1 ) X( base.bodyIdA.world0 ) X( base.bodyIdA.generation )                  \
	X( base.bodyIdB.index1 ) X( base.bodyIdB.world0 ) X( base.bodyIdB.generation )                                     \
	FRAME_LEAVES( X, base.localFrameA ) FRAME_LEAVES( X, base.localFrameB ) X( base.forceThreshold )                   \
	X( base.torqueThreshold ) X( base.constraintHertz ) X( base.constraintDampingRatio ) X( base.drawScale )          \
	X( base.collideConnected ) X( base.internalValue ) X( enableSuspensionSpring ) X( suspensionHertz )                \
	X( suspensionDampingRatio ) X( enableSuspensionLimit ) X( lowerSuspensionLimit ) X( upperSuspensionLimit )        \
	X( enableSpinMotor ) X( maxSpinTorque ) X( spinSpeed ) X( enableSteering ) X( steeringHertz )                     \
	X( steeringDampingRatio ) X( targetSteeringAngle ) X( maxSteeringTorque ) X( enableSteeringLimit )                \
	X( lowerSteeringLimit ) X( upperSteeringLimit )

#define REVOLUTE_JOINT_DEF_LEAVES( X, P )                                                                              \
	P( base.userData ) X( base.bodyIdA.index1 ) X( base.bodyIdA.world0 ) X( base.bodyIdA.generation )                  \
	X( base.bodyIdB.index1 ) X( base.bodyIdB.world0 ) X( base.bodyIdB.generation )                                     \
	FRAME_LEAVES( X, base.localFrameA ) FRAME_LEAVES( X, base.localFrameB ) X( base.forceThreshold )                   \
	X( base.torqueThreshold ) X( base.constraintHertz ) X( base.constraintDampingRatio ) X( base.drawScale )          \
	X( base.collideConnected ) X( base.internalValue ) X( targetAngle ) X( enableSpring ) X( hertz )                   \
	X( dampingRatio ) X( enableLimit ) X( lowerAngle ) X( upperAngle ) X( enableMotor ) X( maxMotorTorque )           \
	X( motorSpeed )

// The box hull's arrays are probed at their last element, which pins each array's length and offset.
#define BOX_HULL_LEAVES( X, P )                                                                                        \
	X( base.version ) X( base.hash ) X( base.aabb.lowerBound.x ) X( base.aabb.lowerBound.y )                           \
	X( base.aabb.lowerBound.z ) X( base.aabb.upperBound.x ) X( base.aabb.upperBound.y ) X( base.aabb.upperBound.z )   \
	X( base.surfaceArea ) X( base.volume ) X( base.innerRadius ) X( base.center.x ) X( base.center.y )                \
	X( base.center.z ) X( base.centralInertia.cx.x ) X( base.centralInertia.cy.y ) X( base.centralInertia.cz.z )      \
	X( base.vertexCount ) X( base.vertexOffset ) X( base.pointOffset ) X( base.edgeCount ) X( base.edgeOffset )       \
	X( base.faceCount ) X( base.planeOffset ) X( base.faceOffset ) X( base.soaVertexOffset )                          \
	X( base.soaNormalOffset ) X( base.byteCount ) X( boxVertices[7].edge ) X( boxPoints[7].x ) X( boxPoints[7].y )    \
	X( boxPoints[7].z ) X( boxEdges[23].next ) X( boxEdges[23].twin ) X( boxEdges[23].origin ) X( boxEdges[23].face ) \
	X( boxPlanes[5].normal.x ) X( boxPlanes[5].normal.y ) X( boxPlanes[5].normal.z ) X( boxPlanes[5].offset )         \
	X( boxFaces[5].edge ) X( padding[1] ) X( vx[7] ) X( vy[7] ) X( vz[7] ) X( nx[7] ) X( ny[7] ) X( nz[7] )

// The most leaves a definition may list: the buffers pomar hands over hold that many.
#define PROBE_MAX_LEAVES 64

// The sizes the mirrors write as a plain integer, which a smaller or larger compiler choice would silently change.
_Static_assert( sizeof( b3BodyType ) == 4, "pomar mirrors b3BodyType as an i32" );

#define COUNT_LEAF( path ) +1

#define READ_NUMBER( path ) out[count++] = (double)( value->path );
#define READ_POINTER( path ) out[count++] = (double)(uintptr_t)( value->path );

// probe_<name>_size, probe_<name>_default (Box3D's default in C) and probe_<name>_read (a struct from pomar).
// Each returns the number of leaves it wrote.
#define PROBE( name, Type, LEAVES, make_default )                                                                      \
	_Static_assert( 0 LEAVES( COUNT_LEAF, COUNT_LEAF ) <= PROBE_MAX_LEAVES, #name " lists more leaves than the buffers hold" ); \
	size_t probe_##name##_size( void )                                                                                 \
	{                                                                                                                  \
		return sizeof( Type );                                                                                         \
	}                                                                                                                  \
	int probe_##name##_read( const Type* value, double* out )                                                          \
	{                                                                                                                  \
		int count = 0;                                                                                                 \
		LEAVES( READ_NUMBER, READ_POINTER )                                                                            \
		return count;                                                                                                  \
	}                                                                                                                  \
	int probe_##name##_default( double* out )                                                                          \
	{                                                                                                                  \
		Type value = make_default;                                                                                     \
		return probe_##name##_read( &value, out );                                                                     \
	}

PROBE( world_def, b3WorldDef, WORLD_DEF_LEAVES, b3DefaultWorldDef() )
PROBE( body_def, b3BodyDef, BODY_DEF_LEAVES, b3DefaultBodyDef() )
PROBE( shape_def, b3ShapeDef, SHAPE_DEF_LEAVES, b3DefaultShapeDef() )
PROBE( wheel_joint_def, b3WheelJointDef, WHEEL_JOINT_DEF_LEAVES, b3DefaultWheelJointDef() )
PROBE( revolute_joint_def, b3RevoluteJointDef, REVOLUTE_JOINT_DEF_LEAVES, b3DefaultRevoluteJointDef() )
PROBE( box_hull, b3BoxHull, BOX_HULL_LEAVES, b3MakeBoxHull( 0.5f, 1.0f, 1.5f ) )

// The sizes of the types that cross by value or sit inside a definition.
size_t probe_size_world_id( void ) { return sizeof( b3WorldId ); }
size_t probe_size_body_id( void ) { return sizeof( b3BodyId ); }
size_t probe_size_shape_id( void ) { return sizeof( b3ShapeId ); }
size_t probe_size_joint_id( void ) { return sizeof( b3JointId ); }
size_t probe_size_transform( void ) { return sizeof( b3Transform ); }
size_t probe_size_mass_data( void ) { return sizeof( b3MassData ); }
size_t probe_size_sphere( void ) { return sizeof( b3Sphere ); }
size_t probe_size_hull_data( void ) { return sizeof( b3HullData ); }

// ---- queries and built hulls ----

#define QUERY_FILTER_LEAVES( X, P ) X( categoryBits ) X( maskBits ) X( id ) P( name )

PROBE( query_filter, b3QueryFilter, QUERY_FILTER_LEAVES, b3DefaultQueryFilter() )

size_t probe_size_shape_proxy( void ) { return sizeof( b3ShapeProxy ); }
size_t probe_size_tree_stats( void ) { return sizeof( b3TreeStats ); }

// ---- meshes ----

// A mesh definition has no default to compare leaf by leaf, so its layout is its size and where each field starts.
size_t probe_size_mesh_def( void ) { return sizeof( b3MeshDef ); }

int probe_mesh_def_offsets( size_t* out )
{
	size_t offsets[] = {
		offsetof( b3MeshDef, vertices ),     offsetof( b3MeshDef, stride ),         offsetof( b3MeshDef, indices ),
		offsetof( b3MeshDef, materialIndices ), offsetof( b3MeshDef, weldTolerance ), offsetof( b3MeshDef, vertexCount ),
		offsetof( b3MeshDef, triangleCount ), offsetof( b3MeshDef, weldVertices ), offsetof( b3MeshDef, useMedianSplit ),
		offsetof( b3MeshDef, identifyEdges ), offsetof( b3MeshDef, clockWiseWinding ),
	};
	int count = (int)( sizeof( offsets ) / sizeof( offsets[0] ) );
	for ( int i = 0; i < count; ++i )
	{
		out[i] = offsets[i];
	}
	return count;
}

// A built mesh is read through its head's offsets, so its layout is its size and where each field starts.
size_t probe_size_mesh_data( void ) { return sizeof( b3MeshData ); }

int probe_mesh_data_offsets( size_t* out )
{
	size_t offsets[] = {
		offsetof( b3MeshData, version ),        offsetof( b3MeshData, hash ),           offsetof( b3MeshData, byteCount ),
		offsetof( b3MeshData, bounds ),         offsetof( b3MeshData, surfaceArea ),    offsetof( b3MeshData, treeHeight ),
		offsetof( b3MeshData, degenerateCount ), offsetof( b3MeshData, nodeOffset ),    offsetof( b3MeshData, nodeCount ),
		offsetof( b3MeshData, vertexOffset ),   offsetof( b3MeshData, vertexCount ),    offsetof( b3MeshData, triangleOffset ),
		offsetof( b3MeshData, triangleCount ),  offsetof( b3MeshData, materialOffset ), offsetof( b3MeshData, materialCount ),
		offsetof( b3MeshData, flagsOffset ),    offsetof( b3MeshData, padding ),
	};
	int count = (int)( sizeof( offsets ) / sizeof( offsets[0] ) );
	for ( int i = 0; i < count; ++i )
	{
		out[i] = offsets[i];
	}
	return count;
}

size_t probe_size_mesh_triangle( void ) { return sizeof( b3MeshTriangle ); }

// ---- capsules and contacts ----

_Static_assert( B3_MAX_MANIFOLD_POINTS == 4, "pomar mirrors b3Manifold with four points" );

size_t probe_size_capsule( void ) { return sizeof( b3Capsule ); }
size_t probe_size_contact_id( void ) { return sizeof( b3ContactId ); }
size_t probe_size_contact_data( void ) { return sizeof( b3ContactData ); }
size_t probe_size_manifold( void ) { return sizeof( b3Manifold ); }
size_t probe_size_manifold_point( void ) { return sizeof( b3ManifoldPoint ); }

// Where each field of these starts, in declaration order, as the mesh definition's are.
#define OFFSET_LIST_PROBE( name, ... )                                                                                 \
	int probe_##name##_offsets( size_t* out )                                                                          \
	{                                                                                                                  \
		size_t offsets[] = { __VA_ARGS__ };                                                                            \
		int count = (int)( sizeof( offsets ) / sizeof( offsets[0] ) );                                                 \
		for ( int i = 0; i < count; ++i )                                                                              \
		{                                                                                                              \
			out[i] = offsets[i];                                                                                       \
		}                                                                                                              \
		return count;                                                                                                  \
	}

_Static_assert( B3_CONTACT_MANIFOLD_COUNT_BUCKETS == 8, "pomar mirrors b3Counters with eight manifold buckets" );

size_t probe_size_counters( void ) { return sizeof( b3Counters ); }

OFFSET_LIST_PROBE( counters, offsetof( b3Counters, bodyCount ), offsetof( b3Counters, shapeCount ),
				   offsetof( b3Counters, contactCount ), offsetof( b3Counters, jointCount ),
				   offsetof( b3Counters, islandCount ), offsetof( b3Counters, stackUsed ),
				   offsetof( b3Counters, arenaCapacity ), offsetof( b3Counters, staticTreeHeight ),
				   offsetof( b3Counters, treeHeight ), offsetof( b3Counters, satCallCount ),
				   offsetof( b3Counters, satCacheHitCount ), offsetof( b3Counters, byteCount ),
				   offsetof( b3Counters, taskCount ), offsetof( b3Counters, colorCounts ),
				   offsetof( b3Counters, manifoldCounts ), offsetof( b3Counters, awakeContactCount ),
				   offsetof( b3Counters, recycledContactCount ), offsetof( b3Counters, distanceIterations ),
				   offsetof( b3Counters, pushBackIterations ), offsetof( b3Counters, rootIterations ) )
OFFSET_LIST_PROBE( capsule, offsetof( b3Capsule, center1 ), offsetof( b3Capsule, center2 ), offsetof( b3Capsule, radius ) )
OFFSET_LIST_PROBE( contact_id, offsetof( b3ContactId, index1 ), offsetof( b3ContactId, world0 ),
				   offsetof( b3ContactId, padding ), offsetof( b3ContactId, generation ) )
OFFSET_LIST_PROBE( contact_data, offsetof( b3ContactData, contactId ), offsetof( b3ContactData, shapeIdA ),
				   offsetof( b3ContactData, shapeIdB ), offsetof( b3ContactData, manifolds ),
				   offsetof( b3ContactData, manifoldCount ) )
OFFSET_LIST_PROBE( manifold, offsetof( b3Manifold, points ), offsetof( b3Manifold, normal ),
				   offsetof( b3Manifold, twistImpulse ), offsetof( b3Manifold, frictionImpulse ),
				   offsetof( b3Manifold, rollingImpulse ), offsetof( b3Manifold, pointCount ) )
OFFSET_LIST_PROBE( manifold_point, offsetof( b3ManifoldPoint, anchorA ), offsetof( b3ManifoldPoint, anchorB ),
				   offsetof( b3ManifoldPoint, separation ), offsetof( b3ManifoldPoint, baseSeparation ),
				   offsetof( b3ManifoldPoint, normalImpulse ), offsetof( b3ManifoldPoint, totalNormalImpulse ),
				   offsetof( b3ManifoldPoint, normalVelocity ), offsetof( b3ManifoldPoint, featureId ),
				   offsetof( b3ManifoldPoint, triangleIndex ), offsetof( b3ManifoldPoint, persisted ) )
