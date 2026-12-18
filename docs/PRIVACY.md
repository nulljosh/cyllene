# Privacy

*Last updated December 18, 2026.*

Cyllene collects nothing. There is no Cyllene account, no Cyllene server and no analytics in the Mac app, the iPhone app or the MCP server.

## Your App Store Connect key

Your API key stays on your devices. On the Mac, the `asc` tool keeps it. On iPhone, Cyllene keeps it in your Keychain, and iCloud Keychain syncs it between your own devices if you have that turned on. Apple encrypts that end to end. The key itself is never sent anywhere. Cyllene uses it to sign short-lived tokens, and those tokens go only to Apple.

## Who Cyllene talks to

Only Apple: `api.appstoreconnect.apple.com` for your apps, and Apple's own servers for app icons and store pages. Links to GitHub, the docs or email open in your browser or mail app.

## Cyllene Pro

Cyllene Pro on iPhone is bought through the App Store. Apple takes the payment; I never see your card, name or address. The app asks Apple on your device whether Pro is active and sends that answer nowhere.

## The website

cyllene.jaybulb.com is a static site on Cloudflare. It sets no cookies and runs no analytics. Cloudflare may keep standard request logs, like any web host, under [its own policy](https://www.cloudflare.com/privacypolicy/).

## Email

If you send feedback, I get your email address and what you wrote. I use it to reply, and nothing else.

## Changes

If this ever changes, this page changes first, with a new date at the top.

## Contact

Joshua Trommel, [info@jaybulb.com](mailto:info@jaybulb.com).
