// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How much of a frame a subject changes from the background alone, and how much it could: the check that a showroom's
// frame shows its vehicle. The share changed is counted from two frames of the same view, one with the subject and one
// without; the share it could change is the projection of the subject's bounds, worked out from the subject list and the
// camera and owing nothing to the pixels it judges. A frame passes when its share is at least the floor and no more than
// the projection, so a vehicle missing its parts falls under the first, and something besides the vehicle changing (the
// ground or the sky drawn differently) rises over the second. Pure, so it is tested without a window.
module darg::view::coverage;

import darg::sim::frame;
import std::math;

// A channel of a pixel has changed when it differs by more than this, in 8-bit steps: a pixel the subject only shades
// faintly is not counted.
const int CHANNEL_TOLERANCE = 2;
// The least share of the frame the vehicle must change from the background at the showroom's start view, as the Goose
// line fixed it: half of the 0.12 it measured there at 640x360 counting any difference. A share is a fraction of the
// frame, so the frame's size moves it only at the vehicle's edges; half leaves room for that and for this renderer's
// differences, while a vehicle missing most of its parts falls well under it (the Goose line saw 0.004 with its fittings
// dropped).
const float FLOOR_SHARE = 0.06f;
const int BYTES_PER_PIXEL = 4;

// The share of pixels of `drawn` that differ from `background` by more than the tolerance in a channel, both RGBA bytes of
// the same size. Alpha is not compared: the frame's is not drawn into.
fn float changed_share(char[] drawn, char[] background)
{
	assert(drawn.len == background.len && drawn.len % BYTES_PER_PIXEL == 0, "the frames differ in size");
	usz changed;
	for (usz at = 0; at < drawn.len; at += BYTES_PER_PIXEL)
	{
		bool differs;
		for (usz channel = 0; channel < 3; channel++) differs = differs || math::abs((int)drawn[at + channel] - (int)background[at + channel]) > CHANNEL_TOLERANCE;
		if (differs) changed++;
	}
	return (float)changed / (float)(drawn.len / BYTES_PER_PIXEL);
}

// The share of a `width` by `height` frame that lies within the rectangle `points` project to through `view_projection`,
// a pixel's margin on each side so that a corner's rounding cannot lose an edge. A point at or behind the eye has no place
// on the screen, so what could be anywhere is the whole frame; no points, nothing. Counted without any pixel.
fn float projected_share(Matrix4f view_projection, frame::Vec3[] points, int width, int height)
{
	if (points.len == 0) return 0.0f;
	float left = float::max;
	float right = -float::max;
	float top = float::max;
	float bottom = -float::max;
	foreach (point : points)
	{
		float[<4>] clip = view_projection * (float[<4>]) { point.x, point.y, point.z, 1.0f };
		if (!(clip.w > 0.0f)) return 1.0f;
		float x = (clip.x / clip.w * 0.5f + 0.5f) * (float)width;
		float y = (1.0f - (clip.y / clip.w * 0.5f + 0.5f)) * (float)height;
		left = math::min(left, x);
		right = math::max(right, x);
		top = math::min(top, y);
		bottom = math::max(bottom, y);
	}
	left = math::max(math::floor(left) - 1.0f, 0.0f);
	top = math::max(math::floor(top) - 1.0f, 0.0f);
	right = math::min(math::ceil(right) + 1.0f, (float)width);
	bottom = math::min(math::ceil(bottom) + 1.0f, (float)height);
	if (right <= left || bottom <= top) return 0.0f;
	return (right - left) * (bottom - top) / ((float)width * (float)height);
}

// Whether a frame that changed `changed` of the background, of which its subject could change `projected`, shows the
// subject: enough of it, and nothing but it.
fn bool shows_subject(float changed, float projected) => changed >= FLOOR_SHARE && changed <= projected;
