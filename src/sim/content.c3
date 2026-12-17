// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Designer-facing JSON documents (content/), and the checks every value in them goes through. A document is
// refused whole, naming the offending key: there is no default to fall back on, so a mistake is an error at load
// and never a quietly different game. Each document's own module says which keys it has (tuning.c3, look.c3).
//
// The standard library's JSON reader keeps the last of two equal keys and says nothing, so this one keeps every
// member in order and `only_keys` refuses a key given twice. It takes text, never a path: reading the file is the
// app's, so this module stays on the simulation's side of the boundary.
module darg::sim::content;

import std::collections::list;
import std::math;

faultdef REFUSED;

const usz MESSAGE_CAPACITY = 512;
const String ELLIPSIS = "...";
// The longest a name (an id, a vehicle, a part's file) may be, and what `shorten` cuts a key to where it is named in a
// message that has other things to say.
const usz KEY_CAPACITY = 64;
// Nesting deeper than any document here needs; a deeper one is refused instead of overflowing the stack.
const usz MAX_DEPTH = 16;
// The most that an integer may hold and still be a double's exact whole number.
const double MAX_EXACT_INTEGER = 9007199254740992.0;

// What a refusal says, in a buffer of its own so that no allocator outlives it.
struct Refusal
{
	char[MESSAGE_CAPACITY] buffer;
	usz len;
}

fn String Refusal.message(&self) => (String)self.buffer[:self.len];

// Records why the document is refused, and returns the fault that unwinds the reading.
// A message longer than the buffer is cut and ends in "...": `bformat` aborts on a message that does not fit, and a key
// is the document's to make as long as it likes.
fn fault Refusal.refuse(&self, String format, args...)
{
	@pool()
	{
		String text = string::tformat(format, ...args);
		if (text.len <= MESSAGE_CAPACITY)
		{
			self.buffer[:text.len] = text[..];
			self.len = text.len;
		}
		else
		{
			usz kept = MESSAGE_CAPACITY - ELLIPSIS.len;
			// Not in the middle of a character: a byte of the form 10xxxxxx continues the one before it.
			while (kept > 0 && (text[kept] & 0xC0) == 0x80) kept--;
			self.buffer[:kept] = text[:kept];
			self.buffer[kept:ELLIPSIS.len] = ELLIPSIS[..];
			self.len = kept + ELLIPSIS.len;
		}
	};
	return REFUSED;
}

enum Kind
{
	NUMBER,
	TEXT,
	ARRAY,
	OBJECT,
	FLAG,
	NOTHING,
}

struct Member
{
	String key;
	Node* value;
}

// A parsed value. It lives in the temporary allocator, so a document is read inside the caller's `@pool`.
struct Node
{
	Kind kind;
	double number;
	// For a number: false when its text is a number JSON allows but a double cannot hold (1e1000). The grammar is the
	// parser's to refuse, with an offset; the range is a key's, so it is refused where the key is known.
	bool representable;
	// A text's characters, and for a flag "true" or "false".
	String text;
	List{Node*} items;
	List{Member} members;
}

// The value as compact JSON appended to `out`: every member in order, a number as its text was written (so an override's
// figure and the base's each read as their document gave them), a string as it was read, which holds no escape.
fn void Node.write_json(&self, DString* out)
{
	switch (self.kind)
	{
		case NUMBER:  out.append(self.text);
		case TEXT:    out.appendf("\"%s\"", self.text);
		case FLAG:    out.append(self.text);
		case NOTHING: out.append("null");
		case ARRAY:
			out.append_char('[');
			foreach (i, item : self.items)
			{
				if (i > 0) out.append_char(',');
				item.write_json(out);
			}
			out.append_char(']');
		case OBJECT:
			out.append_char('{');
			foreach (i, member : self.members)
			{
				if (i > 0) out.append_char(',');
				out.appendf("\"%s\":", member.key);
				member.value.write_json(out);
			}
			out.append_char('}');
	}
}

// A document being read: its name for the messages, and where a refusal goes.
struct Reader
{
	String document;
	Refusal* refusal;
}

fn fault Reader.refuse(&self, String format, args...)
{
	@pool()
	{
		return self.refusal.refuse("%s: %s", self.document, string::tformat(format, ...args));
	};
}

// Parses `text` as JSON. Strings take no escapes and a number is a double, which is all content holds.
fn Node*? Reader.parse(&self, String text)
{
	Parser parser = { .reader = self, .source = text, .at = 0, .depth = 0 };
	Node* root = parser.value()!;
	parser.skip_space();
	if (parser.at < text.len) return parser.fail("unexpected text after the document")~;
	return root;
}

