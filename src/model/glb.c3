// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A reader for the binary glTF that skelly's exporter writes, and for nothing more: exactly a JSON chunk and a BIN
// chunk, one buffer in the BIN chunk, one body node on the scene's root whose mesh is flat-shaded triangles of float
// positions and normals with 32-bit indices, and materials of a base colour. Anything outside that subset is refused
// with a message naming the key, so a release that starts to use a feature is seen at load and not drawn wrong.
//
// A model is read into its own frame: the body node's translation and rotation are applied, as the exporter turns
// every body a quarter turn about y and its sidecar's boxes are in the turned frame. A far-side part is the same model
// placed with a reflection, so the reader holds one copy and the draw reflects it (src/view); it never reads a twin.
//
// The reader sits beside the simulation and not in it: the simulation needs no mesh, as physics works from the
// sidecar's boxes (D-F3G7J4PTL2L7V7IN).
module darg::model::glb;

import darg::sim::content;
import darg::sim::frame;
import std::math;

// The container's fixed numbers (glTF 2.0, "GLB File Format Specification").
const uint MAGIC = 0x46546C67; // "glTF"
const uint VERSION = 2;
const uint CHUNK_JSON = 0x4E4F534A; // "JSON"
const uint CHUNK_BIN = 0x004E4942; // "BIN\0"
const usz HEADER_BYTES = 12;
const usz CHUNK_HEADER_BYTES = 8;
// The container pads the BIN chunk to four bytes, so the chunk runs at most this far past the buffer it holds.
const usz MAX_PADDING = 3;
// Both chunks' lengths are multiples of this, the JSON padded with spaces and the BIN with zeros.
const usz CHUNK_ALIGNMENT = 4;

// glTF's codes for what the subset holds.
const ulong MODE_TRIANGLES = 4;
const ulong COMPONENT_FLOAT = 5126;
const ulong COMPONENT_UNSIGNED_INT = 5125;
// Both components are four bytes, and an accessor lies on a multiple of its component's size.
const usz COMPONENT_BYTES = 4;
const usz POSITION_BYTES = 3 * COMPONENT_BYTES;

// A count or an index is narrowed to 32 bits, and an offset or a length to the width of a size.
const ulong MAX_COUNT = uint::max;
const ulong MAX_OFFSET = (ulong)usz::max;

// The most a rotation's length may stray from 1 and still be read as a rotation and not a scale.
const float UNIT_TOLERANCE = 0.001f;
// The least cosine between a corner's normal and its triangle's: the exporter writes the face normal itself, so this
// only leaves room for f32 rounding of the smallest triangles' cross products.
const float FLAT_AGREEMENT = 0.999f;

// What glTF draws a primitive that names no material with.
const Material DEFAULT_MATERIAL = { .colour = { 1.0f, 1.0f, 1.0f, 1.0f }, .blend = false };

// One corner of the mesh, in the model's frame.
struct Vertex
{
	frame::Vec3 position;
	frame::Vec3 normal;
}

// A surface's base colour, linear RGB with its opacity last, and whether it is drawn see-through.
struct Material
{
	float[<4>] colour;
	bool blend;
}

// Triangles of a model: three indices to each, each wound counterclockwise seen from the side its corners' normals
// point to.
struct Primitive
{
	Vertex[] vertices;
	uint[] indices;
	Material material;
}

struct Model
{
	Primitive[] primitives;
}

// Returns what `load` allocated.
fn void Model.free(&self, Allocator allocator)
{
	foreach (&primitive : self.primitives)
	{
		alloc::free(allocator, primitive.vertices.ptr);
		alloc::free(allocator, primitive.indices.ptr);
	}
	alloc::free(allocator, self.primitives.ptr);
	*self = { };
}

