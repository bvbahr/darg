// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads a course (course.c3) from its root document and the part files it lists, and refuses the whole course on its
// first mistake with one message, `course: <file>: <path>: <what>`. Two stages: each file's values (the checks of
// content.c3), then what spans files (ids, material references, at least one start). What only a physics world can
// tell is the world's own stage.
//
// The simulation is handed text and never a way to fetch it: a callback backed by files would be a filesystem reach
// from src/sim that neither boundary check sees. The app reads course.json, asks `read_manifest` for the names, reads
// those files beside it and passes them all to `load` as an in-memory collection. Nothing is found by listing a
// directory, so a stray file never changes the course.
module darg::sim::course_read;

import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::target;
import std::math;
import std::math::quaternion;
import std::sort;

// The root document's name in a message. The app reads the file of this name; a part is named by the manifest.
const String ROOT_FILE = "course.json";
const String ID_RULE = "^[a-z][a-z0-9_]{0,39}$";
const String PART_RULE = "^[a-z][a-z0-9_]{0,39}\\.json$";
// How many bytes of material ids a message lists before it says how many more there are: with the longest file name,
// record and id it names, the rest of the message is under 250 bytes of content::MESSAGE_CAPACITY.
const usz LISTED_MATERIAL_BYTES = 200;

const String[] ROOT_KEYS = { "format", "name", "envelope", "camera", "parts" };
const String[] ENVELOPE_KEYS = { "min", "max" };
const String[] CAMERA_KEYS = { "position", "yaw_deg", "pitch_deg" };
const String[] PART_KEYS = { "materials", "elements", "markers", "starts", "targets", "props" };
const String[] MATERIAL_KEYS = { "id", "friction", "restitution", "rolling_resistance", "color" };
const String[] ELEMENT_KEYS = { "id", "material", "shape", "position", "rotation_deg", "repeat" };
const String[] MARKER_KEYS = { "id", "color", "shape", "position", "rotation_deg", "repeat" };
const String[] START_KEYS = { "id", "note", "position", "yaw_deg", "speed" };
const String[] TARGET_KEYS = { "id", "material", "shape", "collides", "mode", "waypoints" };
const String[] WAYPOINT_KEYS = { "position", "speed" };
const String[] PROP_KEYS = { "id", "material", "shape", "position", "rotation_deg", "repeat", "mass", "density" };
const String[] REPEAT_KEYS = { "count", "step" };
const String[] BOX_KEYS = { "kind", "half_extents" };
const String[] HULL_KEYS = { "kind", "points" };
const String[] PROFILE_KEYS = { "kind", "width", "points" };

// One part file's name and its text, as the app read them.
struct PartText
{
	String name;
	String text;
}

// Reads the root document `root_text` into `manifest`. False, with the reason in `refusal`, if it is refused; the
// manifest is then not to be used. The names it holds are what the app reads files for.
fn bool read_manifest(String root_text, Manifest* manifest, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		content::Reader reader = { .document = document(ROOT_FILE), .refusal = refusal };
		if (catch parse_manifest(&reader, root_text, manifest)) return false;
	};
	return true;
}

// Reads the course whose root document is `root_text` and whose parts are `parts` into `course`, which a loaded one
// is first freed from. False, with the reason in `refusal`, if the course is refused; it is then empty.
fn bool load(String root_text, PartText[] parts, Course* course, content::Refusal* refusal)
{
	refusal.len = 0;
	course.free();
	*course = { };
	course.init();
	@pool()
	{
		Loader loader = { .course = course, .refusal = refusal };
		if (catch loader.read(root_text, parts))
		{
			course.free();
			return false;
		}
	};
	return true;
}

// The document a message names: the course, and the file in it.
fn String document(String file) => string::tformat("course: %s", file);

struct Loader
{
	Course* course;
	content::Refusal* refusal;
	// The file being read, which a refusal names, and its place in the manifest.
	content::Reader reader;
	usz part;
}

// A record being read: where it was written, its id and what a message about its keys starts with.
struct Record
{
	Origin origin;
	String id;
	String scope;
}

struct Repeat
{
	long count;
	frame::Vec3 step;
}

fn void Loader.open(&self, String file, usz part)
{
	self.reader = { .document = document(file), .refusal = self.refusal };
	self.part = part;
}

