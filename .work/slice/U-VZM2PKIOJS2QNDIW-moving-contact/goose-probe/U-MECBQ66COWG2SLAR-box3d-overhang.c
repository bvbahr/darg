#include <math.h>
#include <stdio.h>
#include "box3d/collision.h"
#include "box3d/math_functions.h"

static b3Quat quat_z(float a) {
    return (b3Quat){ { 0.0f, 0.0f, sinf(0.5f * a) }, cosf(0.5f * a) };
}
static float min_sep(const b3LocalManifold* m) {
    if (m->pointCount == 0) return 1e9f;
    float s = m->points[0].separation;
    for (int i = 1; i < m->pointCount; ++i)
        if (m->points[i].separation < s) s = m->points[i].separation;
    return s;
}

int main(void) {
    // Small box A (x in [-0.5, 0.5], y in [-0.5, 0.5]), long board B (hx=2.0, hy=0.1, hz=0.4).
    // Step 0: B tilted +0.5 deg on A's top face (primes faceAxisA, type=2).
    // Steps 1..99: B tilted -2 deg pivoting on A's +x edge (x=0.5, y=0.499), overhanging +x by 1.5 m
    // so its right end is ~52 mm below A's top plane (in empty air, outside A's face!).
    b3BoxHull a = b3MakeBoxHull(0.5f, 0.5f, 0.5f);
    b3BoxHull b = b3MakeBoxHull(2.0f, 0.1f, 0.4f);
    b3SATCache cache = { 0 };
    int hits = 0, losses = 0, sep_mm = 0, norm_mm = 0;
    for (int i = 0; i < 100; ++i) {
        float deg = (i == 0) ? 0.5f : -2.0f;
        float angle = deg * (3.14159265f / 180.0f);
        b3Quat q = quat_z(angle);
        // Place B so its bottom face passes through (0.5, 0.499) and its center is at x = 1.0 + 0.001*i:
        float x = (i == 0) ? 1.7f : (1.7f + 0.001f * (float)i);
        float y = (i == 0) ? (0.499f + 0.1f / cosf(angle) - (-0.3f - x) * tanf(angle))
                           : (0.499f + 0.1f / cosf(angle) - (0.5f - x) * tanf(angle));
        b3Transform tf = { { x, y, 0.0f }, q };
        b3LocalManifoldPoint pc[4], pf[4];
        b3LocalManifold mc = { .points = pc }, mf = { .points = pf };
        b3SATCache fc = { 0 };
        b3CollideHulls(&mc, 4, &a.base, &b.base, tf, &cache);
        b3CollideHulls(&mf, 4, &a.base, &b.base, tf, &fc);
        if (i == 0) printf("step 0: primed type=%d sep=%.4f\n", cache.type, cache.separation);
        if (i == 1) printf("step 1: cached hit=%d type=%d sep=%.4f n=(%.3f,%.3f) | fresh type=%d sep=%.4f n=(%.3f,%.3f)\n",
                           cache.hit, cache.type, min_sep(&mc), mc.normal.x, mc.normal.y,
                           fc.type, min_sep(&mf), mf.normal.x, mf.normal.y);
        if (i > 0 && cache.hit) hits++;
        if (mc.pointCount == 0) losses++;
        if (fabsf(min_sep(&mc) - min_sep(&mf)) > 1e-4f) sep_mm++;
        if (mc.pointCount > 0 && mf.pointCount > 0 && b3Dot(mc.normal, mf.normal) < 0.9999f) norm_mm++;
    }
    printf("OVERHANG (100 steps): hits=%d/99 losses=%d sep_mismatches=%d normal_mismatches=%d final_type=%d\n",
           hits, losses, sep_mm, norm_mm, cache.type);
    return 0;
}
