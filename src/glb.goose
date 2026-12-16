// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A reader for the binary glTF that skelly-assets exports, and for nothing more: one buffer in the BIN
// chunk, meshes on the root's children, flat-shaded triangles of float positions and normals with
// 32-bit indices, and materials of a base colour. Anything outside that subset is refused with a message naming it, so a
// release that starts to use a feature is seen at load rather than drawn wrong.
//
// A model is read into its own frame, each mesh node's translation and rotation applied: the exporter
// turns every body a quarter turn about y, and its sidecar's boxes and centre are in the turned frame.

namespace glb;

import binary;
import content;
import exception;
import json;
import math;
import quat;
import vec;

// One corner of a flat-shaded triangle in a model's frame.
struct Corner { pos: float3, normal: float3 }

// A surface's base colour, linear RGB with its opacity in w, and whether it is drawn see-through.
struct Material { color: float4, blend: bool }

// The corners `first` to `first + count` of a mesh library, three to a triangle and at least one
// triangle, each wound counterclockwise seen from the side its corners' shared normal points to.
struct Primitive { first: i64, count: i64, material: Material }

// The primitives `first` to `first + count` of a mesh library.
struct Model { first: i64, count: i64 }

// Every model read so far, back to back.
root struct Meshes { corners: Corner[>..] = [], primitives: Primitive[>..] = [] }

// The container's fixed numbers (glTF 2.0, "GLB File Format Specification").
let MAGIC:      u32 = 0x46546C67;  // "glTF"
let VERSION:    u32 = 2;
let CHUNK_JSON: u32 = 0x4E4F534A;  // "JSON"
let CHUNK_BIN:  u32 = 0x004E4942;  // "BIN\0"
let HEADER_BYTES = 12;
let CHUNK_HEADER_BYTES = 8;

// glTF's codes for what the subset holds.
let MODE_TRIANGLES = 4;
let COMPONENT_FLOAT = 5126;
let COMPONENT_UNSIGNED_INT = 5125;
let FLOAT_BYTES = 4;
let INDEX_BYTES = 4;

// The most a rotation's length may stray from 1 and still be read as a rotation rather than a scale.
let UNIT_TOLERANCE: f32 = 0.001;

// The least cosine between a corner's normal and its triangle's: the exporter writes the face normal
// itself, so this only leaves room for f32 rounding of the smallest triangles' cross products.
let FLAT_AGREEMENT: f32 = 0.999;

// What glTF draws a primitive that names no material with.
let DEFAULT_MATERIAL = Material { color: float4 { 1.0, 1.0, 1.0, 1.0 }, blend: false };

// Appends the model in `bytes` to `meshes`. Throws a message naming what it refuses, and then appends
// nothing: the model is read aside and appended whole, so `meshes` never shrinks under a caller's views.
fn read(meshes: Meshes&, bytes: const u8[:]) -> Model {
    var staged = Meshes { .. };
    read_into(staged, bytes);
    let first = meshes.primitives.len;
    let offset = meshes.corners.len;
    meshes.corners.append(staged.corners);
    for p in staged.primitives {
        meshes.primitives.push(Primitive { first: p.first + offset, count: p.count, material: p.material });
    }
    return Model { first: first, count: staged.primitives.len };
}

fn read_into(meshes: Meshes&, bytes: const u8[:]) {
    let text_at, text_len, bin_at, bin_len = chunks(bytes);
    var text: u8[>..] = [];
    text.append(bytes[text_at..text_at + text_len]);
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { exception::throw(str("the JSON chunk: ", err)); }

    content::only_keys(root, "", ["asset", "extensionsUsed", "extensions", "extras", "scene", "scenes", "nodes",
                                  "meshes", "materials", "accessors", "bufferViews", "buffers"]);
    let asset .= content::object(root, "", "asset");
    let version, version_ok = json::as_string(json::member(asset, "version"));
    guard version_ok && version == "2.0" else { exception::throw("asset.version must be \"2.0\""); }
    scene(meshes, File { root: root, bin: bytes[bin_at..bin_at + bin_len], buffer_len: buffer_length(root, bin_len) });
}

