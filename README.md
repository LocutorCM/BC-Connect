# EC FLOW 8 Web Control

This branch is the web-control workstream for the Behringer FLOW 8. It contains the upstream [SpotlightKid/flow8-web-midi-control](https://github.com/SpotlightKid/flow8-web-midi-control) USB-MIDI implementation, retained under its MIT license, plus destination checks around outgoing MIDI messages.

## Current implementation

- Browser Web MIDI access and USB MIDI output are inherited from the upstream project.
- Outgoing Control Change and Program Change messages are now checked against the project's input, bus, FX-engine and snapshot channel map before transmission.
- The Panic command is restricted to mixer input channels 1–7; it no longer broadcasts mute/solo/reset messages across all 16 MIDI channels.
- Unsupported control/channel combinations are blocked and shown in the status line.
- Local scene storage remains browser-local. It is not a readback or a hardware backup.

## Hardware and protocol limitations

- The FLOW 8 does not provide MIDI feedback in this implementation. Moving a physical mixer control will not automatically update the browser UI.
- The hardware does not support MIDI value pickup, so changing a control in the browser can cause a value jump.
- Some mixer settings are not available through MIDI and require the FLOW Mix app or the hardware itself.
- Bluetooth/BLE control is not implemented. Do not treat Web Bluetooth discovery as proof of FLOW Mix protocol support.
- Full hardware-state dump/readback and complete restoration are not implemented.
- Metering, EZ-GAIN, routing, and other features must not be presented as hardware-connected unless they are backed by a verified protocol and tested with a physical FLOW 8.

See [docs/midi-routing.md](docs/midi-routing.md) for the current outgoing message map and [docs/compatibility.md](docs/compatibility.md) for the status of feature claims.

## User interface integration

The custom five-view interface (Mixer, Stage, Effects, Snapshots and Menu) must be integrated from the exact HTML/CSS/JS source supplied by the user. Do not reconstruct its styling from screenshots or descriptions. The current imported upstream interface remains in place until that source is available to the implementation session.

## Run locally

Serve this directory from localhost or HTTPS and open it in a browser that supports Web MIDI. Connect the FLOW 8 over USB and choose its MIDI output. Browser Web MIDI support and device permissions are required.

## Other project branches

This work is isolated to `flow8-web`. The Android implementation in `flow8-android` is not modified by this work.

## Attribution

Original project: Christopher Arndt, `SpotlightKid/flow8-web-midi-control` (MIT). See [LICENSE.md](LICENSE.md).
