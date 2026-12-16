// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The types of Box3D's C interface that darg's calls take and return, in the order and with the types of
// physics/box3d/include/box3d at the pinned revision (toolchain/box3d.json), single precision. Nothing here is
// converted on the way: a C3 struct has C's layout, so a value crosses the call as it is. The layout tests
// (src/tests/physics_layout_tests.c3) hold every struct below against the C compiler's own size, alignment and offsets,
// so a field added, dropped or moved by a Box3D bump fails a test and not a step.
module darg::physics;

// ---- math ----

struct Vec3
{
	float x, y, z;
}

// A quaternion: the vector part first, then the scalar.
struct Quat
{
	Vec3 v;
	float s;
}

struct Transform
{
	Vec3 p;
	Quat q;
}

// Single precision makes b3Pos (a world position) and b3WorldTransform the same as the types above.
alias Pos = Vec3;
alias WorldTransform = Transform;

// A 3x3 matrix by its columns.
struct Matrix3
{
	Vec3 cx, cy, cz;
}

struct Aabb
{
	Vec3 lower_bound, upper_bound;
}

struct Plane
{
	Vec3 normal;
	float offset;
}

// ---- ids: opaque handles, zero is null, passed by value ----

struct WorldId
{
	ushort index1;
	ushort generation;
}
struct BodyId
{
	int index1;
	ushort world0;
	ushort generation;
}
struct ShapeId
{
	int index1;
	ushort world0;
	ushort generation;
}
struct JointId
{
	int index1;
	ushort world0;
	ushort generation;
}

// ---- world ----

// Mixes the frictions of the two shapes in a contact into the one the solver uses. Box3D calls it from its worker
// threads, with no context object, so it may touch no Box3D or application state.
alias FrictionFn = fn float(float friction_a, ulong user_material_id_a, float friction_b, ulong user_material_id_b);

struct Capacity
{
	int static_shape_count;
	int dynamic_shape_count;
	int static_body_count;
	int dynamic_body_count;
	int contact_count;
}

// Callback and task fields stay in the layout as plain pointers: only the friction callback is bound
// (D-PV3AU6XJN4FGTJT5 leaves contact filters and pre-solve callbacks unbound), and the task system is Box3D's own.
struct WorldDef
{
	Vec3 gravity;
	float restitution_threshold;
	float hit_event_threshold;
	float contact_hertz;
	float contact_damping_ratio;
	float contact_speed;
	float maximum_linear_speed;
	FrictionFn friction_callback;
	void* restitution_callback;
	bool enable_sleep;
	bool enable_continuous;
	uint worker_count;
	void* enqueue_task;
	void* finish_task;
	void* user_task_context;
	void* user_data;
	void* create_debug_shape;
	void* destroy_debug_shape;
	void* user_debug_shape_context;
	Capacity capacity;
	int internal_value;
}

// ---- body ----

enum BodyType : CInt
{
	STATIC,
	KINEMATIC,
	DYNAMIC,
}

struct MotionLocks
{
	bool linear_x, linear_y, linear_z;
	bool angular_x, angular_y, angular_z;
}

struct BodyDef
{
	BodyType body_type;
	Pos position;
	Quat rotation;
	Vec3 linear_velocity;
	Vec3 angular_velocity;
	float linear_damping;
	float angular_damping;
	float gravity_scale;
	float sleep_threshold;
	float safety_factor;
	ZString name;
	void* user_data;
	MotionLocks motion_locks;
	bool enable_sleep;
	bool is_awake;
	bool is_bullet;
	bool is_enabled;
	bool allow_fast_rotation;
	bool enable_contact_recycling;
	int internal_value;
}

struct MassData
{
	float mass;
	Vec3 center;
	Matrix3 inertia;
}

// ---- shapes ----

struct Filter
{
	ulong category_bits;
	ulong mask_bits;
	int group_index;
}

struct SurfaceMaterial
{
	float friction;
	float restitution;
	float rolling_resistance;
	Vec3 tangent_velocity;
	ulong user_material_id;
	uint custom_color;
	uint padding;
}

struct ShapeDef
{
	ZString name;
	void* user_data;
	SurfaceMaterial* materials;
	int material_count;
	SurfaceMaterial base_material;
	float density;
	float explosion_scale;
	Filter filter;
	bool enable_custom_filtering;
	bool is_sensor;
	bool enable_sensor_events;
	bool enable_contact_events;
	bool enable_hit_events;
	bool enable_pre_solve_events;
	bool invoke_contact_creation;
	bool update_body_mass;
	bool enable_speculative_contact;
	int internal_value;
}

struct Sphere
{
	Vec3 center;
	float radius;
}

struct Capsule
{
	Vec3 center1, center2;
	float radius;
}

struct HullData
{
	ulong version;
	ulong hash;
	Aabb aabb;
	float surface_area;
	float volume;
	float inner_radius;
	Vec3 center;
	Matrix3 central_inertia;
	int vertex_count;
	int vertex_offset;
	int point_offset;
	int edge_count;
	int edge_offset;
	int face_count;
	int plane_offset;
	int face_offset;
	int soa_vertex_offset;
	int soa_normal_offset;
	int byte_count;
}

struct HullVertex
{
	char edge;
}
struct HullHalfEdge
{
	char next, twin, origin, face;
}
struct HullFace
{
	char edge;
}

// A box's hull, which Box3D builds in one piece: `base`'s offsets index the arrays that follow it.
struct BoxHull
{
	HullData base;
	HullVertex[8] box_vertices;
	Vec3[8] box_points;
	HullHalfEdge[24] box_edges;
	Plane[6] box_planes;
	HullFace[6] box_faces;
	char[2] padding;
	float[8] vx, vy, vz;
	float[8] nx, ny, nz;
}

