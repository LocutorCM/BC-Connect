# EC FLOW 8 Control (Android)

Android companion project for the Behringer FLOW 8, isolated on branch `flow8-android`.

## Current foundation
- Android 8.0+ (API 26+) application.
- BLE scan for nearby devices advertising FLOW/BEHRINGER names.
- Initial channel-strip and master/monitor interface.
- GitHub Actions debug APK artifact.

## Important status
This is the initial UI and BLE discovery foundation, **not yet a complete remote controller**. A successful scan does not establish a MIDI connection. Before enabling controls that transmit, the exact FLOW 8 BLE-MIDI message map must be verified against the reference implementation and hardware. Faders, mute, EQ, effects, routing, snapshots and EZ-GAIN are not yet wired to the mixer.

## Build
GitHub Actions runs `gradle assembleDebug` on pushes to `flow8-android` and uploads the APK artifact.
