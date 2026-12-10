# Platform setup

Use this guide after generating an app with `mix mobile.new`. Run the
commands from the generated app's root unless otherwise noted.

## Common toolchain

The native build scripts use [mise](https://mise.jdx.dev/) with Erlang/OTP 28
and Elixir 1.19. Install the toolchain used by the templates:

```sh
mise install erlang@28.5.0.9
mise install elixir@1.19.5-otp-28
```

Make sure `mise` is available in your shell. The host Erlang installation also
needs the `:wx` application for host-side compilation, even though the mobile
apps do not use the desktop wxWidgets UI. Then fetch the generated project's
dependencies:

```sh
mix deps.get
mix format
```

## Download the runtime catalog

If the generated native `.tool-versions` pins OTP 28.5.0.9, download
the compatible catalog from the generated app directory:

```sh
curl --fail --location --proto '=https' --proto-redir '=https' \
  --output .mobile-runtime-catalog.json \
  https://github.com/thehaigo/mobile_setup/releases/download/mobile_setup-v0.2.0/mobile-runtime-catalog.json
```

The setup tasks use curl 8.4 or later and verify each asset against the
catalog's SHA-256 and size. See the [runtime release](https://github.com/thehaigo/mobile_setup/releases/tag/mobile_setup-v0.2.0)
for license texts and checksums. This release provides the no-database and
SQLite profiles; Turso requires a separate compatible runtime. The SwiftPM
template in MobileSetup 0.2.1 reuses these runtime assets. If a later template
pins a different OTP version, follow the documentation for its selected Git tag
and use the matching runtime catalog.

## iOS

On macOS, install Xcode (16 or later) and XcodeGen. The generated project
targets iOS 17.4 or later and uses Swift Package Manager for ZIPFoundation.

```sh
brew install xcodegen
mix mobile.setup.ios
open native/ios/SampleApp.xcodeproj
```

Replace `SampleApp` with your generated app's module name. `mobile.new`
creates the iOS scaffold; `mix mobile.setup.ios` generates the Xcode project and
stages the native runtime. Xcode resolves ZIPFoundation when you open or build
the project. Select an iOS Simulator in Xcode and run the app.
To run on a physical device, configure a signing team and a bundle identifier in Xcode.

## Android

On macOS or Linux, install Android Studio with Android SDK 36, the NDK and
CMake 3.22.1. Use Java 17. Stage the native runtime before opening Android Studio:

```sh
mix mobile.setup.android
```

Then open `native/android`, let Gradle sync, and run on an emulator or device.
Both setup commands read the catalog from the app root. For a local bundle,
add `--runtime-source /path/to/runtime-assets`. The selected database profile
chooses the optional NIF. Native binaries are not part of the Hex package.

If Android Studio cannot find `mix` or the SDK, check the generated build
scripts and the IDE's toolchain settings. Run `./app/run_mix` from
`native/android` to diagnose the Elixir release step separately.

## If the standalone Tailwind binary fails on macOS

If `mix tailwind` is killed (for example, exit 137), use the npm CLI rather
than re-signing the standalone download. With a supported Node.js release,
install the version set in the generated project's Tailwind config. For
Tailwind 4.3.0:

```sh
npm --prefix assets install --save-dev --save-exact tailwindcss@4.3.0 @tailwindcss/cli@4.3.0
```

Add this to `config/config.exs`:

```elixir
config :tailwind, path: Path.expand("../assets/node_modules/.bin/tailwindcss", __DIR__)
```

If the generated `assets/css/app.css` uses extensionless DaisyUI Git bundle
paths, change its plugin imports to the existing ESM bundles:
`daisyui/packages/bundle/daisyui.mjs` and
`daisyui/packages/bundle/daisyui-theme.mjs` (all occurrences). Keep the theme
options in place. Make Node.js available to the native build, then retry.

## Verify the first launch

The app should display its Phoenix page in a native WebView. If it builds but
does not render, inspect the Xcode console or Android Studio Logcat for startup
errors. The native build packages the local Phoenix release; you do not need a
separately running `mix phx.server` for this check.
