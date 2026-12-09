# DesktopNew

DesktopNew adds a global `mix desktop.new` command. It creates a Phoenix app
and adds the ElixirDesktop templates for iOS, Android, or both. The first run
fetches the pinned DesktopSetup generator. The Mix archive itself does not
contain the native runtimes.

## Before you start

- Install Git, Erlang/OTP and Elixir. The generated app's native build uses
  Erlang/OTP 28 and Elixir 1.19; see the [platform setup guide](guides/platform-setup.md)
  for the full toolchain and first-run steps.
- Install Hex and the Phoenix generator (`phx_new`). If your Phoenix generator
  is older, some optional flags may not be available.

## Install from Hex (after publication)

Run these commands from a directory outside any Mix project:

```sh
mix local.hex
mix archive.install hex phx_new
mix archive.install hex desktop_new
mix desktop.new sample_app --os both --database sqlite
cd sample_app
mix deps.get
mix format
```

Choose a new directory whose final name is lowercase snake_case. The generator
never overwrites an existing directory. It creates the source and templates;
it does not fetch the new app's dependencies or build native binaries. Follow
[Platform setup](guides/platform-setup.md) to launch it in Xcode or Android Studio.

## Choose a target and database

```sh
mix desktop.new ios_sample --os ios
mix desktop.new android_sample --os android --database none
```

- `--os`: `both` (default), `ios`, or `android`.
- `--database`: `sqlite` (default), `none` (no Ecto), or `turso`.
  Turso is iOS-only and requires `--turso-ex-path PATH` to a local TursoEx
  checkout and a matching native runtime.
- `--no-mailer` and `--no-dashboard`: omit those optional Phoenix components.
- `--desktop-setup-path PATH`: use a local DesktopSetup checkout instead of the
  pinned Git tag. This also makes the generated app use that local checkout
  as its development dependency. Use only a checkout you trust.

Run `mix help desktop.new` for the command syntax. To convert an existing
Phoenix app, add DesktopSetup as a development dependency and run
`mix desktop.install`; DesktopNew is designed for new projects.

## Build and test locally

From the `desktop_new` project root, with a sibling `desktop_setup` checkout:

```sh
setup_repo="$(cd ../desktop_setup && pwd -P)"
scratch="$(mktemp -d)"
export MIX_HOME="$scratch/mix"
export MIX_ARCHIVES="$MIX_HOME/archives" MIX_INSTALL_DIR="$scratch/installs"
mix local.hex --force
mix archive.install hex phx_new --force
MIX_ENV=prod mix archive.build -o "$scratch/desktop_new.ez"
cd "$scratch"
mix archive.install ./desktop_new.ez --force
mix desktop.new sample_app --desktop-setup-path "$setup_repo"
```

## Build these docs

Run from the `desktop_new` project root:

```sh
mix deps.get
mix docs
```

Open `doc/index.html`. ExDoc is a development-only dependency and is not
required to install or use the archive.

## Release order

1. Publish the matching DesktopSetup source as the Git tag named by
   `@generator_tag` in the archive task. The default generator and the
   generated project's DesktopSetup dependency use that same tag.
2. Build and install the archive in a clean Mix home. Run `mix desktop.new`
   from outside any Mix project without the local override. Verify that a
   generated app builds and launches on each supported platform.
3. Generate the docs and publish the `desktop_new` Hex package from this
   directory only. Do not add the project's native binaries to the archive.
