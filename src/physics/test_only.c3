// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Box3D's memory hooks, for the teardown test alone (src/tests/teardown). They are process globals that no thread
// guards, and the byte count covers every allocation Box3D makes in the process, so a test that installs an allocator
// runs in a process of its own and no game code calls these.
module darg::physics;

// Replaces Box3D's allocation functions, for the whole process. Set before Box3D allocates anything, and not again.
extern fn void set_allocator(AllocFn alloc, FreeFn free) @cname("b3SetAllocator");
// The bytes Box3D has allocated and not freed.
extern fn CInt get_byte_count() @cname("b3GetByteCount");
