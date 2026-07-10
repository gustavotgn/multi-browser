# Multi Browser Hub

Multi Browser Hub is a small macOS browser router. Set it as your default browser, then create ordered rules that decide which installed browser should open each link.

It is useful when you split browsing across Safari, Chrome, Arc, Atlas, Firefox, Brave, or work-specific browser profiles.

## Features

- Runs silently when a link is opened.
- Does not stay in the Dock or menu bar.
- Routes links using ordered `contains` rules.
- Supports optional source-app matching.
- Supports optional Chromium profile routing.
- Lets you choose a fallback browser.
- Can move itself to `/Applications` on first launch.
- Can request to become the default browser for `http` and `https`.

## Rule behavior

Rules are intentionally simple:

1. Rules run from top to bottom.
2. Disabled rules are skipped.
3. A rule matches when the full URL contains the URL text.
4. If "Source app contains" is filled, the source app name, bundle id, or path must contain that text too.
5. Matching is case-insensitive.
6. The first matching rule wins.
7. If nothing matches, the fallback browser opens the URL.

Browser choices are discovered from macOS apps registered to open web URLs, with common browsers added as a backup. This lets apps such as Atlas appear when they are installed and registered as URL-capable browsers.

## Browser profiles

Rules can optionally include a browser profile value such as `Default`, `Profile 1`, or `Profile 2`.

Profile routing is supported for Chromium-based browsers by launching them with `--profile-directory=<profile>`. This works for browsers such as Chrome, Edge, Brave, Vivaldi, Opera, Arc, and Atlas when they accept Chromium profile arguments.

Safari does not expose an equivalent profile-selection argument.

## Build

```bash
swift run MultiBrowserHubCoreChecks
./scripts/build-app.sh
```

The app bundle is written to:

```text
dist/Multi Browser Hub.app
```

## Use

1. Build the app.
2. Open `dist/Multi Browser Hub.app`.
3. When prompted, choose **Move to Applications**.
4. Click **Make Default** inside the app, or set **Multi Browser Hub** as the default web browser in macOS System Settings.
5. Add ordered `contains` rules in the app.

Settings are saved at:

```text
~/Library/Application Support/MultiBrowserHub/settings.json
```

## Release Build

```bash
./scripts/build-app.sh
ditto -c -k --keepParent "dist/Multi Browser Hub.app" "dist/MultiBrowserHub.app.zip"
```

The distributable app is:

```text
dist/Multi Browser Hub.app
```

## Donation

If Multi Browser Hub saves you time, donations are welcome.

- GitHub Sponsors: add your sponsor profile here.
- Buy Me a Coffee: add your page here.
- PIX/PayPal: add your preferred donation method here.

Donation links are intentionally kept in this section so they can be updated without changing the app.
