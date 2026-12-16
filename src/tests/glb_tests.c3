// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The GLB reader on a hand-made model of one triangle: the body node's turn and offset applied, a mirrored placement
// still facing its normals, and each step outside the exporter's subset refused by name, with nothing left behind.
module darg::tests::glb_tests;

import darg::model::glb;
import darg::sim::content;
import darg::sim::frame;
import darg::tests::fixtures;
import std::collections::list;
import std::math;

const float TOLERANCE = 0.0001f;
const String BODY = "body";

// The triangle's corners in its mesh's frame, counterclockwise seen from +z, which its normals face.
const float[9] CORNERS = { 0, 0, 0, 1, 0, 0, 0, 1, 0 };
const float[9] NORMALS = { 0, 0, 1, 0, 0, 1, 0, 0, 1 };
const uint[3] WOUND = { 0, 1, 2 };

// --- building GLB bytes -----------------------------------------------------------------------------------------

fn void put_u32(List{char}* out, uint value)
{
	for (int k = 0; k < 4; k++) out.push((char)(value >> (8 * k)));
}

fn void put_text(List{char}* out, String text)
{
	foreach (c : text) out.push(c);
}

// The fixture's buffer: three positions, then three normals, then the indices in `order`.
fn char[] buffer(uint[3] order, float[9] corners, float[9] normals)
{
	List{char} out;
	out.tinit();
	foreach (x : corners) put_u32(&out, bitcast(x, uint));
	foreach (x : normals) put_u32(&out, bitcast(x, uint));
	foreach (i : order) put_u32(&out, i);
	return out.array_view();
}

fn char[] fixture_buffer() => buffer(WOUND, CORNERS, NORMALS);

// A container of `json` and `bin`: the JSON padded with spaces to four bytes as the container requires, the BIN as
// given, so that a test can leave it short of or past the padding.
fn char[] container(String json, char[] bin)
{
	usz json_len = (json.len + 3) / 4 * 4;
	List{char} out;
	out.tinit();
	put_u32(&out, 0x46546C67);
	put_u32(&out, 2);
	put_u32(&out, (uint)(12 + 8 + json_len + 8 + bin.len));
	put_u32(&out, (uint)json_len);
	put_u32(&out, 0x4E4F534A);
	put_text(&out, json);
	for (usz k = json.len; k < json_len; k++) out.push(' ');
	put_u32(&out, (uint)bin.len);
	put_u32(&out, 0x004E4942);
	foreach (b : bin) out.push(b);
	return out.array_view();
}

// --- reading ----------------------------------------------------------------------------------------------------

// What a read gave: whether it read, the model, why it did not, and what stayed allocated.
struct Attempt
{
	bool read;
	glb::Model model;
	content::Refusal refusal;
	sz allocated;
}

fn Attempt attempt(char[] bytes, String body)
{
	Attempt result;
	TrackingAllocator tracker;
	tracker.init(mem);
	defer tracker.free();
	result.read = glb::load(&tracker, bytes, body, "triangle.glb", &result.model, &result.refusal);
	if (result.read) result.model.free(&tracker);
	result.allocated = tracker.allocated();
	return result;
}

// The model of `bytes`, kept in the temporary allocator for the test to look at.
fn glb::Model read_model(char[] bytes, String body)
{
	glb::Model model;
	content::Refusal refusal;
	assert(glb::load(tmem, bytes, body, "triangle.glb", &model, &refusal), "the model is refused: %s", refusal.message());
	return model;
}

fn void refuses_bytes(String name, char[] bytes, String body, String mentions)
{
	Attempt result = attempt(bytes, body);
	assert(!result.read, "%s: the model was read", name);
	assert(result.refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, result.refusal.message(), mentions);
	assert(result.model.primitives.len == 0, "%s: a model was handed over", name);
	assert(result.allocated == 0, "%s: %d bytes stay allocated", name, result.allocated);
}

// The fixture with its first `from` replaced by `to`, which the model's reader must refuse naming `mentions`.
fn void refuses(String name, String from, String to, String mentions)
{
	@pool()
	{
		String json = fixtures::replaced(fixtures::triangle_text(), from, to);
		refuses_bytes(name, container(json, fixture_buffer()), BODY, mentions);
	};
}

// As `refuses`, with a second replacement made in the text the first left.
fn void refuses_with(String name, String from, String to, String also_from, String also_to, String mentions)
{
	@pool()
	{
		String json = fixtures::replaced(fixtures::replaced(fixtures::triangle_text(), from, to), also_from, also_to);
		refuses_bytes(name, container(json, fixture_buffer()), BODY, mentions);
	};
}

// The fixture with its first `from` replaced by `to`, which must still read.
fn glb::Model reads_with(String from, String to)
{
	String json = fixtures::replaced(fixtures::triangle_text(), from, to);
	return read_model(container(json, fixture_buffer()), BODY);
}

