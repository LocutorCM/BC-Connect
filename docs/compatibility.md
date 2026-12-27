# Feature compatibility status

This is a conservative status guide for the web remote. "MIDI output" means the browser sends a message; it does not mean the hardware has acknowledged or reported the resulting state.

| Feature | Current status | Notes |
|---|---|---|
| Input fader, mute, solo, pan | MIDI output in imported UI | No hardware feedback; verify against the mixer |
| Input gain, low cut, compressor | MIDI output in imported UI | Only mapped input channels 1–6 |
| Input EQ | Four-band MIDI output in imported UI | Not a six-band EQ; channel mapping is restricted |
| FX / monitor sends | MIDI output in imported UI | Per-input sends only |
| Main, FX and monitor bus levels | MIDI output in imported UI | Destination channels are guarded |
| FX presets / parameters | MIDI output in imported UI | Generic parameter labels; not all effect parameters are named |
| Snapshots | Program Change output | Local scene storage and hardware snapshots are distinct |
| Phantom 48 V | MIDI output on input 1–2 | The existing UI requires a press-and-hold activation; test on hardware |
| Hardware meters | Not verified | No real meter feed is implemented by MIDI feedback |
| EZ-GAIN | Not verified | Do not use random/demo values as a hardware measurement |
| Full routing matrix | Not implemented/verified | Requires documented support and hardware tests |
| Bluetooth / BLE FLOW Mix control | Not implemented | Proprietary app protocol is not assumed |
| Mixer-to-browser state synchronization | Not available | Upstream reports no MIDI feedback |
| Full hardware scene readback/restore | Not available | Browser scene storage is local only |

The exact custom UI design must be supplied as source before the five-view interface can be integrated without redesigning it by guesswork.
