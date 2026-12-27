# EC ACTION — Android FPS (O3DE)

EC ACTION is being developed as a native 3D first-person survival game using **Open 3D Engine (O3DE)**. It does not use Unity or Unreal Engine.

## Current foundation
- O3DE project descriptor: `project.json`
- Script-only Lua/Script Canvas project foundation
- Android package ID: `com.ecaudio.ecaction`
- Android orientation: **landscape**
- Android SDK / Java / NDK / CMake / Ninja readiness workflow
- Initial Lua FPS controller and weapon-input scaffold in `Assets/Scripts`

## Game target
- Android APK
- Offline survival against progressively harder enemy waves
- Configurable dual-stick mobile FPS controls
- Devastated coastal-city setting
- PBR materials, realistic lighting, detailed military characters and weapons

## Development status — prototype code, not yet playable
The Android toolchain readiness workflow passes, and the repository now contains initial Lua gameplay scripts plus an Editor setup guide. However, there is not yet a committed O3DE level/prefab, verified mobile touch UI, complete weapon/enemy/wave gameplay, or APK. Follow `Docs/PLAYABLE_PROTOTYPE_SETUP.md` to assemble and validate the first Editor scene.

Android packaging still requires a compatible registered O3DE engine, processed Android assets, project export configuration, and a successful install/launch test on a physical device.

Official references:
- O3DE templates: https://docs.o3de.org/docs/user-guide/build/templates/
- Android export: https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- Android platform support: https://docs.o3de.org/docs/user-guide/platforms/android/
- Player input: https://www.docs.o3de.org/docs/user-guide/interactivity/input/using-player-input/
- PhysX character controller: https://docs.o3de.org/docs/user-guide/components/reference/physx/character-controller/
