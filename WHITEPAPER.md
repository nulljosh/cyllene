# Cyllene Technical Whitepaper

**Mac 10.10.0, iPhone 11.0.0** | December 2026

Cyllene is App Store Connect for every app on an account at once. The Mac app shows each app's versions, store text, screenshots, builds, TestFlight, reviews, prices, offers and submissions in one window. The iPhone and iPad app carries the same status, sales and reviews in your pocket.

## A window over a command line

The Mac app holds no API client. Every screen is a call to the open source `asc` tool, so the key stays on the Mac and anything the window does is a command a script or an agent can run. Reads are `asc <command> --output json`, decoded leniently: lists come back as `data` or `items`, and missing fields become empty, not errors. The app list loads names first, then fills versions and icons four calls at a time, because sixty `asc` processes at once made some fail.

Writes are built as a `PendingCommand`, a title plus the exact arguments. A dialog shows the command line before it runs. Read-only mode is on by default and passes `--read-only` to every call, so `asc` refuses any write before it leaves the machine. Uploads go through `--dry-run` first.

## Resolve All

Rejections live in Resolution Center threads, which only Apple's web session can read, so Cyllene uses `asc web review show`. Before any model sees the letter, `Sources/Facts.swift` builds a fact sheet per app: the version history and which versions App Review already approved, the builds and when they landed, and from GitHub the app's own Swift files and how many are byte-identical to files in the other apps (git blob SHAs, cached a day).

`Sources/Writer.swift` drafts the reply on Apple's on-device model. When Apple Intelligence is off it starts a local Ollama, and failing that runs `claude -p` on the Mac's own subscription. The context is small, so the model gets one question at a time: Apple's nine-question 4.3 follow-up is split, and each question points at the fact that answers it. Known fixes live in `Sources/fixes.json`, keyed by guideline, and go into both the issue and the reply. Sentences that repeat an answer or claim a change nobody made are cut. Nothing sends until you confirm, and a send is never retried.

## Status, menu bar and Shortcuts

One store feeds the window, the menu bar and Shortcuts, so they never disagree. While Cyllene runs it reloads every 15 minutes and, if you turn it on, notifies you of each real state change. The Status tab runs `asc validate` on every version not yet live and lists what blocks it, blocking steps first. Two App Intents return the same read for Shortcuts and Siri.

## iPhone and iPad

The companion calls the App Store Connect API directly (`Shared/ASCClient.swift`) with an ES256 token signed by your key. The key sits in the Keychain and syncs only through iCloud Keychain. There is no server. A wide screen shows the app list beside the open app, and tabs cover status, versions, TestFlight, reviews and a 30-day sales sparkline.

## Sales

Downloads and proceeds come from Apple's monthly sales summary, fetched once per month for the whole account and cached. Product types starting with 1 count as downloads, 3 as redownloads, and updates are left out. It needs a key with the Finance or Sales role, and says so when the key lacks one.

## Agents

`mcp/server.py` exposes the same reads as MCP tools, plus Resolve All (`open_rejections`, `app_facts`, `saved_drafts`, `known_fixes`) and three writes: reply to a customer review, submit for review, send a Resolution Center reply. Writes stay off unless `HERMES_ALLOW_WRITES=1`. It runs over stdio, or with `--http` on 127.0.0.1:8787.

## Distribution

The Mac app runs other tools (`asc`, `gh`, Ollama), which the Mac App Store sandbox forbids, so it ships outside the store. `scripts/release.sh` signs it with Developer ID and the hardened runtime, wraps it in a disk image, notarizes and staples it, and checks it with Gatekeeper. It is also `brew install nulljosh/tap/cyllene`. The iPhone and iPad app is on the App Store. The same target is set up to build for the Mac with Mac Catalyst, sandboxed, for the Mac App Store; that build is not released yet.

## Limits

The Mac app needs `asc` installed and signed in. `docs/roadmap.md` tracks what is left against Helm.

MIT License, 2026 Joshua Trommel.
