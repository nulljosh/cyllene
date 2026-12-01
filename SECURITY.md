# Security

## Reporting

Found something? Email **trommatic@icloud.com**. Don't open a public issue for anything exploitable.

You'll hear back within a week. This is a solo side project. No bounty, no SLA, just a reply.

## Supported versions

The latest Mac release, the live iPhone version and the tip of `main`. Nothing else.

## What keeps you safe

Cyllene has no server and no account of its own. It talks to Apple and nothing else.

On the Mac, `asc` holds your App Store Connect key. Cyllene never reads it. Read-only mode is on by default, so `asc` refuses every write before it leaves the machine, and every write shows you the exact command first. If you save your Apple ID password for the web session, it goes in the Keychain and is handed only to `asc`.

On iPhone and iPad, your key lives in the Keychain and syncs only through iCloud Keychain. Requests go straight to Apple's API.

Rejection replies are drafted on your Mac's own model when it can. Nothing is sent to Apple until you confirm. The MCP server is read-only unless `HERMES_ALLOW_WRITES=1`, and its HTTP mode listens on 127.0.0.1 only.

Settings export never includes keys or passwords.
