# EC ACTION — playable-slice integration and build guide

## What is now in the repository

- Procedural Blender generator for the 3D combat zone, soldier and rifle.
- A 120 m coastal combat environment: ruined concrete blocks, asphalt road, sea wall, containers, barriers, sandbags, abandoned truck, streetlights and debris.
- PBR base-colour and roughness texture maps for concrete, asphalt, rusted metal, military paint, fabric and sandbags.
- Enemy soldier mesh with a starter armature and looping walk action; detailed rifle mesh.
- Weapon hitscan raycast using O3DE PhysX scene queries, with configurable damage/range/fire rate, magazine and reload.
- Enemy damage receiver and health/death notifications, enemy AI, player health, wave and session scripts.

## Generate and retrieve the 3D art

GitHub Actions workflow **EC ACTION generate 3D art assets** installs Blender, runs the generator and uploads artifact **EC-ACTION-3D-Art-Assets**.

1. Open the repository Actions tab.
2. Select **EC ACTION generate 3D art assets**.
3. Open the latest successful run and download **EC-ACTION-3D-Art-Assets**.
4. The archive contains:
   - EC_ACTION_Coastal_Ruins_Environment.fbx
   - EC_ACTION_Enemy_Soldier.fbx
   - EC_ACTION_Rifle.fbx
   - EC_ACTION_Art_Source.blend
   - PBR base-colour and roughness PNG maps.

Import the FBX files into O3DE Asset Browser and allow Asset Processor to finish. Inspect FBX Scene Settings and convert/assign imported materials to the project's Atom StandardPBR material type. These are source art assets, not an already-authored O3DE level.

## Build the test level in O3DE Editor

O3DE serializes level entities, component type IDs, asset references and prefab instances in its own versioned format. Use the Editor to author the level rather than hand-writing guessed component UUIDs.

1. Open the registered EC_ACTION project in a compatible O3DE Editor.
2. Create a level named EC_ACTION_Coastal_Ruins.
3. Drag EC_ACTION_Coastal_Ruins_Environment.fbx into the level at origin. Configure a static mesh collider; if the merged FBX collider is too complex, use simplified primitive/convex colliders for buildings and barriers.
4. Add a player entity at (0, -42, 1): PhysX Character Controller, Input component, Lua Script component. Add a child camera at eye height around 1.6 m.
5. Add ECPlayerController.lua to the player and assign CameraEntity. Add ECPlayerHealth.lua to the same player.
6. Add a weapon entity/child, attach ECWeaponController.lua, assign the same camera, and map Fire, Aim and Reload.
7. Import EC_ACTION_Enemy_Soldier.fbx as an Actor asset. Create an enemy prefab with Actor component, PhysX capsule collider, ECEnemyHealth.lua and ECEnemyAI.lua. Assign TargetEntity to the player and WaveDirectorEntity to the wave director.
8. Add a wave-manager entity with ECWaveDirector.lua. Connect a prefab spawner to EC_ACTION_SPAWN_WAVE and instantiate the requested number of enemies at spawn points. Enemy death decrements the wave count when the enemy prefab has its wave director reference.
9. Add a session-manager entity with ECGameSession.lua and assign the player entity.
10. Save the level, close and reopen it once to verify references resolve.

## Weapon and damage

The weapon sends a PhysX ray from the assigned camera, up to Range, and notifies the first hit entity using EC_ACTION_APPLY_DAMAGE. Enemy health listens for this notification. The enemy prefab must have a PhysX collider. The hit target must be the entity carrying ECEnemyHealth.lua, or forward the event from its collider child to the health entity.

This is hitscan firing, not a simulated moving bullet. Muzzle flash, tracer mesh, impact decals, shot audio, recoil and reload animation remain presentation tasks.

## Android touch HUD — supported O3DE path

The project enables the VirtualGamepad Gem. O3DE ships a sample canvas at:

Gems/VirtualGamepad/Assets/UI/Canvases/VirtualGamepad/VirtualGamepad.uicanvas

1. Open the sample canvas in Tools → UI Editor and save a project copy as UI/Canvases/EC_ACTION_MobileHUD.uicanvas.
2. Keep the canvas in screen space and enable Handle multi-touch.
3. Keep the left thumbstick for movement. Configure a right-side look area or second thumbstick for camera look.
4. Add VirtualGamepadButton controls for Fire, Aim, Reload and Jump. Enable multi-touch on the buttons so aiming and firing can be held together.
5. Map VirtualGamepad input channels to MoveForward/Backward/Left/Right, LookUp/Down/Left/Right, Fire, Aim, Reload and Jump events consumed by the player's Input component.
6. Add a UI Canvas Asset Ref component to the game UI entity and set it to load UI/Canvases/EC_ACTION_MobileHUD.uicanvas automatically.
7. Test on a physical Android device and adjust button placement, size and opacity for the screen aspect ratio.

The .uicanvas is an Editor-authored asset. O3DE's UI Editor owns its serialization; the shipped VirtualGamepad canvas is the starting point instead of fabricating incompatible raw component data.

## Android APK export

An APK is not complete until a compatible O3DE engine is installed and registered, the project opens in Editor, Android assets are processed, and Gradle builds the exported project.

1. Install/register an O3DE release compatible with the project and enabled Gems.
2. Configure Android SDK, NDK, Java, CMake and Ninja using the engine Android configuration tool.
3. Enable the Android Asset Processor platform and process all project assets for Android.
4. In O3DE Project Manager/Editor, run Project Export for Android, or use the engine export-project Android script.
5. Build the generated Gradle project and sign the APK with a development keystore.
6. Install with ADB and test on a physical Android device in landscape mode.

Official references:
- Android project export: https://www.docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- Android support and asset processing: https://www.docs.o3de.org/docs/user-guide/platforms/android/
- PhysX scene queries and Lua raycasts: https://docs.o3de.org/docs/user-guide/interactivity/physics/nvidia-physx/scene-queries/
- Virtual Gamepad: https://docs.o3de.org/docs/user-guide/gems/reference/input/virtual-gamepad/
- Multi-touch UI: https://www.docs.o3de.org/docs/user-guide/interactivity/user-interface/components/interactive/properties/components-interactive-properties-multitouch-input/

## Honest completion status

The procedural art generator and gameplay-side hitscan/damage code are in source control. The Blender workflow must pass before the downloadable art artifact exists. The O3DE Editor level, final .uicanvas, prefab spawner wiring, Android Asset Processor export and physical-device APK test are not completed by CI. A successful Lua/Blender workflow is not an APK build.