fn bool near(frame::Vec3 a, frame::Vec3 b) => (a - b).length() < TOLERANCE;

// --- the model --------------------------------------------------------------------------------------------------

fn void the_body_is_read_in_its_turned_frame() @test
{
	@pool()
	{
		Attempt result = attempt(container(fixtures::triangle_text(), fixture_buffer()), BODY);
		assert(result.read, "the fixture is refused: %s", result.refusal.message());
		assert(result.allocated == 0, "freeing the model leaves %d bytes", result.allocated);

		glb::Model model = read_model(container(fixtures::triangle_text(), fixture_buffer()), BODY);
		assert(model.primitives.len == 2, "one primitive each for the two in the mesh");
		foreach (primitive : model.primitives)
		{
			assert(primitive.vertices.len == 3 && primitive.indices.len == 3);
			assert(primitive.indices[0] == 0 && primitive.indices[1] == 1 && primitive.indices[2] == 2);
		}
		// A quarter turn clockwise about y, seen from above, takes +x to +z and +z to -x; then 0.5 along x.
		glb::Vertex[] v = model.primitives[0].vertices;
		assert(near(v[0].position, { 0.5f, 0, 0 }) && near(v[1].position, { 0.5f, 0, 1 }) && near(v[2].position, { 0.5f, 1, 0 }), "the node's turn and offset move the corners");
		assert(near(v[0].normal, { -1, 0, 0 }), "the node's turn turns the normals, and its offset does not move them");
	};
}

fn void a_material_is_read_with_its_opacity() @test
{
	@pool()
	{
		glb::Model model = read_model(container(fixtures::triangle_text(), fixture_buffer()), BODY);
		glb::Material glass = model.primitives[0].material;
		assert(glass.colour[0] == 0.25f && glass.colour[1] == 0.5f && glass.colour[2] == 0.75f && glass.colour[3] == 0.5f);
		assert(glass.blend, "a BLEND material is see-through");
		glb::Material plain = model.primitives[1].material;
		assert(!plain.blend && plain.colour[0] == 1.0f && plain.colour[3] == 1.0f, "a primitive without a material is opaque white");
	};
}

// A far-side part is this model placed with a reflection across x = 0 and no second copy of it. A reflection turns
// the winding over, so the draw reverses it with the front face; seen as the signed area of the reflected triangle
// against the reflected normal, the reversed winding faces it and the unreversed does not.
fn void a_mirrored_placement_still_faces_its_normals() @test
{
	@pool()
	{
		glb::Vertex[] v = read_model(container(fixtures::triangle_text(), fixture_buffer()), BODY).primitives[0].vertices;
		glb::Vertex[3] reflected;
		foreach (i, corner : v)
		{
			reflected[i].position = { -corner.position[0], corner.position[1], corner.position[2] };
			reflected[i].normal = { -corner.normal[0], corner.normal[1], corner.normal[2] };
		}
		assert(near(reflected[0].position, { -0.5f, 0, 0 }) && near(reflected[0].normal, { 1, 0, 0 }));
		frame::Vec3 as_wound = (reflected[1].position - reflected[0].position).cross(reflected[2].position - reflected[0].position);
		frame::Vec3 reversed = (reflected[2].position - reflected[0].position).cross(reflected[1].position - reflected[0].position);
		assert(as_wound.dot(reflected[0].normal) < 0.0f, "unreversed, the reflected triangle faces away from its normal");
		assert(reversed.dot(reflected[0].normal) > 0.0f, "reversed, it faces its normal");
		// The unreflected model faces its normals as indexed.
		frame::Vec3 plain = (v[1].position - v[0].position).cross(v[2].position - v[0].position);
		assert(plain.dot(v[0].normal) > 0.0f);
	};
}

fn void the_sidecars_node_name_picks_the_body() @test
{
	@pool()
	{
		String json = fixtures::replaced(fixtures::triangle_text(), "\"name\": \"body\", \"mesh\": 0,", "\"name\": \"body:compound\", \"mesh\": 0,");
		assert(attempt(container(json, fixture_buffer()), "body:compound").read, "the sidecar's name finds it");
		refuses_bytes("a name the root has no child of", container(json, fixture_buffer()), "body", "none is named body");
	};
}

fn void tolerated_keys_and_edge_values_still_read() @test
{
	@pool()
	{
		// Offsets of zero written out, an extension used and not required, a scene named by its index.
		reads_with("\"bufferView\": 0, \"componentType\"", "\"bufferView\": 0, \"byteOffset\": 0, \"componentType\"");
		reads_with("\"scene\": 0,", "\"scene\": 0, \"extras\": { \"a\": 1 },");
		reads_with("\"generator\": \"darg test fixture\"", "\"generator\": \"darg test fixture\", \"copyright\": \"none\"");
		// A buffer of 85 bytes in the 88 of its chunk: three bytes of zero padding.
		assert(attempt(container(with_buffer_length(85), buffer_padded(4, 0)), BODY).read, "three bytes of zero padding are padding");
		assert(attempt(container(fixtures::triangle_text(), buffer_padded(0, 0)), BODY).read, "a buffer that fills its chunk has no padding");
	};
}

