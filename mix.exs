defmodule DesktopNew.MixProject do
  use Mix.Project

  def project do
    [
      app: :desktop_new,
      version: "0.1.0",
      elixir: "~> 1.16",
      description: "Standalone ElixirDesktop project generator",
      deps: [{:ex_doc, "~> 0.40.5", only: :dev, runtime: false}],
      docs: [
        main: "readme",
        extras: ["README.md", "guides/platform-setup.md"]
      ],
      package: [
        files: ~w(lib guides mix.exs README.md),
        licenses: ["MIT"],
        links: %{"GitHub" => "https://github.com/thehaigo/desktop_setup"}
      ]
    ]
  end
end
