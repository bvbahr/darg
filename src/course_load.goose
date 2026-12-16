// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads a course (course.goose) from its root document and the part files it lists, and refuses the
// whole course on its first mistake with one message, `course: <file>: <path>: <what>`. Three stages:
// each file's values (the checks of content.goose), then what spans files (ids, material references,
// at least one start), then what only physics can tell (course_world.goose).

namespace course_load;

import content;
import course;
import course_world;
import exception;
import frame;
import json;
import math;
import os;
import physics;
import std;
import target;
import vec;

let MIN_ELEMENT_SIZE = course::MIN_ELEMENT_SIZE;
let MAX_EXTENT = course::MAX_EXTENT;
// A sanity limit on bodies: a course larger than this is a generator's output, not a hand-built one.
let MAX_BODIES = 2000;
// The fastest anything on the course is scripted or started: twice road speed.
let MAX_SPEED: f32 = 60.0;
// What a prop weighs, given as a mass or a density: from a handful of grams to a car.
let MIN_PROP_MASS:    f32 = 0.05;
let MAX_PROP_MASS:    f32 = 5000.0;
let MIN_PROP_DENSITY: f32 = 10.0;
let MAX_PROP_DENSITY: f32 = 20000.0;
let MAX_PARTS = 32;
let MIN_HULL_POINTS = 4;
let MAX_PROFILE_POINTS = 32;
let MIN_PROFILE_POINTS = 3;
let MIN_REPEAT = 2;
let MAX_REPEAT = 200;
let MAX_NOTE = 80;
// No two points of a profile's outline are closer than this. Paving welds vertices a tenth of a
// millimetre apart, so two points that close would merge into one and fold an edge; a millimetre is
// ten times that, and far below any edge worth modelling beside the 5 mm slop.
let MIN_PROFILE_EDGE: f32 = 0.001;
// A profile's turns must add up to one full turn; this is far above the f32 error of summing 32 angles.
let WINDING_TOLERANCE: f32 = 0.01;

let ID_RULE = "^[a-z][a-z0-9_]{0,39}$";
let PART_RULE = "^[a-z][a-z0-9_]{0,39}\\.json$";

// Reads the course whose root document is at `path` into `c`. The error is empty on success.
fn read(path: const u8[:], c: course::Course&) -> u8[] {
    var cut = path.len;
    while cut > 0 && path[cut - 1] != '/' { cut--; }
    return load(path[..cut], path[cut..], c, read_text);
}

// Reads the course whose root is the file `root` in `directory` (empty, or ending in "/") into `c`,
// getting each file's text from `Read(path, text) -> bool`: a test hands in its own.
fn load<Read>(directory: const u8[:], root: const u8[:], c: course::Course&) -> u8[] {
    clear(c);
    fn parse_root_file(node: json::Node&) { parse_root(node, c); }
    let root_err = load_file(directory, root, Read, parse_root_file);
    guard root_err.len == 0 else { return root_err; }
    for i in c.parts.len {
        fn parse_part_file(node: json::Node&) { parse_part(node, c, i); }
        let part_err = load_file(directory, c.parts[i], Read, parse_part_file);
        guard part_err.len == 0 else { return part_err; }
    }
    var refusal: u8[>..] = [];
    fn resolve_all() { resolve(c); }
    exception::try<u8[]>(resolve_all) { message => refusal = str("course: ", message); };
    guard refusal.len == 0 else { return refusal; }
    return course_world::check(c);
}

fn read_text(path: const u8[:], text: u8[>..]&) -> bool {
    return read_file(path, text);
}

fn clear(c: course::Course&) {
    c.name = "";
    c.parts.clear();
    c.materials.clear();
    c.elements.clear();
    c.markers.clear();
    c.starts.clear();
    c.targets.clear();
    c.props.clear();
    c.points.clear();
}