// Appends `model` reflected across its x = 0 plane, as a far-side twin is placed: positions and normals
// change the sign of x, and each triangle's corners turn round so it still faces the way its normal does.
fn mirrored(meshes: Meshes&, model: Model) -> Model {
    let first = meshes.primitives.len;
    for p in model.count {
        let source = meshes.primitives[model.first + p];
        let start = meshes.corners.len;
        var c = 0;
        while c < source.count {
            // Corners 0, 2, 1 of each triangle: the reflection would otherwise wind it the other way.
            let order: i64[3] = [0, 2, 1];
            for k in order {
                let from = meshes.corners[source.first + c + k];
                meshes.corners.push(Corner { pos: float3 { -from.pos.x, from.pos.y, from.pos.z },
                                             normal: float3 { -from.normal.x, from.normal.y, from.normal.z } });
            }
            c += 3;
        }
        meshes.primitives.push(Primitive { first: start, count: source.count, material: source.material });
    }
    return Model { first: first, count: model.count };
}

// --- the container -------------------------------------------------------------------------------

// Where the JSON and BIN chunks lie in `bytes`: each chunk's offset and length.
fn chunks(bytes: const u8[:]) -> i64, i64, i64, i64 {
    let magic, magic_ok = binary::read_u32le(bytes, 0);
    guard magic_ok && magic == MAGIC else { exception::throw("not a binary glTF: the magic is not \"glTF\""); }
    let version, version_ok = binary::read_u32le(bytes, 4);
    guard version_ok && version == VERSION else { exception::throw(str("container version ", version, ", not 2")); }
    let length, length_ok = binary::read_u32le(bytes, 8);
    guard length_ok && length == bytes.len else {
        exception::throw(str("the header gives a length of ", length, " bytes, but the file has ", bytes.len));
    }
    let text_at, text_len = chunk(bytes, HEADER_BYTES, CHUNK_JSON, "JSON");
    let bin_at, bin_len = chunk(bytes, text_at + text_len, CHUNK_BIN, "BIN");
    guard bin_at + bin_len == bytes.len else { exception::throw("there is more after the BIN chunk"); }
    return text_at, text_len, bin_at, bin_len;
}

// The chunk of `kind` whose header is at `at`: where its data starts, and its length.
fn chunk(bytes: const u8[:], at: i64, kind: u32, name: const u8[:]) -> i64, i64 {
    let length, length_ok = binary::read_u32le(bytes, at);
    let found, kind_ok = binary::read_u32le(bytes, at + 4);
    guard length_ok && kind_ok else { exception::throw(str("the ", name, " chunk is missing")); }
    guard found == kind else { exception::throw(str("the ", name, " chunk is missing: another chunk is in its place")); }
    let data = at + CHUNK_HEADER_BYTES;
    guard binary::range_ok(bytes, data, length) else {
        exception::throw(str("the ", name, " chunk runs past the end of the file"));
    }
    return data, length;
}

// The one buffer, which is the BIN chunk: its declared length, at most the chunk's.
fn buffer_length(root: json::Node&, bin_len: i64) -> i64 {
    let buffers .= content::member(root, "", "buffers");
    guard count(buffers) == 1 else { exception::throw("buffers must hold exactly one buffer, the BIN chunk"); }
    let buffer .= element(buffers, "buffers", 0);
    content::only_keys(buffer, "buffers[0].", ["byteLength", "name", "extras"]);
    let length = content::integer(buffer, "buffers[0].", "byteLength");
    guard length >= 0 && length <= bin_len else {
        exception::throw(str("buffers[0].byteLength is ", length, ", beyond the BIN chunk's ", bin_len, " bytes"));
    }
    return length;
}

// --- the scene -----------------------------------------------------------------------------------

struct File { root: json::Node&, bin: const u8[:], buffer_len: i64 }

