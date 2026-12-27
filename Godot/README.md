# EC ACTION — macOS Intel (Godot)

This is the macOS-only Godot port. The original O3DE branch `main` is untouched; development is on `macos-godot`.

## Target hardware
- macOS Monterey or newer, Intel x86_64.
- Godot 4.3 Compatibility renderer (OpenGL), designed for older Intel graphics and an 8 GB iMac.
- 1280×720 / 60 FPS cap; lower graphics settings are recommended on this hardware.

## External 3D assets
The macOS CI build downloads and validates two CC0 game assets before Godot imports the project:
- Standard Assault Rifle from the 3DAssets.dev Mega Weapon Pack: 37,936 triangles, eight PBR materials, and four reload/charging animations. CC0 1.0.
- Special Forces Soldier from Mint: 19,148 triangles, embedded textures. CC0 1.0. The freely downloadable base model is static; the AI movement/attack system works, but this character does not yet have a full walk/run skeleton animation.

The earlier procedural weapon and geometric enemy have been removed from the active player/enemy scripts. Asset source and license details are in `assets/external/ASSET_CREDITS.md`. Assets are fetched during the CI build and are included in the exported application.

## Controls
- WASD: move
- Mouse: look
- Left click: fire
- Right mouse button: aim down sights (ADS)
- R: reload
- Space: jump
- Shift: sprint
- Esc: release/capture mouse

## Implemented systems
- First-person player movement and mouse look.
- Imported game-ready rifle model, hitscan damage, ammo, reload timing, muzzle flash, recoil, movement sway and ADS.
- Imported textured tactical soldier mesh with collision, enemy pursuit, melee damage and wave spawning.
- Health/ammo/wave HUD and escalating survival waves.

## Current limitations
This is still an early playable prototype, not a Call of Duty-level finished game. The soldier is currently a static textured mesh, not a fully rigged animated combat character. Hand/arm viewmodel, proper death/reaction animations, enemy ranged combat, spatial audio, richer city assets, configurable settings, save data and extensive gameplay QA remain outstanding. The Compatibility renderer and 8 GB memory limit require conservative lighting, shadows and scene complexity.
