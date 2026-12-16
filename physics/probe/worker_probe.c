// Test-only C for the worker-thread test: a friction callback that wraps the pomar one it is given and watches every call.
// Box3D calls the callback from its workers, so what is counted here is what its threads did: how many calls, how many of them
// returned something other than the product of their two frictions, how many were handed a friction no shape of the test has,
// and how many distinct threads made them. It is not the adapter; the binding calls none of it.
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>

#define PROBE_THREADS_MOST 64
#define PROBE_FRICTIONS_MOST 32

typedef float ( *MixFn )( float, uint64_t, float, uint64_t );

static MixFn probe_inner;
static float probe_frictions[PROBE_FRICTIONS_MOST];
static int probe_friction_count;
static _Atomic uint64_t probe_calls;
static _Atomic uint64_t probe_not_product;
static _Atomic uint64_t probe_strangers;
static _Atomic uintptr_t probe_threads[PROBE_THREADS_MOST];

static int same_bits( float a, float b )
{
	return memcmp( &a, &b, sizeof( float ) ) == 0;
}

static int is_expected( float friction )
{
	for ( int i = 0; i < probe_friction_count; ++i )
	{
		if ( same_bits( probe_frictions[i], friction ) )
		{
			return 1;
		}
	}
	return 0;
}

// Notes the calling thread in the first free slot of the table, or finds it already there.
static void note_thread( void )
{
	uintptr_t self = (uintptr_t)pthread_self();
	for ( int i = 0; i < PROBE_THREADS_MOST; ++i )
	{
		uintptr_t seen = atomic_load( probe_threads + i );
		if ( seen == self )
		{
			return;
		}
		uintptr_t none = 0;
		if ( seen == 0 && atomic_compare_exchange_strong( probe_threads + i, &none, self ) )
		{
			return;
		}
		if ( none == self )
		{
			return;
		}
	}
}

static float probe_mix( float frictionA, uint64_t materialA, float frictionB, uint64_t materialB )
{
	float mixed = probe_inner( frictionA, materialA, frictionB, materialB );
	atomic_fetch_add( &probe_calls, 1 );
	if ( !same_bits( mixed, frictionA * frictionB ) )
	{
		atomic_fetch_add( &probe_not_product, 1 );
	}
	if ( !is_expected( frictionA ) || !is_expected( frictionB ) )
	{
		atomic_fetch_add( &probe_strangers, 1 );
	}
	note_thread();
	return mixed;
}

// Starts a count over: `inner` is the callback to wrap, `frictions` the only values a shape of the test has.
int probe_worker_start( MixFn inner, const float* frictions, int count )
{
	if ( count > PROBE_FRICTIONS_MOST )
	{
		return 0;
	}
	probe_inner = inner;
	memcpy( probe_frictions, frictions, (size_t)count * sizeof( float ) );
	probe_friction_count = count;
	atomic_store( &probe_calls, 0 );
	atomic_store( &probe_not_product, 0 );
	atomic_store( &probe_strangers, 0 );
	for ( int i = 0; i < PROBE_THREADS_MOST; ++i )
	{
		atomic_store( probe_threads + i, 0 );
	}
	return 1;
}

// The callback to give the world.
MixFn probe_worker_callback( void )
{
	return probe_mix;
}

uint64_t probe_worker_calls( void )
{
	return atomic_load( &probe_calls );
}

uint64_t probe_worker_not_product( void )
{
	return atomic_load( &probe_not_product );
}

uint64_t probe_worker_strangers( void )
{
	return atomic_load( &probe_strangers );
}

int probe_worker_thread_count( void )
{
	int count = 0;
	for ( int i = 0; i < PROBE_THREADS_MOST; ++i )
	{
		count += atomic_load( probe_threads + i ) != 0;
	}
	return count;
}
