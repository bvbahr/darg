// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The Box3D functions darg calls, declared as C3 externs against the library built by `mise run box3d` from the
// pinned submodule. They are Box3D's own symbols, called with no C of ours between (D-X6QECLN7S6XDHDR5): each
// definition, id and vector crosses by value as C's calling convention has it. A name is Box3D's with the `b3` prefix
// dropped and the rest in snake case.
//
// Not bound, on purpose: the contact filter and pre-solve callbacks (D-PV3AU6XJN4FGTJT5), which are
// b3World_SetCustomFilterCallback and b3World_SetPreSolveCallback; Box3D's own task system is used, so no task
// callbacks either. Contact data is bound for what a wheel presses on the ground with, and nothing further of it.
//
// A function declared here is also named, by its C symbol, in the audited list of toolchain/sim-boundary.json: the
// simulation may import this module, so the list is what keeps a clock, a file or a thread from it, and a declaration
// the list lacks is refused by mise-tasks/boundary.
module darg::physics;

// ---- world ----

extern fn WorldDef default_world_def() @cname("b3DefaultWorldDef");
extern fn WorldId create_world(WorldDef* def) @cname("b3CreateWorld");
extern fn void destroy_world(WorldId world) @cname("b3DestroyWorld");
extern fn bool world_is_valid(WorldId world) @cname("b3World_IsValid");
extern fn void world_step(WorldId world, float time_step, CInt sub_step_count) @cname("b3World_Step");
extern fn Vec3 world_get_gravity(WorldId world) @cname("b3World_GetGravity");
extern fn CInt world_get_worker_count(WorldId world) @cname("b3World_GetWorkerCount");
extern fn CInt world_get_awake_body_count(WorldId world) @cname("b3World_GetAwakeBodyCount");
// A null callback gives back Box3D's own mixing, the square root of the product.
extern fn void world_set_friction_callback(WorldId world, FrictionFn callback) @cname("b3World_SetFrictionCallback");

// ---- body ----

extern fn BodyDef default_body_def() @cname("b3DefaultBodyDef");
extern fn BodyId create_body(WorldId world, BodyDef* def) @cname("b3CreateBody");
extern fn void destroy_body(BodyId body) @cname("b3DestroyBody");
extern fn bool body_is_valid(BodyId body) @cname("b3Body_IsValid");
extern fn Pos body_get_position(BodyId body) @cname("b3Body_GetPosition");
extern fn Quat body_get_rotation(BodyId body) @cname("b3Body_GetRotation");
extern fn WorldTransform body_get_transform(BodyId body) @cname("b3Body_GetTransform");
extern fn void body_set_transform(BodyId body, Pos position, Quat rotation) @cname("b3Body_SetTransform");
extern fn Vec3 body_get_linear_velocity(BodyId body) @cname("b3Body_GetLinearVelocity");
extern fn Vec3 body_get_angular_velocity(BodyId body) @cname("b3Body_GetAngularVelocity");
extern fn void body_set_linear_velocity(BodyId body, Vec3 velocity) @cname("b3Body_SetLinearVelocity");
extern fn void body_set_angular_velocity(BodyId body, Vec3 velocity) @cname("b3Body_SetAngularVelocity");
extern fn void body_apply_force_to_center(BodyId body, Vec3 force, bool wake) @cname("b3Body_ApplyForceToCenter");
extern fn void body_apply_torque(BodyId body, Vec3 torque, bool wake) @cname("b3Body_ApplyTorque");
extern fn float body_get_mass(BodyId body) @cname("b3Body_GetMass");
extern fn Pos body_get_world_center(BodyId body) @cname("b3Body_GetWorldCenter");
extern fn MassData body_get_mass_data(BodyId body) @cname("b3Body_GetMassData");
extern fn void body_set_mass_data(BodyId body, MassData mass_data) @cname("b3Body_SetMassData");
// Whether a body may turn faster than Box3D's pi/4 radians a step: a wheel may, and W2's negative control takes it away.
extern fn void body_allow_fast_rotation(BodyId body, bool flag) @cname("b3Body_AllowFastRotation");
extern fn bool body_is_fast_rotation_allowed(BodyId body) @cname("b3Body_IsFastRotationAllowed");
extern fn void body_set_awake(BodyId body, bool awake) @cname("b3Body_SetAwake");
extern fn bool body_is_awake(BodyId body) @cname("b3Body_IsAwake");
extern fn CInt body_get_shape_count(BodyId body) @cname("b3Body_GetShapeCount");
// Writes the ids of the body's shapes into `shapes`, the newest shape first, up to `capacity` of them, and gives back how
// many it wrote.
extern fn CInt body_get_shapes(BodyId body, ShapeId* shapes, CInt capacity) @cname("b3Body_GetShapes");
extern fn BodyType body_get_type(BodyId body) @cname("b3Body_GetType");
// Box3D copies the name, so the caller's string may go; an unnamed body's name is the empty string.
extern fn void body_set_name(BodyId body, ZString name) @cname("b3Body_SetName");
extern fn ZString body_get_name(BodyId body) @cname("b3Body_GetName");
// Sets the velocity that brings the body to `target` after `time_step`: for a kinematic body, which is moved by its
// velocity. The result is close and not exact. A body that is already asleep is not woken by a movement whose
// velocity is below the sleep threshold, and then no target is applied; an awake body is always moved.
extern fn void body_set_target_transform(BodyId body, WorldTransform target, float time_step, bool wake) @cname("b3Body_SetTargetTransform");
// With sleep disabled a body stays awake, whatever its world's setting; enabling it follows the world's.
extern fn void body_enable_sleep(BodyId body, bool enable) @cname("b3Body_EnableSleep");