// Reads the model in `bytes`, whose body is the root's child named `body_node` (the sidecar's `parts.body.node`), into
// `model`. False, with the reason in `refusal` naming what is refused, leaves `model` as it was and allocates nothing
// that stays: the model is read aside and only copied into `allocator`, whole, once it has been read. `document` names
// the file in the messages.
fn bool load(Allocator allocator, char[] bytes, String body_node, String document, Model* model, content::Refusal* refusal)
{
	content::Reader reader = { .document = document, .refusal = refusal };
	refusal.len = 0;
	@pool()
	{
		Model? staged = stage(&reader, bytes, body_node);
		if (catch staged) return false;
		*model = staged.copy(allocator);
	};
	return true;
}

fn Model Model.copy(&self, Allocator allocator)
{
	Primitive[] primitives = alloc::new_array(allocator, Primitive, self.primitives.len);
	foreach (i, primitive : self.primitives)
	{
		primitives[i] = {
			.vertices = alloc::clone_slice(allocator, primitive.vertices),
			.indices = alloc::clone_slice(allocator, primitive.indices),
			.material = primitive.material,
		};
	}
	return { .primitives = primitives };
}

fn Model? stage(content::Reader* reader, char[] bytes, String body_node)
{
	if (body_node.len == 0) return reader.refuse("the body node's name is empty, which names no node")~;
	Chunks chunks = split(reader, bytes)!;
	content::Node* root = reader.parse((String)bytes[chunks.json_at:chunks.json_len])!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	content::Node* asset = reader.object(root, "", "asset")!;
	// An exporter adds its own keys to the asset (generator, copyright), which are tolerated and not read.
	reader.unique_keys(asset, "asset.")!;
	content::Node* version = reader.member(asset, "asset.", "version")!;
	if (text_of(version) != "2.0") return reader.refuse("asset.version must be \"2.0\"")~;
	Gltf gltf = { .reader = reader, .root = root };
	char[] chunk = bytes[chunks.bin_at:chunks.bin_len];
	gltf.bin = chunk[:gltf.buffer_length(chunk)!];
	return gltf.body_model(body_node);
}

const String[] KEYS = {
	"asset",
	"extensionsUsed",
	"extensions",
	"extras",
	"scene",
	"scenes",
	"nodes",
	"meshes",
	"materials",
	"accessors",
	"bufferViews",
	"buffers",
};

// --- the container ----------------------------------------------------------------------------------------------

// Where the JSON and BIN chunks' data lie in the file, and how long each is.
struct Chunks
{
	usz json_at;
	usz json_len;
	usz bin_at;
	usz bin_len;
}

// A little-endian u32 at `at`, which must lie inside `bytes`: it is checked by subtraction, so that no offset is added
// to before it is known to fit.
fn uint? read_u32(content::Reader* reader, char[] bytes, usz at, String what)
{
	if (bytes.len < 4 || at > bytes.len - 4) return reader.refuse("%s is cut short", what)~;
	return load_u32(bytes, at);
}

// The u32 at `at`, whose four bytes the caller has shown to be inside `bytes`.
fn uint load_u32(char[] bytes, usz at)
{
	return (uint)bytes[at] | (uint)bytes[at + 1] << 8 | (uint)bytes[at + 2] << 16 | (uint)bytes[at + 3] << 24;
}

fn Chunks? split(content::Reader* reader, char[] bytes)
{
	if (read_u32(reader, bytes, 0, "the header")! != MAGIC) return reader.refuse("not a binary glTF: the magic is not \"glTF\"")~;
	uint version = read_u32(reader, bytes, 4, "the header")!;
	if (version != VERSION) return reader.refuse("container version %d, not 2", version)~;
	uint length = read_u32(reader, bytes, 8, "the header")!;
	if (length != bytes.len) return reader.refuse("the header gives a length of %d bytes, but the file has %d", length, bytes.len)~;
	Chunks chunks;
	chunks.json_at = chunk(reader, bytes, HEADER_BYTES, CHUNK_JSON, "JSON", &chunks.json_len)!;
	chunks.bin_at = chunk(reader, bytes, chunks.json_at + chunks.json_len, CHUNK_BIN, "BIN", &chunks.bin_len)!;
	if (chunks.bin_at + chunks.bin_len != bytes.len) return reader.refuse("there is more after the BIN chunk")~;
	return chunks;
}

