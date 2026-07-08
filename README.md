# Spotlite

**Share the part of your screen that matters.**

Spotlite is an open-source macOS app that lets you click-drag a rectangle anywhere on your screen. That region becomes its own live-mirrored window — and *that* window is what you share in Zoom, Teams, or Meet.

## Why

Sharing an ultrawide or high-resolution monitor in a video call gives participants a tiny, letterboxed view of everything. Spotlite lets you box off just the area you're presenting and share it correctly sized, with no wasted space and no need to share the whole display.

## How it works

1. Draw a capture region by click-dragging, like taking a screenshot — but the selection is persistent.
2. Spotlite mirrors that region live into a standalone window.
3. In your conferencing app, share the **Spotlite** window instead of your display.
4. Resize, move, or re-draw the region at any time.

## Status

🚧 **Early development.** The project scaffold, region geometry, and app shell exist; live capture (ScreenCaptureKit), the selection overlay, and the mirror pipeline are in progress. Not yet usable.

## Requirements

- macOS 14 (Sonoma) or later
- Screen Recording permission (System Settings → Privacy & Security → Screen Recording)

## Building

Requires the Swift toolchain (Xcode 15+ or the equivalent command-line tools). No need to open Xcode:

```sh
swift build          # build
swift test           # run unit tests
swift run Spotlite   # run the app shell
```

Helper scripts live in [tools/](tools/):

```sh
tools/build.sh       # build (pass --release for a release build)
tools/test.sh        # run tests
tools/package_app.sh # assemble Spotlite.app from a release build (unsigned)
```

> **Note:** when run from a terminal via `swift run`, macOS attributes the Screen Recording permission to your terminal app. Use the packaged `Spotlite.app` for realistic permission behaviour.

## Project layout

```
Sources/CaptureEngine/    # ScreenCaptureKit stream + pure region geometry
Sources/SelectionOverlay/ # Click-drag selection overlay (AppKit)
Sources/MirrorWindow/     # The shareable live-mirror window
Sources/App/              # App shell (SwiftUI)
Tests/                    # Unit tests (geometry runs without a live screen)
tools/                    # Build / test / package scripts
workflows/                # Development SOPs
docs/                     # Architecture notes
```

## Contributing

Contributions are welcome. Keep capture logic out of views, keep pure geometry unit-testable, handle permission-denied and display-reconfiguration paths explicitly, and never commit secrets — see [docs/architecture.md](docs/architecture.md) for the module boundaries.

## License

[MIT](LICENSE)