// ---- shapes ----

extern fn ShapeDef default_shape_def() @cname("b3DefaultShapeDef");
// The box's hull is built in the returned value: it is not heap-allocated, and b3DestroyHull is never called on it.
extern fn BoxHull make_box_hull(float hx, float hy, float hz) @cname("b3MakeBoxHull");
// A box of half extents `hx`, `hy`, `hz` centred at `offset` and not turned, built in the returned value as make_box_hull's.
extern fn BoxHull make_offset_box_hull(float hx, float hy, float hz, Vec3 offset) @cname("b3MakeOffsetBoxHull");
extern fn ShapeId create_sphere_shape(BodyId body, ShapeDef* def, Sphere* sphere) @cname("b3CreateSphereShape");
extern fn ShapeId create_capsule_shape(BodyId body, ShapeDef* def, Capsule* capsule) @cname("b3CreateCapsuleShape");
extern fn ShapeId create_hull_shape(BodyId body, ShapeDef* def, HullData* hull) @cname("b3CreateHullShape");
extern fn void destroy_shape(ShapeId shape, bool update_body_mass) @cname("b3DestroyShape");
extern fn MassData compute_sphere_mass(Sphere* sphere, float density) @cname("b3ComputeSphereMass");
extern fn MassData compute_capsule_mass(Capsule* capsule, float density) @cname("b3ComputeCapsuleMass");
extern fn MassData compute_hull_mass(HullData* hull, float density) @cname("b3ComputeHullMass");
extern fn void shape_set_friction(ShapeId shape, float friction) @cname("b3Shape_SetFriction");
extern fn float shape_get_friction(ShapeId shape) @cname("b3Shape_GetFriction");
// With `update_body_mass` Box3D recomputes the body's mass data from all its shapes, replacing whatever was set on it, and
// only when the density changes.
extern fn void shape_set_density(ShapeId shape, float density, bool update_body_mass) @cname("b3Shape_SetDensity");
// The hull the call allocates is the caller's to free with destroy_hull; null when the points make no hull.
extern fn HullData* create_cylinder(float height, float radius, float y_offset, CInt sides) @cname("b3CreateCylinder");
extern fn void destroy_hull(HullData* hull) @cname("b3DestroyHull");
// The convex hull of the points, of at most `max_vertex_count` vertices; the caller's to free with destroy_hull, and
// null when the points make no hull. Box3D copies the hull into the shape made of it, so the caller may free it then.
extern fn HullData* create_hull(Vec3* points, CInt point_count, CInt max_vertex_count) @cname("b3CreateHull");
// The hull a shape keeps, for a hull shape only: Box3D asserts the shape is one and never answers null for another, so
// the caller knows what it made. The hull is the world's, read-only and valid as long as the shape is: never freed or
// written by the caller.
extern fn HullData* shape_get_hull(ShapeId shape) @cname("b3Shape_GetHull");
extern fn BodyId shape_get_body(ShapeId shape) @cname("b3Shape_GetBody");

// ---- meshes ----