fn void? Loader.read(&self, String root_text, PartText[] texts)
{
	self.open(ROOT_FILE, 0);
	parse_manifest(&self.reader, root_text, &self.course.manifest)!;
	for (usz i = 0; i < self.course.manifest.part_count; i++)
	{
		String file = self.course.manifest.parts[i].str();
		String? text = text_of(texts, file);
		if (catch text)
		{
			self.open(ROOT_FILE, 0);
			return self.reader.refuse("parts[%d] \"%s\" was not given a text", i, file)~;
		}
		self.open(file, i);
		self.parse_part(text)!;
	}
	self.resolve()!;
}

fn String? text_of(PartText[] texts, String name)
{
	foreach (text : texts)
	{
		if (text.name == name) return text.text;
	}
	return course::NOT_FOUND~;
}

// --- stage 1: each file's values --------------------------------------------------------------------------------

fn void? parse_manifest(content::Reader* reader, String text, Manifest* manifest)
{
	*manifest = { };
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", ROOT_KEYS)!;
	long format = reader.integer(root, "", "format")!;
	if (format != course::FORMAT) return reader.refuse("format must be %d, got %d", course::FORMAT, format)~;
	manifest.name = course::label(reader.text(root, "", "name", course::MAX_NAME)!);

	content::Node* envelope = reader.object(root, "", "envelope")!;
	reader.only_keys(envelope, "envelope.", ENVELOPE_KEYS)!;
	frame::Vec3 low = reader.vector(envelope, "envelope.", "min")!;
	frame::Vec3 high = reader.vector(envelope, "envelope.", "max")!;
	if (!(low.x < high.x && low.y < high.y && low.z < high.z)) return reader.refuse("envelope.min must be below envelope.max on every axis")~;
	manifest.envelope = { .min = low, .max = high };

	content::Node* camera = reader.object(root, "", "camera")!;
	reader.only_keys(camera, "camera.", CAMERA_KEYS)!;
	manifest.camera = {
		.position = reader.vector(camera, "camera.", "position")!,
		.yaw = reader.number(camera, "camera.", "yaw_deg")! * course::RADIANS_PER_DEGREE,
		.pitch = reader.between(camera, "camera.", "pitch_deg", -90.0f, 90.0f)! * course::RADIANS_PER_DEGREE,
	};

	content::Node* parts = reader.array(root, "", "parts", 1, course::MAX_PARTS)!;
	foreach (i, item : parts.items)
	{
		String key = string::tformat("parts[%d]", i);
		if (item.kind != TEXT) return reader.refuse("%s must be a text", key)~;
		if (!is_name(item.text, ".json")) return reader.refuse("%s \"%s\" must match %s", key, content::shorten(item.text), PART_RULE)~;
		for (usz listed = 0; listed < manifest.part_count; listed++)
		{
			if (manifest.parts[listed].str() == item.text) return reader.refuse("parts: \"%s\" is listed twice", item.text)~;
		}
		manifest.parts[manifest.part_count++] = course::label(item.text);
	}
}

