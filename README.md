# mobile_new

The **elixir-mobile** generator adds a global `mix mobile.new` command. It creates a Phoenix app
and adds native templates for iOS, Android, or both. The first run
fetches the pinned `mobile_setup` generator. The Mix archive itself does not
contain the native runtimes.

## Before you start

- Install Git, Erlang/OTP and Elixir. The generated app's native build uses
  Erlang/OTP 28 and Elixir 1.19; see the [platform setup guide](guides/platform-setup.md)
  for the full toolchain and first-run steps.
- Install Hex and the Phoenix generator (`phx_new`). If your Phoenix generator
  is older, some optional flags may not be available.
- Native runtime downloads require curl 8.4 or newer. For automatic iOS setup,
  have Xcode and XcodeGen installed.

## Install from Hex

Hex version 0.1.2 generates the scaffold only. To try automatic setup before
it is available in Hex, use the source installation below.

Run these commands from a directory outside any Mix project:

```sh
mix local.hex
mix archive.install hex phx_new
mix archive.install hex mobile_new
mix mobile.new sample_app --os both --database sqlite
cd sample_app
```

Choose a new directory whose final name is lowercase snake_case. The generator
never overwrites an existing directory. It runs `mix deps.get`, `mix format`
and the selected `mix mobile.setup.ios` / `mix mobile.setup.android` tasks in
the new project. It does not run migrations, build web assets, build a native
binary or launch the app. Follow [Platform setup](guides/platform-setup.md) to
launch it in Xcode or Android Studio.

## Choose a target and database

```sh
mix mobile.new ios_sample --os ios
mix mobile.new android_sample --os android --database none
```

- `--os`: `both` (default), `ios`, or `android`.
- `--database`: `sqlite` (default), `none` (no Ecto), or `turso`.
  Turso is iOS-only and requires `--turso-ex-path PATH` to a local TursoEx
  checkout and a matching native runtime.
- `--mailer`: include the Phoenix mailer. The default is `--no-mailer`.
- `--no-dashboard`: omit Phoenix LiveDashboard, which is included by default.
- `--mobile-setup-path PATH`: use a local MobileSetup checkout instead of the
  latest stable Git tag. This also makes the generated app use that local checkout
  as its development dependency. Use only a compatible checkout you trust.
- `--no-setup`: stop after generating the scaffold instead of fetching
  dependencies, formatting or running native setup.
- `--runtime-catalog PATH`: use a matching custom catalog instead of the
  bundled SQLite/no-database catalog. Pass `--runtime-source DIR` for offline assets.

For each new app, MobileNew looks up the latest stable `mobile_setup-v*` tag
from GitHub (0.2.2 or newer). The generated `mix.exs` keeps the selected tag
so an existing app never changes generators automatically.

Automatic iOS setup requires macOS and XcodeGen. For Turso, it also requires a
compatible custom catalog; without one, generation, dependency fetching and
formatting still run and native setup is deferred.

Run `mix help mobile.new` for the command syntax. To convert an existing
Phoenix app, add MobileSetup as a development dependency and run
`mix mobile.install`; MobileNew is designed for new projects.

## Build and test locally

From the `mobile_new` project root:

```sh
scratch="$(mktemp -d)"
export MIX_HOME="$scratch/mix"
export MIX_ARCHIVES="$MIX_HOME/archives" MIX_INSTALL_DIR="$scratch/installs"
mix local.hex --force
mix archive.install hex phx_new --force
MIX_ENV=prod mix archive.build -o "$scratch/mobile_new.ez"
cd "$scratch"
mix archive.install ./mobile_new.ez --force
mix mobile.new sample_app --os both --database sqlite
```

## Build these docs

Run from the `mobile_new` project root:

```sh
mix deps.get
mix docs
```

Open `doc/index.html`. ExDoc is a development-only dependency and is not
required to install or use the archive.

## Release order

1. Tag the matching source at `thehaigo/mobile_setup` with a stable
   `mobile_setup-v<version>` tag. The generator selects the latest eligible
   tag, and the generated project keeps that same tag.
2. Build and install the archive in a clean Mix home. Run `mix mobile.new`
   from outside any Mix project without the local override. Verify that a
   generated app builds and launches on each supported platform.
3. Generate the docs and publish the `mobile_new` Hex package from this
   directory only. Do not add the project's native binaries to the archive.
