# DeepSeek Harness — Native macOS App

English | [中文](README.zh.md)

[![CI](https://github.com/luochenw/deepseek-harness-macos/actions/workflows/ci.yml/badge.svg)](https://github.com/luochenw/deepseek-harness-macos/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/luochenw/deepseek-harness-macos)](https://github.com/luochenw/deepseek-harness-macos/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)

An independent, **unofficial** SwiftUI/AppKit native macOS client for [DSH](https://github.com/deepseek-ai/deepseek-harness) (DeepSeek Harness) — not a WebView or Electron wrapper, and not affiliated with or endorsed by DeepSeek AI. The window, workspace picker, session view, composer, run state, folder actions, settings panels, menu bar, and system notifications are all built with native macOS APIs.

Agent reasoning, tools, MCP, terminal, filesystem, and subagents are still provided by DSH. The app does not embed Node.js or DSH; it reuses the locally installed `dsh`, keeping the app small and leaving DSH version management in one place.

![Main window: native three-pane UI running a task in a sample workspace](docs/screenshots/hero.png)

## Native features

- Native three-pane SwiftUI interface, streaming transcript, run/stop state, keyboard shortcuts.
- Native `NSOpenPanel` workspace entry; the chosen workspace persists in macOS user defaults.
- Local tasks run from the selected workspace — DSH can execute a terminal, read/write files, use skills, and use configured local tools.
- Subagent transcripts are a dedicated, live-streaming overlay on the conversation pane (not a synthetic top-level session), with a visible read-only/continuable distinction and breadcrumb navigation.
- A persistent menu bar item and system notifications for approval requests, agent questions, and turn completion — capability a browser tab structurally can't provide.
- Settings editor with inline, two-choice revision-conflict recovery (discard-and-reload or keep-edits-and-retry) instead of a silently stalled save.
- Native Finder integration, runtime settings panel, error diagnostics, and quit lifecycle.
- Finds local DSH installations from Homebrew, npm, pnpm, Volta, asdf/mise, nvm/fnm, and other common locations without relying on Finder inheriting a terminal `PATH`.

See [macos/WEB_PARITY.md](macos/WEB_PARITY.md) for the living matrix of what's implemented against the web client, what's native-only, and what's still open.

## Install

Grab the zip from the [latest release](https://github.com/luochenw/deepseek-harness-macos/releases/latest) (Apple Silicon, macOS 13+), unzip, and drag **DeepSeek Harness.app** into `/Applications`.

> **Gatekeeper:** release builds are ad-hoc signed, not notarized — macOS blocks the first launch. Open **System Settings → Privacy & Security** and click **Open Anyway**, or run:
>
> ```bash
> xattr -rd com.apple.quarantine "/Applications/DeepSeek Harness.app"
> ```
>
> Prefer not to trust an un-notarized binary? Build from source below with one command.

## Build

Requirements: macOS 13+ and Swift Command Line Tools. Building does not require Node or DSH; running the app requires a local DSH installation:

```bash
npm install -g @deepseek-ai/dsh
```

```bash
./scripts/build-macos-app.sh
open "dist/DeepSeek Harness.app"
```

To package the built app as a drag-to-Applications DMG on macOS:

```bash
./scripts/package-macos-dmg.sh
```

The result is `dist/DeepSeek Harness.app` and contains only the native client and its icon—no Node.js, DSH, or `node_modules`. The app searches common installation locations automatically; set `DSH_EXECUTABLE=/absolute/path/to/dsh` when launching it for a custom location. It's ad-hoc signed—fine for local development, not distribution. A real release still needs Developer ID signing, hardened runtime, notarization, and a DMG/ZIP.

## Usage

1. Open the app and choose a workspace. This grants DSH local file and terminal access inside that directory.
2. Open Settings. The native page reads the real model catalog, configuration inventory, and credential status from the Host. Add a **Custom Configuration** for any compatible endpoint, then set its name, base URL, API protocol, model IDs, and API key through revisioned Host settings mutations.
3. API keys are saved, rotated, or cleared through the Host's write-only credential API; the native app never reads back or displays a saved secret value. Existing legacy routes remain editable as custom configurations rather than being treated as a required provider.
4. Type a task and run.
5. ⌘W chooses a workspace; ⌘⇧K clears the native conversation view; ⌘O opens the current workspace in Finder.

## Verification and native tests

This repo deliberately has no Xcode or SwiftPM test project — production builds compile `macos/DSHApp/*.swift` directly with `swiftc`. The test script reuses that exact input set instead of maintaining a second, driftable target list (see [the Agent Note](.agents/notes/implemented/architecture/2026-08-14-no-xcode-project.md)).

```bash
# Fast, side-effect-free native contract check: compiles every production Swift source + RPC-encoding fixtures.
./scripts/test-macos-native.sh

# After a build: starts the local DSH Host in a temp DSH_HOME and checks Host API responses.
./scripts/build-macos-app.sh
./scripts/test-macos-native.sh --smoke

# Pre-release bundle integrity checks.
plutil -lint "dist/DeepSeek Harness.app/Contents/Info.plist"
codesign --verify --deep --strict --verbose=2 "dist/DeepSeek Harness.app"
hdiutil verify "dist/DeepSeek-Harness-lightweight.dmg"
```

`NativeContractCheck.swift` is a compile-time fixture built alongside production types, covering the RPC envelope, text prompts, settings JSON patches, queue actions, and attachment references. `--smoke` never sends a prompt or mutates a workspace/credential — it verifies `host.describe`, session, workspace, settings, model, and preset read-only APIs against a temporary `DSH_HOME`. `--smoke /path/to/App.app` checks a non-default build.

## Contributing

Issues and PRs welcome. Before changing code, read [CLAUDE.md](CLAUDE.md) — it documents the spec-coding workflow this project uses (Agent Notes for non-trivial decisions, verification steps, commit conventions) — and [AGENTS.md](AGENTS.md) for the architecture and style this codebase follows.

## License and attribution

This project's own source is [MIT licensed](LICENSE). The built app does not redistribute Node.js or `@deepseek-ai/dsh`; it invokes the user's local DSH installation. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). This project is not affiliated with or endorsed by DeepSeek AI.