// Whether `name` is a lower-case letter, then lower-case letters, digits and underscores, then `suffix`, with at most
// course::MAX_ID bytes before the suffix.
fn bool is_name(String name, String suffix)
{
	if (name.len <= suffix.len || name.len - suffix.len > course::MAX_ID) return false;
	String stem = name[:name.len - suffix.len];
	if (name[stem.len..] != suffix || stem[0] < 'a' || stem[0] > 'z') return false;
	foreach (c : stem)
	{
		bool allowed = (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_';
		if (!allowed) return false;
	}
	return true;
}

fn void? Loader.parse_part(&self, String text)
{
	content::Reader* reader = &self.reader;
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", PART_KEYS)!;
	content::Node* materials = reader.array(root, "", "materials", 0, course::MAX_BODIES)!;
	foreach (i, item : materials.items) self.parse_material(item, self.begin(item, "materials", i)!)!;
	content::Node* elements = reader.array(root, "", "elements", 0, course::MAX_BODIES)!;
	foreach (i, item : elements.items) self.parse_element(item, self.begin(item, "elements", i)!)!;
	content::Node* markers = reader.array(root, "", "markers", 0, course::MAX_BODIES)!;
	foreach (i, item : markers.items) self.parse_marker(item, self.begin(item, "markers", i)!)!;
	content::Node* starts = reader.array(root, "", "starts", 0, course::MAX_BODIES)!;
	foreach (i, item : starts.items) self.parse_start(item, self.begin(item, "starts", i)!)!;
	content::Node* targets = reader.array(root, "", "targets", 0, course::MAX_BODIES)!;
	foreach (i, item : targets.items) self.parse_target(item, self.begin(item, "targets", i)!)!;
	// A part with no props may leave the key out.
	if (reader.has(root, "props"))
	{
		content::Node* props = reader.array(root, "", "props", 0, course::MAX_BODIES)!;
		foreach (i, item : props.items) self.parse_prop(item, self.begin(item, "props", i)!)!;
	}
}

// The record `item`, the `index`th of the array `key`: an object with an id, which every message about it then names.
fn Record? Loader.begin(&self, content::Node* item, String key, sz index)
{
	String numbered = string::tformat("%s[%d]", key, index);
	if (item.kind != OBJECT) return self.reader.refuse("%s must be an object", numbered)~;
	String scope = string::tformat("%s.", numbered);
	String id = self.reader.text(item, scope, "id", course::MAX_ID)!;
	if (!is_name(id, "")) return self.reader.refuse("%sid \"%s\" must match %s", scope, id, ID_RULE)~;
	String named = string::tformat("%s \"%s\"", numbered, id);
	return { .origin = { .part = self.part, .text = course::label(named) }, .id = id, .scope = string::tformat("%s.", named) };
}

fn void? Loader.parse_material(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, MATERIAL_KEYS)!;
	Origin* first = first_with(self.course.materials, record.id);
	if (first) return self.already_defined(scope, record.id, *first)~;
	if ((usz)self.course.materials.len() >= course::MAX_MESH_MATERIALS)
	{
		return reader.refuse("%smakes more than %d materials in the course; a paved region's mesh takes at most that many", scope, course::MAX_MESH_MATERIALS)~;
	}
	self.course.materials.push(
		{
			.id = course::label(record.id),
			.origin = record.origin,
			.friction = reader.within(node, scope, "friction", 0.0f, 2.0f)!,
			.restitution = reader.share(node, scope, "restitution")!,
			.rolling_resistance = reader.share(node, scope, "rolling_resistance")!,
			.color = reader.color(node, scope, "color")!,
		}
	);
}

fn void? Loader.parse_element(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, ELEMENT_KEYS)!;
	String material = reader.text(node, scope, "material", course::MAX_ID)!;
	Shape shape = self.parse_shape(node, scope, false)!;
	pose::Transform base = self.placement(node, scope)!;
	Repeat repeat = self.parse_repeat(node, scope)!;
	for (long i = 0; i < repeat.count; i++)
	{
		Label id = instance_id(record.id, i, repeat.count);
		pose::Transform transform = stepped(base, repeat, i);
		self.check_body(scope, id.str(), shape, transform)!;
		self.course.elements.push(
			{
				.id = id,
				.origin = record.origin,
				.material_id = course::label(material),
				.material = course::NO_MATERIAL,
				.shape = shape,
				.transform = transform,
			}
		);
	}
}

fn void? Loader.parse_marker(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, MARKER_KEYS)!;
	frame::Vec3 color = reader.color(node, scope, "color")!;
	Shape shape = self.parse_shape(node, scope, true)!;
	pose::Transform base = self.placement(node, scope)!;
	Repeat repeat = self.parse_repeat(node, scope)!;
	for (long i = 0; i < repeat.count; i++)
	{
		Label id = instance_id(record.id, i, repeat.count);
		pose::Transform transform = stepped(base, repeat, i);
		self.check_body(scope, id.str(), shape, transform)!;
		self.course.markers.push({ .id = id, .origin = record.origin, .color = color, .shape = shape, .transform = transform });
	}
}

fn void? Loader.parse_start(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, START_KEYS)!;
	Origin* first = first_with(self.course.starts, record.id);
	if (first) return self.already_defined(scope, record.id, *first)~;
	frame::Vec3 position = reader.vector(node, scope, "position")!;
	if (position.length() > course::MAX_EXTENT) return self.beyond_extent(scope, position.length())~;
	self.course.starts.push(
		{
			.id = course::label(record.id),
			.origin = record.origin,
			.note = course::label(reader.text(node, scope, "note", course::MAX_NOTE)!),
			.position = position,
			.yaw = reader.number(node, scope, "yaw_deg")! * course::RADIANS_PER_DEGREE,
			.speed = reader.within(node, scope, "speed", 0.0f, course::MAX_SPEED)!,
		}
	);
}

