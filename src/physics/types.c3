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
