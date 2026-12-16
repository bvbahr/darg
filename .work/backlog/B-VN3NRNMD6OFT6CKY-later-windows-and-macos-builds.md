---
created: 2026-12-16
---

# B-VN3NRNMD6OFT6CKY Later: Windows and macOS builds

## Why
TODO: the need or problem, and who has it.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
- pomar line: out of milestone 1 (D-DZYKDUKDU4SMWJHG: Linux only). pomar cross-builds with zig cc (linux-arm64, macos-x64/arm64, windows-x64), but that is no evidence the libraries exist for a target. vendor/sdl3 declares one `#library("SDL3")` for every OS; vendor/gl declares GL and dl on Linux, GLESv3 on Android and the OpenGL framework on macOS, and nothing for Windows. The open part is SDL3, GL and Box3D per OS, and a CI job per OS.