fn void? Loader.parse_target(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, TARGET_KEYS)!;
	String material = reader.text(node, scope, "material", course::MAX_ID)!;
	Shape shape = self.parse_shape(node, scope, false)!;
	// A target meets what it touches unless its record says it does not.
	bool collides = true;
	if (reader.has(node, "collides")) collides = reader.flag(node, scope, "collides")!;
	target::Path path = { .mode = self.parse_mode(node, scope)! };
	content::Node* waypoints = reader.array(node, scope, "waypoints", 2, target::MAX_WAYPOINTS)!;
	foreach (i, item : waypoints.items)
	{
		String key = string::tformat("waypoints[%d]", i);
		if (item.kind != OBJECT) return reader.refuse("%s%s must be an object", scope, key)~;
		String inner = string::tformat("%s%s.", scope, key);
		reader.only_keys(item, inner, WAYPOINT_KEYS)!;
		float speed = reader.number(item, inner, "speed")!;
		if (!(speed > 0.0f && speed <= course::MAX_SPEED)) return reader.refuse("%sspeed must be above 0 and at most %g, got %g", inner, course::MAX_SPEED, speed)~;
		path.waypoints[path.count++] = { .position = reader.vector(item, inner, "position")!, .speed = speed };
	}
	for (usz k = 0; k < path.count; k++)
	{
		usz next = (k + 1) % path.count;
		// A loop closes from the last waypoint back to the first; the others end at the last.
		if (next == 0 && path.mode != LOOP) break;
		if (same_point(path.waypoints[k].position, path.waypoints[next].position))
		{
			return reader.refuse("%swaypoints[%d] is the same point as waypoints[%d]", scope, next, k)~;
		}
	}
	// A target turns about up anywhere along its path, so it stays inside the course if its shape's farthest point from
	// its centre does from every waypoint.
	float reach = 0.0f;
	foreach (point : self.course.points_of(shape)) reach = math::max(reach, point.length());
	for (usz k = 0; k < path.count; k++)
	{
		float far = path.waypoints[k].position.length() + reach;
		if (far > course::MAX_EXTENT) return self.beyond_extent(scope, far)~;
	}
	self.check_unique(scope, record.id)!;
	self.check_count(scope)!;
	self.course.targets.push(
		{
			.id = course::label(record.id),
			.origin = record.origin,
			.material_id = course::label(material),
			.material = course::NO_MATERIAL,
			.shape = shape,
			.collides = collides,
			.path = path,
		}
	);
}

fn void? Loader.parse_prop(&self, content::Node* node, Record record)
{
	content::Reader* reader = &self.reader;
	String scope = record.scope;
	reader.only_keys(node, scope, PROP_KEYS)!;
	String material = reader.text(node, scope, "material", course::MAX_ID)!;
	Shape shape = self.parse_shape(node, scope, false)!;
	pose::Transform base = self.placement(node, scope)!;
	Repeat repeat = self.parse_repeat(node, scope)!;
	// Weight is a mass or a density, never both and never neither: with both, one would silently win.
	bool has_mass = reader.has(node, "mass");
	bool has_density = reader.has(node, "density");
	if (has_mass == has_density) return reader.refuse("%sgive exactly one of mass and density, got %s", scope, has_mass ? "both" : "neither")~;
	float mass = has_mass ? reader.within(node, scope, "mass", course::MIN_PROP_MASS, course::MAX_PROP_MASS)! : 0.0f;
	float density = has_density ? reader.within(node, scope, "density", course::MIN_PROP_DENSITY, course::MAX_PROP_DENSITY)! : 0.0f;
	if ((usz)(self.course.props.len() + repeat.count) > course::MAX_PROPS) return reader.refuse("%swould make the course have more than %d props", scope, course::MAX_PROPS)~;
	for (long i = 0; i < repeat.count; i++)
	{
		Label id = instance_id(record.id, i, repeat.count);
		pose::Transform transform = stepped(base, repeat, i);
		self.check_body(scope, id.str(), shape, transform)!;
		self.course.props.push(
			{
				.id = id,
				.origin = record.origin,
				.material_id = course::label(material),
				.material = course::NO_MATERIAL,
				.shape = shape,
				.transform = transform,
				.mass = mass,
				.density = density,
			}
		);
	}
}

