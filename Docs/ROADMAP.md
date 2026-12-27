# EC ACTION roadmap

## Foundation
- [x] O3DE project descriptor, engine finder and Android package/orientation
- [x] Android SDK / Java / NDK / CMake / Ninja readiness workflow
- [x] Lua syntax validation in CI
- [ ] Pin and register a compatible O3DE engine release
- [ ] Resolve and validate every project Gem against that engine
- [ ] Process Android assets

## Gameplay source modules
- [x] First-person movement/look input module (requires scene validation)
- [x] Weapon fire cadence, magazine and reload state machine
- [x] Survival wave progression state machine
- [x] Enemy health state module
- [ ] PhysX grounded-state jump integration and in-editor validation
- [ ] Projectile/raycast hit detection and damage routing
- [ ] Enemy AI/navigation and prefab spawning
- [ ] Real O3DE level and player/weapon/enemy prefabs

## Android gameplay
- [ ] Left virtual joystick and right touch-look control
- [ ] Fire/Aim/Reload/Jump touch buttons
- [ ] Editable control positions, sizes, opacity and sensitivity
- [ ] HUD, health/ammo/wave display, pause and restart
- [ ] Offline gameplay test on a physical Android device

## Production
- [ ] Coastal-city environment and cover layout
- [ ] Licensed PBR environment, soldier, weapon and animation assets
- [ ] Lighting, smoke, fire, audio and effects
- [ ] Low/medium/high Android quality profiles and performance tests

## Delivery
- [ ] O3DE Android project generation and APK compilation
- [ ] APK artifact published to GitHub Releases
- [ ] Install and launch validation on physical hardware

A successful metadata or Lua syntax workflow is not a game build. The project is not playable until the Editor scene and Android package have both been validated.
