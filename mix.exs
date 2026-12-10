defmodule MobileNew.MixProject do
  use Mix.Project

  def project do
    [
      app: :mobile_new,
      version: "0.1.2",
      elixir: "~> 1.16",
      description: "elixir-mobile Phoenix project generator for iOS and Android",
      deps: [{:ex_doc, "~> 0.40.5", only: :dev, runtime: false}],
      docs: [
        main: "readme",
        extras: ["README.md", "guides/platform-setup.md"]
      ],
      package: [
        files: ~w(lib guides mix.exs README.md LICENSE),
        licenses: ["MIT"],
        links: %{
          "GitHub" => "https://github.com/thehaigo/mobile_new",
          "Native tooling" => "https://github.com/thehaigo/mobile_setup"
        }
      ]
    ]
  end
end
