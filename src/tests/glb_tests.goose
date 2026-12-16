// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The GLB reader on a hand-made model of one triangle: the body node's turn and offset applied, a
// mirrored twin still facing its normals, and every step outside the exporter's subset refused by name.

namespace glb_tests;

import binary;
import exception;
import glb;
import std;
import tests.fixtures;
import tests.harness;
import vec;

let TOLERANCE: f32 = 0.0001;

// The triangle's corners in its mesh's frame, counterclockwise seen from +z, which its normals face.
let CORNERS: f32[9] = [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0];
let NORMALS: f32[9] = [0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0, 1.0];
let WOUND:   u32[3] = [0, 1, 2];

fn run() {
    let json = fixtures::text(fixtures::TRIANGLE_PATH);
    reads_the_body_in_its_turned_frame(json);
    mirrors_into_a_twin_that_faces_its_normals(json);
    refuses_outside_the_subset(json);
    refuses_a_broken_buffer(json);
    refuses_extreme_numbers(json);
    refuses_malformed_shapes(json);
    refuses_a_broken_container(json);
}

fn reads_the_body_in_its_turned_frame(json: u8[:]) {
    var meshes = glb::Meshes { .. };
    let model, err = attempt(meshes, assembled(json, bin(WOUND, CORNERS)));
    harness::check("glb: the fixture reads", err.len == 0);
    harness::check("glb: one primitive each for the two in the mesh", model.count == 2);
    harness::check("glb: each primitive is the triangle", meshes.primitives[0].count == 3
                   && meshes.primitives[1].count == 3 && meshes.corners.len == 6);

    // A quarter turn clockwise about y, seen from above, takes +x to +z and +z to -x; then 0.5 along x.
    let c .= meshes.corners;
    harness::check("glb: the body node's turn and offset move the corners",
                   near(c[0].pos, float3 { 0.5, 0.0, 0.0 }) && near(c[1].pos, float3 { 0.5, 0.0, 1.0 })
                   && near(c[2].pos, float3 { 0.5, 1.0, 0.0 }));
    harness::check("glb: the body node's turn turns the normals", near(c[0].normal, float3 { -1.0, 0.0, 0.0 }));

    let glass = meshes.primitives[0].material;
    harness::check("glb: a material's base colour and opacity are read",
                   near(float3 { glass.color.x, glass.color.y, glass.color.z }, float3 { 0.25, 0.5, 0.75 })
                   && abs(glass.color.w - 0.5) < TOLERANCE);
    harness::check("glb: a BLEND material is see-through", glass.blend);
    let plain = meshes.primitives[1].material;
    harness::check("glb: a primitive without a material is opaque white",
                   !plain.blend && plain.color.x == 1.0 && plain.color.w == 1.0);
}

fn mirrors_into_a_twin_that_faces_its_normals(json: u8[:]) {
    var meshes = glb::Meshes { .. };
    let model, _ = attempt(meshes, assembled(json, bin(WOUND, CORNERS)));
    let twin = glb::mirrored(meshes, model);
    harness::check("glb: the twin has the model's primitives", twin.count == model.count
                   && meshes.primitives[twin.first].material.blend);
    let first = meshes.primitives[twin.first].first;
    let a = meshes.corners[first];
    let b = meshes.corners[first + 1];
    let c = meshes.corners[first + 2];
    harness::check("glb: the twin is reflected across x = 0",
                   near(a.pos, float3 { -0.5, 0.0, 0.0 }) && near(a.normal, float3 { 1.0, 0.0, 0.0 })
                   && near(b.pos, float3 { -0.5, 1.0, 0.0 }) && near(c.pos, float3 { -0.5, 0.0, 1.0 }));
    harness::check("glb: the twin's triangle faces the way its normal does",
                   dot(cross(b.pos - a.pos, c.pos - a.pos), a.normal) > 0.0);
}