fn target::Mode? Loader.parse_mode(&self, content::Node* node, String scope)
{
	String name = self.reader.text(node, scope, "mode", course::MAX_ID)!;
	switch (name)
	{
		case "once":     return ONCE;
		case "loop":     return LOOP;
		case "pingpong": return PINGPONG;
		default:         return self.reader.refuse("%smode must be once, loop or pingpong, got \"%s\"", scope, name)~;
	}
}

// The id of instance `i` of `count`: the id itself for one, else the id and a number from 01.
fn Label instance_id(String id, long i, long count) => count > 1 ? course::label(string::tformat("%s_%02d", id, i + 1)) : course::label(id);

fn pose::Transform stepped(pose::Transform base, Repeat repeat, long i)
{
	return { .position = base.position + repeat.step * (float)i, .rotation = base.rotation };
}

fn bool same_point(frame::Vec3 a, frame::Vec3 b) => a.x == b.x && a.y == b.y && a.z == b.z;

// The `repeat` of a record: how many instances, and the step between them. One, with no step, if absent.
fn Repeat? Loader.parse_repeat(&self, content::Node* node, String scope)
{
	content::Reader* reader = &self.reader;
	if (!reader.has(node, "repeat")) return { .count = 1, .step = { } };
	content::Node* repeat = reader.object(node, scope, "repeat")!;
	String inner = string::tformat("%srepeat.", scope);
	reader.only_keys(repeat, inner, REPEAT_KEYS)!;
	long count = reader.whole(repeat, inner, "count", course::MIN_REPEAT, course::MAX_REPEAT)!;
	frame::Vec3 step = reader.vector(repeat, inner, "step")!;
	if (same_point(step, { })) return reader.refuse("%sstep must not be zero", inner)~;
	return { .count = count, .step = step };
}

// A record's position and rotation. The rotation is roll, then pitch, then yaw: q = Ry Rx Rz.
fn pose::Transform? Loader.placement(&self, content::Node* node, String scope)
{
	frame::Vec3 position = self.reader.vector(node, scope, "position")!;
	if (!self.reader.has(node, "rotation_deg")) return { .position = position, .rotation = pose::IDENTITY.rotation };
	frame::Vec3 degrees = self.reader.vector(node, scope, "rotation_deg")!;
	Quat pitch = quaternion::from_axis_angle{float}({ 1.0f, 0.0f, 0.0f }, degrees.x * course::RADIANS_PER_DEGREE);
	Quat yaw = quaternion::from_axis_angle{float}(frame::UP, degrees.y * course::RADIANS_PER_DEGREE);
	Quat roll = quaternion::from_axis_angle{float}({ 0.0f, 0.0f, 1.0f }, degrees.z * course::RADIANS_PER_DEGREE);
	return { .position = position, .rotation = yaw * pitch * roll };
}

// Adds a shape's hull points to the course's pool. A marker's is a box of any thinness.
fn Shape? Loader.parse_shape(&self, content::Node* node, String scope, bool marker)
{
	content::Reader* reader = &self.reader;
	content::Node* shape = reader.object(node, scope, "shape")!;
	String inner = string::tformat("%sshape.", scope);
	course::Kind kind = self.parse_kind(shape, inner)!;
	if (marker && kind != BOX) return reader.refuse("%skind must be box for a marker", inner)~;
	usz first = (usz)self.course.points.len();
	switch (kind)
	{
		case BOX:
			reader.only_keys(shape, inner, BOX_KEYS)!;
			frame::Vec3 half = reader.positive_vector(shape, inner, "half_extents")!;
			for (int corner = 0; corner < 8; corner++)
			{
				self.course.points.push(
					{
						(corner & 1) != 0 ? half.x : -half.x,
						(corner & 2) != 0 ? half.y : -half.y,
						(corner & 4) != 0 ? half.z : -half.z,
					}
				);
			}
		case HULL:
			reader.only_keys(shape, inner, HULL_KEYS)!;
			content::Node* points = reader.array(shape, inner, "points", course::MIN_HULL_POINTS, course::MAX_HULL_POINTS)!;
			foreach (i, item : points.items)
			{
				self.course.points.push(reader.vector_of(item, inner, string::tformat("points[%d]", i))!);
			}
		case PROFILE:
			self.parse_profile(shape, inner)!;
	}
	Shape parsed = { .kind = kind, .first = first, .count = (usz)self.course.points.len() - first };
	if (!marker)
	{
		float size = smallest_size(self.course.points_of(parsed));
		if (size < course::MIN_ELEMENT_SIZE) return reader.refuse("%ssmallest size %g m is under %g m (it could be tunnelled; bury it deeper)", inner, size, course::MIN_ELEMENT_SIZE)~;
	}
	return parsed;
}