struct Parser
{
	Reader* reader;
	String source;
	usz at;
	usz depth;
}

fn fault Parser.fail(&self, String what) => self.reader.refuse("json: %s at offset %d", what, self.at);

fn void Parser.skip_space(&self)
{
	while (self.at < self.source.len)
	{
		switch (self.source[self.at])
		{
			case ' ':
			case '\t':
			case '\n':
			case '\r':
				self.at++;
			default:
				return;
		}
	}
}

fn bool Parser.take(&self, char c)
{
	self.skip_space();
	if (self.at < self.source.len && self.source[self.at] == c)
	{
		self.at++;
		return true;
	}
	return false;
}

fn bool Parser.take_word(&self, String word)
{
	if (!self.source[self.at..].starts_with(word)) return false;
	self.at += word.len;
	return true;
}

fn Node*? Parser.value(&self)
{
	self.skip_space();
	if (self.at >= self.source.len) return self.fail("the document ends early")~;
	if (self.depth >= MAX_DEPTH) return self.fail("nesting is too deep")~;
	Node* node = mem::tnew(Node);
	switch (self.source[self.at])
	{
		case '{':
			node.kind = OBJECT;
			node.members.tinit();
			self.at++;
			self.depth++;
			self.object_into(node)!;
			self.depth--;
		case '[':
			node.kind = ARRAY;
			node.items.tinit();
			self.at++;
			self.depth++;
			self.array_into(node)!;
			self.depth--;
		case '"':
			node.kind = TEXT;
			node.text = self.string()!;
		case 't':
			node.kind = FLAG;
			node.text = "true";
			if (!self.take_word("true")) return self.fail("unexpected character")~;
		case 'f':
			node.kind = FLAG;
			node.text = "false";
			if (!self.take_word("false")) return self.fail("unexpected character")~;
		case 'n':
			node.kind = NOTHING;
			if (!self.take_word("null")) return self.fail("unexpected character")~;
		default:
			node.kind = NUMBER;
			self.number_into(node)!;
	}
	return node;
}

fn void? Parser.object_into(&self, Node* node)
{
	if (self.take('}')) return;
	while (true)
	{
		self.skip_space();
		if (self.at >= self.source.len || self.source[self.at] != '"') return self.fail("a key was expected")~;
		String key = self.string()!;
		if (!self.take(':')) return self.fail("':' was expected")~;
		node.members.push({ key, self.value()! });
		if (self.take('}')) return;
		if (!self.take(',')) return self.fail("',' or '}' was expected")~;
	}
}

fn void? Parser.array_into(&self, Node* node)
{
	if (self.take(']')) return;
	while (true)
	{
		node.items.push(self.value()!);
		if (self.take(']')) return;
		if (!self.take(',')) return self.fail("',' or ']' was expected")~;
	}
}

// The characters between the quotes, which may hold no escape.
fn String? Parser.string(&self)
{
	self.at++;
	usz start = self.at;
	while (self.at < self.source.len)
	{
		char c = self.source[self.at];
		if (c == '\\') return self.fail("escape sequences are not supported")~;
		if (c == '"')
		{
			self.at++;
			return self.source[start:self.at - 1 - start];
		}
		if (c < ' ') return self.fail("a control character in a string")~;
		self.at++;
	}
	return self.fail("a string is not closed")~;
}

fn bool Parser.digits(&self)
{
	usz start = self.at;
	while (self.at < self.source.len && self.source[self.at].is_digit()) self.at++;
	return self.at > start;
}

// A number as JSON writes it: no leading plus, no leading zeros, digits on both sides of a point. Its text is kept
// for a message.
fn void? Parser.number_into(&self, Node* node)
{
	usz start = self.at;
	if (self.at < self.source.len && self.source[self.at] == '-') self.at++;
	if (self.at < self.source.len && self.source[self.at] == '0')
	{
		self.at++;
	}
	else if (!self.digits())
	{
		return self.fail("unexpected character")~;
	}
	if (self.at < self.source.len && self.source[self.at] == '.')
	{
		self.at++;
		if (!self.digits()) return self.fail("a number has no digits after its point")~;
	}
	if (self.at < self.source.len && (self.source[self.at] == 'e' || self.source[self.at] == 'E'))
	{
		self.at++;
		if (self.at < self.source.len && (self.source[self.at] == '+' || self.source[self.at] == '-')) self.at++;
		if (!self.digits()) return self.fail("a number has no exponent digits")~;
	}
	node.text = self.source[start:self.at - start];
	double? value = node.text.to_double();
	node.representable = !@catch(value);
	if (node.representable) node.number = value!!;
}

