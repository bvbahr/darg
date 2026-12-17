// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course (course.c3) as bodies of a Box3D world, and the refusals only a world can make (stage 3 of
// D-LP6OOQFXMUU32H5P): that a hull's points form a solid with every authored point a corner, that a paved region's mesh
// is whole, and that every start stands on level ground with its envelope clear. The course builds into any world.
//
// The bodies come in a fixed order (D-YSJDWFH3TAOY6YOA): the elements, a paved region as one body made where its first
// slab is reached, then the targets, then the props; the simulation adds the rest. The shapes are drawn from the points
// that built them, so nothing here is for drawing: what is held is what collides.
module darg::sim::course_world;

import darg::physics;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::mesh_store;
import darg::sim::paving;
import darg::sim::paving_mesh;
import darg::sim::pose;
import darg::sim::solid;
import darg::sim::target;
import std::collections::list;
import std::math;
import std::math::quaternion;

// Box3D's vector, which the frame's own would hide.
alias Vec3 @private = physics::Vec3;

// Box3D keeps a hull's corners where they were written, so a point farther than this from every corner was dropped:
// inside the hull, or on one of its faces or edges. A point written twice, exactly, is one point; any other point must
// have a corner of its own, which no other point has taken.
const float VERTEX_TOLERANCE = 0.001f;
// A start's written height may differ from the ground's by this much: under a millimetre of f32 and solver error on
// either side, with a margin.
const float START_GROUND_TOLERANCE = 0.002f;
// The ground is looked for this far above and below a start's written height first: a decimetre, beyond the 2 mm it may
// be off by.
const float START_GROUND_HEADROOM = 0.1f;
// The steepest ground a vehicle is placed on and stays put without a brake.
const float MAX_START_SLOPE_DEGREES = 3.0f;

// A scripted body: its path and its pose now, which the simulation advances with each step.
struct Target
{
	solid::Solid solid;
	target::Path path;
	bool collides;
	pose::Pose pose;
}

// A loose body: where it was authored, which a reset restores, and its pose across the latest step.
struct Prop
{
	solid::Solid solid;
	pose::Transform authored;
	pose::Pose pose;
}

// What building a course leaves in the world, by the course's own indices.
struct Built
{
	// One per element; the members of a paved region share their region's, named by its first.
	List{solid::Solid} elements;
	List{Target} targets;
	List{Prop} props;
}

fn void Built.init(&self)
{
	self.elements.init(mem);
	self.targets.init(mem);
	self.props.init(mem);
}

fn void Built.free(&self)
{
	self.elements.free();
	self.targets.free();
	self.props.free();
}

// Builds the course into `world`: its elements as static bodies, then its targets as kinematic bodies at their first
// pose, then its props as dynamic bodies at their authored pose, and checks every start. The meshes it makes are the
// `meshes`'s, which outlive the world. False, with the reason in `refusal`, if the course is refused; the world then
// holds whatever was built before, to be destroyed with `meshes` and `built` freed by the caller, and the course is
// untouched. Nothing is made before the paving is.
fn bool build(WorldId world, mesh_store::Store* meshes, course::Course* course, int step_hz, Built* built, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		Builder builder = { .world = world, .meshes = meshes, .course = course, .step_hz = step_hz, .built = built, .refusal = refusal };
		if (catch builder.build()) return false;
	};
	return true;
}

struct Builder
{
	WorldId world;
	mesh_store::Store* meshes;
	course::Course* course;
	int step_hz;
	Built* built;
	content::Refusal* refusal;
	paving::Paving paving;
}

// Refuses the course for the record written at `origin`: `course: <file>: <path>: <what>`.
fn fault Builder.refuse(&self, course::Origin origin, String format, args...)
{
	String what = string::tformat(format, ...args);
	return self.refusal.refuse("course: %s: %s", self.course.place(origin), what);
}

