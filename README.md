# EC ACTION — Android FPS (O3DE)

EC ACTION is a native 3D first-person survival game project using **Open 3D Engine (O3DE)**, not Unity or Unreal Engine.

## Target
- Android APK, landscape orientation
- Offline survival against increasingly difficult enemy waves
- Configurable dual-stick mobile FPS controls
- Devastated coastal-city environment
- PBR materials, realistic lighting, detailed military characters and weapons

## Repository foundation
- O3DE project descriptor and Android package metadata
- Lua player controller and weapon state machine
- Enemy health, pursuit/attack AI, player health and session-state scripts
- Wave progression and Android touch-notification bridge
- Android SDK readiness and Lua syntax CI checks

## Current status
This is still a **prototype foundation, not a playable APK**. The O3DE Editor level and serialized prefabs must be authored and validated in a registered engine. The touch UI, prefab spawning, weapon hit detection and Android asset processing/export are not complete. See [Docs/PLAYABLE_PROTOTYPE_SETUP.md](Docs/PLAYABLE_PROTOTYPE_SETUP.md) for exact integration contracts and remaining work.

## Official references
- https://docs.o3de.org/docs/user-guide/build/templates/
- https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- https://docs.o3de.org/docs/user-guide/platforms/android/