// ---- joints ----

struct JointDef
{
	void* user_data;
	BodyId body_id_a;
	BodyId body_id_b;
	Transform local_frame_a;
	Transform local_frame_b;
	float force_threshold;
	float torque_threshold;
	float constraint_hertz;
	float constraint_damping_ratio;
	float draw_scale;
	bool collide_connected;
	int internal_value;
}

struct WheelJointDef
{
	JointDef base;
	bool enable_suspension_spring;
	float suspension_hertz;
	float suspension_damping_ratio;
	bool enable_suspension_limit;
	float lower_suspension_limit;
	float upper_suspension_limit;
	bool enable_spin_motor;
	float max_spin_torque;
	float spin_speed;
	bool enable_steering;
	float steering_hertz;
	float steering_damping_ratio;
	float target_steering_angle;
	float max_steering_torque;
	bool enable_steering_limit;
	float lower_steering_limit;
	float upper_steering_limit;
}

// ---- meshes ----

// What b3CreateMesh reads: no pointer is kept, so every array may be temporary.
struct MeshDef
{
	Vec3* vertices;
	// Bytes between vertices; zero for contiguous ones.
	usz stride;
	// Three per triangle, counter-clockwise unless `clock_wise_winding`.
	int* indices;
	// One per triangle, an index into the shape definition's `materials`.
	char* material_indices;
	float weld_tolerance;
	int vertex_count;
	int triangle_count;
	bool weld_vertices;
	bool use_median_split;
	bool identify_edges;
	bool clock_wise_winding;
}

// A mesh as Box3D builds it, in one piece: its arrays hang off the end at the offsets recorded here. A shape made of
// it keeps a pointer to it, so it outlives the world and is freed with destroy_mesh after the world is gone.
struct MeshData
{
	ulong version;
	ulong hash;
	int byte_count;
	Aabb bounds;
	float surface_area;
	int tree_height;
	int degenerate_count;
	int node_offset;
	int node_count;
	int vertex_offset;
	int vertex_count;
	int triangle_offset;
	int triangle_count;
	int material_offset;
	int material_count;
	int flags_offset;
	int padding;
}

// ---- queries ----

// Which shapes a query sees: a shape is seen when its filter's category is in `mask_bits` and the query's category
// is in the shape's mask. The recorder's `id` and `name` are not used here.
struct QueryFilter
{
	ulong category_bits;
	ulong mask_bits;
	ulong id;
	ZString name;
}

// The closest hit of b3World_CastRayClosest, which is nothing when `hit` is false.
struct RayResult
{
	ShapeId shape_id;
	Pos point;
	Vec3 normal;
	// A mesh's triangle gives the user material id of its triangle's material, not of the shape's base material.
	ulong user_material_id;
	float fraction;
	// The hit triangle of a mesh; no meaning for another shape (Box3D's header says -1, a hull's hit reports 0).
	int triangle_index;
	int child_index;
	int node_visits;
	int leaf_visits;
	bool hit;
}

// A convex shape for a query: a point cloud wrapped with a radius, so a sphere is one point.
struct ShapeProxy
{
	Vec3* points;
	int count;
	float radius;
}

struct TreeStats
{
	int node_visits;
	int leaf_visits;
}

// Called by a ray cast for each shape it meets, on the caller's thread during the query, with the context the cast
// was given. The answer steers the cast: -1 ignores the shape, 0 ends the cast, a fraction clips the ray to it for a
// closest hit, 1 carries on unclipped.
alias CastResultFn = fn float(ShapeId shape, Pos point, Vec3 normal, float fraction, ulong user_material_id, CInt triangle_index, CInt child_index, void* context);

// Called by an overlap query for each shape found, with the context it was given; false ends the query.
alias OverlapResultFn = fn bool(ShapeId shape, void* context);

// ---- contacts ----

// The most points a manifold holds (B3_MAX_MANIFOLD_POINTS, which Box3D reports and the layout test holds this to).
const int MAX_MANIFOLD_POINTS = 4;

struct ContactId
{
	int index1;
	ushort world0;
	short padding;
	uint generation;
}

// One point of a contact, speculative ones included: Box3D keeps a point that is not yet touching, which is told by a
// separation above zero and no impulse.
struct ManifoldPoint
{
	// Relative to each body's centre of mass, in the world's axes.
	Vec3 anchor_a;
	Vec3 anchor_b;
	// Negative when the shapes overlap.
	float separation;
	float base_separation;
	// The impulse of the solver's last sub-step along the normal: a force once divided by the sub-step's length.
	float normal_impulse;
	// The impulse over the whole step, the relax pass included, so it is no force: it tells that a point pressed at all.
	float total_normal_impulse;
	float normal_velocity;
	uint feature_id;
	int triangle_index;
	bool persisted;
}

// The contact of two shapes, one point set for each piece of a mesh they meet.
struct Manifold
{
	ManifoldPoint[MAX_MANIFOLD_POINTS] points;
	// Unit, in the world's axes, from shape A to shape B.
	Vec3 normal;
	float twist_impulse;
	Vec3 friction_impulse;
	Vec3 rolling_impulse;
	int point_count;
}

// What a body's touching contacts hold. The manifolds are Box3D's own and stay valid only until the world is next
// stepped or changed: read them at once, never keep the pointer.
struct ContactData
{
	ContactId contact_id;
	ShapeId shape_id_a;
	ShapeId shape_id_b;
	Manifold* manifolds;
	int manifold_count;
}

// ---- memory ----

// Box3D's allocation and free functions: `size` is a byte count and `alignment` a power of two.
alias AllocFn = fn void*(int size, int alignment);
alias FreeFn = fn void(void* memory);
