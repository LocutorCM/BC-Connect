# EC FLOW 8 Control (Android)

Android companion project for the Behringer FLOW 8. Work is isolated on branch `flow8-android`.

## Verified protocol reference

The project includes `Flow8MidiProtocol.kt`, a Kotlin representation of the MIDI CC / Program Change map in [SpotlightKid/flow8-web-midi-control](https://github.com/SpotlightKid/flow8-web-midi-control). The upstream project is MIT licensed; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

The reference maps channel faders, mute, solo, gain, low-cut, compressor, pan, four input EQ bands, FX/MON sends, 48V, bus levels/limiters, FX preset changes and hardware snapshot selection.

## Important compatibility boundary

The reference application uses **USB MIDI** and requests Web MIDI access with SysEx disabled. It does not document the proprietary BLE control protocol used by FLOW Mix. A BLE scan or a visible device name is not a connected control session. Do not treat BLE discovery as proof that mixer commands work.

The reference also documents limitations: no MIDI feedback/state dump, no value pickup, several settings unavailable over MIDI, and some bus EQ controls not implemented. Consequently, matching every FLOW Mix function requires additional verified BLE protocol work and testing against a physical FLOW 8. This repository must not claim full FLOW Mix parity until that work is complete.

## Build

GitHub Actions builds a debug APK on pushes to `flow8-android` and uploads it as an artifact. A successful CI build verifies compilation only; hardware control still requires a physical mixer and compatible USB OTG/MIDI connection.