fn refuses_outside_the_subset(json: u8[:]) {
    refuses(json, "16-bit indices", "\"componentType\": 5125", "\"componentType\": 5123", "accessors[2].");
    refuses(json, "texture coordinates", "\"NORMAL\": 1 }, \"indices\": 2, \"material\"",
            "\"NORMAL\": 1, \"TEXCOORD_0\": 0 }, \"indices\": 2, \"material\"", "TEXCOORD_0 is not a known key");
    refuses(json, "lines", "\"mode\": 4", "\"mode\": 1", "mode is 1");
    refuses(json, "textures", "\"scene\": 0,", "\"scene\": 0, \"textures\": [],", "textures is not a known key");
    refuses(json, "a masked material", "\"alphaMode\": \"BLEND\"", "\"alphaMode\": \"MASK\"", "alphaMode");
    refuses(json, "a two-sided material", "\"alphaMode\": \"BLEND\"", "\"alphaMode\": \"BLEND\", \"doubleSided\": true",
            "doubleSided");
    refuses(json, "a base colour past 1", "[0.25, 0.5, 0.75, 0.5]", "[0.25, 1.5, 0.75, 0.5]", "baseColorFactor");
    refuses(json, "a scaled body", "\"name\": \"body\", \"mesh\": 0,", "\"name\": \"body\", \"mesh\": 0, \"scale\": [2, 2, 2],",
            "nodes[1].scale is not a known key");
    refuses(json, "a rotation that scales", "[0, -0.7071067811865475, 0, 0.7071067811865476]", "[0, -1.5, 0, 0.7]",
            "nodes[1].rotation");
    refuses(json, "a required extension", "\"extensionsUsed\"", "\"extensionsRequired\"", "extensionsRequired");
    refuses(json, "a mesh below a body", "{ \"name\": \"port\",", "{ \"name\": \"port\", \"mesh\": 0,", "nodes[2]");
    refuses(json, "an external buffer", "{ \"byteLength\": 84 }", "{ \"byteLength\": 84, \"uri\": \"body.bin\" }",
            "buffers[0].uri");
    refuses(json, "glTF 1", "\"version\": \"2.0\"", "\"version\": \"1.0\"", "asset.version");
    refuses(json, "a view past the buffer", "\"byteLength\": 12,", "\"byteLength\": 16,", "bufferViews[2].");
    refuses(json, "an accessor past its view", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 6, \"type\": \"SCALAR\"",
            "accessors[2].");
    refuses(json, "a strided view", "\"byteLength\": 12,", "\"byteLength\": 12, \"byteStride\": 4,",
            "byteStride is not a known key");
    refuses(json, "a part triangle", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 2, \"type\": \"SCALAR\"",
            "not whole triangles");
    refuses(json, "two scene roots", "\"nodes\": [0]", "\"nodes\": [0, 1]", "exactly one root");
}

fn refuses_a_broken_buffer(json: u8[:]) {
    let past: u32[3] = [0, 1, 3];
    refuses_bytes("an index past the vertices", assembled(json, bin(past, CORNERS)), "index 3");
    let inside_out: u32[3] = [0, 2, 1];
    refuses_bytes("a triangle wound against its normal", assembled(json, bin(inside_out, CORNERS)), "inside out");
    var nan = CORNERS;
    nan[4] = 0.0 / 0.0;
    refuses_bytes("a position that is not a number", assembled(json, bin(WOUND, nan)), "not a finite number");

    // The exporter shades flat: every corner carries the triangle's own unit normal, so each is checked.
    var turned = NORMALS;
    turned[5] = -1.0;
    refuses_bytes("a later corner facing away", assembled(json, shaded(WOUND, CORNERS, turned)),
                  "wound against the normal of its corner 1");
    var leaning = NORMALS;
    leaning[7] = 0.6;
    leaning[8] = 0.8;
    refuses_bytes("a corner normal off the triangle's", assembled(json, shaded(WOUND, CORNERS, leaning)),
                  "normal of corner 2 of the triangle at index 0 leans off");
    var long = NORMALS;
    long[8] = 2.0;
    refuses_bytes("a normal that is not of unit length", assembled(json, shaded(WOUND, CORNERS, long)),
                  "normal of corner 2 of the triangle at index 0 is not of unit length");
    var collinear = CORNERS;
    collinear[6] = 2.0;
    collinear[7] = 0.0;
    refuses_bytes("a triangle with no area", assembled(json, bin(WOUND, collinear)), "has no area");
}

// The JSON may hold any i64 where a byte offset, length or count is read; each extreme is refused by its
// key before it is added to or multiplied by anything.
fn refuses_extreme_numbers(json: u8[:]) {
    refuses_extreme(json, "9223372036854775807");
    refuses_extreme(json, "-9223372036854775808");
}

fn refuses_extreme(json: u8[:], extreme: const u8[:]) {
    refuses(json, str("a view offset of ", extreme), "\"byteOffset\": 72,", str("\"byteOffset\": ", extreme, ","),
            "bufferViews[2].byteOffset");
    refuses(json, str("a view length of ", extreme), "\"byteLength\": 12,", str("\"byteLength\": ", extreme, ","),
            "bufferViews[2].byteLength");
    refuses(json, str("an accessor offset of ", extreme), "\"count\": 3, \"type\": \"SCALAR\"",
            str("\"byteOffset\": ", extreme, ", \"count\": 3, \"type\": \"SCALAR\""), "accessors[2].byteOffset");
    refuses(json, str("an accessor count of ", extreme), "\"count\": 3, \"type\": \"SCALAR\"",
            str("\"count\": ", extreme, ", \"type\": \"SCALAR\""), "accessors[2].count");
}