// --- the checks every value goes through ------------------------------------------------------------------------
// `scope` is the dotted path of the object holding `key`, so a message names the key in full.

macro String shorten(String key) => key.len > KEY_CAPACITY ? key[:KEY_CAPACITY] : key;

fn Node*? Reader.member(&self, Node* parent, String scope, String key)
{
	foreach (member : parent.members)
	{
		if (member.key == key) return member.value;
	}
	return self.refuse("%s%s is missing", scope, key)~;
}

// Each key of `object` is one of `allowed`, given once: a lookup finds only the first of two, so the other would be
// ignored however wrong it was.
fn void? Reader.only_keys(&self, Node* object, String scope, String[] allowed)
{
	foreach (member : object.members)
	{
		bool known = false;
		foreach (name : allowed) known = known || name == member.key;
		if (!known) return self.refuse("%s%s is not a known key", scope, member.key)~;
	}
	self.unique_keys(object, scope)!;
}

// No key of `object` is given twice, whatever the key is: for an object that tolerates keys it does not read, which
// `only_keys` cannot be asked of, but whose own keys a lookup must still be able to trust.
fn void? Reader.unique_keys(&self, Node* object, String scope)
{
	foreach (member : object.members)
	{
		usz given = 0;
		foreach (other : object.members) given += other.key == member.key ? 1 : 0;
		if (given > 1) return self.refuse("%s%s is given %d times", scope, member.key, given)~;
	}
}

// Lays the members of `over` onto `base`, both objects, member by member, so that what `over` does not name stays as the
// base has it: an object it names is merged in turn, and any other value (an array too) replaces the base's whole. It
// refuses, naming the key's full path from `scope`, a key the base lacks, a key `over` gives twice, and a value where the
// base holds an object or an object where the base holds a value. What the merged tree holds is then checked by the base's
// own loader, so a bad value is refused as that loader refuses it, and no key is known here.
fn void? Reader.merge(&self, Node* base, Node* over, String scope)
{
	self.unique_keys(over, scope)!;
	foreach (&given : over.members)
	{
		Member* held = null;
		foreach (&member : base.members)
		{
			if (member.key == given.key)
			{
				held = member;
				break;
			}
		}
		// The path in full: the refusal's own buffer bounds what a message holds.
		String path = string::tformat("%s%s", scope, given.key);
		if (!held) return self.refuse("%s is not a key of the base", path)~;
		bool object_given = given.value.kind == OBJECT;
		bool object_held = held.value.kind == OBJECT;
		if (object_given != object_held)
		{
			return self.refuse("%s is %s, where the base holds %s", path, object_given ? "an object" : "a value", object_held ? "an object" : "a value")~;
		}
		if (object_given)
		{
			self.merge(held.value, given.value, string::tformat("%s.", path))!;
		}
		else
		{
			held.value = given.value;
		}
	}
}

// The member `key` of `parent`, or null where it has none: for a key that may be left out.
fn Node* Reader.optional(&self, Node* parent, String key)
{
	foreach (member : parent.members)
	{
		if (member.key == key) return member.value;
	}
	return null;
}

fn Node*? Reader.object(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != OBJECT) return self.refuse("%s%s must be an object", scope, key)~;
	return node;
}

// The document's root, which must be an object.
fn void? Reader.require_object(&self, Node* root)
{
	if (root.kind != OBJECT) return self.refuse("the document must be an object")~;
}

fn long? Reader.integer(&self, Node* parent, String scope, String key)
{
	return self.integer_of(self.member(parent, scope, key)!, scope, key);
}

// The integer a number node holds: whole, and within a double's exact range, so that narrowing it loses nothing.
fn long? Reader.integer_of(&self, Node* node, String scope, String key)
{
	if (node.kind != NUMBER) return self.refuse("%s%s must be an integer", scope, key)~;
	double value = self.held(node, scope, key)!;
	if (value != math::floor(value) || math::abs(value) > MAX_EXACT_INTEGER) return self.refuse("%s%s must be an integer", scope, key)~;
	return (long)value;
}