// The fixture's text, its one buffer declared `length` bytes long.
fn String with_buffer_length(usz length)
{
	return fixtures::replaced(fixtures::triangle_text(), "\"byteLength\": 84 }", string::tformat("\"byteLength\": %d }", length));
}

// The fixture's buffer with `extra` bytes after it, all of them `fill`.
fn char[] buffer_padded(usz extra, char fill)
{
	List{char} out;
	out.tinit();
	foreach (b : fixture_buffer()) out.push(b);
	for (usz k = 0; k < extra; k++) out.push(fill);
	return out.array_view();
}

// --- outside the subset -----------------------------------------------------------------------------------------

fn void anything_outside_the_subset_is_refused_by_name() @test
{
	refuses("16-bit indices", "\"componentType\": 5125", "\"componentType\": 5123", "accessors[2].");
	refuses("texture coordinates", "\"NORMAL\": 1 }, \"indices\": 2, \"material\"", "\"NORMAL\": 1, \"TEXCOORD_0\": 0 }, \"indices\": 2, \"material\"", "TEXCOORD_0 is not a known key");
	refuses("lines", "\"mode\": 4", "\"mode\": 1", "mode is 1");
	refuses("textures", "\"scene\": 0,", "\"scene\": 0, \"textures\": [],", "textures is not a known key");
	refuses("a masked material", "\"alphaMode\": \"BLEND\"", "\"alphaMode\": \"MASK\"", "alphaMode");
	refuses("a two-sided material", "\"alphaMode\": \"BLEND\"", "\"alphaMode\": \"BLEND\", \"doubleSided\": true", "doubleSided");
	refuses("a base colour past 1", "[0.25, 0.5, 0.75, 0.5]", "[0.25, 1.5, 0.75, 0.5]", "baseColorFactor");
	refuses("a scaled body", "\"name\": \"body\", \"mesh\": 0,", "\"name\": \"body\", \"mesh\": 0, \"scale\": [2, 2, 2],", "nodes[1].scale is not a known key");
	refuses("a body with a matrix", "\"name\": \"body\", \"mesh\": 0,", "\"name\": \"body\", \"mesh\": 0, \"matrix\": [1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],", "nodes[1].matrix is not a known key");
	refuses("a skinned body", "\"name\": \"body\", \"mesh\": 0,", "\"name\": \"body\", \"mesh\": 0, \"skin\": 0,", "nodes[1].skin is not a known key");
	refuses("morph targets", "\"indices\": 2, \"material\": 0,", "\"targets\": [], \"indices\": 2, \"material\": 0,", "targets is not a known key");
	refuses("sparse data", "\"count\": 3, \"type\": \"VEC3\", \"min\"", "\"count\": 3, \"sparse\": {}, \"type\": \"VEC3\", \"min\"", "accessors[0].sparse is not a known key");
	refuses("normalised data", "\"count\": 3, \"type\": \"VEC3\", \"min\"", "\"count\": 3, \"normalized\": true, \"type\": \"VEC3\", \"min\"", "accessors[0].normalized is not a known key");
	refuses("a rotation that scales", "[0, -0.7071067811865475, 0, 0.7071067811865476]", "[0, -1.5, 0, 0.7]", "nodes[1].rotation");
	refuses("a required extension", "\"extensionsUsed\"", "\"extensionsRequired\"", "extensionsRequired");
	refuses("a mesh below the body", "{ \"name\": \"port\",", "{ \"name\": \"port\", \"mesh\": 0,", "nodes[2] is below the body node");
	refuses("an external buffer", "{ \"byteLength\": 84 }", "{ \"byteLength\": 84, \"uri\": \"body.bin\" }", "buffers[0].uri is not a known key");
	refuses("two buffers", "\"buffers\": [{ \"byteLength\": 84 }]", "\"buffers\": [{ \"byteLength\": 84 }, { \"byteLength\": 4 }]", "exactly one buffer");
	refuses("glTF 1", "\"version\": \"2.0\"", "\"version\": \"1.0\"", "asset.version");
	refuses("a view of another buffer", "{ \"buffer\": 0, \"byteOffset\": 72", "{ \"buffer\": 1, \"byteOffset\": 72", "bufferViews[2].buffer");
	refuses("a strided view", "\"byteLength\": 12,", "\"byteLength\": 12, \"byteStride\": 4,", "byteStride is not a known key");
	refuses("two scene roots", "\"nodes\": [0]", "\"nodes\": [0, 1]", "exactly one root");
	refuses("a primitive without indices", "\"indices\": 2, ", "", "indices is missing");
	refuses("a float colour of another length", "[0.25, 0.5, 0.75, 0.5]", "[0.25, 0.5, 0.75]", "baseColorFactor must be an array of 4 numbers");
}

