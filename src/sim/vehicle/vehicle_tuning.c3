// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The driving values skelly keeps only in code, one constant for every car, which a drivable body needs
// (content/vehicle_tuning.json). They are darg's until skelly carries them as content; each cites the skelly commit, file
// and symbol it stands in for, so it can be retired the day skelly moves it. The commit must be the one the vehicle sources
// pin, so moving the pin has every stand-in checked again (D-IY3CWO2YAVLHSFOH).
//
// Text goes in and values come out, as for every document of content: the file is read by whoever holds the files.
module darg::sim::vehicle_tuning;

import darg::sim::content;
import std::math;

const String DOCUMENT = "vehicle_tuning";

struct VehicleTuning
{
	float steering_lock; // rad, the centre-line wheel's turn at full lock
	float spring_hz; // each corner's natural frequency on its spring
	float damping_ratio; // of each corner's spring
	float parked_length; // m, the spring's length with the vehicle parked
	float drag_coefficient;
	float air_density; // kg/m3
	float rolling_resistance; // of the load
	float min_load_share; // the least share of the weight the lever rule leaves a wheel
}

const String[] KEYS = { "steering_lock", "spring_hz", "damping_ratio", "parked_length", "drag_coefficient", "air_density", "rolling_resistance", "min_load_share" };
const String[] ENTRY_KEYS = { "value", "skelly" };
const String[] CITATION_KEYS = { "commit", "file", "symbol" };

// Validates `text` as the vehicle tuning document, whose citations must name `skelly_commit`, into `tuning`. False, with the
// reason in `refusal`, if any key is unknown, missing, given twice, cites another commit or is out of range; `tuning` is then
// not to be used.
fn bool load(String text, String skelly_commit, VehicleTuning* tuning, content::Refusal* refusal)
{
	content::Reader reader = { .document = DOCUMENT, .refusal = refusal };
	refusal.len = 0;
	@pool()
	{
		if (catch parse(&reader, text, skelly_commit, tuning)) return false;
	};
	return true;
}

fn void? parse(content::Reader* reader, String text, String commit, VehicleTuning* tuning)
{
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	tuning.steering_lock = reader.between(cited(reader, root, "steering_lock", commit)!, "steering_lock.", "value", 0.0f, (float)(math::PI / 2.0))!;
	tuning.spring_hz = reader.positive(cited(reader, root, "spring_hz", commit)!, "spring_hz.", "value")!;
	tuning.damping_ratio = reader.positive(cited(reader, root, "damping_ratio", commit)!, "damping_ratio.", "value")!;
	tuning.parked_length = reader.positive(cited(reader, root, "parked_length", commit)!, "parked_length.", "value")!;
	tuning.drag_coefficient = reader.non_negative(cited(reader, root, "drag_coefficient", commit)!, "drag_coefficient.", "value")!;
	tuning.air_density = reader.non_negative(cited(reader, root, "air_density", commit)!, "air_density.", "value")!;
	tuning.rolling_resistance = reader.non_negative(cited(reader, root, "rolling_resistance", commit)!, "rolling_resistance.", "value")!;
	tuning.min_load_share = reader.fraction(cited(reader, root, "min_load_share", commit)!, "min_load_share.", "value")!;
}

// The entry `key`: its value, and the skelly commit, file and symbol it stands in for.
fn content::Node*? cited(content::Reader* reader, content::Node* root, String key, String commit)
{
	content::Node* entry = reader.object(root, "", key)!;
	String scope = string::tformat("%s.", key);
	reader.only_keys(entry, scope, ENTRY_KEYS)!;
	content::Node* skelly = reader.object(entry, scope, "skelly")!;
	String citation = string::tformat("%sskelly.", scope);
	reader.only_keys(skelly, citation, CITATION_KEYS)!;
	if (string_of(reader, skelly, citation, "commit")! != commit)
	{
		return reader.refuse("%scommit must be the skelly commit the vehicle sources pin, %s", citation, commit)~;
	}
	if (!is_path(string_of(reader, skelly, citation, "file")!))
	{
		return reader.refuse("%sfile must be a path within skelly's repository, its parts letters, digits, '.', '_' and '-', none of them '.' or '..'", citation)~;
	}
	if (!is_symbol(string_of(reader, skelly, citation, "symbol")!))
	{
		return reader.refuse("%ssymbol must be a name, or names joined by '.', as TypeScript writes them", citation)~;
	}
	return entry;
}

fn String? string_of(content::Reader* reader, content::Node* parent, String scope, String key)
{
	content::Node* node = reader.member(parent, scope, key)!;
	if (node.kind != content::Kind.TEXT) return reader.refuse("%s%s must be a string", scope, key)~;
	return node.text;
}

// A relative path of one or more parts joined by '/'.
fn bool is_path(String path)
{
	usz start = 0;
	for (usz i = 0; i <= path.len; i++)
	{
		if (i == path.len || path[i] == '/')
		{
			String part = path[start:i - start];
			if (part.len == 0 || part == "." || part == "..") return false;
			start = i + 1;
		}
		else if (!(path[i].is_alnum() || path[i] == '.' || path[i] == '_' || path[i] == '-'))
		{
			return false;
		}
	}
	return true;
}

// One or more identifiers joined by '.'.
fn bool is_symbol(String symbol)
{
	usz start = 0;
	for (usz i = 0; i <= symbol.len; i++)
	{
		if (i == symbol.len || symbol[i] == '.')
		{
			if (i == start) return false;
			start = i + 1;
		}
		else if (!(symbol[i].is_alnum() || symbol[i] == '_' || symbol[i] == '$') || (i == start && symbol[i].is_digit()))
		{
			return false;
		}
	}
	return true;
}