// An integer from 0 to `max`, the largest the width it is narrowed to holds: whole, exactly representable, not
// negative and not beyond `max`, all before it is narrowed.
fn ulong? Reader.unsigned(&self, Node* parent, String scope, String key, ulong max)
{
	return self.unsigned_of(self.member(parent, scope, key)!, scope, key, max);
}

fn ulong? Reader.unsigned_of(&self, Node* node, String scope, String key, ulong max)
{
	long value = self.integer_of(node, scope, key)!;
	if (value < 0 || (ulong)value > max) return self.refuse("%s%s must be from 0 to %d, got %d", scope, key, max, value)~;
	return (ulong)value;
}

// The double a number node holds, or a refusal naming `key` if its text is beyond what a double holds.
fn double? Reader.held(&self, Node* node, String scope, String key)
{
	if (!node.representable) return self.refuse("%s%s is out of range, got %s", scope, key, shorten(node.text))~;
	return node.number;
}

// A number as the float everything downstream works in. One beyond float's range would become an infinity, which
// passes a check such as "greater than 0" and then poisons the physics or the camera.
fn float? Reader.narrowed(&self, double value, String scope, String key)
{
	float narrow = (float)value;
	if (!math::is_finite(narrow)) return self.refuse("%s%s is out of range, got %g", scope, key, value)~;
	return narrow;
}

fn float? Reader.number(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != NUMBER) return self.refuse("%s%s must be a number", scope, key)~;
	return self.narrowed(self.held(node, scope, key)!, scope, key);
}

fn float? Reader.positive(&self, Node* parent, String scope, String key)
{
	float value = self.number(parent, scope, key)!;
	if (!(value > 0.0f)) return self.refuse("%s%s must be greater than 0, got %g", scope, key, value)~;
	return value;
}

fn float? Reader.non_negative(&self, Node* parent, String scope, String key)
{
	float value = self.number(parent, scope, key)!;
	if (!(value >= 0.0f)) return self.refuse("%s%s must not be negative, got %g", scope, key, value)~;
	return value;
}

// From 0 up to but not including 1.
fn float? Reader.fraction(&self, Node* parent, String scope, String key)
{
	float value = self.number(parent, scope, key)!;
	if (!(value >= 0.0f && value < 1.0f))
	{
		return self.refuse("%s%s must be from 0 up to but not including 1, got %g", scope, key, value)~;
	}
	return value;
}

// A share of something: from 0 to 1, both included.
fn float? Reader.share(&self, Node* parent, String scope, String key)
{
	float value = self.number(parent, scope, key)!;
	if (!(value >= 0.0f && value <= 1.0f)) return self.refuse("%s%s must be from 0 to 1, got %g", scope, key, value)~;
	return value;
}

// A number strictly between `low` and `high`.
fn float? Reader.between(&self, Node* parent, String scope, String key, float low, float high)
{
	float value = self.number(parent, scope, key)!;
	if (!(value > low && value < high))
	{
		return self.refuse("%s%s must be between %g and %g, got %g", scope, key, low, high, value)~;
	}
	return value;
}

// The numbers of an array value, as many as `into` holds. `key` names the value in a message, which is how an element
// of an array, such as `points[3]`, is told apart from the member that holds the array.
fn void? Reader.numbers_of(&self, Node* node, String scope, String key, float[] into)
{
	if (node.kind != ARRAY) return self.refuse("%s%s must be an array of %d numbers", scope, key, into.len)~;
	if ((usz)node.items.len() != into.len) return self.refuse("%s%s must have %d numbers, got %d", scope, key, into.len, node.items.len())~;
	foreach (i, item : node.items)
	{
		if (item.kind != NUMBER) return self.refuse("%s%s must hold numbers", scope, key)~;
		into[i] = self.narrowed(self.held(item, scope, key)!, scope, key)!;
	}
}

// An array value of exactly three numbers.
fn float[<3>]? Reader.vector_of(&self, Node* node, String scope, String key)
{
	float[3] numbers;
	self.numbers_of(node, scope, key, &numbers)!;
	return { numbers[0], numbers[1], numbers[2] };
}

// An array of exactly three numbers.
fn float[<3>]? Reader.vector(&self, Node* parent, String scope, String key)
{
	return self.vector_of(self.member(parent, scope, key)!, scope, key);
}

// Three numbers, each above 0: the half extents of a box.
fn float[<3>]? Reader.positive_vector(&self, Node* parent, String scope, String key)
{
	float[<3>] value = self.vector(parent, scope, key)!;
	if (!(value.min() > 0.0f)) return self.refuse("%s%s must be greater than 0 on every axis", scope, key)~;
	return value;
}

