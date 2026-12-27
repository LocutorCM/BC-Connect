# EC ACTION — macOS Intel FPS (Godot)

EC ACTION is being ported to a **macOS-only first-person survival game** using Godot 4. The original O3DE/Android prototype is preserved unchanged on the `main` branch. This branch, `macos-godot`, contains the new Mac direction.

![EC ACTION coastal ruins concept](Assets/Art/EC_ACTION_Coastal_Ruins_Preview.png)

## Target platform
- Intel Mac, with macOS Monterey as the minimum target where supported by the selected Godot release.
- Godot 4 Compatibility renderer for older Intel graphics.
- Keyboard and mouse controls; 16:9 landscape window.
- Offline FPS survival against escalating enemy waves.

## Current Godot port
The Godot project is in [Godot/](Godot/). Open `Godot/project.godot` with a compatible Godot 4 Intel build.

Initial systems in this branch:
- Procedural coastal-ruins greybox arena.
- First-person movement, mouse look, sprint and jump.
- Hitscan rifle, magazine, reserve ammunition and reload.
- Enemy pursuit and close-range attacks.
- Player health, wave progression and basic HUD.
- macOS Intel export preset and GitHub Actions build workflow.

## Controls
- WASD: move
- Mouse: look / aim
- Left click: fire
- R: reload
- Space: jump
- Shift: sprint
- Esc: release/capture mouse

## Important status
This is an **early playable-systems foundation**, not a finished or runtime-verified game. The current arena and characters are procedural greybox shapes. Existing O3DE FBX/PBR assets are preserved under `Assets/Art` but have not yet been converted and integrated into Godot. Detailed enemy/player models and animations, sound, settings, save system, polished level art, balancing and Mac app testing remain to be done. A successful Mac app export has not yet been verified.

The intended build is an Intel `.app` for the user's late-2015 iMac. The Compatibility renderer and conservative settings are chosen to reduce GPU load; actual performance must be measured on the target Mac.

## Open the project
1. Install a Godot 4.x Intel macOS build compatible with Monterey from the [Godot download archive](https://godotengine.org/download/archive/).
2. Open Godot Project Manager and import `Godot/project.godot`.
3. Open the project and press F6/F5 to run.

See [Godot/README.md](Godot/README.md) for details.
