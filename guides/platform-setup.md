# Platform setup

Use this guide after generating an app with `mix desktop.new`. Run the
commands from the generated app's root unless otherwise noted.

## Common toolchain

The native build scripts use [mise](https://mise.jdx.dev/) with Erlang/OTP 28
and Elixir 1.19. Install the toolchain used by the templates:

```sh
mise install erlang@28.3.1
mise install elixir@1.19.5-otp-28
```

Make sure `mise` is available in your shell, then fetch the generated project's
dependencies:

```sh
mix deps.get
mix format
```

## iOS

On macOS, install Xcode (16 or later), XcodeGen and Carthage. The generated
project targets iOS 17.4 or later.

```sh
brew install xcodegen carthage
mix desktop.setup.ios
open native/ios/SampleApp.xcodeproj
```

Replace `SampleApp` with your generated app's module name. `desktop.new`
creates the iOS scaffold; `mix desktop.setup.ios` generates the Xcode project and
prepares native dependencies. In Xcode, select an iOS Simulator and run the app.
To run on a physical device, configure a signing team and a bundle identifier in Xcode.

## Android

On macOS or Linux, install Android Studio with Android SDK 36, the NDK and
CMake 3.22.1. Use Java 17. Open `native/android` as a project in Android Studio,
let Gradle sync, select an emulator or a connected device, and run the app.
`desktop.new` already generated the Android project; there is no need to run
`mix desktop.setup.android` a second time.

If Android Studio cannot find `mix` or the SDK, check the generated build
scripts and the IDE's toolchain settings. Run `./app/run_mix` from
`native/android` to diagnose the Elixir release step separately.

## Verify the first launch

The app should display its Phoenix page in a native WebView. If it builds but
does not render, inspect the Xcode console or Android Studio Logcat for startup
errors. The native build packages the local Phoenix release; you do not need a
separately running `mix phx.server` for this check.