// glTF's shapes: the arrays a model is read through hold at least one element, and accessors one value.
fn refuses_malformed_shapes(json: u8[:]) {
    refuses(json, "children that are not an array", "\"children\": [1]", "\"children\": 1", "nodes[0].children");
    refuses(json, "no children", "\"children\": [1]", "\"children\": []", "nodes[0].children");
    refuses(json, "a body's children that are not an array", "\"children\": [2]", "\"children\": { \"port\": 2 }",
            "nodes[1].children");
    refuses(json, "primitives that are not an array", "\"name\": \"body\", \"primitives\": [",
            "\"name\": \"body\", \"primitives\": {}, \"extras\": [", "meshes[0].primitives");
    refuses(json, "no primitives", "\"name\": \"body\", \"primitives\": [",
            "\"name\": \"body\", \"primitives\": [], \"extras\": [", "meshes[0].primitives");
    refuses(json, "a primitive of no indices", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 0, \"type\": \"SCALAR\"",
            "accessors[2].count is 0");
    refuses(json, "a mesh of no positions", "\"count\": 3, \"type\": \"VEC3\", \"min\"",
            "\"count\": 0, \"type\": \"VEC3\", \"min\"", "accessors[0].count is 0");
}

fn refuses_a_broken_container(json: u8[:]) {
    let valid = assembled(json, bin(WOUND, CORNERS));
    var magic = copy(valid);
    magic[0] = 'x';
    refuses_bytes("a file that is not glTF", magic, "magic");
    var version = copy(valid);
    version[4] = 1;
    refuses_bytes("container version 1", version, "container version 1");
    var long: u8[>..] = [];
    long.append(valid);
    long.push(0);
    refuses_bytes("a length the header does not give", long, "length");
    var no_bin: u8[>..] = [];
    no_bin.append(valid[0..20 + chunk_length(valid)]);
    no_bin[8] = no_bin.len as! u8;
    no_bin[9] = (no_bin.len >> 8) as! u8;
    refuses_bytes("a missing BIN chunk", no_bin, "BIN chunk is missing");
}

// --- building GLB bytes --------------------------------------------------------------------------

// The fixture's buffer: three positions, then three normals, then the indices in `order`.
fn bin(order: u32[3], corners: f32[9]) -> u8[] { shaded(order, corners, NORMALS) }

fn shaded(order: u32[3], corners: f32[9], normals: f32[9]) -> u8[] {
    var out: u8[>..] = [];
    for x in corners { binary::write_f32le(out, x); }
    for x in normals { binary::write_f32le(out, x); }
    for i in order { binary::write_u32le(out, i); }
    return out;
}

// A binary glTF of `json` and `bin`, each chunk padded to four bytes as the container requires.
fn assembled(json: u8[:], bin: u8[:]) -> u8[] {
    let json_len = padded(json.len);
    let bin_len = padded(bin.len);
    var out: u8[>..] = [];
    binary::write_u32le(out, 0x46546C67);
    binary::write_u32le(out, 2);
    binary::write_u32le(out, (12 + 8 + json_len + 8 + bin_len) as u32);
    binary::write_u32le(out, json_len as u32);
    binary::write_u32le(out, 0x4E4F534A);
    out.append(json);
    for k in json_len - json.len { out.push(' '); }
    binary::write_u32le(out, bin_len as u32);
    binary::write_u32le(out, 0x004E4942);
    out.append(bin);
    for k in bin_len - bin.len { out.push(0); }
    return out;
}

fn padded(n: i64) -> i64 { (n + 3) / 4 * 4 }

// The length of the first chunk, the JSON, of the container `glb`.
fn chunk_length(glb: u8[:]) -> i64 { binary::u32le(glb, 12) }

// --- expectations --------------------------------------------------------------------------------

// Reads `bytes` into `meshes`, catching the refusal: the error is empty on success.
fn attempt(meshes: glb::Meshes&, bytes: u8[:]) -> glb::Model, u8[] {
    var model = glb::Model { first: 0, count: 0 };
    fn read() { model = glb::read(meshes, bytes); }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(read) { message => refusal.append(message); };
    return model, refusal;
}

fn refuses(json: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::check(str("glb: ", name, ": the mutation applies"), find(json, from) >= 0);
    var mutated: u8[>..] = [];
    format_replaced(mutated, json, from, to);
    refuses_bytes(name, assembled(mutated, bin(WOUND, CORNERS)), mentions);
}

fn refuses_bytes(name: const u8[:], bytes: u8[:], mentions: const u8[:]) {
    var meshes = glb::Meshes { .. };
    let _, err = attempt(meshes, bytes);
    harness::check(str("glb: ", name, ": refused naming ", mentions), find(err, mentions) >= 0);
    if find(err, mentions) < 0 { print("     got: ", err); }
    harness::check(str("glb: ", name, ": leaves nothing behind"), meshes.corners.len == 0 && meshes.primitives.len == 0);
}

fn near(a: float3, b: float3) -> bool { length(a - b) < TOLERANCE }
