#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "box3d/collision.h"
#include "box3d/math_functions.h"

static b3Quat quat_z(float a) {
    return (b3Quat){ { 0.0f, 0.0f, sinf(0.5f * a) }, cosf(0.5f * a) };
}

static float min_sep(const b3LocalManifold* m) {
    if (m->pointCount == 0) return 1e9f;
    float s = m->points[0].separation;
    for (int i = 1; i < m->pointCount; ++i) {
        if (m->points[i].separation < s) s = m->points[i].separation;
    }
    return s;
}

static b3HullData* make_chamfered_slab(void) {
    // Convex 2-facet top slab:
    //   F0 (flat):   x in [-1.0, 0.0], y = +0.20 (normal (0, 1, 0))
    //   F1 (sloped): x in [0.0, 1.0], y drops from +0.20 at x=0 to +0.15 at x=1.0
    //   bottom:      x in [-1.0, 1.0], y = -0.20
    //   z in [-1.0, 1.0]
    b3Vec3 pts[10] = {
        { -1.0f, -0.20f, -1.0f },
        {  1.0f, -0.20f, -1.0f },
        {  1.0f, -0.20f,  1.0f },
        { -1.0f, -0.20f,  1.0f },
        { -1.0f,  0.20f, -1.0f },
        {  0.0f,  0.20f, -1.0f },
        {  0.0f,  0.20f,  1.0f },
        { -1.0f,  0.20f,  1.0f },
        {  1.0f,  0.15f, -1.0f },
        {  1.0f,  0.15f,  1.0f },
    };
    return b3CreateHull(pts, 10, 16);
}

static void test_repro(int swap_ab) {
    b3HullData* slab = make_chamfered_slab();
    b3BoxHull boxB = b3MakeBoxHull(0.5f, 0.2f, 0.5f); // bottom face at y_local = -0.2

    const b3HullData* hullA = swap_ab ? &boxB.base : slab;
    const b3HullData* hullB = swap_ab ? slab : &boxB.base;

    // Step 0: box rests on F0 tilted +1 deg (bottom-left corner touches F0 at y = 0.199,
    // bottom-right corner slightly above F0). Slab's F0 has sep = -0.001, boxB's bottom face has
    // deeper separation against slab's -x corner, so SAT picks slab's F0!
    float a0 = 1.0f * (3.14159265f / 180.0f);
    b3Quat q0 = quat_z(a0);
    b3Vec3 bl0 = b3RotateVector(q0, (b3Vec3){ -0.5f, -0.2f, 0.0f });
    b3Transform tf0 = { { -0.80f - bl0.x, 0.199f - bl0.y, 0.0f }, q0 };

    // Step 1: box tilts -10 deg about Z and shifts so its bottom face crosses F0's +x edge (x = 0)
    // at y = 0.198 (only 1 mm deeper than primed sep -0.001!), while x < 0 is above F0 (clipped to [-0.02, 0])
    // and its right half (x in [0, 0.96]) sinks ~160 mm below F1 inside the slab!
    float a1 = -10.0f * (3.14159265f / 180.0f);
    b3Quat q1 = quat_z(a1);
    // Put bottom-left corner (-0.5, -0.2) at (-0.02, 0.198 - (-0.02)*tan(a1)) so at x=0, bottom face is at y=0.198:
    b3Vec3 bl1 = b3RotateVector(q1, (b3Vec3){ -0.5f, -0.2f, 0.0f });
    float y_at_bl = 0.198f - (0.02f) * tanf(a1); // ~0.2015
    b3Transform tf1 = { { -0.02f - bl1.x, y_at_bl - bl1.y, 0.0f }, q1 };

    if (swap_ab) {
        tf0 = b3InvertTransform(tf0);
        tf1 = b3InvertTransform(tf1);
    }

    b3LocalManifoldPoint p0[4], pc[4], pf[4];
    b3SATCache cache = { 0 };
    b3LocalManifold m0 = { .points = p0 };
    b3CollideHulls(&m0, 4, hullA, hullB, tf0, &cache);

    b3LocalManifold m_cached = { .points = pc };
    b3SATCache cache_after = cache;
    b3CollideHulls(&m_cached, 4, hullA, hullB, tf1, &cache_after);

    b3LocalManifold m_fresh = { .points = pf };
    b3SATCache fresh_cache = { 0 };
    b3CollideHulls(&m_fresh, 4, hullA, hullB, tf1, &fresh_cache);

    printf("REPRO (%s): primed type=%d sep=%.4f | cached hit=%d pts=%d min_sep=%.4f (type=%d) | fresh pts=%d min_sep=%.4f (type=%d)\n",
           swap_ab ? "B/A (faceAxisB)" : "A/B (faceAxisA)",
           cache.type, cache.separation,
           cache_after.hit, m_cached.pointCount, min_sep(&m_cached), cache_after.type,
           m_fresh.pointCount, min_sep(&m_fresh), fresh_cache.type);

    b3DestroyHull(slab);
}

