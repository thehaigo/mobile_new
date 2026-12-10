defmodule MobileNew.ProjectSetup do
  @moduledoc false

  @runtime_switches [runtime_catalog: :string, runtime_source: :string]

  def resolve_options!(options, root \\ File.cwd!()) do
    if options[:setup] == false do
      if Keyword.take(options, Keyword.keys(@runtime_switches)) != [] do
        Mix.raise("--runtime-catalog and --runtime-source require project setup.")
      end

      options
    else
      catalog = options[:runtime_catalog] || System.get_env("MOBILE_RUNTIME_CATALOG")

      options
      |> resolve_path!(:runtime_catalog, catalog, root, &File.regular?/1)
      |> resolve_path!(:runtime_source, options[:runtime_source], root, &File.dir?/1)
    end
  end

  defp resolve_path!(opts, _key, nil, _root, _valid?), do: opts

  defp resolve_path!(opts, key, value, root, valid?) do
    path = Path.expand(value, root)
    flag = key |> Atom.to_string() |> String.replace("_", "-")

    unless valid?.(path), do: Mix.raise("Invalid --#{flag} path: #{path}")
    Keyword.put(opts, key, path)
  end

  def run!(root, options, runner, host \\ host()) do
    if options[:setup] != false do
      Mix.shell().info("Scaffold created. Continuing with project setup.")
      run_stage!(root, ["deps.get"], runner)
      run_stage!(root, ["format"], runner)

      {targets, deferred} =
        options
        |> Keyword.get(:os, "both")
        |> targets()
        |> Enum.split_with(&(deferred_reason(&1, options, host) == nil))

      runtime_args =
        options
        |> Keyword.take(Keyword.keys(@runtime_switches))
        |> Enum.sort()
        |> OptionParser.to_argv(@runtime_switches)

      Enum.each(targets, fn target ->
        run_stage!(root, ["mobile.setup.#{target}" | runtime_args], runner)
      end)

      if targets != [] do
        Mix.shell().info("Native setup complete: #{Enum.join(targets, ", ")}.")
      end

      Enum.each(deferred, fn target ->
        Mix.shell().info(
          "#{target} setup deferred: #{deferred_reason(target, options, host)} " <>
            "Then run mix mobile.setup.#{target} in #{root}."
        )
      end)
    end

    :ok
  end

  defp targets("both"), do: ["ios", "android"]
  defp targets(os) when os in ["ios", "android"], do: [os]

  defp host do
    %{
      macos?: :os.type() == {:unix, :darwin},
      xcodegen?: System.find_executable("xcodegen") != nil
    }
  end

  defp deferred_reason("ios", _opts, %{macos?: false}), do: "iOS setup requires macOS."

  defp deferred_reason("ios", _opts, %{xcodegen?: false}),
    do: "install Xcode and XcodeGen first (brew install xcodegen)."

  defp deferred_reason("ios", opts, _host) do
    if opts[:database] == "turso" and is_nil(opts[:runtime_catalog]) do
      "stage a compatible Turso runtime; the bundled catalog does not include Turso."
    end
  end

  defp deferred_reason("android", _opts, _host), do: nil

  defp run_stage!(root, args, runner) do
    command = Enum.join(["mix" | args], " ")

    case runner.(root, args) do
      0 ->
        :ok

      status ->
        Mix.raise(
          "Project created at #{root}, but #{command} failed (exit #{status}). " <>
            "The scaffold was kept. Fix the error and continue in that directory."
        )
    end
  end
end