// Reads one file and hands its root object to `Parse`, whose checks throw on the first bad value.
fn load_file<Read, Parse>(directory: const u8[:], name: const u8[:]) -> u8[] {
    var text: u8[>..] = [];
    guard Read(str(directory, name), text) else { return str("course: cannot read ", name); }
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { return str("course: ", name, ": ", err); }
    var refusal: u8[>..] = [];
    fn parse_object() {
        let node .= object_at(root, "the document");
        Parse(node);
    }
    exception::try<u8[]>(parse_object) { message => refusal = str("course: ", name, ": ", message); };
    return refusal;
}

// --- stage 1: each file's values ------------------------------------------------------------------

fn parse_root(root: json::Node&, c: course::Course&) {
    content::only_keys(root, "", ["format", "name", "envelope", "camera", "parts"]);
    let format = content::integer(root, "", "format");
    guard format == course::FORMAT else {
        exception::throw(str("format must be ", course::FORMAT, ", got ", format));
    }
    c.name = bounded_text(root, "", "name", 1, c.name.cap);

    let envelope .= content::object(root, "", "envelope");
    content::only_keys(envelope, "envelope.", ["min", "max"]);
    let low = content::vector(envelope, "envelope.", "min");
    let high = content::vector(envelope, "envelope.", "max");
    guard low.x < high.x && low.y < high.y && low.z < high.z else {
        exception::throw("envelope.min must be below envelope.max on every axis");
    }
    c.envelope = course::Envelope { min: low, max: high };

    let camera .= content::object(root, "", "camera");
    content::only_keys(camera, "camera.", ["position", "yaw_deg", "pitch_deg"]);
    c.camera = course::Viewpoint {
        position: content::vector(camera, "camera.", "position"),
        yaw:      radians(content::number(camera, "camera.", "yaw_deg")),
        pitch:    radians(content::between(camera, "camera.", "pitch_deg", -90.0, 90.0)),
    };

    let parts .= bounded_array(root, "", "parts", 1, MAX_PARTS);
    var i = 0;
    json::each(parts) { node =>
        let name, ok = json::as_string(node);
        guard ok else { exception::throw(str("parts[", i, "] must be a string")); }
        guard is_name(name, ".json") else {
            exception::throw(str("parts[", i, "] \"", name, "\" must match ", PART_RULE));
        }
        for listed in c.parts {
            if listed == name { exception::throw(str("parts: \"", name, "\" is listed twice")); }
        }
        c.parts.push(name);
        i++;
    };
}

fn parse_part(root: json::Node&, c: course::Course&, part: i64) {
    content::only_keys(root, "", ["materials", "elements", "markers", "starts", "targets", "props"]);
    each_record(root, "materials", part) { node, origin => parse_material(node, c, origin); };
    each_record(root, "elements", part) { node, origin => parse_element(node, c, origin); };
    each_record(root, "markers", part) { node, origin => parse_marker(node, c, origin); };
    each_record(root, "starts", part) { node, origin => parse_start(node, c, origin); };
    each_record(root, "targets", part) { node, origin => parse_target(node, c, origin); };
    // A part with no props may leave the key out.
    if json::member(root, "props") { each_record(root, "props", part) { node, origin => parse_prop(node, c, origin); }; }
}

// Calls `Parse(node, origin)` on each object of the array `key`, with the record's id in its origin.
fn each_record<Parse>(root: json::Node&, key: const u8[:], part: i64) {
    let list .= bounded_array(root, "", key, 0, MAX_BODIES);
    var i = 0;
    json::each(list) { node =>
        let numbered = str(key, "[", i, "]");
        let record .= object_at(node, numbered);
        let id = parse_id(record, str(numbered, "."));
        Parse(record, course::Origin { part: part, path: str(numbered, " \"", id, "\"") });
        i++;
    };
}

fn parse_id(record: json::Node&, scope: const u8[:]) -> const u8[:] {
    let id = bounded_text(record, scope, "id", 1, course::MAX_ID);
    guard is_name(id, "") else { exception::throw(str(scope, "id \"", id, "\" must match ", ID_RULE)); }
    return id;
}

