# EC ACTION — O3DE prototype integration

This repository now contains Lua gameplay modules, but **it is not yet a playable build**. The O3DE Editor scene/prefabs and mobile touch widgets still need to be authored and validated in an installed, registered O3DE engine.

## Engine and Android prerequisites

1. Install a compatible O3DE engine release and register it with the O3DE Project Manager/CLI.
2. Register this repository as an existing project and resolve every Gem dependency in Project Manager. The current Gem list is a starting point, not proof that all Gem names exist in every engine release.
3. Enable Android in the engine's Asset Processor platform configuration and process the project's assets for Android.
4. Generate/export the Android Gradle project using O3DE's `export-project` workflow. SDK readiness alone does not compile the engine or produce an APK.

Official Android export prerequisites: https://www.docs.o3de.org/docs/user-guide/platforms/android/

## First-person test level

Create a level named `EC_ACTION_TestArena` in O3DE Editor:
- Ground plane: 40 m x 40 m, static PhysX collider.
- Greybox cover: walls, containers and simple buildings, each with static colliders.
- Player root at (0, 0, 1): PhysX Character Controller, Input component and Lua Script component.
- Child camera at eye height (about 1.6 m), Camera component.
- Assign the child camera to the controller's `CameraEntity` property.

Attach `Assets/Scripts/ECPlayerController.lua` to the player. Create Input event names exactly:
`MoveForward`, `MoveBackward`, `MoveLeft`, `MoveRight`, `LookUp`, `LookDown`, `LookLeft`, `LookRight`, `Jump`.

O3DE's documented Lua input flow uses InputEventNotificationBus and the OnPressed/OnHeld/OnReleased callbacks: https://www.docs.o3de.org/docs/user-guide/interactivity/input/using-player-input/

## Weapon and survival modules

- Attach `ECWeaponController.lua` to the player/weapon entity and add input events `Fire`, `Aim`, `Reload`. It manages magazine, reserve ammo, fire cadence and reload timing. Projectile spawning, raycast hit detection, damage, sound and animations still require level-side implementation.
- Attach `ECWaveDirector.lua` to a wave-manager entity. It publishes `EC_ACTION_SPAWN_WAVE` with the wave number. A level-side listener must spawn enemy prefabs and call `OnEnemyDefeated` when each enemy dies.
- Attach `ECEnemyHealth.lua` to enemy prefabs. The enemy damage receiver must call `ApplyDamage(amount)`; death effects and wave notification remain level-side integration.

## Input bindings

For an initial desktop test, bind WASD to movement, keyboard/mouse axes to look, Space to Jump, left mouse to Fire, right mouse to Aim and R to Reload.

For Android, the level still needs a real touch HUD: left virtual joystick, right drag-to-look region, and Fire/Aim/Reload/Jump buttons. These controls must write the same named input events. Add configuration for button size, opacity, position and look sensitivity before calling the mobile controls complete.

## Known work remaining before an installable game

- Create and commit the actual O3DE level and player/enemy/weapon prefabs.
- Verify the character controller Lua bus against the selected engine build; validate grounded jumping and camera behavior in Game Mode.
- Implement touch input widgets and persistent control customization.
- Connect weapon projectiles/raycast damage, hit reactions, enemy AI/navigation, spawn points and wave completion.
- Add HUD, pause/settings/restart, audio and save data.
- Process Android assets, export the Gradle project, build APK, then install and launch-test on a physical Android device.

The CI checks verify project metadata and Lua syntax only. They are not a substitute for an O3DE Editor play test or an APK build.
