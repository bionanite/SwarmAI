
import Config
config :swarm_ai, ecto_repos: [SwarmAI.Repo]
config :swarm_ai, SwarmAIWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  url: [host: System.get_env("HOST") || "localhost"],
  http: [ip: {127, 0, 0, 1}, port: String.to_integer(System.get_env("PORT") || "4000")],
  server: true,
  secret_key_base: System.get_env("SECRET_KEY_BASE") || String.duplicate("a", 64),
  live_view: [signing_salt: "lv-signing-salt-must-be-at-least-32-chars"],
  render_errors: [formats: [html: SwarmAIWeb.ErrorHTML, json: SwarmAIWeb.ErrorJSON], layout: false],
  pubsub_server: SwarmAI.PubSub

config :swarm_ai, SwarmAI.Repo,
  username: System.get_env("PGUSER") || "postgres",
  password: System.get_env("PGPASSWORD") || "postgres",
  hostname: System.get_env("PGHOST") || "localhost",
  database: System.get_env("PGDATABASE") || "swarmai_dev",
  port: String.to_integer(System.get_env("PGPORT") || "5432")
config :swarm_ai, Oban,
  repo: SwarmAI.Repo,
  plugins: [],
  queues: [default: 1]

config :telemetry_metrics_prometheus, metrics: {SwarmAI.Telemetry, :metrics, []}
