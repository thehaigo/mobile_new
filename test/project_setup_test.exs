defmodule MobileNew.ProjectSetupTest do
  use ExUnit.Case, async: true

  alias MobileNew.ProjectSetup

  @mac %{macos?: true, xcodegen?: true}
  @pins "erlang 28.5.0.9\nelixir 1.19.5-otp-28\n"

  @tag :tmp_dir
  test "sets up the generated project and both requested native targets", %{tmp_dir: root} do
    write_pins(root, ["ios", "android"])
    assert :ok = ProjectSetup.run!(root, [], runner(), @mac)
    assert_receive {^root, ["deps.get"]}
    assert_receive {^root, ["format"]}
    assert_receive {^root, ["mobile.setup.ios"]}
    assert_receive {^root, ["mobile.setup.android"]}
    refute File.exists?(Path.join(root, ".mobile-runtime-catalog.json"))
  end

  @tag :tmp_dir
  test "only runs the selected target and resolves custom paths from the caller", %{tmp_dir: root} do
    catalog = Path.join(root, "catalog.json")
    File.write!(catalog, "{}")

    opts =
      ProjectSetup.resolve_options!(
        [os: "android", runtime_catalog: "catalog.json", runtime_source: "."],
        root
      )

    assert :ok = ProjectSetup.run!(root, opts, runner(), @mac)
    assert_receive {^root, ["deps.get"]}
    assert_receive {^root, ["format"]}

    assert_receive {^root,
                    [
                      "mobile.setup.android",
                      "--runtime-catalog",
                      ^catalog,
                      "--runtime-source",
                      ^root
                    ]}

    refute_received {^root, ["mobile.setup.ios" | _]}
    refute File.exists?(Path.join(root, ".mobile-runtime-catalog.json"))
  end

  @tag :tmp_dir
  test "leaves the scaffold only with --no-setup", %{tmp_dir: root} do
    assert :ok = ProjectSetup.run!(root, [setup: false], runner(), @mac)
    refute_received {^root, _}
    refute File.exists?(Path.join(root, ".mobile-runtime-catalog.json"))
  end

  @tag :tmp_dir
  test "defers iOS where XcodeGen is unavailable but still stages Android", %{tmp_dir: root} do
    write_pins(root, ["android"])
    assert :ok = ProjectSetup.run!(root, [], runner(), %{@mac | xcodegen?: false})
    assert_receive {^root, ["deps.get"]}
    assert_receive {^root, ["format"]}
    assert_receive {^root, ["mobile.setup.android"]}
    refute_received {^root, ["mobile.setup.ios" | _]}
  end

  @tag :tmp_dir
  test "never substitutes the SQLite catalog for Turso", %{tmp_dir: root} do
    assert :ok = ProjectSetup.run!(root, [os: "ios", database: "turso"], runner(), @mac)
    assert_receive {^root, ["deps.get"]}
    assert_receive {^root, ["format"]}
    refute_received {^root, ["mobile.setup.ios" | _]}
    refute File.exists?(Path.join(root, ".mobile-runtime-catalog.json"))
  end

  @tag :tmp_dir
  test "keeps the scaffold and stops after a failed command", %{tmp_dir: root} do
    write_pins(root, ["ios"])

    assert_raise Mix.Error, ~r/mix deps.get failed .*The scaffold was kept/, fn ->
      ProjectSetup.run!(root, [os: "ios"], runner(9), @mac)
    end

    assert_receive {^root, ["deps.get"]}
    refute_received {^root, ["format"]}
    assert File.regular?(Path.join(root, "native/ios/.tool-versions"))
  end

  defp runner(status \\ 0) do
    fn root, args ->
      send(self(), {root, args})
      status
    end
  end

  defp write_pins(root, targets) do
    for target <- targets do
      native = Path.join([root, "native", target])
      File.mkdir_p!(native)
      File.write!(Path.join(native, ".tool-versions"), @pins)
    end
  end
end
