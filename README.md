# EC ACTION — O3DE Android FPS

EC ACTION is being rebuilt from a clean repository as a native 3D first-person survival game using **Open 3D Engine (O3DE)**. Unity and Unreal Engine are not used.

## Target
- Primary platform: Android (APK)
- Orientation: landscape
- Game mode: offline survival against progressively harder enemy waves
- Input: configurable dual-stick mobile controls inspired by modern mobile FPS layouts
- Visual direction: devastated coastal city, physically based materials, realistic lighting, military props and detailed weapon presentation

## Repository layout
- `project.json`: O3DE project descriptor
- `Gem/`: project-specific O3DE game code and components
- `Assets/`: game assets and level content
- `.github/workflows/`: repository validation and Android build preparation

## Development status
This is the clean O3DE project foundation. It is **not yet a playable game and no APK is claimed**. O3DE Android packaging requires a compatible O3DE engine installation, Android SDK/NDK, Gradle, CMake/Ninja, and Android-processed assets. The official Android export flow is documented at https://www.docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/.

The first milestone is to establish a reproducible project and toolchain before adding the FPS controller, weapons, enemy AI, wave director, map and HUD. Large engine builds should run in CI rather than on low-memory development machines.

## Engine
O3DE is open source under Apache-2.0 OR MIT. See https://github.com/o3de/o3de.
