defmodule Mix.Tasks.Mobile.New do
  @shortdoc "Create a Phoenix app scaffold for elixir-mobile"
  @moduledoc """
  Create an elixir-mobile app from any directory.

  Install Hex and the Phoenix generator before first use.

      mix mobile.new PATH [--os both|android|ios] [--database sqlite|none|turso]
        [--mobile-setup-path PATH] [--turso-ex-path PATH] [--mailer | --no-mailer] [--no-dashboard]

  New projects use the latest stable MobileSetup tag and keep that tag in mix.exs.
  The generated application's dependencies and native build are separate.
  Mailer generation is off by default; use `--mailer` to enable it.
  """
  use Mix.Task

  alias MobileNew.SetupTag

  @switches [
    os: :string,
    database: :string,
    mobile_setup_path: :string,
    turso_ex_path: :string,
    mailer: :boolean,
    no_dashboard: :boolean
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
  Mix.Tasks.Mobile.New.run_from_archive(args, if(path == "", do: tag))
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
    env = [{"PATH", Path.dirname(elixir) <> ":" <> System.get_env("PATH", "")}]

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
      {_, 0} -> :ok
      {_, status} -> Mix.raise("mobile.new generator exited with status #{status}.")
    end
  end
end
