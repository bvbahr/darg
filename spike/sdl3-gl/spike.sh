#!/bin/sh
# Builds the SDL3 + OpenGL spike with the pinned pomar, and captures it under Xvfb with Mesa.
#
#   spike.sh check               pomar fmt --check and pomar check --deny-warnings
#   spike.sh build               a debug build and the release binary in $OUT/dist
#   spike.sh capture EVIDENCE    runs the release binary headless and writes PNG frames and clip.gif to EVIDENCE
#
# POMAR names the compiler; OUT is where builds, caches, captures and temporary files go.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
OUT="${OUT:-/scratch/$USER/darg/sdl3-gl-spike}"
POMAR="${POMAR:-$OUT/toolchain/pomar-0.1.0-linux-x64/bin/pomar}"
release="$OUT/dist/darg-sdl3-gl-spike"
export TMPDIR="$OUT/tmp"
export XDG_CACHE_HOME="$OUT/cache"   # pomar's compiled C objects, and Mesa's shader cache
mkdir -p "$TMPDIR" "$XDG_CACHE_HOME" "$OUT/build" "$OUT/dist"

case "${1:-}" in
check)
	cd "$here"
	"$POMAR" fmt --check .
	"$POMAR" check . --deny-warnings
	;;
build)
	"$POMAR" build "$here/box.pmr" -o "$OUT/build/box" --time
	"$POMAR" build "$here/box.pmr" -o "$release" --release --time
	;;
capture)
	evidence="${2:?capture needs an evidence folder}"
	frames="$OUT/build/frames"
	rm -rf "$frames"
	mkdir -p "$evidence"
	xvfb-run -a -s "-screen 0 1024x768x24 +extension GLX" \
		"$release" -frames 240 -capture "$frames" -every 4
	python3 -I "$here/frames_to_media.py" "$frames" "$evidence"
	;;
*)
	sed -n '2,9p' "$0" >&2
	exit 2
	;;
esac