// The meshes on the root node's children, each in the frame its node puts it in.
fn scene(meshes: Meshes&, f: File) {
    let scenes .= content::member(f.root, "", "scenes");
    var chosen = 0;
    if json::member(f.root, "scene") { chosen = content::integer(f.root, "", "scene"); }
    let scene_scope = str("scenes[", chosen, "].");
    let s .= element(scenes, "scenes", chosen);
    let roots .= content::member(s, scene_scope, "nodes");
    guard count(roots) == 1 else { exception::throw(str(scene_scope, "nodes must name exactly one root node")); }
    let root_index = index(element(roots, str(scene_scope, "nodes"), 0), str(scene_scope, "nodes[0]"));

    let nodes .= content::member(f.root, "", "nodes");
    let root_scope = str("nodes[", root_index, "].");
    let root .= element(nodes, "nodes", root_index);
    content::only_keys(root, root_scope, ["name", "children", "extras"]);
    json::each(items(root, root_scope, "children")) { child =>
        let child_index = index(child, str(root_scope, "children"));
        let child_scope = str("nodes[", child_index, "].");
        let node .= element(nodes, "nodes", child_index);
        content::only_keys(node, child_scope, ["name", "children", "mesh", "translation", "rotation", "extras"]);
        if json::member(node, "children") {
            json::each(items(node, child_scope, "children")) { grandchild =>
                let g = index(grandchild, str(child_scope, "children"));
                let below .= element(nodes, "nodes", g);
                guard !json::member(below, "mesh") && !json::member(below, "children") else {
                    exception::throw(str("nodes[", g, "] is below a mesh node and has a mesh or children of its own"));
                }
            };
        }
        if json::member(node, "mesh") {
            mesh(meshes, f, content::integer(node, child_scope, "mesh"), placement(node, child_scope));
        }
    };
}

// Where a node puts its mesh: its translation, and its rotation as a unit quaternion.
struct Placement { translation: float3, rotation: floatq }

fn placement(node: json::Node&, scope: const u8[:]) -> Placement {
    var p = Placement { translation: float3_0, rotation: floatq_identity };
    if json::member(node, "translation") { p.translation = content::vector(node, scope, "translation"); }
    if json::member(node, "rotation") {
        let q = numbers4(node, scope, "rotation");
        p.rotation = floatq { q.x, q.y, q.z, q.w };
        guard abs(length(p.rotation) - 1.0) <= UNIT_TOLERANCE else {
            exception::throw(str(scope, "rotation is not a unit quaternion, so it would scale the mesh"));
        }
    }
    return p;
}

fn mesh(meshes: Meshes&, f: File, mesh_index: i64, at: Placement) {
    let scope = str("meshes[", mesh_index, "].");
    let m .= element(content::member(f.root, "", "meshes"), "meshes", mesh_index);
    content::only_keys(m, scope, ["name", "primitives", "extras"]);
    var p = 0;
    json::each(items(m, scope, "primitives")) { primitive =>
        let primitive_scope = str(scope, "primitives[", p, "].");
        meshes.primitives.push(read_primitive(meshes, f, primitive, primitive_scope, at));
        p++;
    };
}

fn read_primitive(meshes: Meshes&, f: File, p: json::Node&, scope: const u8[:], at: Placement) -> Primitive {
    content::only_keys(p, scope, ["attributes", "indices", "material", "mode", "extras"]);
    if json::member(p, "mode") {
        let mode = content::integer(p, scope, "mode");
        guard mode == MODE_TRIANGLES else { exception::throw(str(scope, "mode is ", mode, ", not triangles (4)")); }
    }
    let attributes .= content::object(p, scope, "attributes");
    let attributes_scope = str(scope, "attributes.");
    content::only_keys(attributes, attributes_scope, ["POSITION", "NORMAL"]);
    let positions = Floats { f: f, at: accessor(f, content::integer(attributes, attributes_scope, "POSITION"),
                                                 COMPONENT_FLOAT, "VEC3", 3 * FLOAT_BYTES) };
    let normals = Floats { f: f, at: accessor(f, content::integer(attributes, attributes_scope, "NORMAL"),
                                               COMPONENT_FLOAT, "VEC3", 3 * FLOAT_BYTES) };
    guard normals.at.count == positions.at.count else {
        exception::throw(str(scope, "attributes: ", positions.at.count, " positions but ", normals.at.count, " normals"));
    }
    let indices = accessor(f, content::integer(p, scope, "indices"), COMPONENT_UNSIGNED_INT, "SCALAR", INDEX_BYTES);
    guard indices.count % 3 == 0 else {
        exception::throw(str(scope, "indices: ", indices.count, " indices are not whole triangles"));
    }

    let first = meshes.corners.len;
    var i = 0;
    while i < indices.count {
        for k in 3 {
            let vertex = vertex_index(f, indices, i + k, positions.at.count, scope);
            meshes.corners.push(Corner { pos: rotate(at.rotation, positions.vec3(vertex)) + at.translation,
                                         normal: rotate(at.rotation, normals.vec3(vertex)) });
        }
        flat(meshes, first + i, scope, i);
        i += 3;
    }
    var material = DEFAULT_MATERIAL;
    if json::member(p, "material") { material = read_material(f, content::integer(p, scope, "material")); }
    return Primitive { first: first, count: indices.count, material: material };
}

