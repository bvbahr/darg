#!/bin/sh
# Builds Box3D at the pinned submodule revision and runs the binding's proof test.
#
#   box3d.sh build    Box3D's static library, linked at physics/lib/libbox3d.a
#   box3d.sh check    pomar fmt --check and pomar check --deny-warnings on the binding
#   box3d.sh test     build, then `pomar test` on the binding, headless
#
# Run from anywhere; the pomar commands run from the repo top, which is where the binding's
# #library path (physics/lib/libbox3d.a) is resolved.
# Needs git, cmake and a C and a C++ compiler (Box3D's CMakeLists declares both languages; the library is C).
# POMAR names the compiler; OUT is where builds, caches and temporary files go, made absolute.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
top=$(dirname "$here")
POMAR="${POMAR:-pomar}"
OUT="${OUT:-/scratch/$USER/darg/U-EYDT2WWLGYPPFMZW}"
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
# CMake caches the absolute source directory, so each checkout gets its own build directory.
build_dir="$OUT/box3d-$(printf %s "$top" | cksum | cut -d' ' -f1)"
export TMPDIR="$OUT/tmp"
export XDG_CACHE_HOME="$OUT/cache"   # pomar's compiled C objects
mkdir -p "$TMPDIR" "$XDG_CACHE_HOME" "$build_dir" "$here/lib"

# Prints the end of a log and stops.
fail() {
	echo "box3d.sh: $1; the end of $2:" >&2
	tail -n 40 "$2" >&2
	exit 1
}

# The source must be the revision this checkout pins, whatever is already in the folder.
ensure_pinned_source() {
	pinned=$(git -C "$top" ls-files --stage physics/box3d | cut -d' ' -f2)
	[ -n "$pinned" ] || { echo "box3d.sh: physics/box3d is not a submodule of this checkout" >&2; exit 1; }
	[ -f "$here/box3d/CMakeLists.txt" ] || git -C "$top" submodule update --init physics/box3d
	have=$(git -C "$here/box3d" rev-parse HEAD)
	if [ "$have" != "$pinned" ]; then
		echo "box3d.sh: physics/box3d is at $have but this checkout pins $pinned; run: git submodule update --init physics/box3d" >&2
		exit 1
	fi
}

build() {
	ensure_pinned_source
	log="$build_dir/configure.log"
	cmake -S "$here" -B "$build_dir" -DCMAKE_BUILD_TYPE=Release >"$log" 2>&1 || fail "cmake could not configure" "$log"
	log="$build_dir/build.log"
	cmake --build "$build_dir" --target box3d --parallel >"$log" 2>&1 || fail "cmake could not build Box3D" "$log"
	archive="$build_dir/box3d/src/libbox3d.a"
	[ -f "$archive" ] || fail "the build left no $archive" "$log"
	ln -sfn "$archive" "$here/lib/libbox3d.a"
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
	sed -n '2,11p' "$0" >&2
	exit 2
	;;
esac
