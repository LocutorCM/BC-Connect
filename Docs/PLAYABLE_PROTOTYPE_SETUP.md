# EC ACTION — first playable prototype setup

This is the first gameplay implementation layer. The repository is still not a ready-to-install game: an O3DE Editor scene, input-bindings asset, engine registration, processed Android assets and an Android export are still required.

## 1. Engine and project

1. Install/register an O3DE release compatible with the project. Open Project Manager and register this repository as an existing project.
2. Enable the project's listed Gems, including Atom, StartingPointInput and PhysX5. Resolve any Gem name/version mismatch in Project Manager before opening the level.
3. Open the project in O3DE Editor and create a level named `EC_ACTION_TestArena`.

## 2. Test arena

Create a large ground entity (for example a 40 m x 40 m Box Shape) and add a PhysX Static Rigid Body/Collider. Add several static box buildings and cover blocks with PhysX colliders. Use a simple neutral gray material for this first collision test; production PBR art comes later.

## 3. Player entity

Create an entity named `Player` at (0, 0, 1.0). Add:
- Transform (already present on every entity)
- PhysX Character Controller, Capsule, height about 1.8 m, radius about 0.35 m, maximum slope 45 degrees, step height about 0.3 m
- Input component with an input-bindings asset
- Lua Script component using `Assets/Scripts/ECPlayerController.lua`

Create a child entity named `PlayerCamera` at local (0, 0, 1.6), add Camera, and assign that entity to the Lua script's `CameraEntity` property. The character controller owns collision; do not move the player root with TransformBus.

## 4. Input event names

Create these event groups exactly in the input-bindings asset:
- `MoveForward`, `MoveBackward`, `MoveLeft`, `MoveRight`
- `LookUp`, `LookDown`, `LookLeft`, `LookRight`
- `Jump`, `Fire`, `Aim`, `Reload`

For desktop smoke tests map WASD to movement, arrow keys or mouse/gamepad axes to look, Space to Jump, left mouse to Fire, right mouse to Aim, and R to Reload. For Android, map the movement events to a left virtual joystick and look events to right-side touch-drag/virtual joystick controls; map Jump/Fire/Aim/Reload to touch buttons. Keep the game in landscape (already set in Android project settings).

## 5. Weapon input

Add `ECWeaponInput.lua` as a second Lua Script component on the player or weapon entity. Map Fire, Aim and Reload. This script only captures input state and emits a reload notification; it does not yet create bullets, damage enemies, play weapon animations or implement ammunition.

## 6. First test

In Editor, enter Game Mode and verify:
- Player camera is at eye height.
- WASD movement is constrained by the PhysX capsule.
- Look axes rotate the body/camera.
- Jump and gravity are tuned against the floor.

If a bus or reflected method is unavailable in the selected engine build, inspect the Script Canvas/Lua Behavior Context for that version and adjust the script to its exact reflected name. Do not treat a successful project metadata check as proof that this scene runs.

## Current limitations

This prototype layer does not yet include a completed level prefab, mobile touch UI widgets, weapon firing/hit detection, enemies, wave spawning, menus, audio, production art or an APK. The next milestone is a validated Editor scene, followed by weapon/enemy gameplay and then Android export/install testing.
