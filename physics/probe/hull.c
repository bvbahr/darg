// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Test-only C, compiled into the test target: where C's own accessor finds a hull's points, so
// src/tests/physics_hull_tests.c3 can hold the C3 accessor (src/physics/hull.c3) to it. Not an adapter: the game's
// binary links none of it.
#include "box3d/box3d.h"

const void* darg_c_hull_points( const b3HullData* hull )
{
	return b3GetHullPoints( hull );
}
