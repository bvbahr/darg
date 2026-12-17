// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The proving ground as data (content/course/): static bodies of convex shapes, drawn-only markers, named start
// points, scripted targets and loose dynamic props. course_read.c3 reads and checks it from documents handed in as
// text; building it into a world is a later stage (D-LP6OOQFXMUU32H5P). Every shape is held as the points of its
// convex hull, in its body's frame, so what collides and what is drawn come from the same points.
//
// A Course owns its records, so it outlives the documents it was read from. It belongs to whoever loaded it: a
// simulation built from it copies what it keeps and holds no reference to it.
module darg::sim::course;

import darg::sim::frame;
import darg::sim::pose;
import darg::sim::target;
import std::collections::list;
import std::math;

// The one format version read; any other is refused, never migrated.
const int FORMAT = 1;

// The longest id. A repeated record's instances add "_" and up to three digits, which a label has room for.
const usz MAX_ID = 40;
const usz MAX_NAME = 40;
const usz MAX_NOTE = 80;
const usz MAX_PARTS = 32;
// The most text any one label holds: an id, a note, a part's name, or a record's origin in its file.
const usz LABEL_CAPACITY = 96;

// A shape thinner than this in every direction is a tyre-width of geometry the solver could pop a wheel off or
// tunnel through: the wheel radius is 0.375 m and Box3D's linear slop 5 mm.
const float MIN_ELEMENT_SIZE = 0.2f;
// Box3D positions are f32: within 500 m of the origin they are 3e-5 m apart, far below the 5 mm slop. Beyond that is
// milestone 2's problem (D-DD5YX23AM4W3IDTS).
const float MAX_EXTENT = 500.0f;
// A sanity limit on bodies: a course larger than this is a generator's output, not a hand-built one.
const usz MAX_BODIES = 2000;
// The most props a course holds: the simulation keeps each one's pose for drawing.
const usz MAX_PROPS = 256;
// The most materials a paved region's mesh takes (D-PZVM2FTP3H7WUILL). Box3D's triangle index is a byte and would
// take one more; a wider library limit does not change what a course may hold.
const usz MAX_MESH_MATERIALS = 255;
// Box3D's own limit on the points of a hull (B3_MAX_HULL_VERTICES).
const usz MAX_HULL_POINTS = 128;
const usz MIN_HULL_POINTS = 4;
const usz MIN_PROFILE_POINTS = 3;
const usz MAX_PROFILE_POINTS = 32;
const long MIN_REPEAT = 2;
const long MAX_REPEAT = 200;
// The fastest anything on the course is scripted or started: twice road speed.
const float MAX_SPEED = 60.0f;
// What a prop weighs, given as a mass or a density: from a handful of grams to a car.
// Doubles, as a weight is held against them as written: 0.05 as a float is a hair above 0.05.
const double MIN_PROP_MASS = 0.05;
const double MAX_PROP_MASS = 5000.0;
const double MIN_PROP_DENSITY = 10.0;
const double MAX_PROP_DENSITY = 20000.0;
// No two points of a profile's outline are closer than this. Paving welds vertices a tenth of a millimetre apart, so
// two points that close would merge into one and fold an edge; a millimetre is ten times that, and far below any
// edge worth modelling beside the 5 mm slop.
const float MIN_PROFILE_EDGE = 0.001f;
// A profile's turns must add up to one full turn; this is far above the f32 error of summing 32 angles.
const float WINDING_TOLERANCE = 0.01f;
// A unit conversion, the content being written in degrees.
const float RADIANS_PER_DEGREE = (float)(math::PI / 180.0);
// A record whose material is not resolved yet.
const usz NO_MATERIAL = ~(usz)0;

// Text of at most LABEL_CAPACITY bytes held in place, so a record owns it and no allocator outlives it.
struct Label
{
	char[LABEL_CAPACITY] chars;
	usz len;
}

fn String Label.str(&self) => (String)self.chars[:self.len];

<*
 @require text.len <= LABEL_CAPACITY
*>
fn Label label(String text)
{
	Label kept = { .len = text.len };
	kept.chars[:text.len] = text[..];
	return kept;
}