// The triangle at `corner` is shaded flat as the exporter writes it: each of its corners carries the
// triangle's own unit normal, so each corner faces the way the triangle is wound. `index` is where the
// triangle starts in the primitive's indices.
fn flat(meshes: Meshes&, corner: i64, scope: const u8[:], index: i64) {
    let a = meshes.corners[corner].pos;
    let face = cross(meshes.corners[corner + 1].pos - a, meshes.corners[corner + 2].pos - a);
    let area = length(face);
    guard area > 0.0 else { exception::throw(str(scope, "the triangle at index ", index, " has no area")); }
    for k in 3 {
        let normal = meshes.corners[corner + k].normal;
        guard abs(length(normal) - 1.0) <= UNIT_TOLERANCE else {
            exception::throw(str(scope, "the normal of corner ", k, " of the triangle at index ", index,
                                 " is not of unit length"));
        }
        let agreement = dot(face, normal) / area;
        guard agreement > 0.0 else {
            exception::throw(str(scope, "the triangle at index ", index, " is wound against the normal of its corner ", k,
                                 ": inside out"));
        }
        guard agreement >= FLAT_AGREEMENT else {
            exception::throw(str(scope, "the normal of corner ", k, " of the triangle at index ", index,
                                 " leans off the triangle's: it is not shaded flat"));
        }
    }
}

fn read_material(f: File, i: i64) -> Material {
    let scope = str("materials[", i, "].");
    let m .= element(content::member(f.root, "", "materials"), "materials", i);
    content::only_keys(m, scope, ["name", "pbrMetallicRoughness", "alphaMode", "doubleSided", "extensions", "extras"]);
    var material = DEFAULT_MATERIAL;
    if json::member(m, "pbrMetallicRoughness") {
        let pbr .= content::object(m, scope, "pbrMetallicRoughness");
        let pbr_scope = str(scope, "pbrMetallicRoughness.");
        content::only_keys(pbr, pbr_scope, ["baseColorFactor", "metallicFactor", "roughnessFactor"]);
        if json::member(pbr, "baseColorFactor") { material.color = numbers4(pbr, pbr_scope, "baseColorFactor"); }
    }
    let c = material.color;
    guard c.x >= 0.0 && c.x <= 1.0 && c.y >= 0.0 && c.y <= 1.0 && c.z >= 0.0 && c.z <= 1.0 && c.w >= 0.0 && c.w <= 1.0
    else { exception::throw(str(scope, "pbrMetallicRoughness.baseColorFactor must have every channel from 0 to 1")); }
    if json::member(m, "alphaMode") {
        let mode, ok = json::as_string(json::member(m, "alphaMode"));
        guard ok && (mode == "OPAQUE" || mode == "BLEND") else {
            exception::throw(str(scope, "alphaMode must be OPAQUE or BLEND"));
        }
        material.blend = mode == "BLEND";
    }
    if json::member(m, "doubleSided") {
        let two, ok = json::as_bool(json::member(m, "doubleSided"));
        guard ok && !two else { exception::throw(str(scope, "doubleSided is true, and only one side is drawn")); }
    }
    return material;
}

// --- accessors -----------------------------------------------------------------------------------

// Where accessor `index`'s elements lie in the BIN chunk: `count` elements of `size` bytes from `offset`.
struct Accessor { index: i64, offset: i64, count: i64, size: i64 }