fn course::Kind? Loader.parse_kind(&self, content::Node* shape, String scope)
{
	String name = self.reader.text(shape, scope, "kind", course::MAX_ID)!;
	switch (name)
	{
		case "box":     return BOX;
		case "hull":    return HULL;
		case "profile": return PROFILE;
		default:        return self.reader.refuse("%skind must be box, hull or profile, got \"%s\"", scope, name)~;
	}
}

// A profile: a convex polygon in the (z, y) plane, extruded across x, whose hull has two points for each of its own.
fn void? Loader.parse_profile(&self, content::Node* shape, String scope)
{
	content::Reader* reader = &self.reader;
	reader.only_keys(shape, scope, PROFILE_KEYS)!;
	float width = reader.number(shape, scope, "width")!;
	if (!(width >= course::MIN_ELEMENT_SIZE)) return reader.refuse("%swidth must be at least %g, got %g", scope, course::MIN_ELEMENT_SIZE, width)~;
	content::Node* points = reader.array(shape, scope, "points", course::MIN_PROFILE_POINTS, course::MAX_PROFILE_POINTS)!;
	float[<2>][course::MAX_PROFILE_POINTS] outline;
	foreach (i, item : points.items)
	{
		float[2] pair;
		reader.numbers_of(item, scope, string::tformat("points[%d]", i), &pair)!;
		outline[i] = { pair[0], pair[1] };
	}
	usz count = (usz)points.items.len();
	self.check_convex(outline[:count], scope)!;
	self.check_apart(outline[:count], scope)!;
	// Seen with +z to the right and +y up, the profile spans x from -width/2 to +width/2.
	float[2] sides = { -1.0f, 1.0f };
	foreach (side : sides)
	{
		foreach (point : outline[:count]) self.course.points.push({ side * width / 2.0f, point.y, point.x });
	}
}

// Every turn of a closed outline goes left (counter-clockwise), and the turns add up to one full turn, so it is convex,
// has no repeated point and does not wind round twice.
fn void? Loader.check_convex(&self, float[<2>][] outline, String scope)
{
	usz n = outline.len;
	float turning = 0.0f;
	for (usz i = 0; i < n; i++)
	{
		float[<2>] before = outline[i] - outline[(i + n - 1) % n];
		float[<2>] after = outline[(i + 1) % n] - outline[i];
		float turn = before.x * after.y - before.y * after.x;
		if (!(turn > 0.0f)) return self.reader.refuse("%sprofile must be convex and counter-clockwise (turn at point %d goes the wrong way)", scope, i)~;
		turning += math::atan2(turn, before.x * after.x + before.y * after.y);
	}
	if (!(math::abs(turning - 2.0f * (float)math::PI) < course::WINDING_TOLERANCE))
	{
		return self.reader.refuse("%sprofile must be convex and counter-clockwise (it winds round more than once)", scope)~;
	}
}

// No two points of the outline, adjacent or not, are closer than course::MIN_PROFILE_EDGE.
fn void? Loader.check_apart(&self, float[<2>][] outline, String scope)
{
	for (usz i = 0; i < outline.len; i++)
	{
		for (usz k = i + 1; k < outline.len; k++)
		{
			if (!((outline[i] - outline[k]).length() >= course::MIN_PROFILE_EDGE))
			{
				return self.reader.refuse("%sprofile points %d and %d are closer than %g m", scope, i, k, course::MIN_PROFILE_EDGE)~;
			}
		}
	}
}

// The least of a shape's sizes along its own axes.
fn float smallest_size(frame::Vec3[] points)
{
	frame::Vec3 low = points[0];
	frame::Vec3 high = points[0];
	foreach (point : points)
	{
		low = { math::min(low.x, point.x), math::min(low.y, point.y), math::min(low.z, point.z) };
		high = { math::max(high.x, point.x), math::max(high.y, point.y), math::max(high.z, point.z) };
	}
	frame::Vec3 size = high - low;
	return math::min(size.x, math::min(size.y, size.z));
}

