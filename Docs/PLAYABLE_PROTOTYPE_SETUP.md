# EC ACTION — playable-slice integration and build guide

## Art and gameplay now included

- Procedural Blender generator for a coastal combat zone, enemy soldier and rifle.
- PBR base-colour, roughness and normal maps for concrete, asphalt, rusted metal, military paint, fabric and sandbags.
- Enemy soldier mesh with starter armature and walk action; detailed rifle mesh.
- PhysX hitscan weapon with range, damage, fire cadence, magazine and reload.
- Enemy damage/health, pursuit/attack, player health and wave/session logic.
- O3DE VirtualGamepad canvas with left/right thumbsticks plus FIRE, AIM, RELOAD and JUMP touch buttons.
- Input bindings mapping the mobile gamepad, WASD and Space to the player input events.
- Editor Python bootstrap that creates the level entities and wires asset/script references where the installed engine exposes the expected component properties.

## Generated art

The GitHub Actions workflow **EC ACTION generate 3D art assets** installs Blender and generates the source art. It uploads the complete Blender source package as artifact **EC-ACTION-3D-Art-Assets** and commits the FBX/PNG runtime source assets into Assets/Art when generation succeeds.

Expected project art files:
- Assets/Art/EC_ACTION_Coastal_Ruins_Environment.fbx
- Assets/Art/EC_ACTION_Enemy_Soldier.fbx
- Assets/Art/EC_ACTION_Rifle.fbx
- PBR texture PNG maps and a rendered environment preview.

Asset Processor must finish importing these files in the O3DE Editor. Inspect FBX Scene Settings and confirm the enemy is processed as an Actor and the environment/rifle as models.

## Create the O3DE level

1. Register/open the project in an O3DE Editor that has the project Gems enabled, including PhysX5, EMotionFX, LyShine, VirtualGamepad and EditorPythonBindings.
2. Wait until Assets/Art FBX/PNG files have been processed by Asset Processor.
3. In the Editor Python Console, run: exec(open(r'<project path>/Tools/O3DE/Build_EC_ACTION_Level.py').read()).
4. The bootstrap creates the EC_ACTION_Coastal_Ruins level, environment entity, primitive ground/building/container/barrier colliders, player/camera/health/weapon, twelve preplaced enemy entities, wave director, session and HUD canvas asset reference. It logs any asset/property path the installed O3DE version does not accept.
5. Review the Editor console output. Fix any unresolved asset IDs/property paths shown there, save the level and reopen it.
6. Press Ctrl+G to test in Editor. The enemy pool is preplaced and hidden until each wave activates a subset; wave size increases up to the available pool.

The editor bootstrap uses O3DE's documented Python Editor Bindings API. It runs inside the actual Editor so component type IDs and serialized data come from the installed engine rather than guessed hand-authored UUIDs.

## Mobile controls

Assets/Input/EC_ACTION.inputbindings maps the left virtual stick to movement, the right stick to camera look, and VirtualGamepad buttons A/B/X/Y to Jump/Fire/Reload/Aim. It also includes WASD and Space for desktop Editor testing.

UI/Canvases/EC_ACTION_MobileHUD.uicanvas contains the dual-stick mobile layout and four labeled touch buttons. The canvas is multi-touch enabled. The editor bootstrap attaches it with a UI Canvas Asset Ref component.

## Weapon and enemy damage

The weapon casts a PhysX ray from the assigned player camera, up to 120 m, and sends EC_ACTION_APPLY_DAMAGE to the first hit entity. EnemyBrain receives damage, updates health, dies at zero and notifies the wave director. Enemy entities need a working PhysX collider. This is hitscan fire; muzzle flash, tracer, impact decals, audio, recoil and reload animation are still presentation work.

## Android APK

The source project now has art, input and a level-creation automation script, but an APK still requires a compatible O3DE engine/Editor, Android asset processing and a successful Gradle export/build. O3DE's Android project generation script prepares the Gradle project; Gradle compiles native C++ and packages project assets into the APK.

1. Install/register a compatible O3DE engine and verify all Gem dependencies.
2. Open the project in Editor and run the level bootstrap above.
3. Configure Android SDK/NDK, Java, CMake and Ninja in O3DE's Android settings.
4. Process all assets for Android, export the project for Android and build the generated Gradle project.
5. Install the resulting APK with ADB and test landscape orientation, touch input, collision, waves, damage and performance on the target phone.

Official references:
- Editor automation: https://docs.o3de.org/docs/user-guide/editor/editor-automation/
- Android export: https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- Android support: https://docs.o3de.org/docs/user-guide/platforms/android/
- Virtual Gamepad: https://docs.o3de.org/docs/user-guide/gems/reference/input/virtual-gamepad/
- PhysX scene queries: https://docs.o3de.org/docs/user-guide/interactivity/physics/nvidia-physx/scene-queries/

## Current verification boundary

GitHub CI can verify Lua syntax, generate Blender FBX/texture assets and upload/commit those assets. It cannot launch the O3DE Editor in this environment, confirm all editor property bindings, process the O3DE asset catalog, or produce a device-tested APK. The first Editor run remains the required integration test.