// Whether `name` is a lower-case letter, then lower-case letters, digits and underscores, then
// `suffix`, with at most course::MAX_ID bytes before the suffix.
fn is_name(name: const u8[:], suffix: const u8[:]) -> bool {
    guard name.len > suffix.len && name.len - suffix.len <= course::MAX_ID else { return false; }
    let stem = name[..name.len - suffix.len];
    guard name[stem.len..] == suffix && stem[0] >= 'a' && stem[0] <= 'z' else { return false; }
    for b in stem {
        if !((b >= 'a' && b <= 'z') || (b >= '0' && b <= '9') || b == '_') { return false; }
    }
    return true;
}

fn scope_of(origin: course::Origin) -> u8[] {
    return str(origin.path, ".");
}

fn parse_material(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "friction", "restitution", "rolling_resistance", "color"]);
    let id = parse_id(node, scope);
    for m in c.materials {
        if m.id == id { already_defined(c, scope, id, m.origin); }
    }
    c.materials.push(course::Material {
        id:                 id,
        origin:             origin,
        friction:           within(node, scope, "friction", 0.0, 2.0),
        restitution:        content::share(node, scope, "restitution"),
        rolling_resistance: content::share(node, scope, "rolling_resistance"),
        color:              content::color(node, scope, "color"),
    });
}

fn parse_element(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "material", "shape", "position", "rotation_deg", "repeat"]);
    let id = parse_id(node, scope);
    let material = bounded_text(node, scope, "material", 1, course::MAX_ID);
    let shape = parse_shape(node, scope, c, false);
    let base = placement(node, scope);
    let count, step = parse_repeat(node, scope);
    for i in count {
        let instance = instance_id(id, i, count);
        let transform = physics::Transform { p: base.p + step * (i as f32), q: base.q };
        check_body(c, scope, instance, shape, transform);
        c.elements.push(course::Element { id: instance, origin: origin, material_id: material, material: -1,
                                          shape: shape, transform: transform });
    }
}

fn parse_marker(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "color", "shape", "position", "rotation_deg", "repeat"]);
    let id = parse_id(node, scope);
    let color = content::color(node, scope, "color");
    let shape = parse_shape(node, scope, c, true);
    let base = placement(node, scope);
    let count, step = parse_repeat(node, scope);
    for i in count {
        let instance = instance_id(id, i, count);
        let transform = physics::Transform { p: base.p + step * (i as f32), q: base.q };
        check_body(c, scope, instance, shape, transform);
        c.markers.push(course::Marker { id: instance, origin: origin, color: color, shape: shape,
                                        transform: transform });
    }
}

fn parse_start(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "note", "position", "yaw_deg", "speed"]);
    let id = parse_id(node, scope);
    for s in c.starts {
        if s.id == id { already_defined(c, scope, id, s.origin); }
    }
    let position = content::vector(node, scope, "position");
    guard length(position) <= MAX_EXTENT else { beyond_extent(scope, length(position)); }
    c.starts.push(course::Start {
        id:       id,
        origin:   origin,
        note:     bounded_text(node, scope, "note", 1, MAX_NOTE),
        position: position,
        yaw:      radians(content::number(node, scope, "yaw_deg")),
        speed:    within(node, scope, "speed", 0.0, MAX_SPEED),
    });
}