fn void? Builder.build(&self)
{
	self.paving.init();
	defer self.paving.free();
	if (!paving::pave(self.course, &self.paving, self.refusal)) return content::REFUSED~;
	sz count = self.course.elements.len();
	for (sz i = 0; i < count; i++) self.built.elements.push({ });
	for (sz i = 0; i < count; i++)
	{
		sz region = self.paving.region_of[i];
		if (region == paving::NO_REGION)
		{
			self.built.elements[i] = self.element_body((usz)i)!;
			continue;
		}
		paving::Region paved = self.paving.regions[region];
		usz[] members = self.paving.members_of(paved);
		if ((sz)members[0] != i) continue;
		solid::Solid body = self.region_body(paved)!;
		foreach (member : members) self.built.elements[(sz)member] = body;
	}
	foreach (&t : self.course.targets) self.target_body(t)!;
	foreach (&p : self.course.props) self.prop_body(p)!;
	foreach (&start : self.course.starts) self.check_start(start)!;
}

fn solid::Solid? Builder.element_body(&self, usz i)
{
	course::Element* e = self.course.elements.get_ref((sz)i);
	course::Material* material = self.course.materials.get_ref((sz)e.material);
	ShapeDef def = physics::default_shape_def();
	def.base_material = surface(material, e.material);
	def.filter.category_bits = solid::ELEMENT;
	return self.hull_body(e.id, e.origin, e.shape, e.transform, BodyType.STATIC, &def);
}

fn void? Builder.target_body(&self, course::Target* t)
{
	course::Material* material = self.course.materials.get_ref((sz)t.material);
	ShapeDef def = physics::default_shape_def();
	def.base_material = surface(material, t.material);
	def.filter.category_bits = solid::TARGET;
	// A target that does not collide meets nothing: no shape's category is in its mask.
	def.filter.mask_bits = t.collides ? solid::EVERYTHING : 0;
	pose::Transform first = target::pose_at(&t.path, 0, self.step_hz);
	solid::Solid body = self.hull_body(t.id, t.origin, t.shape, first, BodyType.KINEMATIC, &def)!;
	// A sleeping kinematic body is not moved by a target slower than the sleep threshold, and a scripted body is never at rest.
	physics::body_enable_sleep(body.body, false);
	self.built.targets.push({ .solid = body, .path = t.path, .collides = t.collides, .pose = pose::at_rest(first) });
}

// A prop is a dynamic body at its authored pose, weighing what its record says: the mass it gave, or the density it gave
// over the shape's volume.
fn void? Builder.prop_body(&self, course::Prop* p)
{
	course::Material* material = self.course.materials.get_ref((sz)p.material);
	ShapeDef def = physics::default_shape_def();
	def.base_material = surface(material, p.material);
	def.filter.category_bits = solid::PROP;
	def.density = p.density;
	solid::Solid body = self.hull_body(p.id, p.origin, p.shape, p.transform, BodyType.DYNAMIC, &def, p.mass)!;
	self.built.props.push({ .solid = body, .authored = p.transform, .pose = pose::at_rest(p.transform) });
}

