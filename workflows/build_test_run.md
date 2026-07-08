# Workflow: Build, Test, Run

**Objective:** verify a change compiles, passes tests, and runs, without opening Xcode.

## Inputs

- A working tree with changes to verify.
- Swift toolchain installed (`swift --version` — Xcode 15+ / Swift 5.9+).

## Steps

1. **Build:** `tools/build.sh` (add `--release` for release config).
2. **Test:** `tools/test.sh` — pure-logic tests only; no screen or permission needed.
3. **Run (quick):** `swift run Spotlite` — fine for UI shell checks. ⚠️ Screen Recording permission gets attributed to the terminal app, not Spotlite.
4. **Run (realistic):** `tools/package_app.sh` then `open .tmp/Spotlite.app` — required whenever verifying anything involving TCC permission or capture behaviour.

## Expected outputs

- `==> Build OK`, `==> Tests OK`, and the app shell launching with the correct permission state shown.

## Edge cases / lessons learned

- If the build fails immediately with a toolchain error, check `xcode-select -p` points at a full Xcode (`sudo xcode-select -s /Applications/Xcode.app`) — the bare CommandLineTools SDK may lack ScreenCaptureKit.
- Permission prompts appear only once per bundle; reset during testing with `tccutil reset ScreenCapture com.spotlite.app`.
- `.tmp/` artifacts are disposable; never commit them.

*(Update this workflow as constraints and better methods are discovered.)*