// Whether `parent` has `key`: the one question a key that may be left out asks, never a way to fall back.
fn bool Reader.has(&self, Node* parent, String key)
{
	foreach (member : parent.members)
	{
		if (member.key == key) return true;
	}
	return false;
}

fn bool? Reader.flag(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != FLAG) return self.refuse("%s%s must be true or false", scope, key)~;
	return node.text == "true";
}

// A number from `low` to `high`, both included. The bounds are held against the number as written: narrowed first,
// a value just past a bound would round onto it and pass.
fn float? Reader.within(&self, Node* parent, String scope, String key, double low, double high)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != NUMBER) return self.refuse("%s%s must be a number", scope, key)~;
	double written = self.held(node, scope, key)!;
	if (!(written >= low && written <= high)) return self.refuse("%s%s must be from %g to %g, got %g", scope, key, low, high, written)~;
	return self.narrowed(written, scope, key);
}

// A whole number from `low` to `high`, both included.
fn long? Reader.whole(&self, Node* parent, String scope, String key, long low, long high)
{
	long value = self.integer(parent, scope, key)!;
	if (value < low || value > high) return self.refuse("%s%s must be from %d to %d, got %d", scope, key, low, high, value)~;
	return value;
}

// A text of 1 to `longest` characters, which stays a view of the document.
fn String? Reader.text(&self, Node* parent, String scope, String key, usz longest)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != TEXT || node.text.len == 0 || node.text.len > longest)
	{
		return self.refuse("%s%s must be a text of 1 to %d characters", scope, key, longest)~;
	}
	return node.text;
}

// An array of `least` to `most` elements, for the caller to walk.
fn Node*? Reader.array(&self, Node* parent, String scope, String key, usz least, usz most)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != ARRAY) return self.refuse("%s%s must be an array", scope, key)~;
	if ((usz)node.items.len() < least || (usz)node.items.len() > most)
	{
		return self.refuse("%s%s must have %d to %d elements, got %d", scope, key, least, most, node.items.len())~;
	}
	return node;
}

// A direction: any vector but zero, returned at unit length. It is scaled by its largest component first, so that a
// long vector's length cannot overflow to infinity and normalise to zero.
fn float[<3>]? Reader.direction(&self, Node* parent, String scope, String key)
{
	float[<3>] v = self.vector(parent, scope, key)!;
	float largest = math::max(math::max(math::abs(v.x), math::abs(v.y)), math::abs(v.z));
	if (!(largest > 0.0f)) return self.refuse("%s%s must not be zero", scope, key)~;
	float[<3>] scaled = v / largest;
	return scaled / scaled.length();
}

// An RGB colour, each channel from 0 to 1.
fn float[<3>]? Reader.color(&self, Node* parent, String scope, String key)
{
	float[<3>] c = self.vector(parent, scope, key)!;
	if (!(c.min() >= 0.0f && c.max() <= 1.0f)) return self.refuse("%s%s must have every channel from 0 to 1", scope, key)~;
	return c;
}

// A number as the document gives it, in the double it was parsed to: for a figure that is summed over many terms, where
// narrowing each term to the float the rest of the game works in would round every one of them first.
fn double? Reader.wide(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != NUMBER) return self.refuse("%s%s must be a number", scope, key)~;
	return self.held(node, scope, key)!;
}

// An array of exactly three numbers, each as `wide` reads one.
fn double[<3>]? Reader.wide_vector(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != ARRAY) return self.refuse("%s%s must be an array of 3 numbers", scope, key)~;
	if (node.items.len() != 3) return self.refuse("%s%s must have 3 numbers, got %d", scope, key, node.items.len())~;
	double[<3>] result;
	foreach (i, item : node.items)
	{
		if (item.kind != NUMBER) return self.refuse("%s%s must hold numbers", scope, key)~;
		result[i] = self.held(item, scope, key)!;
	}
	return result;
}

// A text of 1 to KEY_CAPACITY characters.
fn String? Reader.name(&self, Node* parent, String scope, String key)
{
	Node* node = self.member(parent, scope, key)!;
	if (node.kind != TEXT || node.text.len == 0 || node.text.len > KEY_CAPACITY)
	{
		return self.refuse("%s%s must be a text of 1 to %d characters", scope, key, KEY_CAPACITY)~;
	}
	return node.text;
}
