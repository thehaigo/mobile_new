defmodule Mix.Tasks.Mobile.New do
  @shortdoc "Create and set up a Phoenix app for elixir-mobile"
  @moduledoc """
  Create an elixir-mobile app from any directory.

  Install Hex and the Phoenix generator before first use.

      mix mobile.new PATH [--os both|android|ios] [--database sqlite|none|turso]
        [--mobile-setup-path PATH] [--turso-ex-path PATH] [--mailer | --no-mailer] [--no-dashboard]
        [--no-setup] [--runtime-catalog PATH] [--runtime-source DIR]

  New projects use the latest stable MobileSetup tag and keep that tag in mix.exs.
  After generating, the task fetches dependencies, formats the project and runs
  the selected native setup tasks. Use `--no-setup` for generation only.
  It does not build or run a native app, run migrations, or build web assets.
  A custom verified catalog can be passed with `--runtime-catalog PATH`; an
  offline asset directory can also be passed with `--runtime-source DIR`.
  Mailer generation is off by default; use `--mailer` to enable it.
  """
  use Mix.Task

  alias MobileNew.{ProjectSetup, SetupTag}

  @switches [
    os: :string,
    database: :string,
    mobile_setup_path: :string,
    turso_ex_path: :string,
    mailer: :boolean,
    no_dashboard: :boolean,
    setup: :boolean,
    runtime_catalog: :string,
    runtime_source: :string
  ]

  # Use a separate Elixir process so the archive does not shadow the real task
  # while the pinned generator (which owns its native templates) is loaded.
  @bootstrap """
  [archive_ebin, tag, path | args] = System.argv()
  Mix.start()
  Code.delete_path(archive_ebin)
  Mix.env(:dev)

  source =
    if path == "" do
      [github: "thehaigo/mobile_setup", tag: tag]
    else
      [path: path]
    end

  Mix.install([{:mobile_setup, source}])

  # Another installed MobileNew archive may expose the same task name.
  task = Mix.Tasks.Mobile.New
  beam = Application.app_dir(:mobile_setup, "ebin/Elixir.Mix.Tasks.Mobile.New")
  :code.purge(task)
  :code.delete(task)
  {:module, ^task} = :code.load_abs(String.to_charlist(beam))
  task.run_from_archive(args, if(path == "", do: tag))
  """

  @impl Mix.Task
  def run(args) when args in [["--help"], ["-h"]], do: Mix.shell().info(@moduledoc)

  def run(args) do
    {options, positional, invalid} = OptionParser.parse(args, strict: @switches)

    unless invalid == [] and length(positional) == 1 do
      Mix.raise("Expected a project path and supported options. See mix help mobile.new.")
    end

    unless Mix.Task.get("phx.new") do
      Mix.raise("Install the Phoenix generator first: mix archive.install hex phx_new")
    end

    [target] = positional
    root = Path.expand(target)
    {setup_options, options} = Keyword.split(options, [:setup, :runtime_catalog, :runtime_source])

    setup_options =
      setup_options
      |> Keyword.merge(Keyword.take(options, [:os, :database]))
      |> ProjectSetup.resolve_options!()

    path =
      case Keyword.get(options, :mobile_setup_path) do
        nil ->
          ""

        value ->
          path = Path.expand(value)

          unless File.regular?(Path.join(path, "mix.exs")) do
            Mix.raise("--mobile-setup-path must point to a checkout with a mix.exs file.")
          end

          path
      end

    elixir = Path.expand("../../bin/elixir", Application.app_dir(:elixir))
    mix = Path.join(Path.dirname(elixir), "mix")

    env =
      [
        {"PATH", Path.dirname(elixir) <> ":" <> System.get_env("PATH", "")},
        {"MIX_ENV", "dev"},
        {"MIX_TARGET", nil},
        {"MIX_EXS", nil},
        {"MIX_BUILD_PATH", nil},
        {"MIX_BUILD_ROOT", nil},
        {"MIX_DEPS_PATH", nil},
        {"MIX_LOCKFILE", nil}
      ]

    archive_ebin = __MODULE__ |> :code.which() |> Path.dirname()
    # The pinned generator enables mail by default and accepts --no-mailer to omit it.
    mailer_args = if Keyword.get(options, :mailer, false), do: [], else: ["--no-mailer"]

    generator_args =
      positional ++ OptionParser.to_argv(Keyword.delete(options, :mailer), @switches)

    tag = if path == "", do: SetupTag.latest!(), else: ""

    argv = [
      "-e",
      @bootstrap,
      "--",
      archive_ebin,
      tag,
      path | generator_args ++ mailer_args
    ]

    case System.cmd(elixir, argv,
           env: env,
           stderr_to_stdout: true,
           into: IO.stream(:stdio, :line)
         ) do
      {_, 0} ->
        ProjectSetup.run!(root, setup_options, fn cwd, args ->
          {_, status} =
            System.cmd(elixir, [mix | args],
              cd: cwd,
              env: env,
              stderr_to_stdout: true,
              into: IO.stream(:stdio, :line)
            )

          status
        end)

      {_, status} ->
        Mix.raise("mobile.new generator exited with status #{status}.")
    end
  end
end