fn parse_target(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "material", "shape", "mode", "waypoints"]);
    let id = parse_id(node, scope);
    let material = bounded_text(node, scope, "material", 1, course::MAX_ID);
    let shape = parse_shape(node, scope, c, false);
    let mode = parse_mode(node, scope);
    var path = target::Path { mode: mode, waypoints: [] };
    let list .= bounded_array(node, scope, "waypoints", 2, target::MAX_WAYPOINTS);
    var i = 0;
    json::each(list) { child =>
        let numbered = str(scope, "waypoints[", i, "]");
        let waypoint .= object_at(child, numbered);
        let inner = str(numbered, ".");
        content::only_keys(waypoint, inner, ["position", "speed"]);
        let speed = content::number(waypoint, inner, "speed");
        guard speed > 0.0 && speed <= MAX_SPEED else {
            exception::throw(str(inner, "speed must be above 0 and at most ", MAX_SPEED, ", got ", speed));
        }
        path.waypoints.push(target::Waypoint { position: content::vector(waypoint, inner, "position"), speed: speed });
        i++;
    };
    let n = path.waypoints.len;
    for k in n {
        let next = (k + 1) % n;
        // A loop closes from the last waypoint back to the first; the others end at the last.
        if next == 0 && mode != target::Mode.Loop { break; }
        guard path.waypoints[k].position != path.waypoints[next].position else {
            exception::throw(str(scope, "waypoints[", next, "] is the same point as waypoints[", k, "]"));
        }
    }
    // A target turns about up anywhere along its path, so it stays inside the course if its shape's
    // farthest point from its centre does from every waypoint.
    var reach: f32 = 0.0;
    for p in course::points(c, shape) { reach = max(reach, length(p)); }
    for w in path.waypoints {
        let far = length(w.position) + reach;
        guard far <= MAX_EXTENT else { beyond_extent(scope, far); }
    }
    check_unique(c, scope, id);
    check_count(c);
    c.targets.push(course::Target { id: id, origin: origin, material_id: material, material: -1, shape: shape,
                                    path: path });
}

fn parse_prop(node: json::Node&, c: course::Course&, origin: course::Origin) {
    let scope = scope_of(origin);
    content::only_keys(node, scope, ["id", "material", "shape", "position", "rotation_deg", "repeat", "mass",
                                     "density"]);
    let id = parse_id(node, scope);
    let material = bounded_text(node, scope, "material", 1, course::MAX_ID);
    let shape = parse_shape(node, scope, c, false);
    let base = placement(node, scope);
    let count, step = parse_repeat(node, scope);
    // Weight is a mass or a density, never both and never neither: with both, one would silently win.
    let has_mass = present(node, "mass");
    let has_density = present(node, "density");
    guard has_mass != has_density else {
        exception::throw(str(scope, "give exactly one of mass and density, got ",
                             if has_mass { "both" } else { "neither" }));
    }
    let mass = if has_mass { within(node, scope, "mass", MIN_PROP_MASS, MAX_PROP_MASS) } else { 0.0 };
    let density = if has_density { within(node, scope, "density", MIN_PROP_DENSITY, MAX_PROP_DENSITY) } else { 0.0 };
    guard c.props.len + count <= course::MAX_PROPS else {
        exception::throw(str(scope, "would make the course have more than ", course::MAX_PROPS, " props"));
    }
    for i in count {
        let instance = instance_id(id, i, count);
        let transform = physics::Transform { p: base.p + step * (i as f32), q: base.q };
        check_body(c, scope, instance, shape, transform);
        c.props.push(course::Prop { id: instance, origin: origin, material_id: material, material: -1,
                                    shape: shape, transform: transform, mass: mass, density: density });
    }
}

fn present(node: json::Node&, key: const u8[:]) -> bool {
    guard json::member(node, key) else { return false; }
    return true;
}

fn parse_mode(node: json::Node&, scope: const u8[:]) -> target::Mode {
    let name = bounded_text(node, scope, "mode", 1, course::MAX_ID);
    if name == "once" { return target::Mode.Once; }
    if name == "loop" { return target::Mode.Loop; }
    if name == "pingpong" { return target::Mode.Pingpong; }
    exception::throw(str(scope, "mode must be once, loop or pingpong, got \"", name, "\""));
}

fn parse_kind(shape: json::Node&, scope: const u8[:]) -> course::Kind {
    let name = bounded_text(shape, scope, "kind", 1, course::MAX_ID);
    if name == "box" { return course::Kind.Box; }
    if name == "hull" { return course::Kind.Hull; }
    if name == "profile" { return course::Kind.Profile; }
    exception::throw(str(scope, "kind must be box, hull or profile, got \"", name, "\""));
}

