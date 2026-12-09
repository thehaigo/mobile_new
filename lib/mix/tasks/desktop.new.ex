defmodule Mix.Tasks.Desktop.New do
  @shortdoc "Create a Phoenix app scaffold for ElixirDesktop"
  @moduledoc """
  Create an ElixirDesktop app from any directory.

  Install Hex and the Phoenix generator before first use.

      mix desktop.new PATH [--os both|android|ios] [--database sqlite|none|turso]
        [--desktop-setup-path PATH] [--turso-ex-path PATH] [--no-mailer] [--no-dashboard]

  The first run may download the pinned generator and its dependencies.
  The generated application's dependencies and native build are separate.
  """
  use Mix.Task

  @generator_tag "desktop_setup-v0.2.0"
  @switches [
    os: :string,
    database: :string,
    desktop_setup_path: :string,
    turso_ex_path: :string,
    no_mailer: :boolean,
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
      [github: "thehaigo/desktop_setup", tag: tag]
    else
      [path: path]
    end

  Mix.install([{:desktop_setup, source}])
  Mix.Tasks.Desktop.New.run_from_archive(args, if(path == "", do: tag))
  """

  @impl Mix.Task
  def run(args) when args in [["--help"], ["-h"]], do: Mix.shell().info(@moduledoc)

  def run(args) do
    {options, positional, invalid} = OptionParser.parse(args, strict: @switches)

    unless invalid == [] and length(positional) == 1 do
      Mix.raise("Expected a project path and supported options. See mix help desktop.new.")
    end

    unless Mix.Task.get("phx.new") do
      Mix.raise("Install the Phoenix generator first: mix archive.install hex phx_new")
    end

    path =
      case Keyword.get(options, :desktop_setup_path) do
        nil ->
          ""

        value ->
          path = Path.expand(value)

          unless File.regular?(Path.join(path, "mix.exs")) do
            Mix.raise("--desktop-setup-path must point to a checkout with a mix.exs file.")
          end

          path
      end

    elixir = Path.expand("../../bin/elixir", Application.app_dir(:elixir))
    env = [{"PATH", Path.dirname(elixir) <> ":" <> System.get_env("PATH", "")}]

    archive_ebin = __MODULE__ |> :code.which() |> Path.dirname()
    argv = ["-e", @bootstrap, "--", archive_ebin, @generator_tag, path | args]

    case System.cmd(elixir, argv,
           env: env,
           stderr_to_stdout: true,
           into: IO.stream(:stdio, :line)
         ) do
      {_, 0} -> :ok
      {_, status} -> Mix.raise("desktop.new generator exited with status #{status}.")
    end
  end
end