// The accessor `i`, which must hold `component`s of `kind`, `size` bytes each, wholly inside its view.
fn accessor(f: File, i: i64, component: i64, kind: const u8[:], size: i64) -> Accessor {
    let scope = str("accessors[", i, "].");
    let a .= element(content::member(f.root, "", "accessors"), "accessors", i);
    content::only_keys(a, scope, ["bufferView", "byteOffset", "componentType", "count", "type", "min", "max", "name",
                                  "extras"]);
    let found_component = content::integer(a, scope, "componentType");
    let found_kind, kind_ok = json::as_string(json::member(a, "type"));
    guard found_component == component && kind_ok && found_kind == kind else {
        exception::throw(str(scope, "holds ", found_kind, " of component type ", found_component, ", where ", kind,
                             " of ", component, " is read"));
    }
    let count = content::integer(a, scope, "count");
    guard count > 0 else { exception::throw(str(scope, "count is ", count, ", where it must be positive")); }
    var offset = 0;
    if json::member(a, "byteOffset") { offset = content::integer(a, scope, "byteOffset"); }

    let view_index = content::integer(a, scope, "bufferView");
    let view_scope = str("bufferViews[", view_index, "].");
    let view .= element(content::member(f.root, "", "bufferViews"), "bufferViews", view_index);
    content::only_keys(view, view_scope, ["buffer", "byteOffset", "byteLength", "target", "name", "extras"]);
    guard content::integer(view, view_scope, "buffer") == 0 else {
        exception::throw(str(view_scope, "buffer must be 0, the BIN chunk"));
    }
    var view_offset = 0;
    if json::member(view, "byteOffset") { view_offset = content::integer(view, view_scope, "byteOffset"); }
    let view_length = content::integer(view, view_scope, "byteLength");

    // Each number is held inside what contains it before it is added or multiplied, as the JSON may hold
    // any i64 and a sum or product beyond it would overflow.
    guard view_offset >= 0 && view_offset <= f.buffer_len else {
        exception::throw(str(view_scope, "byteOffset ", view_offset, " is outside its buffer's ", f.buffer_len, " bytes"));
    }
    guard view_length >= 0 && view_length <= f.buffer_len - view_offset else {
        exception::throw(str(view_scope, "byteLength ", view_length, " runs past the end of its buffer"));
    }
    guard offset >= 0 && offset <= view_length else {
        exception::throw(str(scope, "byteOffset ", offset, " is outside its buffer view's ", view_length, " bytes"));
    }
    guard count <= (view_length - offset) / size else {
        exception::throw(str(scope, "count ", count, " runs past the end of its buffer view"));
    }
    return Accessor { index: i, offset: view_offset + offset, count: count, size: size };
}

// An accessor of three floats per element.
struct Floats { f: File, at: Accessor }

fn vec3(v: Floats, element: i64) -> float3 {
    var parts: f32[3] = [0.0, 0.0, 0.0];
    for k in 3 {
        let value, ok = binary::read_f32le(v.f.bin, v.at.offset + element * v.at.size + k * FLOAT_BYTES);
        guard ok && is_finite(value) else {
            exception::throw(str("accessors[", v.at.index, "] element ", element, " is not a finite number"));
        }
        parts[k] = value;
    }
    return float3 { parts[0], parts[1], parts[2] };
}

// Index `i` of a primitive's indices, which must name one of its `vertices`.
fn vertex_index(f: File, indices: Accessor, i: i64, vertices: i64, scope: const u8[:]) -> i64 {
    let value, ok = binary::read_u32le(f.bin, indices.offset + i * INDEX_BYTES);
    guard ok && value < vertices else {
        exception::throw(str(scope, "indices: index ", value, " at ", i, " is not below the vertex count ", vertices));
    }
    return value;
}

// --- the JSON tree -------------------------------------------------------------------------------

fn count(array: json::Node&) -> i64 {
    match array.val {
        Arr a => a.count,
        _ => 0,
    }
}

// The array at `key`, which glTF requires to hold at least one element.
fn items(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let node .= content::member(parent, scope, key);
    guard count(node) > 0 else { exception::throw(str(scope, key, " must be a non-empty array")); }
    return node;
}

// The element `i` of `array`, which `scope` names.
fn element(array: json::Node&, scope: const u8[:], i: i64) -> json::Node& {
    match array.val {
        Arr a => {},
        _ => exception::throw(str(scope, " must be an array")),
    }
    var at = 0;
    json::each(array) { child =>
        if at == i { return child; }
        at++;
    };
    exception::throw(str(scope, "[", i, "] does not exist"));
}

// A node's value as an index into another array.
fn index(node: json::Node&, scope: const u8[:]) -> i64 {
    let value, ok = json::as_i64(node);
    guard ok && value >= 0 else { exception::throw(str(scope, " must hold indices")); }
    return value;
}

fn numbers4(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float4 {
    let node .= content::member(parent, scope, key);
    guard count(node) == 4 else { exception::throw(str(scope, key, " must be an array of 4 numbers")); }
    var parts: f32[4] = [0.0, 0.0, 0.0, 0.0];
    var k = 0;
    json::each(node) { child =>
        let value, ok = json::as_f64(child);
        guard ok else { exception::throw(str(scope, key, " must hold numbers")); }
        parts[k] = content::narrowed(value, scope, key);
        k++;
    };
    return float4 { parts[0], parts[1], parts[2], parts[3] };
}