// The id of instance `i` of `count`: the id itself for one, else the id and a number from 01.
fn instance_id(id: const u8[:], i: i64, count: i64) -> u8[] {
    guard count > 1 else { return id; }
    let n = i + 1;
    return if n < 10 { str(id, "_0", n) } else { str(id, "_", n) };
}

// The `repeat` of a record: how many instances, and the step between them. One and none if absent.
fn parse_repeat(node: json::Node&, scope: const u8[:]) -> i64, float3 {
    guard json::member(node, "repeat") else { return 1, float3_0; }
    let repeat .= content::object(node, scope, "repeat");
    let inner = str(scope, "repeat.");
    content::only_keys(repeat, inner, ["count", "step"]);
    let count = integer_within(repeat, inner, "count", MIN_REPEAT, MAX_REPEAT);
    let step = content::vector(repeat, inner, "step");
    guard step != float3_0 else { exception::throw(str(inner, "step must not be zero")); }
    return count, step;
}

// A record's position and rotation. The rotation is roll, then pitch, then yaw: q = Ry Rx Rz.
fn placement(node: json::Node&, scope: const u8[:]) -> physics::Transform {
    let position = content::vector(node, scope, "position");
    guard json::member(node, "rotation_deg") else { return physics::Transform { p: position, q: physics::quat_identity }; }
    let degrees = content::vector(node, scope, "rotation_deg");
    let pitch = physics::quat_axis_angle(float3 { 1.0, 0.0, 0.0 }, radians(degrees.x));
    let yaw = physics::quat_axis_angle(frame::UP, radians(degrees.y));
    let roll = physics::quat_axis_angle(float3 { 0.0, 0.0, 1.0 }, radians(degrees.z));
    return physics::Transform { p: position, q: physics::mul(yaw, physics::mul(pitch, roll)) };
}

// Adds a shape's hull points to the course's pool. A marker's is a box of any thinness.
fn parse_shape(node: json::Node&, scope: const u8[:], c: course::Course&, marker: bool) -> course::Shape {
    let shape .= content::object(node, scope, "shape");
    let inner = str(scope, "shape.");
    let kind = parse_kind(shape, inner);
    let first = c.points.len;
    if marker && kind != course::Kind.Box { exception::throw(str(inner, "kind must be box for a marker")); }
    match kind {
        Box => {
            content::only_keys(shape, inner, ["kind", "half_extents"]);
            let h = content::positive_vector(shape, inner, "half_extents");
            for corner in 8 {
                c.points.push(float3 { if corner & 1 != 0 { h.x } else { -h.x },
                                       if corner & 2 != 0 { h.y } else { -h.y },
                                       if corner & 4 != 0 { h.z } else { -h.z } });
            }
        },
        Hull => {
            content::only_keys(shape, inner, ["kind", "points"]);
            let list .= bounded_array(shape, inner, "points", MIN_HULL_POINTS, physics::MAX_HULL_VERTICES);
            var i = 0;
            json::each(list) { point =>
                c.points.push(vector_at(point, str(inner, "points[", i, "]")));
                i++;
            };
        },
        Profile => {
            content::only_keys(shape, inner, ["kind", "width", "points"]);
            let width = content::number(shape, inner, "width");
            guard width >= MIN_ELEMENT_SIZE else {
                exception::throw(str(inner, "width must be at least ", MIN_ELEMENT_SIZE, ", got ", width));
            }
            let list .= bounded_array(shape, inner, "points", MIN_PROFILE_POINTS, MAX_PROFILE_POINTS);
            var outline: float2[>..] = [];
            json::each(list) { point =>
                outline.push(pair_at(point, str(inner, "points[", outline.len, "]")));
            };
            check_convex(outline, inner);
            check_apart(outline, inner);
            // Seen with +z to the right and +y up, the profile spans x from -width/2 to +width/2.
            for side in [-1.0, 1.0] {
                for p in outline { c.points.push(float3 { side as f32 * width / 2.0, p.y, p.x }); }
            }
        },
    }
    let s = course::Shape { kind: kind, first: first, count: c.points.len - first };
    if !marker {
        let size = smallest_size(course::points(c, s));
        guard size >= MIN_ELEMENT_SIZE else {
            exception::throw(str(inner, "smallest size ", size, " m is under ", MIN_ELEMENT_SIZE,
                                 " m (it could be tunnelled; bury it deeper)"));
        }
    }
    return s;
}