// Where the data of the chunk of `kind` whose header is at `at` starts; its length goes to `length`.
fn usz? chunk(content::Reader* reader, char[] bytes, usz at, uint kind, String name, usz* length)
{
	if (bytes.len < CHUNK_HEADER_BYTES || at > bytes.len - CHUNK_HEADER_BYTES) return reader.refuse("the %s chunk is missing", name)~;
	if (load_u32(bytes, at + 4) != kind) return reader.refuse("the %s chunk is missing: another chunk is in its place", name)~;
	usz data = at + CHUNK_HEADER_BYTES;
	usz declared = load_u32(bytes, at);
	if (declared > bytes.len - data) return reader.refuse("the %s chunk runs past the end of the file", name)~;
	if (declared % CHUNK_ALIGNMENT != 0) return reader.refuse("the %s chunk's length %d is not a multiple of %d", name, declared, CHUNK_ALIGNMENT)~;
	*length = declared;
	return data;
}

// --- the document -----------------------------------------------------------------------------------------------

// A glTF document being read, and its buffer.
struct Gltf
{
	content::Reader* reader;
	content::Node* root;
	char[] bin;
}

// The one buffer, which is the BIN chunk: its length, at most the padding past the chunk's data.
fn usz? Gltf.buffer_length(&self, char[] chunk)
{
	usz bin_len = chunk.len;
	content::Node* buffers = self.items(self.root, "", "buffers")!;
	if (length_of(buffers) != 1) return self.reader.refuse("buffers must hold exactly one buffer, the BIN chunk")~;
	String scope = "buffers[0].";
	content::Node* buffer = self.object_at(buffers, "buffers", 0)!;
	self.reader.only_keys(buffer, scope, { "byteLength", "name", "extras" })!;
	usz length = (usz)self.reader.unsigned(buffer, scope, "byteLength", MAX_OFFSET)!;
	if (length > bin_len) return self.reader.refuse("%sbyteLength is %d, beyond the BIN chunk's %d bytes", scope, length, bin_len)~;
	if (bin_len - length > MAX_PADDING) return self.reader.refuse("%sbyteLength is %d, but the BIN chunk holds %d bytes: more than padding", scope, length, bin_len)~;
	for (usz i = length; i < bin_len; i++)
	{
		if (chunk[i] != 0) return self.reader.refuse("the BIN chunk's byte %d, past the buffer, is padding and must be zero", i)~;
	}
	return length;
}

// The array at `key`, which glTF requires to hold at least one element.
fn content::Node*? Gltf.items(&self, content::Node* parent, String scope, String key)
{
	content::Node* node = self.reader.member(parent, scope, key)!;
	if (length_of(node) == 0) return self.reader.refuse("%s%s must be a non-empty array", scope, key)~;
	return node;
}

// The object that is element `i` of `array`, which `scope` names.
fn content::Node*? Gltf.object_at(&self, content::Node* array, String scope, usz i)
{
	if (i >= length_of(array)) return self.reader.refuse("%s[%d] does not exist", scope, i)~;
	content::Node* node = array.items[(sz)i];
	if (node.kind != content::Kind.OBJECT) return self.reader.refuse("%s[%d] must be an object", scope, i)~;
	return node;
}

// A reference to the element of an array of `count`: a whole number below it.
fn usz? Gltf.reference(&self, content::Node* node, String name, usz count)
{
	usz index = (usz)self.reader.unsigned_of(node, "", name, MAX_COUNT)!;
	if (index >= count) return self.reader.refuse("%s is %d, but there are %d", name, index, count)~;
	return index;
}

// The array at `key` of `parent`, which holds at least one reference, each to an element of an array of `count`.
fn usz[]? Gltf.references(&self, content::Node* parent, String scope, String key, usz count)
{
	content::Node* node = self.items(parent, scope, key)!;
	usz[] references = mem::talloc_array(usz, (sz)length_of(node));
	foreach (i, item : node.items) references[i] = self.reference(item, string::tformat("%s%s[%d]", scope, key, i), count)!;
	return references;
}

// A node's text, or "" for a node that is not one.
fn String text_of(content::Node* node) => node && node.kind == content::Kind.TEXT ? node.text : "";

