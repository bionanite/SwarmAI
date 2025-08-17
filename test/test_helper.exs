ExUnit.start()

# Configure test database
Application.put_env(:swarm_ai, SwarmAI.Repo,
  username: System.get_env("TEST_PGUSER", "postgres"),
  password: System.get_env("TEST_PGPASSWORD", "postgres"),
  hostname: System.get_env("TEST_PGHOST", "localhost"),
  database: System.get_env("TEST_PGDATABASE", "swarm_ai_test"),
  port: String.to_integer(System.get_env("TEST_PGPORT", "5432")),
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10
)

# Start applications
{:ok, _} = Application.ensure_all_started(:swarm_ai)

# Set up Ecto Sandbox
Ecto.Adapters.SQL.Sandbox.mode(SwarmAI.Repo, :manual)