// The collision mesh of the definition's triangles, one piece the caller frees with destroy_mesh after every world
// holding a shape made of it is destroyed, since the shape keeps a pointer to it and not a copy. A triangle whose
// area is below a threshold (0.01 of the linear slop squared) is left out of the mesh. Only one of three distinct
// indices is reported, in `degenerate_triangle_indices` up to `degenerate_capacity` (null with zero for none): one that
// repeats an index is dropped silently. Null when the definition makes no mesh.
extern fn MeshData* create_mesh(MeshDef* def, CInt* degenerate_triangle_indices, CInt degenerate_capacity) @cname("b3CreateMesh");
extern fn void destroy_mesh(MeshData* mesh) @cname("b3DestroyMesh");
// `def.materials` lists the surface materials the mesh's triangles index. Scale is per axis, one for none.
extern fn ShapeId create_mesh_shape(BodyId body, ShapeDef* def, MeshData* mesh, Vec3 scale) @cname("b3CreateMeshShape");
// The surface material the mesh's triangles carry at `index`. shape_get_friction on a mesh shape reads material zero
// whatever triangle was hit, so it cannot tell the triangles apart.
extern fn SurfaceMaterial shape_get_mesh_surface_material(ShapeId shape, CInt index) @cname("b3Shape_GetMeshSurfaceMaterial");

// ---- queries ----

extern fn QueryFilter default_query_filter() @cname("b3DefaultQueryFilter");
// Calls `callback` for each shape the ray meets, in no order; its answer clips or ends the cast (CastResultFn).
// Back sides of meshes are not hit.
extern fn TreeStats world_cast_ray(WorldId world, Pos origin, Vec3 translation, QueryFilter filter, CastResultFn callback, void* context) @cname("b3World_CastRay");
// The nearest hit of the ray, or a result whose `hit` is false.
extern fn RayResult world_cast_ray_closest(WorldId world, Pos origin, Vec3 translation, QueryFilter filter) @cname("b3World_CastRayClosest");
// Calls `callback` for each shape the proxy, placed at `origin`, overlaps (OverlapResultFn).
extern fn TreeStats world_overlap_shape(WorldId world, Pos origin, ShapeProxy* proxy, QueryFilter filter, OverlapResultFn callback, void* context) @cname("b3World_OverlapShape");

// ---- wheel joint ----

extern fn WheelJointDef default_wheel_joint_def() @cname("b3DefaultWheelJointDef");
extern fn JointId create_wheel_joint(WorldId world, WheelJointDef* def) @cname("b3CreateWheelJoint");
extern fn void destroy_joint(JointId joint, bool wake_attached) @cname("b3DestroyJoint");
extern fn bool joint_is_valid(JointId joint) @cname("b3Joint_IsValid");
extern fn Transform joint_get_local_frame_a(JointId joint) @cname("b3Joint_GetLocalFrameA");
extern fn Transform joint_get_local_frame_b(JointId joint) @cname("b3Joint_GetLocalFrameB");

extern fn void wheel_joint_enable_suspension(JointId joint, bool enable) @cname("b3WheelJoint_EnableSuspension");
extern fn bool wheel_joint_is_suspension_enabled(JointId joint) @cname("b3WheelJoint_IsSuspensionEnabled");
extern fn void wheel_joint_set_suspension_hertz(JointId joint, float hertz) @cname("b3WheelJoint_SetSuspensionHertz");
extern fn float wheel_joint_get_suspension_hertz(JointId joint) @cname("b3WheelJoint_GetSuspensionHertz");
extern fn void wheel_joint_set_suspension_damping_ratio(JointId joint, float ratio) @cname("b3WheelJoint_SetSuspensionDampingRatio");
extern fn float wheel_joint_get_suspension_damping_ratio(JointId joint) @cname("b3WheelJoint_GetSuspensionDampingRatio");
extern fn void wheel_joint_enable_suspension_limit(JointId joint, bool enable) @cname("b3WheelJoint_EnableSuspensionLimit");
extern fn bool wheel_joint_is_suspension_limit_enabled(JointId joint) @cname("b3WheelJoint_IsSuspensionLimitEnabled");
extern fn void wheel_joint_set_suspension_limits(JointId joint, float lower, float upper) @cname("b3WheelJoint_SetSuspensionLimits");
extern fn float wheel_joint_get_lower_suspension_limit(JointId joint) @cname("b3WheelJoint_GetLowerSuspensionLimit");
extern fn float wheel_joint_get_upper_suspension_limit(JointId joint) @cname("b3WheelJoint_GetUpperSuspensionLimit");

