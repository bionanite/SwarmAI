import Config

# Production configuration with security best practices

# Configure endpoint
config :swarm_ai, SwarmAIWeb.Endpoint,
  url: [host: System.get_env("PHX_HOST") || "example.com", port: 443, scheme: "https"],
  http: [
    port: String.to_integer(System.get_env("PORT") || "4000"),
    transport_options: [socket_opts: [:inet6]]
  ],
  secret_key_base: System.get_env("SECRET_KEY_BASE"),
  force_ssl: [rewrite_on: [:x_forwarded_proto]],
  cache_static_manifest: "priv/static/cache_manifest.json",
  check_origin: true,
  code_reloader: false,
  server: true

# Database configuration with connection pooling optimization
config :swarm_ai, SwarmAI.Repo,
  url: System.get_env("DATABASE_URL"),
  pool_size: String.to_integer(System.get_env("DATABASE_POOL_SIZE") || "20"),
  queue_target: 5000,
  queue_interval: 1000,
  ssl: System.get_env("DATABASE_SSL") == "true",
  prepare: :unnamed,
  timeout: 15_000,
  pool_timeout: 10_000

# Logging configuration
config :logger,
  level: String.to_atom(System.get_env("LOG_LEVEL") || "info"),
  backends: [:console],
  compile_time_purge_matching: [
    [level_lower_than: :info]
  ]

config :logger, :console,
  format: {Jason, :encode!},
  metadata: [:request_id, :user_id, :trace_id, :span_id]

# Security configuration
config :swarm_ai, :security,
  encryption_key: System.get_env("ENCRYPTION_KEY"),
  jwt_secret: System.get_env("JWT_SECRET"),
  api_key_salt: System.get_env("API_KEY_SALT"),
  cors_origins: (System.get_env("CORS_ORIGINS") || "") |> String.split(","),
  force_ssl: System.get_env("FORCE_SSL") == "true"

# Rate limiting configuration
config :swarm_ai, :rate_limiting,
  enabled: System.get_env("ENABLE_RATE_LIMITING") != "false",
  max_requests: String.to_integer(System.get_env("RATE_LIMIT_MAX_REQUESTS") || "100"),
  window_ms: String.to_integer(System.get_env("RATE_LIMIT_WINDOW_MS") || "60000")

# AI Services configuration
config :swarm_ai, :llm,
  openai_api_key: System.get_env("OPENAI_API_KEY"),
  anthropic_api_key: System.get_env("ANTHROPIC_API_KEY"),
  max_cost_usd: String.to_float(System.get_env("LLM_MAX_COST_USD") || "100.00"),
  default_model: System.get_env("LLM_DEFAULT_MODEL") || "gpt-4"

# Cache configuration
config :swarm_ai, :cache,
  enabled: System.get_env("ENABLE_CACHE") != "false",
  adapter: Nebulex.Adapters.Redis,
  conn_opts: [
    url: System.get_env("REDIS_URL") || "redis://localhost:6379/0"
  ],
  ttl: String.to_integer(System.get_env("CACHE_TTL_SECONDS") || "3600")

# Monitoring configuration
config :swarm_ai, :monitoring,
  sentry_dsn: System.get_env("SENTRY_DSN"),
  datadog_api_key: System.get_env("DATADOG_API_KEY"),
  enable_analytics: System.get_env("ENABLE_ANALYTICS") == "true",
  enable_audit_log: System.get_env("ENABLE_AUDIT_LOG") == "true"

# Oban configuration for background jobs
config :swarm_ai, Oban,
  repo: SwarmAI.Repo,
  plugins: [
    {Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7},  # 7 days
    {Oban.Plugins.Cron,
     crontab: [
       {"0 2 * * *", SwarmAI.Jobs.DailyCleanup},
       {"*/15 * * * *", SwarmAI.Jobs.HealthCheck},
       {"0 * * * *", SwarmAI.Jobs.MetricsAggregator}
     ]},
    {Oban.Plugins.Lifeline, rescue_after: :timer.minutes(30)}
  ],
  queues: [
    default: 10,
    critical: 50,
    background: 5,
    llm: 3,
    analytics: 2
  ],
  shutdown_grace_period: :timer.seconds(30)

# Email configuration
config :swarm_ai, SwarmAI.Mailer,
  adapter: Swoosh.Adapters.SMTP,
  relay: System.get_env("SMTP_HOST") || "smtp.sendgrid.net",
  port: String.to_integer(System.get_env("SMTP_PORT") || "587"),
  username: System.get_env("SMTP_USERNAME"),
  password: System.get_env("SMTP_PASSWORD"),
  tls: :always,
  auth: :always,
  retries: 3

# Static files configuration with CDN
config :swarm_ai, :static,
  at: "/",
  from: :swarm_ai,
  gzip: true,
  cache_control_for_etags: "public, max-age=31536000",
  headers: %{
    "cache-control" => "public, max-age=31536000",
    "x-content-type-options" => "nosniff"
  }

# Performance optimizations
config :phoenix, :json_library, Jason
config :phoenix, :filter_parameters, ["password", "token", "secret", "api_key"]

# Cluster configuration for distributed systems
if System.get_env("CLUSTER_ENABLED") == "true" do
  config :libcluster,
    topologies: [
      k8s: [
        strategy: Cluster.Strategy.Kubernetes.DNS,
        config: [
          service: "swarm-ai-headless",
          application_name: "swarm_ai",
          kubernetes_namespace: System.get_env("K8S_NAMESPACE") || "default",
          polling_interval: 5_000
        ]
      ]
    ]
end

# Do not print debug messages in production
config :logger, level: :info

# Import runtime configuration
import_config "runtime.exs"