// A body of one convex hull, its points as the course holds them, named by `id`. A `mass` over zero replaces the density
// of `def` with the one that gives the hull that mass: Box3D takes the inertia from the shape and the weight from the density.
fn solid::Solid? Builder.hull_body(&self, course::Label id, course::Origin origin, course::Shape shape, pose::Transform at, BodyType type, ShapeDef* def, float mass = 0.0f)
{
	frame::Vec3[] points = self.course.points_of(shape);
	Vec3[] corners = mem::talloc_array(Vec3, points.len);
	foreach (i, p : points) corners[i] = solid::vec_to_box3d(p);
	HullData* hull = physics::create_hull(corners.ptr, (CInt)corners.len, (CInt)course::MAX_HULL_POINTS);
	if (!hull) return self.refuse(origin, "the shape's points make no hull Box3D accepts")~;
	defer physics::destroy_hull(hull);
	Vec3[] kept = physics::hull_points(hull);
	// The authored point that first took each corner of the hull: every distinct authored point has a corner of its own.
	int[] taken = mem::talloc_array(int, kept.len);
	foreach (&t : taken) *t = -1;
	foreach (i, corner : corners)
	{
		// A point written twice, exactly, is one point.
		bool repeated = false;
		for (usz j = 0; j < (usz)i; j++)
		{
			if (same_point(corners[j], corner)) repeated = true;
		}
		if (repeated) continue;
		usz by = nearest(kept, corner);
		if (distance(kept[by], corner) > VERTEX_TOLERANCE)
		{
			return self.refuse(origin, "shape.points[%d] is not a vertex of the hull Box3D makes of them (it lies inside it, or flat on a face or an edge)", i)~;
		}
		if (taken[by] >= 0)
		{
			return self.refuse(origin, "shape.points[%d] is not a vertex of the hull Box3D makes of them (points[%d] is the corner it lies by)", i, taken[by])~;
		}
		taken[by] = (int)i;
	}
	if (mass > 0.0f)
	{
		float per_density = physics::compute_hull_mass(hull, 1.0f).mass;
		if (!(per_density > 0.0f)) return self.refuse(origin, "the shape has no volume to weigh %g kg over", mass)~;
		def.density = mass / per_density;
	}
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = type;
	physics::Transform placed = solid::to_box3d(at);
	body_def.position = placed.p;
	body_def.rotation = placed.q;
	BodyId body = physics::create_body(self.world, &body_def);
	physics::body_set_name(body, named(id));
	ShapeId made = physics::create_hull_shape(body, def, hull);
	return { body, made };
}

// Region `paved` as one static mesh in the world's frame, each triangle of its own material, named by its first slab.
fn solid::Solid? Builder.region_body(&self, paving::Region paved)
{
	course::Element* first = self.course.elements.get_ref((sz)self.paving.members_of(paved)[0]);
	frame::Vec3[] drawn = self.paving.vertices_of(paved);
	paving_mesh::Triangle[] triangles = self.paving.triangles_of(paved);
	usz[] materials = self.paving.materials_of(paved);
	Vec3[] vertices = mem::talloc_array(Vec3, drawn.len);
	foreach (i, v : drawn) vertices[i] = solid::vec_to_box3d(v);
	CInt[] indices = mem::talloc_array(CInt, triangles.len * 3);
	char[] material_indices = mem::talloc_array(char, triangles.len);
	foreach (i, t : triangles)
	{
		indices[3 * i] = t.x;
		indices[3 * i + 1] = t.y;
		indices[3 * i + 2] = t.z;
		material_indices[i] = (char)materials[i];
	}
	MeshDef mesh_def = {
		.vertices = vertices.ptr,
		.indices = indices.ptr,
		.material_indices = material_indices.ptr,
		.vertex_count = (CInt)vertices.len,
		.triangle_count = (CInt)triangles.len,
		.identify_edges = true,
	};
	MeshData* mesh = self.meshes.make(self.world, &mesh_def);
	if (!mesh_store::whole(mesh, &mesh_def))
	{
		return self.refuse(first.origin, "the paved region's mesh was not built whole: Box3D kept %d of its %d triangles", mesh ? mesh.triangle_count : 0, triangles.len)~;
	}
	SurfaceMaterial[] surfaces = mem::talloc_array(SurfaceMaterial, (usz)self.course.materials.len());
	foreach (m, &material : self.course.materials) surfaces[m] = surface(material, (usz)m);
	BodyDef body_def = physics::default_body_def();
	BodyId body = physics::create_body(self.world, &body_def);
	physics::body_set_name(body, named(first.id));
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.materials = surfaces.ptr;
	shape_def.material_count = (CInt)surfaces.len;
	shape_def.filter.category_bits = solid::ELEMENT;
	ShapeId made = physics::create_mesh_shape(body, &shape_def, mesh, { 1.0f, 1.0f, 1.0f });
	return { body, made };
}

// The course's material `index` as Box3D's, its user material id the index: a hit says which one it hit.
fn SurfaceMaterial surface(course::Material* material, usz index)
{
	SurfaceMaterial made = physics::default_shape_def().base_material;
	made.friction = material.friction;
	made.restitution = material.restitution;
	made.rolling_resistance = material.rolling_resistance;
	made.user_material_id = (ulong)index;
	return made;
}