extern fn void wheel_joint_enable_spin_motor(JointId joint, bool enable) @cname("b3WheelJoint_EnableSpinMotor");
extern fn bool wheel_joint_is_spin_motor_enabled(JointId joint) @cname("b3WheelJoint_IsSpinMotorEnabled");
extern fn void wheel_joint_set_spin_motor_speed(JointId joint, float speed) @cname("b3WheelJoint_SetSpinMotorSpeed");
extern fn float wheel_joint_get_spin_motor_speed(JointId joint) @cname("b3WheelJoint_GetSpinMotorSpeed");
extern fn void wheel_joint_set_max_spin_torque(JointId joint, float torque) @cname("b3WheelJoint_SetMaxSpinTorque");
extern fn float wheel_joint_get_max_spin_torque(JointId joint) @cname("b3WheelJoint_GetMaxSpinTorque");
extern fn float wheel_joint_get_spin_speed(JointId joint) @cname("b3WheelJoint_GetSpinSpeed");
extern fn float wheel_joint_get_spin_torque(JointId joint) @cname("b3WheelJoint_GetSpinTorque");

extern fn void wheel_joint_enable_steering(JointId joint, bool enable) @cname("b3WheelJoint_EnableSteering");
extern fn bool wheel_joint_is_steering_enabled(JointId joint) @cname("b3WheelJoint_IsSteeringEnabled");
extern fn void wheel_joint_set_steering_hertz(JointId joint, float hertz) @cname("b3WheelJoint_SetSteeringHertz");
extern fn float wheel_joint_get_steering_hertz(JointId joint) @cname("b3WheelJoint_GetSteeringHertz");
extern fn void wheel_joint_set_steering_damping_ratio(JointId joint, float ratio) @cname("b3WheelJoint_SetSteeringDampingRatio");
extern fn float wheel_joint_get_steering_damping_ratio(JointId joint) @cname("b3WheelJoint_GetSteeringDampingRatio");
extern fn void wheel_joint_set_max_steering_torque(JointId joint, float torque) @cname("b3WheelJoint_SetMaxSteeringTorque");
extern fn float wheel_joint_get_max_steering_torque(JointId joint) @cname("b3WheelJoint_GetMaxSteeringTorque");
extern fn void wheel_joint_enable_steering_limit(JointId joint, bool enable) @cname("b3WheelJoint_EnableSteeringLimit");
extern fn bool wheel_joint_is_steering_limit_enabled(JointId joint) @cname("b3WheelJoint_IsSteeringLimitEnabled");
extern fn void wheel_joint_set_steering_limits(JointId joint, float lower, float upper) @cname("b3WheelJoint_SetSteeringLimits");
extern fn float wheel_joint_get_lower_steering_limit(JointId joint) @cname("b3WheelJoint_GetLowerSteeringLimit");
extern fn float wheel_joint_get_upper_steering_limit(JointId joint) @cname("b3WheelJoint_GetUpperSteeringLimit");
extern fn void wheel_joint_set_target_steering_angle(JointId joint, float radians) @cname("b3WheelJoint_SetTargetSteeringAngle");
extern fn float wheel_joint_get_target_steering_angle(JointId joint) @cname("b3WheelJoint_GetTargetSteeringAngle");
extern fn float wheel_joint_get_steering_angle(JointId joint) @cname("b3WheelJoint_GetSteeringAngle");
extern fn float wheel_joint_get_steering_torque(JointId joint) @cname("b3WheelJoint_GetSteeringTorque");

// ---- contacts ----

// How many touching contacts the body may have, which sizes the array of get_contact_data.
extern fn CInt body_get_contact_capacity(BodyId body) @cname("b3Body_GetContactCapacity");
// Fills up to `capacity` of `contact_data` with the body's touching contacts and returns how many it filled; the manifolds each
// holds are Box3D's own (see ContactData).
extern fn CInt body_get_contact_data(BodyId body, ContactData* contact_data, CInt capacity) @cname("b3Body_GetContactData");

// ---- reading back what was built ----

// The surface a shape was made with: what a test of a build reads its friction and rolling resistance back from.
extern fn SurfaceMaterial shape_get_surface_material(ShapeId shape) @cname("b3Shape_GetSurfaceMaterial");
// How rigidly a joint holds what it holds, as its hertz and damping ratio, written through the two pointers.
extern fn void joint_get_constraint_tuning(JointId joint, float* hertz, float* damping_ratio) @cname("b3Joint_GetConstraintTuning");
