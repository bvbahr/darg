// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reading content from disk, which the simulation's modules may not do: they take text, and this hands it to them.
module darg::app::files;

import std::io::file;

faultdef UNREADABLE;

// The whole file at `path`, in the temporary allocator, so the caller reads it inside its `@pool`.
fn String? read(String path)
{
	char[]? bytes = file::load_temp(path);
	if (catch bytes) return UNREADABLE~;
	return (String)bytes;
}
