
import Config
if config_env() == :prod do
  db_url = System.get_env("DATABASE_URL")
  config :swarm_ai, SwarmAI.Repo, url: db_url, pool_size: 10, ssl: false
  host = System.get_env("HOST", "0.0.0.0")
  port = String.to_integer(System.get_env("PORT", "4000"))
  lv_salt = System.get_env("LIVE_VIEW_SALT", "GFv7Jv7-QjuOGQBE")
  config :swarm_ai, SwarmAIWeb.Endpoint,
    url: [host: host, port: port],
    http: [ip: {0,0,0,0}, port: port],
    secret_key_base: System.fetch_env!("SECRET_KEY_BASE"),
    live_view: [signing_salt: lv_salt],
    server: true
end
