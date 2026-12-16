#!/usr/bin/env bash
# Builds Box3D at the pinned submodule revision and runs the binding's proof test.
#
#   physics/box3d.sh build   Box3D's static library, linked at physics/lib/libbox3d.a
#   physics/box3d.sh test    build, then `tools/pomar test physics`, headless
#
# The static checks of the binding (fmt, check, licences) are in tools/check. Needs git, cmake and a C and a C++
# compiler (Box3D's CMakeLists declares both languages; the library is C). Builds go under DARG_BUILD (tools/env).
set -euo pipefail
shopt -s inherit_errexit

source "$(dirname "${BASH_SOURCE[0]}")/../tools/env"
here=$repo/physics
# CMake caches the absolute source directory, so each checkout gets its own build directory.
build_dir=$DARG_BUILD/box3d-$(printf %s "$repo" | cksum | cut -d' ' -f1)
mkdir -p "$build_dir" "$here/lib"

# Prints the end of a log and stops.
fail() {
    echo "box3d.sh: $1; the end of $2:" >&2
    tail -n 40 "$2" >&2
    exit 1
}

# The source must be the revision this checkout pins, as pinned: whatever is already in the folder, the proof is
# against what CI builds.
ensure_pinned_source() {
    pinned=$(git -C "$repo" ls-files --stage physics/box3d | cut -d' ' -f2)
    [ -n "$pinned" ] || { echo "box3d.sh: physics/box3d is not a submodule of this checkout" >&2; exit 1; }
    [ -f "$here/box3d/CMakeLists.txt" ] || git -C "$repo" submodule update --init physics/box3d
    have=$(git -C "$here/box3d" rev-parse HEAD)
    if [ "$have" != "$pinned" ]; then
        echo "box3d.sh: physics/box3d is at $have but this checkout pins $pinned; run: git submodule update --init physics/box3d" >&2
        exit 1
    fi
    if [ -n "$(git -C "$here/box3d" status --porcelain --untracked-files=no)" ]; then
        echo "box3d.sh: physics/box3d has modified files, and the proof is only of the pinned sources; set them aside with: git -C physics/box3d stash push" >&2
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
test)
    build
    cd "$repo"
    tools/pomar test physics
    ;;
*)
    sed -n '2,6p' "${BASH_SOURCE[0]}" >&2
    exit 2
    ;;
esac
