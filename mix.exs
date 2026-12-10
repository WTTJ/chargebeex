defmodule Chargebeex.MixProject do
  use Mix.Project

  @source_url "https://github.com/WTTJ/chargebeex"

  def project do
    [
      app: :chargebeex,
      name: "chargebeex",
      description: "Elixir implementation of Chargebee API v2",
      package: %{
        licenses: ["MIT"],
        links: %{
          github: @source_url
        }
      },
      source_url: @source_url,
      homepage_url: @source_url,
      version: "0.11.0",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      # hackney is optional: consumers without it must still compile without warnings.
      elixirc_options: [no_warn_undefined: [{:hackney, :request, 5}]],
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: docs()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      env: [
        host: "chargebee.com",
        path: "/api/v2",
        namespace: System.get_env("CHARGEBEEX_NAMESPACE"),
        api_key: System.get_env("CHARGEBEEX_API_KEY")
      ]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:jason, "~> 1.0"},
      {:hackney, "~> 1.18 or ~> 4.0", optional: true},
      {:req, "~> 0.7"},
      {:plug, "~> 1.11"},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:hammox, "~> 1.0", only: :test},
      {:mix_test_watch, "~> 1.0", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.6", only: [:dev, :test], runtime: false},
      {:typed_struct, "~> 0.3.0"},
      {:dialyxir, ">= 0.0.0", only: [:dev], runtime: false},
      {:exconstructor, "~> 1.3.0"},
      {:telemetry, "~> 1.3"}
    ]
  end

  def docs do
    [
      extras: extras(),
      main: "readme",
      source_url: @source_url,
      source_ref: "main",
      homepage_url: @source_url,
      formatters: ["html"],
      groups_for_modules: [
        Client: [
          Chargebeex.ClientBehaviour,
          Chargebeex.Client.Req,
          Chargebeex.Client.Hackney
        ],
        Resources: [
          Chargebeex.AttachedItem,
          Chargebeex.Card,
          Chargebeex.Customer,
          Chargebeex.CustomerEntitlement,
          Chargebeex.Event,
          Chargebeex.EntitlementOverride,
          Chargebeex.Invoice,
          Chargebeex.PortalSession,
          Chargebeex.Subscription,
          Chargebeex.SubscriptionEntitlement,
          Chargebeex.Quote,
          Chargebeex.HostedPage,
          Chargebeex.ItemPrice,
          Chargebeex.PaymentSource,
          Chargebeex.Item,
          Chargebeex.Usage
        ]
      ]
    ]
  end

  defp extras() do
    ["README.md": [title: "Overview"]]
  end
end