// Where a record was written: the part file's place in the manifest, and its JSON path with its id once known, as a
// message names it (`elements[17] "kerb_h19"`).
struct Origin
{
	usz part;
	Label text;
}

// The kind a shape was written as; each becomes hull points.
enum Kind
{
	BOX,
	HULL,
	PROFILE,
}

// The hull points `first` to `first + count` of the course's point pool, in the body's frame.
struct Shape
{
	Kind kind;
	usz first;
	usz count;
}

struct Material
{
	Label id;
	Origin origin;
	float friction; // against a tyre of friction 1.0: the world multiplies the two
	float restitution;
	float rolling_resistance;
	frame::Vec3 color; // linear
}

// A static, collidable, drawn body.
struct Element
{
	Label id;
	Origin origin;
	Label material_id;
	usz material; // into the course's materials, once every part is read
	Shape shape;
	pose::Transform transform;
}

// A drawn-only box: lines, ticks and posts that never collide.
struct Marker
{
	Label id;
	Origin origin;
	frame::Vec3 color; // linear
	Shape shape;
	pose::Transform transform;
}

// Where a vehicle is placed: its frame's origin on the ground, heading along `yaw` (radians about up from
// frame::FORWARD), moving at `speed` m/s along the heading.
struct Start
{
	Label id;
	Origin origin;
	Label note;
	frame::Vec3 position;
	float yaw;
	float speed;
}

// A kinematic body moved along its path by the simulation's step count (target.c3). One that does not collide moves
// as the others do and meets nothing.
struct Target
{
	Label id;
	Origin origin;
	Label material_id;
	usz material;
	Shape shape;
	bool collides;
	target::Path path;
}

// A loose dynamic body: it starts at rest where it is authored and is moved by what touches it. Its weight is given as
// exactly one of a mass or a density, the other 0 (the loader refuses both and neither).
struct Prop
{
	Label id;
	Origin origin;
	Label material_id;
	usz material;
	Shape shape;
	pose::Transform transform;
	float mass; // kilograms
	float density; // kilograms per cubic metre
}

// The space the largest vehicle needs above its start, in the vehicle's frame.
struct Envelope
{
	frame::Vec3 min;
	frame::Vec3 max;
}

// The free camera's first pose; angles in radians.
struct Viewpoint
{
	frame::Vec3 position;
	float yaw;
	float pitch;
}

// The root document, course.json: what the course is called, where its camera first stands, and the names of the
// part files in load order. Nothing is found by listing a directory, so a part that is not named is not loaded.
struct Manifest
{
	Label name;
	Envelope envelope;
	Viewpoint camera;
	Label[MAX_PARTS] parts;
	usz part_count;
}

fn Label[] Manifest.part_names(&self) => self.parts[:self.part_count];

struct Course
{
	Manifest manifest;
	List{Material} materials;
	List{Element} elements;
	List{Marker} markers;
	List{Start} starts;
	List{Target} targets;
	List{Prop} props;
	List{frame::Vec3} points;
}

// Readies an empty course whose records live on the heap, until `free`.
fn void Course.init(&self)
{
	self.materials.init(mem);
	self.elements.init(mem);
	self.markers.init(mem);
	self.starts.init(mem);
	self.targets.init(mem);
	self.props.init(mem);
	self.points.init(mem);
}

fn void Course.free(&self)
{
	self.materials.free();
	self.elements.free();
	self.markers.free();
	self.starts.free();
	self.targets.free();
	self.props.free();
	self.points.free();
}

// The hull points of `shape`, in its body's frame.
fn frame::Vec3[] Course.points_of(&self, Shape shape) => self.points.array_view()[shape.first:shape.count];

// Where `origin` was written, as a message names it: its file and its path in it.
fn String Course.place(&self, Origin origin) => string::tformat("%s: %s", self.manifest.parts[origin.part].str(), origin.text.str());

// The index of the start named `id`, if the course has one.
fn usz? Course.start_named(&self, String id)
{
	foreach (i, start : self.starts)
	{
		if (start.id.str() == id) return (usz)i;
	}
	return NOT_FOUND~;
}

faultdef NOT_FOUND;
