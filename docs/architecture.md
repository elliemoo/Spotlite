# Spotlite Architecture

## Module map

```
┌─────────────────────────────────────────────┐
│ App (Sources/App)                           │  app shell, permission flow, wiring
└──────┬──────────────┬───────────────┬───────┘
       │              │               │
┌──────▼─────────┐ ┌──▼────────────┐ ┌▼──────────────┐
│ SelectionOverlay│ │ CaptureEngine │ │ MirrorWindow  │
│ click-drag UI   │ │ SCStream +    │ │ shareable     │
│ (AppKit panel)  │ │ region math   │ │ mirror window │
└─────────────────┘ └───────────────┘ └───────────────┘
```

- **CaptureEngine** — owns the ScreenCaptureKit stream (`CaptureEngine` actor) and the pure geometry (`CaptureRegion`). The geometry has no AppKit dependency so it unit-tests without a live screen.
- **SelectionOverlay** — full-screen transparent panel; the user click-drags a rectangle → `CaptureRegion`. Must set `sharingType = .none` so the overlay itself never appears in captures.
- **MirrorWindow** — the window the user shares in a call. Must keep `sharingType = .readOnly` and a stable title so conferencing share-pickers list it.
- **App** — SwiftUI shell: first-run permission flow, "New Capture Region" action, wiring overlay → engine → mirror.

Dependency rule: SelectionOverlay and MirrorWindow depend on CaptureEngine (for `CaptureRegion`); nothing depends on App.

## Platform constraints to respect

- **TCC / Screen Recording:** `CGPreflightScreenCaptureAccess()` to check, `CGRequestScreenCaptureAccess()` to prompt (prompts only once — afterwards the user must flip the toggle in System Settings). Permission is attributed to the app *bundle*; running via `swift run` attributes it to the terminal, so use `tools/package_app.sh` for realistic testing.
- **Feedback loops:** the capture filter must exclude Spotlite's own windows (`SCContentFilter(display:excludingWindows:)`), or the mirror window mirrors itself.
- **Coordinate spaces:** AppKit is bottom-left origin; CoreGraphics/ScreenCaptureKit are top-left. `CaptureRegion` is space-agnostic — convert at the boundary and say which space a rect is in.
- **Retina:** selection happens in points; the stream is configured in pixels via `CaptureRegion.pixelRect(scaleFactor:)`, which rounds outward so no selected content is lost.
- **Display reconfiguration:** unplugging the captured display must stop the stream gracefully, never crash.

## Testing strategy

Pure logic (geometry, region math, scale conversion) lives in `CaptureEngine` free of platform side effects → `Tests/CaptureEngineTests`. Capture, overlay, and windowing are thin platform shells verified manually (and later via integration checks in `tools/`).