static void test_resting(void) {
    b3BoxHull a = b3MakeBoxHull(1.0f, 0.5f, 1.0f);
    b3BoxHull b = b3MakeBoxHull(0.5f, 0.5f, 0.5f);
    b3SATCache cache = { 0 };
    int hits = 0, losses = 0, mismatches = 0;
    int steps = 100;
    for (int i = 0; i < steps; ++i) {
        float jitter_y = -0.001f + 0.0005f * sinf((float)i * 0.3f);
        float jitter_x = 0.002f * cosf((float)i * 0.2f);
        b3Quat q = quat_z(0.002f * sinf((float)i * 0.17f));
        b3Transform tf = { { jitter_x, 1.0f + jitter_y, 0.0f }, q };

        b3LocalManifoldPoint pc[4], pf[4];
        b3LocalManifold mc = { .points = pc }, mf = { .points = pf };
        b3SATCache fc = { 0 };
        b3CollideHulls(&mc, 4, &a.base, &b.base, tf, &cache);
        b3CollideHulls(&mf, 4, &a.base, &b.base, tf, &fc);
        if (i > 0 && cache.hit) hits++;
        if (mc.pointCount == 0) losses++;
        if (fabsf(min_sep(&mc) - min_sep(&mf)) > 1e-4f) mismatches++;
    }
    printf("RESTING (%d steps): cache_hits=%d/%d losses=%d sep_mismatches=%d\n",
           steps, hits, steps - 1, losses, mismatches);
}

static void test_sliding(void) {
    b3BoxHull a = b3MakeBoxHull(5.0f, 0.5f, 1.0f);
    b3BoxHull b = b3MakeBoxHull(0.5f, 0.5f, 0.5f);
    b3SATCache cache = { 0 };
    int hits = 0, losses = 0, mismatches = 0;
    int steps = 100;
    for (int i = 0; i < steps; ++i) {
        float x = -3.0f + 0.06f * (float)i;
        float y = 1.0f - 0.001f + 0.0005f * sinf((float)i * 0.5f);
        b3Transform tf = { { x, y, 0.0f }, b3Quat_identity };

        b3LocalManifoldPoint pc[4], pf[4];
        b3LocalManifold mc = { .points = pc }, mf = { .points = pf };
        b3SATCache fc = { 0 };
        b3CollideHulls(&mc, 4, &a.base, &b.base, tf, &cache);
        b3CollideHulls(&mf, 4, &a.base, &b.base, tf, &fc);
        if (i > 0 && cache.hit) hits++;
        if (mc.pointCount == 0) losses++;
        if (fabsf(min_sep(&mc) - min_sep(&mf)) > 1e-4f) mismatches++;
    }
    printf("SLIDING (%d steps): cache_hits=%d/%d losses=%d sep_mismatches=%d\n",
           steps, hits, steps - 1, losses, mismatches);
}

static void test_clipped_overhang(int swap_ab) {
    // Small box A (x in [-0.5, 0.5], y in [-0.5, 0.5]).
    // Long board B (hx=2.0, hy=0.1, hz=0.4) starts slightly tilted +0.5 deg on A's top face
    // (priming A's top face!), then tilts to -5 deg so its overhanging right end drops ~130 mm
    // below A's top plane (outside A's face) while its contact with A's +x edge stays shallow.
    b3BoxHull a = b3MakeBoxHull(0.5f, 0.5f, 0.5f);
    b3BoxHull b = b3MakeBoxHull(2.0f, 0.1f, 0.4f);
    const b3HullData* hullA = swap_ab ? &b.base : &a.base;
    const b3HullData* hullB = swap_ab ? &a.base : &b.base;
    b3SATCache cache = { 0 };
    int hits = 0, losses = 0, mismatches = 0, normal_mismatches = 0;
    int steps = 100;
    for (int i = 0; i < steps; ++i) {
        float deg = (i == 0) ? 0.5f : ((i < 20) ? (-0.25f * (float)i) : -5.0f);
        float angle = deg * (3.14159265f / 180.0f);
        b3Quat q = quat_z(angle);
        float x = 0.5f + 0.002f * (float)i;
        float y = 0.5f + 0.1f * cosf(angle) - (0.5f - x) * sinf(angle) - 0.001f;
        b3Transform tf = { { x, y, 0.0f }, q };
        if (swap_ab) tf = b3InvertTransform(tf);

        b3LocalManifoldPoint pc[4], pf[4];
        b3LocalManifold mc = { .points = pc }, mf = { .points = pf };
        b3SATCache fc = { 0 };
        b3CollideHulls(&mc, 4, hullA, hullB, tf, &cache);
        b3CollideHulls(&mf, 4, hullA, hullB, tf, &fc);
        if (i > 0 && cache.hit) hits++;
        if (mc.pointCount == 0) losses++;
        if (fabsf(min_sep(&mc) - min_sep(&mf)) > 1e-4f) mismatches++;
        if (mc.pointCount > 0 && mf.pointCount > 0 && b3Dot(mc.normal, mf.normal) < 0.9999f) normal_mismatches++;
    }
    printf("CLIPPED_OVERHANG (%s, %d steps): cache_hits=%d/%d losses=%d sep_mismatches=%d normal_mismatches=%d final_type=%d\n",
           swap_ab ? "B/A" : "A/B", steps, hits, steps - 1, losses, mismatches, normal_mismatches, cache.type);
}

int main(void) {
    test_repro(0);
    test_repro(1);
    test_resting();
    test_sliding();
    test_clipped_overhang(0);
    test_clipped_overhang(1);
    return 0;
}
