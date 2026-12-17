// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a reload (src/app/reload.c3) leaves of Box3D's memory: a refused reload gives back every byte its new world took, a
// good one leaves the bytes of one world, and the two worlds that stand together while it swaps are measured, with the time
// of the swap, for the record. A process of its own (`mise run teardown-test`), as the hooks are the process's.
module darg::tests::teardown::reload_teardown_tests;

import darg::app::picture;
import darg::app::reload;
import darg::sim::content;
import darg::tests::content_dir;
import darg::tests::fake_gpu;
import darg::tests::fixtures;
import darg::tests::teardown::hooks;
import std::io;
import std::time;

fn void a_refused_reload_gives_back_the_bytes_of_its_world_and_a_good_one_leaves_one_world() @test
{
	hooks::install();
	CInt nothing = hooks::bytes_held();
	content_dir::Dir dir = content_dir::open("teardown", fixtures::fixture_course_texts());
	defer dir.close();
	fake_gpu::Gpu* gpu = mem::new(fake_gpu::Gpu);
	defer mem::free(gpu);
	picture::Uploader uploader = gpu.uploader();
	String first = dir.write("first.json", "{ \"vehicle\": { \"start\": \"start\" } }");
	content::Refusal refusal;
	reload::Drive drive;
	assert(reload::build(&drive, dir.root, first, &uploader, &refusal), "%s", refusal.message());
	CInt one_world = hooks::bytes_held();
	assert(one_world > nothing, "a world holds no bytes, so this measures nothing");

	// Refused at each stage after the simulation is built: the new world is given back.
	String nowhere = dir.write("nowhere.json", "{ \"vehicle\": { \"start\": \"nowhere\" } }");
	assert(!reload::reload(&drive, dir.root, nowhere, &uploader, &refusal));
	assert(hooks::bytes_held() == one_world, "a start the course lacks left %d bytes held, from %d", hooks::bytes_held(), one_world);
	String good = dir.write("good.json", "{ \"vehicle\": { \"start\": \"start\", \"steering\": { \"hertz\": 4.0 } } }");
	gpu.refuse_the_next(2);
	assert(!reload::reload(&drive, dir.root, good, &uploader, &refusal));
	assert(refusal.message().contains("the GPU refused"), "%s", refusal.message());
	assert(hooks::bytes_held() == one_world, "an upload refused left %d bytes held, from %d", hooks::bytes_held(), one_world);

	// Two worlds side by side, as a reload holds them before the swap.
	reload::Drive beside;
	assert(reload::build(&beside, dir.root, good, &uploader, &refusal), "%s", refusal.message());
	CInt two_worlds = hooks::bytes_held();
	assert(two_worlds > one_world, "a second world took no bytes");
	beside.free(&uploader);
	assert(hooks::bytes_held() == one_world, "a second world given back left %d bytes held, from %d", hooks::bytes_held(), one_world);

	// A good reload: the old world goes once the new one stands, and one world's bytes are held.
	Clock start = clock::now();
	assert(reload::reload(&drive, dir.root, good, &uploader, &refusal), "%s", refusal.message());
	NanoDuration swap = start.to_now();
	assert(hooks::bytes_held() == one_world, "a good reload left %d bytes held, from one world's %d", hooks::bytes_held(), one_world);
	io::eprintfn(
		"reload measured: a world holds %d bytes of Box3D's, two together %d (a peak of %.2fx); the whole reload, read to swapped, took %.1f ms",
		one_world - nothing,
		two_worlds - nothing,
		(double)(two_worlds - nothing) / (double)(one_world - nothing),
		(double)swap / 1.0e6
	);

	drive.free(&uploader);
	assert(hooks::bytes_held() == nothing, "%d bytes are still held, from %d", hooks::bytes_held(), nothing);
	assert(gpu.live == 0, "%d meshes are still on the GPU", gpu.live);
}