// The checks every element, marker and prop instance passes: a unique id, within the course's extent, and not past the
// limit on bodies.
fn void? Loader.check_body(&self, String scope, String id, Shape shape, pose::Transform transform)
{
	self.check_unique(scope, id)!;
	float far = 0.0f;
	foreach (point : self.course.points_of(shape))
	{
		far = math::max(far, (transform.position + transform.rotation.rotate_vec3(point)).length());
	}
	if (far > course::MAX_EXTENT) return self.beyond_extent(scope, far)~;
	self.check_count(scope)!;
}

// Elements, markers, targets and props share one namespace: they are all named in messages and overlays.
fn void? Loader.check_unique(&self, String scope, String id)
{
	Origin*[4] firsts = {
		first_with(self.course.elements, id),
		first_with(self.course.markers, id),
		first_with(self.course.targets, id),
		first_with(self.course.props, id),
	};
	foreach (first : firsts)
	{
		if (first) return self.already_defined(scope, id, *first)~;
	}
}

// The origin of the first of `list`'s records named `id`, or null.
macro Origin* first_with(list, String id)
{
	for (sz i = 0; i < list.len(); i++)
	{
		var entry = list.get_ref(i);
		if (entry.id.str() == id) return &entry.origin;
	}
	return null;
}

fn void? Loader.check_count(&self, String scope)
{
	usz bodies = (usz)(self.course.elements.len() + self.course.markers.len() + self.course.targets.len() + self.course.props.len());
	if (bodies >= course::MAX_BODIES) return self.reader.refuse("%smakes more than %d elements, markers, targets and props in the course", scope, course::MAX_BODIES)~;
}

fn fault Loader.already_defined(&self, String scope, String id, Origin first)
{
	return self.reader.refuse("%sid \"%s\" is already defined in %s", scope, id, self.course.place(first));
}

fn fault Loader.beyond_extent(&self, String scope, float far)
{
	return self.reader.refuse("%sreaches %.1f m from the origin; the course must stay within %g m (D-DD5YX23AM4W3IDTS)", scope, far, course::MAX_EXTENT);
}

// --- stage 2: what spans files ----------------------------------------------------------------------------------

fn void? Loader.resolve(&self)
{
	for (sz i = 0; i < self.course.elements.len(); i++)
	{
		Element* element = self.course.elements.get_ref(i);
		element.material = self.material_index(element.material_id.str(), element.origin)!;
	}
	for (sz i = 0; i < self.course.targets.len(); i++)
	{
		Target* moving = self.course.targets.get_ref(i);
		moving.material = self.material_index(moving.material_id.str(), moving.origin)!;
	}
	for (sz i = 0; i < self.course.props.len(); i++)
	{
		Prop* prop = self.course.props.get_ref(i);
		prop.material = self.material_index(prop.material_id.str(), prop.origin)!;
	}
	if (self.course.starts.len() == 0)
	{
		self.open(ROOT_FILE, 0);
		return self.reader.refuse("the course has no start in any of its %d parts", self.course.manifest.part_count)~;
	}
}

fn usz? Loader.material_index(&self, String id, Origin origin)
{
	for (sz i = 0; i < self.course.materials.len(); i++)
	{
		if (self.course.materials.get_ref(i).id.str() == id) return (usz)i;
	}
	usz count = (usz)self.course.materials.len();
	String[] defined = mem::talloc_array(String, (sz)count);
	for (sz i = 0; i < (sz)count; i++) defined[i] = self.course.materials.get_ref(i).id.str();
	quicksort(defined, &compare_names);
	String listed = "";
	usz shown = 0;
	foreach (name : defined)
	{
		String longer = shown == 0 ? name : string::tformat("%s, %s", listed, name);
		if (longer.len > LISTED_MATERIAL_BYTES) break;
		listed = longer;
		shown++;
	}
	if (shown < count) listed = string::tformat("%s, and %d more", listed, count - shown);
	self.open(self.course.manifest.parts[origin.part].str(), origin.part);
	return self.reader.refuse("%s.material \"%s\" is not defined; defined: %s", origin.text.str(), id, listed)~;
}

fn int compare_names(String a, String b) => a.compare_to(b);
