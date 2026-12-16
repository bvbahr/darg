# Builds Box3D as the Goose line's physics package does: Box3D's own CMake pulled in as a
# subdirectory, single precision, a static library, nothing of its samples, tests or documentation.
# `-ffp-contract=off` comes from Box3D's CMakeLists.txt.
cmake_minimum_required(VERSION 3.22)
project(darg_box3d C)

set(BOX3D_DOUBLE_PRECISION OFF CACHE BOOL "" FORCE)
set(BUILD_SHARED_LIBS OFF)
add_subdirectory(box3d box3d EXCLUDE_FROM_ALL)
