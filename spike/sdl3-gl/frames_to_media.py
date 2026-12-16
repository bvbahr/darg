"""Turns the spike's captured PPM frames into PNG stills and an animated GIF clip."""
import pathlib
import sys

from PIL import Image

STILLS = 4           # evenly spaced PNG stills
CLIP_FRAME_MS = 66   # the capture keeps every 4th frame of a 60 Hz run, so 15 frames a second plays in real time


def main(frames_dir: str, evidence_dir: str) -> None:
    paths = sorted(pathlib.Path(frames_dir).glob("frame-*.ppm"))
    if not paths:
        sys.exit(f"no frames in {frames_dir}")
    frames = [Image.open(path).convert("RGB") for path in paths]
    out = pathlib.Path(evidence_dir)
    step = max(1, len(frames) // STILLS)
    for path, frame in list(zip(paths, frames))[::step][:STILLS]:
        frame.save(out / f"{path.stem}.png")
    frames[0].save(out / "clip.gif", save_all=True, append_images=frames[1:], duration=CLIP_FRAME_MS, loop=0)
    print(f"{len(frames)} frames, {frames[0].size[0]}x{frames[0].size[1]}, to {out}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
