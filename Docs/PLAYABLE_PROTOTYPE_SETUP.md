# EC ACTION — O3DE prototype integration

The repository contains gameplay scripts and Android project metadata. It is **not yet a verified playable build**: O3DE Editor must load a real level with serialized component configurations, the mobile UI must be authored and wired, and Android assets must be processed by a registered engine.

## Engine and Android prerequisites

1. Install a compatible O3DE engine release and register it with O3DE Project Manager/CLI.
2. Register this repository as an existing project and resolve every Gem dependency. The current Gem list is a starting point, not proof that every Gem name exists in every engine release.
3. Enable Android in the engine Asset Processor platform configuration and process project assets for Android.
4. Generate/export the Android Gradle project with O3DE's Android export workflow, then build and install the APK.

Official references:
- Android platform: https://www.docs.o3de.org/docs/user-guide/platforms/android/
- Android project export: https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- Level authoring: https://www.docs.o3de.org/docs/learning-guide/tutorials/environments/create-a-level/
- Prefab JSON format: https://docs.o3de.org/docs/engine-dev/architecture/prefabs/

## Level and entities to author in Editor

Create `Levels/EC_ACTION_TestArena.prefab` through O3DE Editor (File → New Level). Save it in the project's `Levels` folder. Do not hand-author component serialization by guessing UUIDs; O3DE's Editor writes version-correct component data.

Build a 40 m × 40 m test arena with:
- Ground mesh and static PhysX collider.
- Cover walls, shipping containers and simple building shells with static colliders.
- Player root at (0, 0, 1): PhysX Character Controller, Input component, Lua Script component.
- Child camera at about 1.6 m eye height, Camera component; assign it to `ECPlayerController.CameraEntity`.
- Enemy spawn points and enemy prefabs with Transform, PhysX collider, `ECEnemyHealth.lua`, and `ECEnemyAI.lua`.
- Wave manager with `ECWaveDirector.lua`; connect its spawn-wave notification to a prefab spawner.
- Session manager with `ECGameSession.lua`; player with `ECPlayerHealth.lua`.

## Gameplay script contracts

### Player
Attach `ECPlayerController.lua` to the player. Input event names:
`MoveForward`, `MoveBackward`, `MoveLeft`, `MoveRight`, `LookUp`, `LookDown`, `LookLeft`, `LookRight`, `Jump`.
The character controller's grounded-state API still needs verification against the selected engine build; the current jump handler is not yet floor-gated.

### Weapon
Attach `ECWeaponController.lua` and map `Fire`, `Aim`, `Reload`. It tracks fire cadence, ammo, aim and reload. It does not yet spawn a projectile, perform a raycast, or apply damage. Those require a weapon entity and a version-verified O3DE raycast/projectile integration.

### Enemies and waves
Attach `ECEnemyHealth.lua` and `ECEnemyAI.lua` to enemy prefabs. Set each AI's `TargetEntity` to the player. AI pursues and emits `EC_ACTION_PLAYER_DAMAGED` in attack range. Add a small receiver component/listener that calls `ECPlayerHealth:ApplyDamage(amount)` on that notification.
Attach `ECWaveDirector.lua` to the wave manager. It emits `EC_ACTION_SPAWN_WAVE` with the wave number. A prefab spawner must instantiate the configured enemy count and call `OnEnemyDefeated` for each death.

### Android touch controls
Attach `ECMobileControls.lua` to a UI bridge entity and set `PlayerEntity`. The O3DE UI layer must send these notifications to the bridge entity:
- `EC_TOUCH_MOVE`: Vector2 in normalized -1..1 range.
- `EC_TOUCH_LOOK`: Vector2 pointer delta.
- `EC_TOUCH_FIRE_DOWN` / `EC_TOUCH_FIRE_UP`
- `EC_TOUCH_AIM_DOWN` / `EC_TOUCH_AIM_UP`
- `EC_TOUCH_RELOAD`, `EC_TOUCH_JUMP`

The touch UI itself still must be created in the Editor. Add a left virtual joystick, right drag-to-look region, and Fire/Aim/Reload/Jump buttons. Persist button position, size, opacity and look sensitivity in settings before calling customization complete.

## Remaining before an installable game

- Author and validate the level and prefabs in O3DE Editor.
- Wire player damage notifications and enemy death → wave director.
- Implement weapon raycast/projectile, hit reactions, muzzle flash, sound and reload animation.
- Create touch UI and settings screen; connect the touch bridge to the player controller's input values.
- Add HUD, pause/restart, audio and save data.
- Process Android assets, export Gradle, build APK, then install and launch-test on a physical Android device.

CI validates metadata and Lua syntax only. It does not compile O3DE, open a level, validate component buses, or generate an APK.