// Every turn of a closed outline goes left (counter-clockwise), and the turns add up to one full turn,
// so it is convex, has no repeated point and does not wind round twice.
fn check_convex(outline: const float2[:], scope: const u8[:]) {
    let n = outline.len;
    var turning: f32 = 0.0;
    for i in n {
        let before = outline[i] - outline[(i + n - 1) % n];
        let after = outline[(i + 1) % n] - outline[i];
        let turn = before.x * after.y - before.y * after.x;
        guard turn > 0.0 else {
            exception::throw(str(scope, "profile must be convex and counter-clockwise (turn at point ", i,
                                 " goes the wrong way)"));
        }
        turning += atan2(turn, dot(before, after));
    }
    guard abs(turning - 2.0 * PI) < WINDING_TOLERANCE else {
        exception::throw(str(scope, "profile must be convex and counter-clockwise (it winds round more than once)"));
    }
}

// No two points of the outline, adjacent or not, are closer than MIN_PROFILE_EDGE.
fn check_apart(outline: const float2[:], scope: const u8[:]) {
    for i in outline.len {
        for k in i + 1..outline.len {
            guard length(outline[i] - outline[k]) >= MIN_PROFILE_EDGE else {
                exception::throw(str(scope, "profile points ", i, " and ", k, " are closer than ", MIN_PROFILE_EDGE,
                                     " m"));
            }
        }
    }
}

// The least of a shape's sizes along its own axes.
fn smallest_size(points: const float3[:]) -> f32 {
    var low = points[0];
    var high = points[0];
    for p in points {
        low = float3 { min(low.x, p.x), min(low.y, p.y), min(low.z, p.z) };
        high = float3 { max(high.x, p.x), max(high.y, p.y), max(high.z, p.z) };
    }
    let size = high - low;
    return min(size.x, min(size.y, size.z));
}

// The checks every element and marker instance passes: a unique id, within the course's extent, and
// not past the limit on bodies.
fn check_body(c: course::Course&, scope: const u8[:], id: const u8[:], shape: course::Shape,
              transform: physics::Transform) {
    check_unique(c, scope, id);
    var far: f32 = 0.0;
    for p in course::points(c, shape) { far = max(far, length(physics::transform_point(transform, p))); }
    guard far <= MAX_EXTENT else { beyond_extent(scope, far); }
    check_count(c);
}

// Elements, markers, targets and props share one namespace: they are all named in errors and overlays.
fn check_unique(c: course::Course&, scope: const u8[:], id: const u8[:]) {
    for e in c.elements {
        if e.id == id { already_defined(c, scope, id, e.origin); }
    }
    for m in c.markers {
        if m.id == id { already_defined(c, scope, id, m.origin); }
    }
    for t in c.targets {
        if t.id == id { already_defined(c, scope, id, t.origin); }
    }
    for p in c.props {
        if p.id == id { already_defined(c, scope, id, p.origin); }
    }
}

fn check_count(c: course::Course&) {
    guard c.elements.len + c.markers.len + c.targets.len + c.props.len < MAX_BODIES else {
        exception::throw(str("the course has more than ", MAX_BODIES, " elements, markers, targets and props"));
    }
}

fn already_defined(c: course::Course&, scope: const u8[:], id: const u8[:], first: course::Origin) {
    exception::throw(str(scope, "id \"", id, "\" is already defined in ", course::place(c, first)));
}

