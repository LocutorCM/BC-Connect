# EC FLOW 8 Web Control

This branch is a working copy of the open-source [Flow 8 Web MIDI Control](https://github.com/SpotlightKid/flow8-web-midi-control) project, imported under its MIT license. The upstream `index.html`, `ui.css`, and `flow8.js` are preserved as the initial functional baseline.

## Current status

- USB MIDI output through the browser Web MIDI API is inherited from upstream.
- The imported interface has not yet been restyled to the user's custom HTML.
- The custom HTML source must be supplied again in this conversation so its exact layout and styling can be reproduced without guessing.
- MIDI is output-only in the upstream project: it does not provide complete mixer-to-browser feedback or full hardware-state restoration. Controls unsupported by the documented FLOW 8 MIDI implementation cannot be advertised as working.
- Bluetooth/BLE control is not implemented by this import; do not assume the proprietary FLOW Mix protocol is available.

## Run locally

Serve this directory from localhost or HTTPS and open it in a browser with Web MIDI support. Connect the FLOW 8 over USB and choose its MIDI output.

## Attribution

Original project: Christopher Arndt, `SpotlightKid/flow8-web-midi-control` (MIT). See `LICENSE.md`.