// A second child of the root, with no name and nothing else, as an exporter writes an empty group.
const String UNNAMED_SIBLING_FROM = "\"children\": [1], \"extras\"";
const String UNNAMED_SIBLING_TO = "\"children\": [1, 3], \"extras\"";
const String PORT = "{ \"name\": \"port\", \"translation\": [0, 1, 0] }";

fn void a_node_without_a_name_is_refused_or_passed_over_and_never_dereferenced() @test
{
	@pool()
	{
		// An unnamed sibling is no body, and is read.
		String sibling = fixtures::replaced(fixtures::replaced(fixtures::triangle_text(), UNNAMED_SIBLING_FROM, UNNAMED_SIBLING_TO), PORT, string::tformat("%s, { \"translation\": [0, 0, 0] }", PORT));
		assert(attempt(container(sibling, fixture_buffer()), BODY).read, "an unnamed sibling is passed over");
		// An unnamed body is not the one the sidecar names.
		refuses("an unnamed body", "\"name\": \"body\", \"mesh\": 0,", "\"mesh\": 0,", "none is named body");
		refuses("a body whose name is not text", "\"name\": \"body\", \"mesh\": 0,", "\"name\": 5, \"mesh\": 0,", "none is named body");
		// A name that is empty names no node, not even the one without a name.
		String unnamed = fixtures::replaced(fixtures::triangle_text(), "\"name\": \"body\", \"mesh\": 0,", "\"mesh\": 0,");
		refuses_bytes("an unnamed body and an empty requested name", container(unnamed, fixture_buffer()), "", "body node's name is empty");
		refuses_bytes("a named body and an empty requested name", container(fixtures::triangle_text(), fixture_buffer()), "", "body node's name is empty");
	};
}

fn void no_mesh_but_the_bodys_is_read_or_left() @test
{
	@pool()
	{
		String sibling = fixtures::replaced(fixtures::replaced(fixtures::triangle_text(), UNNAMED_SIBLING_FROM, UNNAMED_SIBLING_TO), PORT, string::tformat("%s, { \"mesh\": 0 }", PORT));
		refuses_bytes("a mesh on another child of the root", container(sibling, fixture_buffer()), BODY, "nodes[3].mesh: a mesh on a node that is not the body node");
		// Not under the root at all: no node is the body but one, wherever it hangs.
		String loose = fixtures::replaced(fixtures::triangle_text(), PORT, string::tformat("%s, { \"mesh\": 0 }", PORT));
		refuses_bytes("a mesh on a node nothing lists", container(loose, fixture_buffer()), BODY, "nodes[3].mesh");
		refuses("a second mesh", "\"meshes\": [{ \"name\": \"body\",", "\"meshes\": [{ \"name\": \"spare\", \"primitives\": [] }, { \"name\": \"body\",", "meshes must hold exactly one mesh");
	};
}

// A small, steep triangle shaded flat and put 1024 up: the placement rounds away its height above its plane, so a
// corner's normal no longer agrees with the triangle's to the exporter's tolerance. It is still a triangle with an area,
// wound toward its normals, and is read: the flat shading is judged as written and not after the rounding.
fn void a_placement_that_only_rounds_a_flat_triangle_still_reads() @test
{
	@pool()
	{
		float[9] corners = { 0, 0, 0, 1.0f / 2048.0f, 0, 1.0f / 32768.0f, 0, 1.0f / 2048.0f, 0 };
		// The face normal is (-1/16, 0, 1) over its length.
		float[9] normals = { -0.0623783f, 0, 0.998053f, -0.0623783f, 0, 0.998053f, -0.0623783f, 0, 0.998053f };
		String json = fixtures::replaced(fixtures::replaced(fixtures::triangle_text(), "[0.5, 0, 0]", "[0, 0, 1024]"), "[0, -0.7071067811865475, 0, 0.7071067811865476]", "[0, 0, 0, 1]");
		glb::Model model = read_model(container(json, buffer(WOUND, corners, normals)), BODY);
		assert(model.primitives[0].vertices[1].position[2] == 1024.0f, "the placement rounded the corner's height away");
		// A normal that leans off the triangle's is refused as written, whatever the placement does to it.
		float[9] leaning = normals;
		leaning[6] = 0.6f;
		leaning[8] = 0.8f;
		refuses_bytes("a leaning normal under the same placement", container(json, buffer(WOUND, corners, leaning)), BODY, "leans off");
	};
}

fn void a_placement_that_collapses_the_triangle_is_refused() @test
{
	// The translation is finite, and carries the corners so far that a float cannot tell them apart.
	refuses("a placement that rounds the corners together", "[0.5, 0, 0]", "[3e38, 3e38, 3e38]", "has no area");
}