// An array's length, or 0 for a node that is not one.
fn usz length_of(content::Node* node) => node.kind == content::Kind.ARRAY ? (usz)node.items.len() : 0;

// --- the scene --------------------------------------------------------------------------------------------------

// The body node's mesh, read in the frame its node puts it in. The scene has one root, whose child named `body_name`
// is the body: the root is no one's child and the body is the root's alone, and neither moves anything, as an
// ancestor's transform would carry the mesh off the sidecar's boxes.
fn Model? Gltf.body_model(&self, String body_name)
{
	content::Node* nodes = self.items(self.root, "", "nodes")!;
	usz count = length_of(nodes);
	usz[] parents = self.parent_counts(nodes)!;

	usz root_index = self.scene_root(count)!;
	String root_scope = string::tformat("nodes[%d].", root_index);
	content::Node* root = nodes.items[(sz)root_index];
	self.reader.only_keys(root, root_scope, { "name", "children", "extras" })!;
	if (parents[root_index] != 0) return self.reader.refuse("nodes[%d] is a child of another node, so it moves the body", root_index)~;

	usz body_index = self.find_body(nodes, self.references(root, root_scope, "children", count)!, root_scope, body_name)!;
	if (parents[body_index] != 1) return self.reader.refuse("nodes[%d] is a child of another node besides the root", body_index)~;

	String body_scope = string::tformat("nodes[%d].", body_index);
	content::Node* body = nodes.items[(sz)body_index];
	self.reader.only_keys(body, body_scope, { "name", "children", "mesh", "translation", "rotation", "extras" })!;
	if (self.reader.optional(body, "children"))
	{
		foreach (child : self.references(body, body_scope, "children", count)!)
		{
			content::Node* below = nodes.items[(sz)child];
			if (self.reader.optional(below, "mesh") || self.reader.optional(below, "children"))
			{
				return self.reader.refuse("nodes[%d] is below the body node and has a mesh or children of its own", child)~;
			}
		}
	}
	self.only_the_body_has_a_mesh(nodes, body_index, body_name)!;
	Placement placement = self.placement(body, body_scope)!;
	usz mesh = (usz)self.reader.unsigned(body, body_scope, "mesh", MAX_COUNT)!;
	return self.mesh_model(mesh, placement);
}

// How many nodes list each node among their children. Every node is read as an object here, whatever it holds: one the
// body does not depend on may carry any key of glTF's, but one given twice is not read twice.
fn usz[]? Gltf.parent_counts(&self, content::Node* nodes)
{
	usz count = length_of(nodes);
	usz[] parents = mem::temp_array(usz, (sz)count);
	for (usz i = 0; i < count; i++)
	{
		String scope = string::tformat("nodes[%d].", i);
		content::Node* object = self.object_at(nodes, "nodes", i)!;
		self.reader.unique_keys(object, scope)!;
		if (self.reader.optional(object, "children")) foreach (child : self.references(object, scope, "children", count)!) parents[child]++;
	}
	return parents;
}

// The root's one child named `body_name`.
fn usz? Gltf.find_body(&self, content::Node* nodes, usz[] children, String root_scope, String body_name)
{
	usz none = length_of(nodes);
	usz found = none;
	foreach (child : children)
	{
		content::Node* name = self.reader.optional(nodes.items[(sz)child], "name");
		if (!name || name.kind != content::Kind.TEXT || name.text != body_name) continue;
		if (found != none) return self.reader.refuse("%schildren: more than one is named %s", root_scope, body_name)~;
		found = child;
	}
	if (found == none) return self.reader.refuse("%schildren: none is named %s", root_scope, body_name)~;
	return found;
}

// No node but the body carries a mesh, wherever it hangs: the sidecar's boxes describe the body's mesh alone, so a
// second one would be dropped without a word.
fn void? Gltf.only_the_body_has_a_mesh(&self, content::Node* nodes, usz body_index, String body_name)
{
	for (usz i = 0; i < length_of(nodes); i++)
	{
		if (i != body_index && self.reader.optional(nodes.items[(sz)i], "mesh"))
		{
			return self.reader.refuse("nodes[%d].mesh: a mesh on a node that is not the body node %s", i, body_name)~;
		}
	}
}

