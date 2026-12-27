# EC ACTION — Android FPS (O3DE)

EC ACTION is being developed as a native 3D first-person survival game using **Open 3D Engine (O3DE)**. It does not use Unity or Unreal Engine.

## Current foundation
- O3DE project descriptor: `project.json`
- Script-only project mode for an initial low-friction foundation; this avoids pretending a C++ game Gem is already implemented.
- Android package ID: `com.ecaudio.ecaction`
- Android orientation: **landscape**
- Repository validation workflow: `.github/workflows/project-check.yml`

## Game target
- Android APK
- Offline survival against progressively harder enemy waves
- Configurable dual-stick mobile FPS controls
- Devastated coastal-city setting
- PBR materials, realistic lighting, detailed military characters and weapons

## Honest development status
This commit establishes project metadata and Android orientation. It is **not yet a playable game and does not produce an APK**. The next work is engine registration/toolchain verification, followed by a playable graybox (movement, camera, collision and test arena). Android packaging requires a compatible registered O3DE engine, processed Android assets, Android SDK/NDK, Gradle, CMake and Ninja.

Official references:
- O3DE templates: https://docs.o3de.org/docs/user-guide/build/templates/
- Android export: https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- Android platform support: https://docs.o3de.org/docs/user-guide/platforms/android/