fn void the_body_must_be_the_roots_alone_and_move_nothing() @test
{
	refuses_with(
		"two children of the root with the body's name",
		"\"children\": [1], \"extras\"",
		"\"children\": [1, 2], \"extras\"",
		"{ \"name\": \"port\",",
		"{ \"name\": \"body\",",
		"more than one is named body"
	);
	refuses("a root that moves", "{ \"name\": \"root\",", "{ \"name\": \"root\", \"translation\": [1, 0, 0],", "nodes[0].translation is not a known key");
	refuses("a root below another node", "{ \"name\": \"port\",", "{ \"name\": \"port\", \"children\": [0],", "is a child of another node");
	refuses("a body below another node too", "{ \"name\": \"port\",", "{ \"name\": \"port\", \"children\": [1],", "child of another node besides the root");
	refuses("a body in no scene", "\"scene\": 0,", "\"scene\": 1,", "scenes[1] does not exist");
	refuses("a child that is no node", "\"children\": [2]", "\"children\": [3]", "nodes[1].children[0] is 3, but there are 3");
	refuses("children that are not an array", "\"children\": [1]", "\"children\": 1", "nodes[0].children");
	refuses("no children", "\"children\": [1]", "\"children\": []", "nodes[0].children");
	refuses("a body's children that are not an array", "\"children\": [2]", "\"children\": { \"port\": 2 }", "nodes[1].children");
	refuses("primitives that are not an array", "\"primitives\": [", "\"primitives\": {}, \"extras\": [", "meshes[0].primitives");
	refuses("no primitives", "\"primitives\": [", "\"primitives\": [], \"extras\": [", "meshes[0].primitives");
	refuses("a primitive of no indices", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 0, \"type\": \"SCALAR\"", "accessors[2].count is 0");
	refuses("a mesh of no positions", "\"count\": 3, \"type\": \"VEC3\", \"min\"", "\"count\": 0, \"type\": \"VEC3\", \"min\"", "accessors[0].count is 0");
	refuses(
		"positions and normals of different counts",
		"\"bufferView\": 1, \"componentType\": 5126, \"count\": 3",
		"\"bufferView\": 1, \"componentType\": 5126, \"count\": 2",
		"3 positions but 2 normals"
	);
}

// --- the buffer -------------------------------------------------------------------------------------------------

fn void the_buffer_is_checked_against_what_it_holds() @test
{
	@pool()
	{
		String json = fixtures::triangle_text();
		uint[3] past = { 0, 1, 3 };
		refuses_bytes("an index past the vertices", container(json, buffer(past, CORNERS, NORMALS)), BODY, "index 3");
		uint[3] inside_out = { 0, 2, 1 };
		refuses_bytes("a triangle wound against its normal", container(json, buffer(inside_out, CORNERS, NORMALS)), BODY, "inside out");
		float[9] nan = CORNERS;
		nan[4] = float::nan;
		refuses_bytes("a position that is not a number", container(json, buffer(WOUND, nan, NORMALS)), BODY, "not a finite number");
		float[9] infinite = CORNERS;
		infinite[3] = float::inf;
		refuses_bytes("a position that is infinite", container(json, buffer(WOUND, infinite, NORMALS)), BODY, "not a finite number");
		// The exporter shades flat: every corner carries the triangle's own unit normal, so each is checked.
		float[9] turned = NORMALS;
		turned[5] = -1.0f;
		refuses_bytes("a later corner facing away", container(json, buffer(WOUND, CORNERS, turned)), BODY, "wound against the normal of its corner 1");
		float[9] leaning = NORMALS;
		leaning[7] = 0.6f;
		leaning[8] = 0.8f;
		refuses_bytes("a corner normal off the triangle's", container(json, buffer(WOUND, CORNERS, leaning)), BODY, "normal of corner 2 of the triangle at index 0 leans off");
		float[9] long_normal = NORMALS;
		long_normal[8] = 2.0f;
		refuses_bytes("a normal that is not of unit length", container(json, buffer(WOUND, CORNERS, long_normal)), BODY, "normal of corner 2 of the triangle at index 0 is not of unit length");
		float[9] collinear = CORNERS;
		collinear[6] = 2.0f;
		collinear[7] = 0.0f;
		refuses_bytes("a triangle with no area", container(json, buffer(WOUND, collinear, NORMALS)), BODY, "has no area");
		float[9] huge = { 0, 0, 0, 1e20f, 0, 0, 0, 1e20f, 0 };
		refuses_bytes("a triangle too large to measure", container(json, buffer(WOUND, huge, NORMALS)), BODY, "has no area");
	};
}