fn beyond_extent(scope: const u8[:], far: f32) {
    exception::throw(str(scope, "reaches ", far, " m from the origin; the course must stay within ", MAX_EXTENT,
                         " m (D-DD5YX23AM4W3IDTS)"));
}

// --- stage 2: what spans files --------------------------------------------------------------------

fn resolve(c: course::Course&) {
    for i in c.elements.len {
        c.elements[i].material = material_index(c, c.elements[i].material_id, c.elements[i].origin);
    }
    for i in c.targets.len {
        c.targets[i].material = material_index(c, c.targets[i].material_id, c.targets[i].origin);
    }
    for i in c.props.len {
        c.props[i].material = material_index(c, c.props[i].material_id, c.props[i].origin);
    }
    guard c.starts.len > 0 else { exception::throw("course has no start"); }
    guard c.materials.len <= course_world::MAX_MESH_MATERIALS else {
        exception::throw(str("the course has ", c.materials.len, " materials; a paved region's mesh takes at most ",
                             course_world::MAX_MESH_MATERIALS));
    }
}

fn material_index(c: course::Course&, id: const u8[:], origin: course::Origin) -> i64 {
    for i in c.materials.len {
        if c.materials[i].id == id { return i; }
    }
    var defined: u8[..course::MAX_ID][>..] = [];
    for m in c.materials { defined.push(m.id); }
    sort(defined) { a, b => compare(a, b) < 0 };
    var listed: u8[>..] = [];
    for i in defined.len {
        if i > 0 { listed.append(", "); }
        listed.append(defined[i]);
    }
    exception::throw(str(course::place(c, origin), ".material \"", id, "\" is not defined; defined: ", listed));
}

// --- checks only a course's values need ------------------------------------------------------------
// They live with their only caller, not in content.goose: Goose checks each non-generic function that
// can throw against every entry point that imports it, and one whose only caller an entry leaves out
// fails that entry's check.

// A number from `low` to `high`, both included.
fn within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32, high: f32) -> f32 {
    let value = content::number(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// A whole number from `low` to `high`, both included.
fn integer_within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: i64, high: i64) -> i64 {
    let value = content::integer(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// A string of `min_bytes` to `max_bytes`, as a view of the document's text.
fn bounded_text(parent: json::Node&, scope: const u8[:], key: const u8[:], min_bytes: i64, max_bytes: i64)
        -> const u8[:] {
    let value, ok = json::as_string(content::member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be a string")); }
    guard value.len >= min_bytes && value.len <= max_bytes else {
        exception::throw(str(scope, key, " must be ", min_bytes, " to ", max_bytes, " bytes long, got ", value.len));
    }
    return value;
}

// An array of `min_count` to `max_count` elements, for the caller to walk with `json::each`.
fn bounded_array(parent: json::Node&, scope: const u8[:], key: const u8[:], min_count: i64, max_count: i64)
        -> json::Node& {
    let node .= content::member(parent, scope, key);
    match node.val {
        Arr a => {
            guard a.count >= min_count && a.count <= max_count else {
                exception::throw(str(scope, key, " must have ", min_count, " to ", max_count, " elements, got ",
                                     a.count));
            }
        },
        _ => exception::throw(str(scope, key, " must be an array")),
    }
    return node;
}

// The element `node` of an array as an object; `name` is its full path.
fn object_at(node: json::Node&, name: const u8[:]) -> json::Node& {
    match node.val {
        Obj o => node,
        _ => exception::throw(str(name, " must be an object")),
    }
}

// The element `node` of an array as a 3-vector; `name` is its full path.
fn vector_at(node: json::Node&, name: const u8[:]) -> float3 {
    var parts: f32[3] = [0.0; 3];
    content::numbers(node, name, "", parts);
    return float3 { parts[0], parts[1], parts[2] };
}

// The element `node` of an array as a 2-vector; `name` is its full path.
fn pair_at(node: json::Node&, name: const u8[:]) -> float2 {
    var parts: f32[2] = [0.0; 2];
    content::numbers(node, name, "", parts);
    return float2 { parts[0], parts[1] };
}
