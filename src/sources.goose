// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Where the pinned vehicle sources are on this machine. `mise run vehicle-sources` fetches what
// toolchain/vehicle-sources.json pins into DARG_CACHE, each file under the digest it was verified
// against, so a path built from the pin can only hold the pinned bytes.

namespace sources;

import content;
import exception;
import json;
import os;

let PINS_PATH = "toolchain/vehicle-sources.json";
let CACHE_VARIABLE = "DARG_CACHE";
let DIGEST_LENGTH = 64;
let COMMIT_LENGTH = 40;
let MAX_PACKS = 16;
// The folder of DARG_CACHE that the fetch keeps entries in, by digest.
let ENTRIES = "/by-sha256/";

type Digest = u8[..64];

// A pack of the skelly-assets release and the digest of its archive.
struct Pack { name: u8[..64], digest: Digest }

root struct Sources {
    cache:         u8[>..]   = [],
    skelly_commit: u8[..40]  = "",
    vehicles:      Digest    = "", // skelly's vehicles.json
    manifest:      Digest    = "", // the release's manifest.json
    packs:         Pack[>..] = [],
}

// Reads the pins and finds the cache from the environment. Throws naming what is missing.
fn locate(s: Sources&) {
    var cache: u8[>..] = [];
    guard env(CACHE_VARIABLE, cache) && cache.len > 0 else {
        exception::throw(str(CACHE_VARIABLE, " is not set: run through mise, which sets it"));
    }
    var text: u8[>..] = [];
    guard read_file(PINS_PATH, text) else { exception::throw(str("cannot read ", PINS_PATH)); }
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { exception::throw(str(PINS_PATH, ": ", err)); }

    s.cache.append(cache);
    let skelly .= content::object(root, "", "skelly");
    s.skelly_commit.append(hex(content::member(skelly, "skelly.", "commit"), "skelly.commit", COMMIT_LENGTH));
    s.vehicles.append(hex(content::member(content::object(skelly, "skelly.", "vehicles"), "skelly.vehicles.", "sha256"),
                          "skelly.vehicles.sha256", DIGEST_LENGTH));
    let assets .= content::object(root, "", "skelly_assets");
    s.manifest.append(hex(content::member(assets, "skelly_assets.", "manifest"), "skelly_assets.manifest", DIGEST_LENGTH));
    json::each(content::object(assets, "skelly_assets.", "packs")) { pack =>
        guard s.packs.len < MAX_PACKS && pack.key.len <= 64 else {
            exception::throw(str(PINS_PATH, ": skelly_assets.packs.", pack.key, " is past what darg reads"));
        }
        var p = Pack { name: "", digest: "" };
        p.name.append(pack.key);
        p.digest.append(hex(pack, str("skelly_assets.packs.", pack.key), DIGEST_LENGTH));
        s.packs.push(p);
    };
}

// skelly's vehicles.json at the pinned commit.
fn vehicles_path(s: Sources&) -> u8[] { str(s.cache, ENTRIES, s.vehicles, "/vehicles.json") }

// The release's manifest.json.
fn manifest_path(s: Sources&) -> u8[] { str(s.cache, ENTRIES, s.manifest, "/manifest.json") }

// The directory a pinned pack is extracted to. Throws for a pack the pins do not name.
fn pack_dir(s: Sources&, pack: const u8[:]) -> u8[] {
    for p in s.packs {
        if p.name == pack { return str(s.cache, ENTRIES, p.digest, "/", pack); }
    }
    exception::throw(str("pack ", pack, " is not pinned in ", PINS_PATH));
}

// A pin's value: `length` lower-case hex digits.
fn hex(node: json::Node&, scope: const u8[:], length: i64) -> const u8[:] {
    let value, ok = json::as_string(node);
    var digits = ok && value.len == length;
    if digits {
        for c in value { digits = digits && ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')); }
    }
    guard digits else { exception::throw(str(PINS_PATH, ": ", scope, " must be ", length, " lower-case hex digits")); }
    return value;
}
