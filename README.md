<img src="icon.svg" width="80" alt="Cyllene">

![version](https://img.shields.io/badge/version-10.10.0-0074D9) ![tests](https://github.com/nulljosh/cyllene/actions/workflows/test.yml/badge.svg)

Every app you have on App Store Connect, in one Mac window.

- See each app's live version and where it stands in review.
- Edit store text, screenshots, prices, TestFlight and review replies. Every change asks first.
- Find what blocks a version before you submit it.

[Download Cyllene.dmg](https://github.com/nulljosh/cyllene/releases/latest/download/Cyllene.dmg) for macOS 14 and up. It runs on the [asc](https://github.com/rorkai/App-Store-Connect-CLI) tool, so sign in to that first. Your key stays on your Mac. More at [cyllene.jaybulb.com](https://cyllene.jaybulb.com).

## Agents

Read only unless `HERMES_ALLOW_WRITES=1`:

```sh
claude mcp add cyllene -- uv run https://raw.githubusercontent.com/nulljosh/cyllene/main/mcp/server.py
```

## Build

```sh
brew install xcodegen asc
xcodegen generate && open Cyllene.xcodeproj
```
