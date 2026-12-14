# Core-FCEUX

Static [FCEUX](https://fceux.com) engine for Apple platforms, built for
[Provenance](https://provenance-emu.com), the multi-system emulator for
iPhone, iPad and Apple TV
([App Store](https://apps.apple.com/us/app/provenance-app/id1596862805),
[source](https://github.com/Provenance-Emu/Provenance)). It plays NES,
Famicom and Famicom Disk System games.

Provenance's Swift and Objective-C++ wrappers live in the Provenance
repository. This repository builds only the emulator engine.

## Use

Add `https://github.com/Provenance-Emu/Core-FCEUX.git` at an exact version and
depend on the `libfceux` product. Headers install under `fceux/`, with the
layout of the engine's `src/` directory, so `#include <fceux/fceu.h>` works.
Compile code that includes them with `HAVE_ASPRINTF`, `PSS_STYLE=1` and
`LSB_FIRST` defined, as the engine was. The module (`libfceux`) is C++ only,
for Objective-C++ and Swift with C++ interoperability. Link `c++` and `z`; the
module map does this for you.

| Platform | Minimum OS | Architectures |
| --- | --- | --- |
| iOS | 17 | arm64 device, arm64 and x86_64 simulator |
| tvOS | 17 | arm64 device, arm64 and x86_64 simulator |
| macOS | 14 | arm64 and x86_64 |
| Mac Catalyst | 17 | arm64 and x86_64 |
| visionOS | 1 | arm64 device and simulator |
| watchOS | 9 | arm64_32 device, arm64 and x86_64 simulator |

The host implements FCEUX's driver callbacks (`FCEUD_*` in `driver.h`) and
defines the globals `dendy`, `pal_emulation`, `swapDuty`, `turbo`,
`closeFinishedMovie`, `eoptions` and `KillFCEUXonFrame`. `smoke/main.mm` has
the full list as inert stubs.

## Layout

- `fceux/`: submodule, Provenance's fork of
  [FCEUX](https://github.com/Provenance-Emu/fceux), pinned in `engine.json`.
- `provenance/PVFCEUDriver.h`: prefix header for the C++ sources. It gives
  `fceu.cpp` the driver declarations that upstream only includes for its
  Windows and Qt drivers.
- `engine.json`: source allowlist, compiler flags, exported headers.
- `smoke/main.mm`: test program. It boots a generated NES program through the
  driver API, checks the picture and sound, and checks that a loaded save
  state replays the same frames.

## Build and release

The build and release tooling is shared by every `Core-*` repository and lives
in [Provenance-Emu/.github](https://github.com/Provenance-Emu/.github/tree/main/scripts/core),
at the commit pinned in `.github/workflows/package.yml`.

1. Update the submodule and `engine.json` together.
2. Merge to `master`. **Package XCFramework** builds every slice, links the
   test program for every architecture, runs it on macOS and again as a SwiftPM
   consumer, then releases that exact ZIP as the next patch version.

A merge that changes only CI, docs or `smoke/` releases nothing. For a minor or
major version, run **Package XCFramework** by hand on `master` with the tag
(`vMAJOR.MINOR.PATCH`); later merges count up from it. The first release,
v0.1.0, needs this once.

The release commit points `Package.swift` at the new archive and carries the
tag. It sits on no branch, so `Package.swift` on `master` keeps naming an older
release; depend on a version tag, not on the branch.

## License

FCEUX is distributed under the GNU GPL version 2 or later; see `fceux/COPYING`,
which also ships inside the XCFramework.
