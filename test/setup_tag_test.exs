defmodule MobileNew.SetupTagTest do
  use ExUnit.Case, async: true

  alias MobileNew.SetupTag

  test "selects the newest compatible stable tooling tag using semantic versions" do
    refs = """
    hash1\trefs/tags/mobile_setup-v0.2.1
    hash2\trefs/tags/mobile_setup-v0.2.9
    hash3\trefs/tags/mobile_setup-v0.2.10
    hash4\trefs/tags/mobile_setup-v0.3.0-rc.1
    hash5\trefs/tags/mobile_setup-v0.9.0+exp
    hash6\trefs/tags/tool-v9.0.0
    hash7\trefs/tags/mobile_setup-v0.8.0^{}
    """

    assert SetupTag.latest_stable_tag(refs) == "mobile_setup-v0.2.10"
  end

  test "ignores tags without both IDE commands, prereleases and malformed tags" do
    refs = """
    hash1\trefs/tags/mobile_setup-v0.2.0
    hash0\trefs/tags/mobile_setup-v0.2.1
    older\trefs/tags/mobile_setup-v0.2.2
    hash2\trefs/tags/mobile_setup-v0.3.0-beta
    hash3\trefs/tags/mobile_setup-vlatest
    """

    assert SetupTag.latest_stable_tag(refs) == nil
    assert SetupTag.latest_stable_tag("") == nil

    assert SetupTag.latest_stable_tag(refs <> "hash\trefs/tags/mobile_setup-v0.2.3\n") ==
             "mobile_setup-v0.2.3"
  end
end
