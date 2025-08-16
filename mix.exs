
defmodule SwarmAI.MixProject do
  use Mix.Project
  def project do
    [app: :swarm_ai, version: "1.0.0", elixir: "~> 1.16", start_permanent: Mix.env()==:prod, deps: deps()]
  end
  def application do
    [mod: {SwarmAI.App, []}, extra_applications: [:logger, :runtime_tools, :inets, :ssl]]
  end
  defp deps do
    [
      {:phoenix, "~> 1.7"},
      {:phoenix_html, "~> 4.0"},
      {:phoenix_live_view, "~> 0.20"},
      {:bandit, "~> 1.5"},
      {:ecto_sql, "~> 3.11"},
      {:postgrex, ">= 0.0.0"},
      {:oban, "~> 2.17"},
      {:jason, "~> 1.4"},
      {:req, "~> 0.5"},
      {:floki, "~> 0.36"},
      {:yaml_elixir, "~> 2.9"},
      {:telemetry_metrics, "~> 0.6"},
      {:telemetry_metrics_prometheus, "~> 1.1"},
      {:dotenvy, "~> 0.8.0"}
    ]
  end
end
