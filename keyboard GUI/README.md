# keyboard GUI

Native macOS keyboard monitoring app for understanding keyboard state, layer-like
behavior, FN combinations, rollover limits, and device-specific quirks without
acting as a keylogger or writing configuration back to the keyboard.

## Product Boundary

- Monitor event timing, physical key codes, modifiers, likely layers, device
  identity, and suspicious lock/toggle states.
- Do not persist typed text.
- Do not ship keyboard write/control features in the first version.
- Treat any future HID write path as a separate, explicitly gated tool.

## Why Monitoring First

Many keyboards hide important behavior behind firmware, FN layers, onboard
profiles, OS translation, or vendor utilities. A useful first app should answer:

- Which physical key event did the keyboard actually send?
- Did the OS translate it into a media key, function key, symbol, or shortcut?
- Is a modifier, FN-like layer, lock state, or profile likely active?
- Did a chord fail because of keyboard rollover rather than software?
- Did behavior change between internal, external, ANSI, ISO, JIS, or vendor
  gaming keyboards?

## Recommended First Architecture

Use a native Swift/SwiftUI shell with a small AppKit/IOKit service boundary.

- Event capture service: CGEvent tap first for low-latency global key down/up
  observation after user permission.
- Device inventory service: IOHIDManager to list keyboard devices and correlate
  events where possible.
- State engine: in-memory ring buffer plus derived state for pressed keys,
  modifiers, likely layer/FN mode, recent chords, and lock warnings.
- UI: main window with live keyboard heatmap, event stream, active state chips,
  and a device pane.
- Persistence: settings and optional anonymized diagnostic sessions only. Do
  not store raw text, active app titles by default, or long-lived key streams.

## Latency Target

The UI should feel instant. Keep capture off the main thread and publish compact
state snapshots to SwiftUI at display cadence, not one full UI render per raw
event. Target:

- event ingestion under 2 ms per event
- UI update cadence 60 Hz max
- bounded ring buffer, default 1,000-5,000 events
- no synchronous disk writes on the event path

## First Milestone

1. Create a native macOS app scaffold.
2. Request and display permission status clearly.
3. Show a live event stream with physical key code, event type, modifiers, and
   timestamp.
4. Show currently pressed keys and modifier state.
5. Add a device list from IOHIDManager.
6. Add a "problem detector" for stuck modifiers, repeated toggles, missing key
   up events, and likely rollover failures.

## Future Milestones

- Keyboard profile definitions for known devices.
- Per-device FN/layer heuristics and user-labeled sequences.
- Import from Karabiner/QMK/VIA-like layouts where available.
- Optional session export that redacts typed text and keeps only key codes,
  timings, and derived states.
- Strictly separate experimental HID write tools, if ever needed.
