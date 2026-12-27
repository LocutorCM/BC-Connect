# EC ACTION development roadmap

## Foundation
- [x] O3DE project descriptor and engine finder
- [x] Android package ID and landscape orientation
- [x] Mobile quality profile starting at Medium
- [x] Android SDK / Java / CMake / Ninja readiness workflow
- [ ] Register and validate the project against a pinned O3DE engine release
- [ ] Process the first Android assets with Asset Processor

## Playable graybox
- [x] Initial Lua first-person controller implementation
- [x] Weapon input state scaffold
- [x] Scene and input setup guide
- [ ] Create and open a real O3DE test level
- [ ] Validate Lua bus names and player movement in Game Mode
- [ ] First-person camera and player entity in a committed level/prefab
- [ ] Character movement, collision and ground handling validated
- [ ] Touch look and virtual movement joystick
- [ ] Android HUD layout and control customization

## Survival prototype
- [ ] Weapon firing, aiming, reload, ammunition and damage
- [ ] First enemy archetype and basic navigation
- [ ] Wave director, score, health and restart
- [ ] Offline settings and save data

## Production
- [ ] Coastal-city environment blockout
- [ ] PBR materials, lighting, smoke, fire and weather
- [ ] Character, weapon and animation assets with redistribution rights
- [ ] Performance profiles for low, medium and high Android devices

## Delivery
- [ ] Reproducible O3DE Android project generation
- [ ] APK build and artifact upload
- [ ] Install and launch test on physical Android hardware
- [ ] GPU, memory, thermal and frame pacing profiling

A repository check or SDK readiness check is not a game build. An APK is only considered available after a successful O3DE Android export and install/launch validation.
