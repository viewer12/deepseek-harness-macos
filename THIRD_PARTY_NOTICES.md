# Third-Party Notices

This repository's own Swift/SwiftUI/AppKit source (`macos/DSHApp/`) is
licensed under the MIT License — see [LICENSE](LICENSE).

A **built app** (`./scripts/build-macos-app.sh`) does not embed or redistribute
Node.js, `@deepseek-ai/dsh`, or their dependencies. At runtime it locates and
executes the user's own local `dsh` installation as a separate process.

## `@deepseek-ai/dsh` (DeepSeek Harness)

- **What**: the agent runtime, tools, MCP client, sandboxing, subagents and
  plugin system this app is a native UI for.
- **Source**: <https://github.com/deepseek-ai/deepseek-harness>
- **License**: MIT, Copyright (c) 2026 DeepSeek.
- **How it's used**: the app starts the user's local `dsh web` executable over
  loopback. DSH is not copied into the app bundle or redistributed here. Its
  own transitive dependencies are covered by the notices in that installation.
- **Relationship**: this project is an independent, community-built native
  client. It is **not** affiliated with or endorsed by DeepSeek AI.

## Node.js

- **What**: the JavaScript runtime used by the separately installed DSH.
- **Source**: <https://nodejs.org>, <https://github.com/nodejs/node>
- **License**: MIT-style, Copyright Node.js contributors. Node.js itself
  bundles several further open-source components (V8, ICU, OpenSSL, zlib,
  c-ares, etc.) each under their own license — see
  <https://github.com/nodejs/node/blob/main/LICENSE> for the complete,
  aggregated text.
- **How it's used**: Node.js is installed and managed outside this app as a
  dependency of the user's DSH installation; it is not copied or redistributed.

## Reporting a licensing concern

If you believe this project's bundling of the above components is missing
required attribution, please open a GitHub issue.