// The BIN chunk holds the buffer and at most the three zero bytes of padding that round it up to four; both chunks'
// lengths are multiples of four.
fn void the_bin_chunk_holds_the_buffer_and_its_padding_only() @test
{
	@pool()
	{
		String json = fixtures::triangle_text();
		refuses_bytes("four bytes past the buffer", container(json, buffer_padded(4, 0)), BODY, "more than padding");
		refuses_bytes("padding that is not zero", container(with_buffer_length(85), buffer_padded(4, 1)), BODY, "byte 85, past the buffer, is padding and must be zero");
		refuses_bytes("a chunk of three bytes past the buffer", container(json, buffer_padded(3, 0)), BODY, "BIN chunk's length 87 is not a multiple of 4");
		refuses_bytes("a chunk shorter than its buffer", container(json, fixture_buffer()[:80]), BODY, "beyond the BIN chunk's 80 bytes");
		refuses_bytes("a buffer longer than its chunk by its length", container(with_buffer_length(88), buffer_padded(0, 0)), BODY, "buffers[0].byteLength is 88");

		char[] short_json = container(json, fixture_buffer());
		short_json[12] = (char)(short_json[12] - 1);
		refuses_bytes("a JSON chunk not of four bytes' length", short_json, BODY, "JSON chunk's length");
	};
}

fn void an_accessor_lies_on_its_components_size() @test
{
	// Two indices, from the second byte: inside the view, and on no multiple of four.
	refuses(
		"a misaligned accessor",
		"\"bufferView\": 2, \"componentType\": 5125, \"count\": 3",
		"\"bufferView\": 2, \"byteOffset\": 2, \"componentType\": 5125, \"count\": 2",
		"accessors[2].byteOffset 2 is not a multiple of its component's 4 bytes"
	);
	// A view that overruns, not misaligned: its offset puts it past the buffer.
	refuses("a view put past the buffer's end", "\"byteOffset\": 72,", "\"byteOffset\": 73,", "bufferViews[2].byteLength 12 runs past");
	// The accessor's offset is aligned on its own as well as with its view's: the view starts at 70 and the accessor 2
	// bytes into it, so the sum is the aligned 72 and the accessor alone is not.
	refuses("a sum that is not aligned", "\"byteOffset\": 72, \"byteLength\": 12", "\"byteOffset\": 70, \"byteLength\": 14", "accessors[2].byteOffset puts it at 70");
	refuses_with(
		"an accessor offset that its view's offset compensates",
		"\"byteOffset\": 72, \"byteLength\": 12",
		"\"byteOffset\": 70, \"byteLength\": 14",
		"\"bufferView\": 2, \"componentType\": 5125, \"count\": 3",
		"\"bufferView\": 2, \"byteOffset\": 2, \"componentType\": 5125, \"count\": 3",
		"accessors[2].byteOffset 2 is not a multiple of its component's 4 bytes"
	);
	refuses("a view past the buffer", "\"byteLength\": 12,", "\"byteLength\": 16,", "bufferViews[2].byteLength 16 runs past");
	refuses("an accessor past its view", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 6, \"type\": \"SCALAR\"", "accessors[2].count 6 runs past");
	refuses("a part triangle", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 2, \"type\": \"SCALAR\"", "not whole triangles");
}

// --- the numbers ------------------------------------------------------------------------------------------------

// What is not a whole, non-negative number within a key's width is refused naming the key, whatever the key is.
fn void refuses_values(String name, String from, String before, String after, String key, String[] values)
{
	foreach (value : values)
	{
		@pool()
		{
			refuses(string::tformat("%s of %s", name, value), from, string::tformat("%s%s%s", before, value, after), key);
		};
	}
}

// A fraction, a negative, a number beyond a double's exact integers, and one beyond a double.
const String[] NOT_INTEGERS = { "1.5", "-1", "-0.5", "1e300", "-1e300", "1e1000", "-9223372036854775808" };
// One past a 32-bit width, and the last exact integers of a double.
const String[] PAST_32_BITS = { "4294967296", "9007199254740992", "9007199254740993", "9223372036854775807" };

fn void a_size_the_integer_cannot_hold_is_refused_before_it_is_used() @test
{
	// Offsets and lengths are as wide as a size; what a double holds exactly is within it, and a bound catches it.
	refuses_values("a view offset", "\"byteOffset\": 72,", "\"byteOffset\": ", ",", "bufferViews[2].byteOffset", NOT_INTEGERS);
	refuses_values("a view length", "\"byteLength\": 12,", "\"byteLength\": ", ",", "bufferViews[2].byteLength", NOT_INTEGERS);
	refuses_values("an accessor offset", "\"count\": 3, \"type\": \"SCALAR\"", "\"byteOffset\": ", ", \"count\": 3, \"type\": \"SCALAR\"", "accessors[2].byteOffset", NOT_INTEGERS);
	refuses_values("a view offset", "\"byteOffset\": 72,", "\"byteOffset\": ", ",", "bufferViews[2].byteOffset", { "9007199254740992", "4294967296", "4294967295", "85" });
	refuses_values("a view length", "\"byteLength\": 12,", "\"byteLength\": ", ",", "bufferViews[2].byteLength", { "9007199254740992", "4294967296", "4294967295", "13" });
	refuses_values(
		"an accessor offset",
		"\"count\": 3, \"type\": \"SCALAR\"",
		"\"byteOffset\": ",
		", \"count\": 3, \"type\": \"SCALAR\"",
		"accessors[2].byteOffset",
		{ "9007199254740992", "4294967296", "13" }
	);
}

