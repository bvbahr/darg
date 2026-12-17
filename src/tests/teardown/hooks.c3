// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Box3D's allocation hooks for the teardown process: counting what it takes and gives back, and telling a watcher each
// block as it is freed. The hooks are process globals no thread guards and Box3D takes them once, before anything is
// allocated, so every test of this process installs them through `install`, which does it the first time only. The
// binding the simulation may import does not hold them; they are declared here, for these tests alone.
module darg::tests::teardown::hooks;

import darg::physics;

extern fn void set_allocator(AllocFn alloc, FreeFn free) @cname("b3SetAllocator");
extern fn CInt get_byte_count() @cname("b3GetByteCount");

extern fn void* darg_aligned_alloc(usz alignment, usz size) @cname("aligned_alloc");
extern fn void darg_free(void* memory) @cname("free");

// Told of each block as Box3D frees it, before the memory is given back.
alias Watcher = fn void(void* context, void* memory);

int allocations;
int frees;
Watcher watcher;
// Told of each block as Box3D allocates it: an address freed once and handed out again is another block, which a
// watcher of frees by address must not take for the first.
Watcher alloc_watcher;
void* watcher_context;
bool installed;

fn void* counting_alloc(int size, int alignment)
{
	allocations++;
	// aligned_alloc wants a size that is a multiple of the alignment.
	usz alignment_bytes = (usz)alignment;
	usz rounded = ((usz)size + alignment_bytes - 1) / alignment_bytes * alignment_bytes;
	void* memory = darg_aligned_alloc(alignment_bytes, rounded);
	if (alloc_watcher && memory) alloc_watcher(watcher_context, memory);
	return memory;
}

fn void counting_free(void* memory)
{
	if (memory != null)
	{
		frees++;
		if (watcher) watcher(watcher_context, memory);
	}
	darg_free(memory);
}

// Puts the counting hooks in, before Box3D has allocated anything, once for the process.
fn void install()
{
	if (installed) return;
	set_allocator(&counting_alloc, &counting_free);
	installed = true;
}

// Bytes Box3D holds now.
fn CInt bytes_held() => get_byte_count();
