# EC ACTION — macOS Intel (Godot)

This is the beginning of the macOS-only Godot port. The original O3DE project remains intact on the `main` branch; this port lives on `macos-godot`.

## Target
- macOS Intel x86_64, Monterey-compatible Godot build.
- Godot 4 Compatibility renderer for older Intel graphics.
- macOS export uses the official Universal 2 template, which includes the Intel x86_64 slice and remains compatible with this iMac.
- Keyboard + mouse FPS controls.
- Imported coastal-ruins FBX environment with generated static collision, original PBR texture library, imported rifle FBX, and rigged enemy FBX with walk-animation playback when available.
- Hitscan rifle, enemy pursuit/melee attacks, health, ammo/reload and escalating waves.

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
This is an early playable-systems prototype, not the completed game. The O3DE FBX models and PBR texture maps are copied into `Godot/assets/ec_action_art/` and are now referenced by the Godot scene scripts. The environment mesh receives generated static collision at runtime. The soldier FBX is loaded as an enemy model and its walk animation is played when the imported scene exposes an AnimationPlayer. The rifle FBX replaces the placeholder weapon when the import succeeds. These FBX import paths still require runtime visual validation in Godot on an Intel Mac. Audio, configurable settings, save data, polished animations, touch controls and final optimization remain future work. Use low graphics settings on an 8 GB iMac.