fn void a_count_or_an_index_beyond_32_bits_is_refused_before_it_is_used() @test
{
	refuses_values("an accessor count", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": ", ", \"type\": \"SCALAR\"", "accessors[2].count", NOT_INTEGERS);
	refuses_values("an accessor count", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": ", ", \"type\": \"SCALAR\"", "accessors[2].count", PAST_32_BITS);
	refuses_values("an accessor count", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": ", ", \"type\": \"SCALAR\"", "accessors[2].count", { "4294967295", "4", "0" });
	refuses_values("a buffer view", "\"bufferView\": 2", "\"bufferView\": ", "", "accessors[2].bufferView", NOT_INTEGERS);
	refuses_values("a buffer view", "\"bufferView\": 2", "\"bufferView\": ", "", "accessors[2].bufferView", PAST_32_BITS);
	refuses_values("a buffer view", "\"bufferView\": 2", "\"bufferView\": ", "", "bufferViews", { "4294967295", "3" });
	refuses_values("the indices", "\"indices\": 2, \"material\"", "\"indices\": ", ", \"material\"", "indices", NOT_INTEGERS);
	refuses_values("the indices", "\"indices\": 2, \"material\"", "\"indices\": ", ", \"material\"", "indices", PAST_32_BITS);
	refuses_values("the indices", "\"indices\": 2, \"material\"", "\"indices\": ", ", \"material\"", "accessors", { "4294967295", "3" });
	refuses_values("the positions", "\"POSITION\": 0, \"NORMAL\": 1 }, \"indices\": 2, \"material\"", "\"POSITION\": ", ", \"NORMAL\": 1 }, \"indices\": 2, \"material\"", "POSITION", NOT_INTEGERS);
	refuses_values("the positions", "\"POSITION\": 0, \"NORMAL\": 1 }, \"indices\": 2, \"material\"", "\"POSITION\": ", ", \"NORMAL\": 1 }, \"indices\": 2, \"material\"", "POSITION", PAST_32_BITS);
	refuses_values("the body's mesh", "\"mesh\": 0,", "\"mesh\": ", ",", "nodes[1].mesh", NOT_INTEGERS);
	refuses_values("the body's mesh", "\"mesh\": 0,", "\"mesh\": ", ",", "nodes[1].mesh", PAST_32_BITS);
	refuses_values("the body's mesh", "\"mesh\": 0,", "\"mesh\": ", ",", "meshes[4294967295]", { "4294967295" });
	refuses_values("the material", "\"material\": 0", "\"material\": ", "", "materials", { "4294967295", "1" });
	refuses_values("the material", "\"material\": 0", "\"material\": ", "", "primitives[0].material", NOT_INTEGERS);
	refuses_values("the scene", "\"scene\": 0,", "\"scene\": ", ",", "scene", NOT_INTEGERS);
	refuses_values("the scene", "\"scene\": 0,", "\"scene\": ", ",", "scene", PAST_32_BITS);
	refuses_values("a child", "\"children\": [2]", "\"children\": [", "]", "nodes[1].children[0]", NOT_INTEGERS);
	refuses_values("a child", "\"children\": [2]", "\"children\": [", "]", "nodes[1].children[0]", PAST_32_BITS);
	refuses_values("a component type", "\"componentType\": 5125", "\"componentType\": ", "", "accessors[2].componentType", NOT_INTEGERS);
	refuses_values("a component type", "\"componentType\": 5125", "\"componentType\": ", "", "accessors[2].componentType", PAST_32_BITS);
}

// --- repeated keys ----------------------------------------------------------------------------------------------