// The index of the scene's one root node.
fn usz? Gltf.scene_root(&self, usz count)
{
	content::Node* scenes = self.items(self.root, "", "scenes")!;
	usz chosen = 0;
	content::Node* given = self.reader.optional(self.root, "scene");
	if (given) chosen = (usz)self.reader.unsigned_of(given, "", "scene", MAX_COUNT)!;
	String scope = string::tformat("scenes[%d].", chosen);
	content::Node* scene = self.object_at(scenes, "scenes", chosen)!;
	self.reader.only_keys(scene, scope, { "name", "nodes", "extras" })!;
	usz[] roots = self.references(scene, scope, "nodes", count)!;
	if (roots.len != 1) return self.reader.refuse("%snodes must name exactly one root node", scope)~;
	return roots[0];
}

// Where a node puts its mesh: its translation, and its rotation as a unit quaternion (x, y, z, w).
struct Placement
{
	frame::Vec3 translation;
	float[<4>] rotation;
}

fn Placement? Gltf.placement(&self, content::Node* node, String scope)
{
	Placement placement = { .translation = { }, .rotation = { 0.0f, 0.0f, 0.0f, 1.0f } };
	if (self.reader.optional(node, "translation")) placement.translation = self.reader.vector(node, scope, "translation")!;
	if (self.reader.optional(node, "rotation"))
	{
		float[<4>] rotation = self.numbers4(node, scope, "rotation")!;
		float length = rotation.length();
		if (!(math::abs(length - 1.0f) <= UNIT_TOLERANCE)) return self.reader.refuse("%srotation is not a unit quaternion, so it would scale the mesh", scope)~;
		placement.rotation = rotation / length;
	}
	return placement;
}

// An array of exactly four numbers.
fn float[<4>]? Gltf.numbers4(&self, content::Node* parent, String scope, String key)
{
	content::Node* node = self.reader.member(parent, scope, key)!;
	if (length_of(node) != 4) return self.reader.refuse("%s%s must be an array of 4 numbers", scope, key)~;
	float[<4>] result;
	foreach (i, item : node.items)
	{
		if (item.kind != content::Kind.NUMBER) return self.reader.refuse("%s%s must hold numbers", scope, key)~;
		result[i] = self.reader.narrowed(self.reader.held(item, scope, key)!, scope, key)!;
	}
	return result;
}

// `v` turned by the unit quaternion `q`.
fn frame::Vec3 turned(float[<4>] q, frame::Vec3 v)
{
	frame::Vec3 axis = { q[0], q[1], q[2] };
	frame::Vec3 twice = 2.0f * axis.cross(v);
	return v + q[3] * twice + axis.cross(twice);
}

// --- meshes -----------------------------------------------------------------------------------------------------

fn Model? Gltf.mesh_model(&self, usz mesh_index, Placement placement)
{
	String scope = string::tformat("meshes[%d].", mesh_index);
	content::Node* meshes = self.items(self.root, "", "meshes")!;
	if (length_of(meshes) != 1) return self.reader.refuse("meshes must hold exactly one mesh, the body's")~;
	content::Node* mesh = self.object_at(meshes, "meshes", mesh_index)!;
	self.reader.only_keys(mesh, scope, { "name", "primitives", "extras" })!;
	content::Node* primitives = self.items(mesh, scope, "primitives")!;
	Primitive[] result = mem::talloc_array(Primitive, (sz)length_of(primitives));
	foreach (i, item : primitives.items)
	{
		result[i] = self.primitive(item, string::tformat("%sprimitives[%d].", scope, i), placement)!;
	}
	return { .primitives = result };
}

