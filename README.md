# EC ACTION — Android FPS (O3DE)

EC ACTION is a native 3D first-person survival prototype using **Open 3D Engine (O3DE)**. It is not built with Unity or Unreal Engine.

![EC ACTION coastal combat environment preview](Assets/Art/EC_ACTION_Coastal_Ruins_Preview.png)

## Target

- Android, landscape orientation.
- Offline FPS survival against increasingly difficult enemy waves.
- Dual virtual thumbsticks with Fire, Aim, Reload and Jump touch buttons.
- Devastated coastal-city combat environment.
- PBR materials, a rigged enemy starter model and rifle asset.

## Included in the repository

- **3D environment:** coastal ruins, damaged buildings, road, shipping containers, sandbags, barriers, abandoned truck, sea wall and debris.
- **PBR textures:** base-colour, roughness and normal maps for concrete, asphalt, rusted metal, military paint, fabric and sandbags.
- **Character and weapon:** rigged enemy soldier with a walk action and a detailed rifle FBX.
- **Gameplay:** first-person movement/camera, PhysX hitscan weapon, ammunition/reload, enemy damage/health, enemy pursuit/attack, player health and wave progression.
- **Mobile controls:** O3DE VirtualGamepad canvas with two sticks and four labeled buttons, plus input bindings for Android and WASD/Space Editor testing.
- **Level bootstrap:** Editor Python script that creates the level entities, collision proxies and script/asset references.

## Create the O3DE level

1. Install/register a compatible O3DE engine with the project Gems enabled (PhysX5, EMotionFX, LyShine, VirtualGamepad and EditorPythonBindings).
2. Open the project and wait for Asset Processor to import the files in Assets/Art.
3. In the O3DE Editor Python Console, run:
   `exec(open(r'<project path>/Tools/O3DE/Build_EC_ACTION_Level.py').read())`
4. Review the Editor console for unresolved component property or asset assignments, then save and reopen the level.
5. Press Ctrl+G to test.

The level bootstrap creates a pool of 12 preplaced enemies. Waves increase in size and reuse that pool; it is not yet a dynamic prefab-spawn system.

## Build status

**Prototype — not an installable APK yet.**

GitHub Actions successfully generates and commits the Blender FBX art and PBR texture maps. CI validates project metadata, Lua syntax, Python tool syntax, input-binding XML and the mobile HUD canvas.

The O3DE Editor level has not yet been launched and validated in this environment. Android Asset Processor export, Gradle APK compilation, installation and physical-device testing are still pending. The procedural models are a gameplay prototype art pass, not final AAA photorealistic assets.

See [Docs/PLAYABLE_PROTOTYPE_SETUP.md](Docs/PLAYABLE_PROTOTYPE_SETUP.md) for the integration and Android export steps.

## Useful files

- [3D art source folder](Assets/Art/)
- [Mobile HUD canvas](UI/Canvases/EC_ACTION_MobileHUD.uicanvas)
- [Input bindings](Assets/Input/EC_ACTION.inputbindings)
- [Editor level bootstrap](Tools/O3DE/Build_EC_ACTION_Level.py)
- [Gameplay scripts](Assets/Scripts/)

## Official references

- https://docs.o3de.org/docs/user-guide/platforms/android/
- https://docs.o3de.org/docs/user-guide/packaging/project-export/project-export-android/
- https://docs.o3de.org/docs/user-guide/interactivity/physics/nvidia-physx/scene-queries/
- https://docs.o3de.org/docs/user-guide/gems/reference/input/virtual-gamepad/
