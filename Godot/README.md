# EC ACTION — macOS Intel (Godot)

This is the beginning of the macOS-only Godot port. The original O3DE project remains intact on the `main` branch; this port lives on `macos-godot`.

## Target
- macOS Intel x86_64, Monterey-compatible Godot build.
- Godot 4 Compatibility renderer for older Intel graphics.
- macOS export uses the official Universal 2 template, which includes the Intel x86_64 slice and remains compatible with this iMac.
- Keyboard + mouse FPS controls.
- Coastal-ruins survival arena, hitscan rifle, enemy pursuit/melee attacks, health, ammo/reload and escalating waves.

## Open
1. Install a Godot 4.x macOS Intel build compatible with macOS Monterey from https://godotengine.org/download/archive/.
2. Open Godot Project Manager.
3. Import the `Godot/project.godot` file from this repository.
4. Open the project and press F6/F5 to run.

## Controls
- WASD: move
- Mouse: look / aim
- Left click: fire
- R: reload
- Space: jump
- Shift: sprint
- Esc: release/capture mouse

## Current status
This is an initial playable-systems foundation and procedural greybox arena, not the completed game. The existing O3DE FBX/PBR art is preserved in `Assets/Art` but has not yet been converted/imported into this Godot project. Enemy models/animations, audio, settings menu, save data, final environment art and Mac app export still need implementation and validation on a real Intel Mac. Use low graphics settings on an 8 GB iMac.