fn Primitive? Gltf.primitive(&self, content::Node* node, String scope, Placement placement)
{
	if (node.kind != content::Kind.OBJECT) return self.reader.refuse("%sprimitive must be an object", scope)~;
	self.reader.only_keys(node, scope, { "attributes", "indices", "material", "mode", "extras" })!;
	content::Node* mode = self.reader.optional(node, "mode");
	if (mode)
	{
		ulong found = self.reader.unsigned_of(mode, scope, "mode", MAX_COUNT)!;
		if (found != MODE_TRIANGLES) return self.reader.refuse("%smode is %d, not triangles (4)", scope, found)~;
	}
	content::Node* attributes = self.reader.object(node, scope, "attributes")!;
	String attributes_scope = string::tformat("%sattributes.", scope);
	self.reader.only_keys(attributes, attributes_scope, { "POSITION", "NORMAL" })!;
	Accessor positions = self.accessor((usz)self.reader.unsigned(attributes, attributes_scope, "POSITION", MAX_COUNT)!, COMPONENT_FLOAT, "VEC3", POSITION_BYTES)!;
	Accessor normals = self.accessor((usz)self.reader.unsigned(attributes, attributes_scope, "NORMAL", MAX_COUNT)!, COMPONENT_FLOAT, "VEC3", POSITION_BYTES)!;
	if (normals.count != positions.count) return self.reader.refuse("%sattributes: %d positions but %d normals", scope, positions.count, normals.count)~;
	Accessor indices = self.accessor((usz)self.reader.unsigned(node, scope, "indices", MAX_COUNT)!, COMPONENT_UNSIGNED_INT, "SCALAR", COMPONENT_BYTES)!;
	if (indices.count % 3 != 0) return self.reader.refuse("%sindices: %d indices are not whole triangles", scope, indices.count)~;

	Vertex[] vertices = mem::talloc_array(Vertex, (sz)positions.count);
	for (usz i = 0; i < vertices.len; i++)
	{
		vertices[i].position = self.vec3(positions, i)!;
		vertices[i].normal = self.vec3(normals, i)!;
	}
	uint[] triangles = mem::talloc_array(uint, (sz)indices.count);
	for (usz i = 0; i < triangles.len; i++)
	{
		triangles[i] = load_u32(self.bin, indices.start + i * COMPONENT_BYTES);
		if (triangles[i] >= vertices.len) return self.reader.refuse("%sindices: index %d at %d is not below the vertex count %d", scope, triangles[i], i, vertices.len)~;
	}
	// What the exporter wrote is judged as written, where the numbers are exact: unit normals shaded flat.
	for (usz i = 0; i < triangles.len; i += 3)
	{
		self.flat(scope, i, vertices[triangles[i]], vertices[triangles[i + 1]], vertices[triangles[i + 2]])!;
	}
	// Then the placement, which can carry finite numbers to infinity or round corners together, and rounds a normal's
	// agreement by an amount that depends on the scale: after it only what the draw needs is required, that every corner
	// is finite, every triangle has area and every normal still faces the way the triangle is wound.
	for (usz i = 0; i < vertices.len; i++)
	{
		vertices[i].position = turned(placement.rotation, vertices[i].position) + placement.translation;
		vertices[i].normal = turned(placement.rotation, vertices[i].normal);
		if (!is_finite3(vertices[i].position) || !is_finite3(vertices[i].normal)) return self.reader.refuse("%sattributes: vertex %d is not finite once placed", scope, i)~;
	}
	for (usz i = 0; i < triangles.len; i += 3)
	{
		self.placed(scope, i, vertices[triangles[i]], vertices[triangles[i + 1]], vertices[triangles[i + 2]])!;
	}

	Material material = DEFAULT_MATERIAL;
	content::Node* chosen = self.reader.optional(node, "material");
	if (chosen) material = self.material((usz)self.reader.unsigned_of(chosen, scope, "material", MAX_COUNT)!)!;
	return { .vertices = vertices, .indices = triangles, .material = material };
}

fn bool is_finite3(frame::Vec3 v) => math::is_finite(v[0]) && math::is_finite(v[1]) && math::is_finite(v[2]);

