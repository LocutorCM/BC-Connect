# FLOW 8 outgoing MIDI routing map

This document describes the destination checks implemented in `flow8.js`. Channel numbers are 1-based here; the MIDI status byte is encoded as channel minus one.

| Control family | MIDI CC | Permitted destination channels |
|---|---:|---|
| Input faders | 7 | 1–7 |
| Main / monitor / FX bus faders | 7 | 8–12 |
| Input mute / solo | 5 / 6 | 1–7 |
| Input gain / low cut / compressor | 8 / 9 / 11 | 1–6 |
| Input pan | 10 | 1–7 |
| Main balance | 10 | 8 |
| Input EQ bands | 1–4 | 1–6 |
| Input sends to MON1 / MON2 / FX1 / FX2 | 14–17 | 1–7 |
| 48 V phantom | 12 | 1–2 |
| Main / bus limiter | 8 | 8–12 |
| FX engine parameters | 1 / 2 | 14–15 |
| FX preset Program Change | PC | 14–15 |
| Snapshot Program Change | PC | 16 |

## Guard behavior

- Invalid MIDI channel, controller, value or program numbers are rejected.
- A CC is accepted only for the control family and destination channel listed above.
- FX engine CC 1/2 are checked before input EQ CC 1–4, because the same controller numbers are reused on different MIDI channels.
- Panic sends reset/all-notes-off and mute/solo-off only to mixer input channels 1–7.
- This is a software routing guard around the message map used by the imported project; it is not a manufacturer certification and does not prove every function is supported on every FLOW 8 firmware version.

## Important limitations

MIDI is output-only in this project. The app cannot read the physical mixer state back, and cannot confirm that the mixer applied a command. Do not describe the UI as bidirectionally synchronized.

The FLOW 8 implementation does not provide complete MIDI control of all functions. Features that require Bluetooth app protocol, undocumented SysEx, audio analysis, or hardware-specific behavior must remain marked unavailable until independently documented and tested on the physical mixer.