// A key given twice would be read as its first value and its second ignored, however it is wrong.
fn void a_repeated_key_is_refused_wherever_it_is() @test
{
	refuses("a view offset given twice", "\"byteOffset\": 72,", "\"byteOffset\": 72, \"byteOffset\": 0,", "bufferViews[2].byteOffset is given 2 times");
	refuses("a view length given twice", "\"byteLength\": 12,", "\"byteLength\": 12, \"byteLength\": 4,", "bufferViews[2].byteLength is given 2 times");
	refuses("an accessor count given twice", "\"count\": 3, \"type\": \"SCALAR\"", "\"count\": 3, \"count\": 6, \"type\": \"SCALAR\"", "accessors[2].count is given 2 times");
	refuses("an accessor's view given twice", "\"bufferView\": 2,", "\"bufferView\": 2, \"bufferView\": 0,", "accessors[2].bufferView is given 2 times");
	refuses("a primitive's indices given twice", "\"indices\": 2, \"material\"", "\"indices\": 2, \"indices\": 0, \"material\"", "primitives[0].indices is given 2 times");
	refuses("a buffer's length given twice", "{ \"byteLength\": 84 }", "{ \"byteLength\": 84, \"byteLength\": 4 }", "buffers[0].byteLength is given 2 times");
	// The keys the reader tolerates and ignores are checked as well, in the objects that tolerate them.
	refuses("an asset's generator given twice", "\"generator\": \"darg test fixture\"", "\"generator\": \"darg test fixture\", \"generator\": \"another\"", "asset.generator is given 2 times");
	refuses("the root's extras given twice", "\"extras\": { \"thing\": \"fixture\" }", "\"extras\": {}, \"extras\": { \"thing\": \"fixture\" }", "nodes[0].extras is given 2 times");
	refuses("a material's name given twice", "\"name\": \"glass\",", "\"name\": \"glass\", \"name\": \"other\",", "materials[0].name is given 2 times");
	refuses("a node off the body's path", "\"translation\": [0, 1, 0]", "\"translation\": [0, 1, 0], \"translation\": [0, 2, 0]", "nodes[2].translation is given 2 times");
	refuses("a top-level key given twice", "\"scene\": 0,", "\"scene\": 0, \"scene\": 1,", "scene is given 2 times");
}

// --- the container ----------------------------------------------------------------------------------------------

fn void a_broken_container_is_refused() @test
{
	@pool()
	{
		char[] valid = container(fixtures::triangle_text(), fixture_buffer());
		char[] magic = mem::talloc_array(char, valid.len);
		magic[..] = valid[..];
		magic[0] = 'x';
		refuses_bytes("a file that is not glTF", magic, BODY, "magic");
		char[] version = mem::talloc_array(char, valid.len);
		version[..] = valid[..];
		version[4] = 1;
		refuses_bytes("container version 1", version, BODY, "container version 1");
		refuses_bytes("an empty file", valid[:0], BODY, "the header is cut short");
		refuses_bytes("a header cut short", valid[:11], BODY, "the header is cut short");
		refuses_bytes("a length the header does not give", valid[:valid.len - 1], BODY, "the header gives a length");
		List{char} longer;
		longer.tinit();
		foreach (b : valid) longer.push(b);
		longer.push(0);
		refuses_bytes("a file longer than its header says", longer.array_view(), BODY, "the header gives a length");

		// A header that gives the length of what is there, with the file cut after the JSON chunk, then inside it.
		usz json_end = 20 + load_length(valid, 12);
		char[] no_bin = mem::talloc_array(char, (sz)json_end);
		no_bin[..] = valid[:json_end];
		set_length(no_bin, 8, json_end);
		refuses_bytes("a missing BIN chunk", no_bin, BODY, "the BIN chunk is missing");
		char[] cut = mem::talloc_array(char, 30);
		cut[..] = valid[:30];
		set_length(cut, 8, 30);
		refuses_bytes("a JSON chunk that runs past the file", cut, BODY, "the JSON chunk runs past the end of the file");
		char[] wrong = mem::talloc_array(char, valid.len);
		wrong[..] = valid[..];
		wrong[16] = 'B';
		refuses_bytes("a chunk of another kind in the JSON's place", wrong, BODY, "the JSON chunk is missing: another chunk is in its place");
		// Something after the BIN chunk, which the header counts.
		List{char} trailing;
		trailing.tinit();
		foreach (b : valid) trailing.push(b);
		for (int k = 0; k < 4; k++) trailing.push(0);
		set_length(trailing.array_view(), 8, valid.len + 4);
		refuses_bytes("bytes after the BIN chunk", trailing.array_view(), BODY, "more after the BIN chunk");
	};
}

fn usz load_length(char[] bytes, usz at) => (usz)bytes[at] | (usz)bytes[at + 1] << 8 | (usz)bytes[at + 2] << 16 | (usz)bytes[at + 3] << 24;

fn void set_length(char[] bytes, usz at, usz value)
{
	for (usz k = 0; k < 4; k++) bytes[at + k] = (char)(value >> (8 * k));
}

fn void a_broken_json_chunk_is_refused() @test
{
	@pool()
	{
		String json = fixtures::triangle_text();
		refuses_bytes("JSON that is cut short", container(json[:60], fixture_buffer()), BODY, "triangle.glb: json:");
		refuses_bytes("a document that is not an object", container("[1]", fixture_buffer()), BODY, "the document must be an object");
		refuses("a document with no asset", "\"asset\": { \"version\": \"2.0\", \"generator\": \"darg test fixture\" },", "", "asset is missing");
	};
}
