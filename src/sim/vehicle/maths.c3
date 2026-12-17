// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The vector arithmetic the wheel seam, the car and the scenarios' harness share: the binding's vectors and quaternions are
// plain structs, so the arithmetic goes through C3's vectors and back.
module darg::sim::maths;

import darg::physics;

fn float[<3>] vector(Vec3 v) => { v.x, v.y, v.z };

fn Vec3 plain(float[<3>] v) => { v.x, v.y, v.z };

fn float dot(float[<3>] a, float[<3>] b) => (a * b).sum();

fn float[<3>] cross(float[<3>] a, float[<3>] b) => { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x };

const Quat NO_TURN = { { 0.0f, 0.0f, 0.0f }, 1.0f };

// The turn `first` followed by the turn `then`, as one quaternion (the Hamilton product `then * first`).
fn Quat compose(Quat then, Quat first)
{
	float[<3>] a = vector(then.v);
	float[<3>] b = vector(first.v);
	return { plain(then.s * b + first.s * a + cross(a, b)), then.s * first.s - dot(a, b) };
}

// A vector turned by a unit quaternion: v + s t + u x t, with t = 2 u x v and u the quaternion's vector part.
fn float[<3>] rotate(Quat q, float[<3>] v)
{
	float[<3>] u = vector(q.v);
	float[<3>] t = 2.0f * cross(u, v);
	return v + q.s * t + cross(u, t);
}
