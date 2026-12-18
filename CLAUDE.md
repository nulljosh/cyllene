# Cyllene

Native SwiftUI Mac app for App Store Connect. A feature-for-feature match for Helm (/Applications/Helm.app, com.modumhq.Helm 2.3.9) with its own brand and code. Never copy Helm's assets, datasets, text or code.

- Data comes from the `asc` CLI (`Sources/ASC.swift`), run with ASC_BYPASS_KEYCHAIN=1. No direct API client.
- xcodegen `project.yml`; the xcodeproj is generated and ignored. Build: `xcodebuild -scheme Cyllene -configuration Release -derivedDataPath build`.
- Design tokens: `brand/tokens.css`, mirrored in `Sources/Theme.swift`. Font: system type only (SF Pro, Helvetica on the web); Cyllene Sans was retired 2026-11-01. Icon: `Cyllene.icon` via the brand generator.
- Landing: `landing/`, Worker `hermes` (name kept) at cyllene.jaybulb.com, old hermes.jaybulb.com still serves, `./deploy.sh`.
- `docs/roadmap.md` holds the parity matrix. Versions follow honest semver: features are minors, fixes are patches, a major only on Joshua's call. QA the app at every major version.
- Resolve All: `Sources/Facts.swift` builds each app's fact sheet (asc history, builds, GitHub files via gh), `Sources/Writer.swift` drafts on Apple's on-device model, then Ollama (auto-started), then `claude -p` on the Mac's subscription (`CYLLENE_WRITER=claude` forces it for tests). Known fixes live in `Sources/fixes.json`, keyed by guideline: the app puts them in the issue and the reply to Apple, `known_fixes` in the MCP reads the same file; add a row after every new rejection you fix. Mirror any change in `mcp/server.py` (`app_facts`) so the app and the MCP agree. Try the writer from the terminal with `scripts/try-writer.sh`.
- Never `open` a fresh build headless to test (`-resolveAll YES`): every new build is a new app to macOS and sets off privacy prompts. Compile, then test through the MCP or `scripts/try-writer.sh`.
- Store names lag renames (Thinkpond is Melete, Sidewise became Bugle, Danae was a probe leftover on Atlin). Check the listing name before replying.
- Mutations go through `asc` with --dry-run first, and never against live apps without Joshua's yes.

## Cyllene Pro (iPhone, from 11.1.0)
`iOS/AppPro.swift` is the same file in every app; `iOS/CyllenePro.swift` has this app's words. Pro: the sales glance, review notifications, a second account. Keep `ProUITests/Cyllene.storekit` the same as App Store Connect. `HERMES_DEMO=1` opens a debug build without a key. Money: `MONEY.md`.

## The loop

The loop works through the open rows of `docs/roadmap.md`. Current state and the next items are in `docs/LOOP-HANDOFF.md`. Read it before any loop iteration.
