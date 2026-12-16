#!/bin/sh
# Builds Box3D at the pinned submodule revision and runs the binding's proof test.
#
#   box3d.sh build    Box3D's static library, linked at physics/lib/libbox3d.a
#   box3d.sh check    pomar fmt --check and pomar check --deny-warnings on the binding
#   box3d.sh test     build, then `pomar test` on the binding, headless
#
# Run from anywhere; the pomar commands run from the repo top, which is where the binding's
# #library path (physics/lib/libbox3d.a) is resolved.
# POMAR names the compiler; OUT is where builds, caches and temporary files go.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
top=$(dirname "$here")
OUT="${OUT:-/scratch/$USER/darg/U-EYDT2WWLGYPPFMZW}"
POMAR="${POMAR:-pomar}"
export TMPDIR="$OUT/tmp"
export XDG_CACHE_HOME="$OUT/cache"   # pomar's compiled C objects
mkdir -p "$TMPDIR" "$XDG_CACHE_HOME" "$OUT/box3d" "$here/lib"

build() {
	[ -f "$here/box3d/CMakeLists.txt" ] || git -C "$top" submodule update --init physics/box3d
	cmake -S "$here" -B "$OUT/box3d" -DCMAKE_BUILD_TYPE=Release >"$OUT/box3d/configure.log" 2>&1
	cmake --build "$OUT/box3d" --target box3d --parallel >"$OUT/box3d/build.log" 2>&1
	ln -sf "$OUT/box3d/box3d/src/libbox3d.a" "$here/lib/libbox3d.a"
}

case "${1:-}" in
build)
	build
	;;
check)
	cd "$top"
	"$POMAR" fmt --check physics
	"$POMAR" check physics --deny-warnings
	;;
test)
	build
	cd "$top"
	"$POMAR" test physics
	;;
*)
	sed -n '2,10p' "$0" >&2
	exit 2
	;;
esac
