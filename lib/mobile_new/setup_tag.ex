defmodule MobileNew.SetupTag do
  @moduledoc false

  @remote "https://github.com/thehaigo/mobile_setup.git"
  @tag_prefix "mobile_setup-v"
  @ref_prefix "refs/tags/" <> @tag_prefix
  @minimum Version.parse!("0.2.3")

  def latest! do
    git =
      System.find_executable("git") ||
        Mix.raise("Git is required to find the latest MobileSetup tag.")

    case System.cmd(git, ["ls-remote", "--refs", "--tags", @remote, @ref_prefix <> "*"],
           env: [{"GIT_TERMINAL_PROMPT", "0"}],
           stderr_to_stdout: true
         ) do
      {refs, 0} ->
        latest_stable_tag(refs) ||
          Mix.raise(
            "No compatible stable MobileSetup tag was found on GitHub (expected #{@minimum} or newer)."
          )

      {_output, status} ->
        Mix.raise(
          "Could not look up the latest MobileSetup tag on GitHub (git exit #{status}). Check GitHub access or use --mobile-setup-path."
        )
    end
  end

  def latest_stable_tag(refs) do
    refs
    |> String.split("\n", trim: true)
    |> Enum.flat_map(&stable_version/1)
    |> Enum.max_by(&elem(&1, 1), Version, fn -> {nil, nil} end)
    |> elem(0)
  end

  defp stable_version(line) do
    with [_object, @ref_prefix <> tag_version] <- String.split(String.trim(line), "\t", parts: 2),
         {:ok, %Version{pre: [], build: nil} = version} <- Version.parse(tag_version),
         comparison when comparison in [:eq, :gt] <- Version.compare(version, @minimum) do
      [{@tag_prefix <> tag_version, version}]
    else
      _ -> []
    end
  end
end