// The triangle whose indices start at `index` is shaded flat as the exporter writes it: each corner carries the
// triangle's own unit normal, so each corner faces the way the triangle is wound.
fn void? Gltf.flat(&self, String scope, usz index, Vertex a, Vertex b, Vertex c)
{
	frame::Vec3 face = (b.position - a.position).cross(c.position - a.position);
	float area = face.length();
	if (!(area > 0.0f && math::is_finite(area))) return self.reader.refuse("%sthe triangle at index %d has no area", scope, index)~;
	Vertex[3] corners = { a, b, c };
	foreach (k, corner : corners)
	{
		if (!(math::abs(corner.normal.length() - 1.0f) <= UNIT_TOLERANCE))
		{
			return self.reader.refuse("%sthe normal of corner %d of the triangle at index %d is not of unit length", scope, k, index)~;
		}
		float agreement = face.dot(corner.normal) / area;
		if (!(agreement > 0.0f))
		{
			return self.reader.refuse("%sthe triangle at index %d is wound against the normal of its corner %d: inside out", scope, index, k)~;
		}
		if (!(agreement >= FLAT_AGREEMENT))
		{
			return self.reader.refuse("%sthe normal of corner %d of the triangle at index %d leans off the triangle's: it is not shaded flat", scope, k, index)~;
		}
	}
}

// The triangle at `index` once placed still has a finite, positive area and is wound toward each corner's normal.
fn void? Gltf.placed(&self, String scope, usz index, Vertex a, Vertex b, Vertex c)
{
	frame::Vec3 face = (b.position - a.position).cross(c.position - a.position);
	float area = face.length();
	if (!(area > 0.0f && math::is_finite(area))) return self.reader.refuse("%sthe triangle at index %d has no area once placed", scope, index)~;
	Vertex[3] corners = { a, b, c };
	foreach (k, corner : corners)
	{
		if (!(face.dot(corner.normal) > 0.0f))
		{
			return self.reader.refuse("%sthe triangle at index %d is wound against the normal of its corner %d once placed", scope, index, k)~;
		}
	}
}

fn Material? Gltf.material(&self, usz index)
{
	String scope = string::tformat("materials[%d].", index);
	content::Node* materials = self.items(self.root, "", "materials")!;
	content::Node* node = self.object_at(materials, "materials", index)!;
	self.reader.only_keys(node, scope, { "name", "pbrMetallicRoughness", "alphaMode", "doubleSided", "extensions", "extras" })!;
	Material material = DEFAULT_MATERIAL;
	if (self.reader.optional(node, "pbrMetallicRoughness"))
	{
		content::Node* pbr = self.reader.object(node, scope, "pbrMetallicRoughness")!;
		String pbr_scope = string::tformat("%spbrMetallicRoughness.", scope);
		self.reader.only_keys(pbr, pbr_scope, { "baseColorFactor", "metallicFactor", "roughnessFactor" })!;
		if (self.reader.optional(pbr, "baseColorFactor")) material.colour = self.numbers4(pbr, pbr_scope, "baseColorFactor")!;
	}
	if (!(material.colour.min() >= 0.0f && material.colour.max() <= 1.0f))
	{
		return self.reader.refuse("%spbrMetallicRoughness.baseColorFactor must have every channel from 0 to 1", scope)~;
	}
	content::Node* alpha = self.reader.optional(node, "alphaMode");
	if (alpha)
	{
		String mode = text_of(alpha);
		if (mode != "OPAQUE" && mode != "BLEND") return self.reader.refuse("%salphaMode must be OPAQUE or BLEND", scope)~;
		material.blend = mode == "BLEND";
	}
	content::Node* two_sided = self.reader.optional(node, "doubleSided");
	if (two_sided && (two_sided.kind != content::Kind.FLAG || two_sided.text == "true"))
	{
		return self.reader.refuse("%sdoubleSided is true, and only one side is drawn", scope)~;
	}
	return material;
}

// --- accessors --------------------------------------------------------------------------------------------------

// Where accessor `index`'s elements lie in the buffer: `count` elements of `size` bytes from `start`.
struct Accessor
{
	usz index;
	usz start;
	usz count;
	usz size;
}

