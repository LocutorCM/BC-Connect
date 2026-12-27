# External 3D assets

The macOS CI workflow downloads these assets into this folder before Godot imports the project.

- `EC_ACTION_Assault_Rifle.glb`: Standard Assault Rifle (Mega Weapon Pack), 37,936 triangles, 8 PBR materials, 4 magazine/charging animations. Source: https://3dassets.dev/assets/mega-weapon-pack-standard-rifle-94762172. Direct file: https://cdn.3dassets.dev/assets/33318/v1/model.glb. License: CC0 1.0 Universal.
- `EC_ACTION_Special_Forces_Soldier.glb`: Special Forces Soldier, 19,148 triangles, embedded textures. Source: https://mint.gg/free-3d-models/special-forces-soldier. Direct file: https://mint.gg/free-3d-models/download/special-forces-soldier.glb. License: CC0 1.0 Universal.

These assets replace the previous hand-built geometric rifle and enemy. The soldier download is a static mesh; the enemy AI still moves and attacks, but full skeletal locomotion requires a rigged/animated character asset.