// The id as the zero-terminated name Box3D copies.
fn ZString named(course::Label id) => id.str().zstr_tcopy();

fn bool same_point(Vec3 a, Vec3 b) => a.x == b.x && a.y == b.y && a.z == b.z;

fn float distance(Vec3 a, Vec3 b)
{
	float dx = a.x - b.x;
	float dy = a.y - b.y;
	float dz = a.z - b.z;
	return math::sqrt(dx * dx + dy * dy + dz * dz);
}

// The index of the point of `points` nearest `p`.
fn usz nearest(Vec3[] points, Vec3 p)
{
	float best = math::FLOAT_MAX;
	usz found = 0;
	foreach (i, q : points)
	{
		float d = distance(q, p);
		if (d < best)
		{
			best = d;
			found = (usz)i;
		}
	}
	return found;
}

// A start stands on the topmost element under it, at its written height, on ground near level, with the vehicle's
// envelope clear of every element.
fn void? Builder.check_start(&self, course::Start* start)
{
	frame::Vec3 p = start.position;
	RayResult ground = ground_below(self.world, p);
	if (!ground.hit) return self.refuse(start.origin, "no ground below (%g, %g)", p.x, p.z)~;
	if (math::abs(ground.point.y - p.y) > START_GROUND_TOLERANCE)
	{
		return self.refuse(start.origin, "the ground at (%g, %g) is %g m, not y %g", p.x, p.z, ground.point.y, p.y)~;
	}
	float slope = math::rad_to_deg(math::acos(math::clamp(ground.normal.y, -1.0f, 1.0f)));
	if (slope > MAX_START_SLOPE_DEGREES) return self.refuse(start.origin, "the ground there slopes %g degrees", slope)~;
	quaternion::Quat heading = target::heading_rotation((double)start.yaw);
	frame::Vec3 low = self.course.manifest.envelope.min;
	frame::Vec3 high = self.course.manifest.envelope.max;
	Vec3[8] corners;
	foreach (i, &corner : corners)
	{
		frame::Vec3 local = { (i & 1) != 0 ? high.x : low.x, (i & 2) != 0 ? high.y : low.y, (i & 4) != 0 ? high.z : low.z };
		*corner = solid::vec_to_box3d(heading.rotate_vec3(local));
	}
	Overlapped overlapped;
	ShapeProxy envelope = { .points = &corners, .count = 8, .radius = 0.0f };
	physics::world_overlap_shape(self.world, solid::vec_to_box3d(p), &envelope, solid::seeing(solid::ELEMENT), &first_shape, &overlapped);
	if (overlapped.found)
	{
		ZString name = physics::body_get_name(physics::shape_get_body(overlapped.shape));
		return self.refuse(start.origin, "the vehicle envelope overlaps element \"%s\"", name)~;
	}
}

struct Overlapped
{
	bool found;
	ShapeId shape;
}

fn bool first_shape(ShapeId shape, void* context)
{
	Overlapped* overlapped = context;
	overlapped.found = true;
	overlapped.shape = shape;
	return false;
}

// The ground under `p`: the first element a ray down meets from just above it, so a beam or a bridge overhead is not
// the ground (the envelope query is what refuses it when it is too low). From inside an element, or from its underside,
// the ray from above the whole course finds what the start is buried in or under, for the refusal to name.
fn RayResult ground_below(WorldId world, frame::Vec3 p)
{
	Vec3 near = { p.x, p.y + START_GROUND_HEADROOM, p.z };
	Vec3 down = { 0.0f, -2.0f * START_GROUND_HEADROOM, 0.0f };
	RayResult found = physics::world_cast_ray_closest(world, near, down, solid::seeing(solid::ELEMENT));
	if (found.hit) return found;
	Vec3 top = { p.x, course::MAX_EXTENT, p.z };
	Vec3 far = { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f };
	return physics::world_cast_ray_closest(world, top, far, solid::seeing(solid::ELEMENT));
}