// Accessor `index`, which must hold `component`s of `type`, `size` bytes each, wholly inside its view, on a multiple of
// its component's size. Each number is held inside what contains it before it is added to or multiplied by anything,
// as an integer that wraps would otherwise let an extreme one pass.
fn Accessor? Gltf.accessor(&self, usz index, ulong component, String type, usz size)
{
	String scope = string::tformat("accessors[%d].", index);
	content::Node* accessors = self.items(self.root, "", "accessors")!;
	content::Node* node = self.object_at(accessors, "accessors", index)!;
	self.reader.only_keys(node, scope, { "bufferView", "byteOffset", "componentType", "count", "type", "min", "max", "name", "extras" })!;
	ulong found = self.reader.unsigned(node, scope, "componentType", MAX_COUNT)!;
	String found_type = text_of(self.reader.member(node, scope, "type")!);
	if (found != component || found_type != type)
	{
		return self.reader.refuse("%sholds %s of component type %d, where %s of %d is read", scope, found_type, found, type, component)~;
	}
	usz count = (usz)self.reader.unsigned(node, scope, "count", MAX_COUNT)!;
	if (count == 0) return self.reader.refuse("%scount is 0, where it must be positive", scope)~;
	usz offset = 0;
	if (self.reader.optional(node, "byteOffset")) offset = (usz)self.reader.unsigned(node, scope, "byteOffset", MAX_OFFSET)!;

	usz view_index = (usz)self.reader.unsigned(node, scope, "bufferView", MAX_COUNT)!;
	String view_scope = string::tformat("bufferViews[%d].", view_index);
	content::Node* views = self.items(self.root, "", "bufferViews")!;
	content::Node* view = self.object_at(views, "bufferViews", view_index)!;
	self.reader.only_keys(view, view_scope, { "buffer", "byteOffset", "byteLength", "target", "name", "extras" })!;
	if (self.reader.unsigned(view, view_scope, "buffer", MAX_COUNT)! != 0) return self.reader.refuse("%sbuffer must be 0, the BIN chunk", view_scope)~;
	usz view_offset = 0;
	if (self.reader.optional(view, "byteOffset")) view_offset = (usz)self.reader.unsigned(view, view_scope, "byteOffset", MAX_OFFSET)!;
	usz view_length = (usz)self.reader.unsigned(view, view_scope, "byteLength", MAX_OFFSET)!;

	usz buffer_length = self.bin.len;
	if (view_offset > buffer_length) return self.reader.refuse("%sbyteOffset %d is outside its buffer's %d bytes", view_scope, view_offset, buffer_length)~;
	if (view_length > buffer_length - view_offset) return self.reader.refuse("%sbyteLength %d runs past the end of its buffer", view_scope, view_length)~;
	if (offset > view_length) return self.reader.refuse("%sbyteOffset %d is outside its buffer view's %d bytes", scope, offset, view_length)~;
	if (count > (view_length - offset) / size) return self.reader.refuse("%scount %d runs past the end of its buffer view", scope, count)~;
	// Each offset on its own as well as their sum: a view's offset must not hide an accessor's, or the reverse.
	if (offset % COMPONENT_BYTES != 0) return self.reader.refuse("%sbyteOffset %d is not a multiple of its component's %d bytes", scope, offset, COMPONENT_BYTES)~;
	usz start = view_offset + offset;
	if (start % COMPONENT_BYTES != 0) return self.reader.refuse("%sbyteOffset puts it at %d, which is not a multiple of its component's %d bytes", scope, start, COMPONENT_BYTES)~;
	return { .index = index, .start = start, .count = count, .size = size };
}

// Element `i` of an accessor of three floats, finite.
fn frame::Vec3? Gltf.vec3(&self, Accessor accessor, usz i)
{
	frame::Vec3 result;
	for (usz k = 0; k < 3; k++)
	{
		float value = bitcast(load_u32(self.bin, accessor.start + i * accessor.size + k * COMPONENT_BYTES), float);
		if (!math::is_finite(value)) return self.reader.refuse("accessors[%d] element %d is not a finite number", accessor.index, i)~;
		result[k] = value;
	}
	return result;
}
