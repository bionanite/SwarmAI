#!/bin/sh
set -e

# Production Docker entrypoint for SwarmAI

echo "Starting SwarmAI Production Container..."

# Wait for database to be ready
if [ -n "$DATABASE_URL" ]; then
  echo "Waiting for database..."
  
  # Extract host and port from DATABASE_URL
  DB_HOST=$(echo $DATABASE_URL | sed -n 's/.*@\([^:]*\):.*/\1/p')
  DB_PORT=$(echo $DATABASE_URL | sed -n 's/.*:\([0-9]*\)\/.*/\1/p')
  
  if [ -z "$DB_PORT" ]; then
    DB_PORT=5432
  fi
  
  # Wait for PostgreSQL to be ready
  until pg_isready -h $DB_HOST -p $DB_PORT -U postgres; do
    echo "Database is unavailable - sleeping"
    sleep 2
  done
  
  echo "Database is ready!"
fi

# Run migrations if enabled
if [ "$RUN_MIGRATIONS" = "true" ]; then
  echo "Running database migrations..."
  /app/bin/swarm_ai eval "SwarmAI.Release.migrate()"
  echo "Migrations completed!"
fi

# Seed database if enabled (only for staging/dev)
if [ "$SEED_DATABASE" = "true" ] && [ "$MIX_ENV" != "prod" ]; then
  echo "Seeding database..."
  /app/bin/swarm_ai eval "SwarmAI.Release.seed()"
  echo "Database seeded!"
fi

# Set up cluster if enabled
if [ "$CLUSTER_ENABLED" = "true" ]; then
  echo "Setting up cluster..."
  export RELEASE_DISTRIBUTION=name
  export RELEASE_NODE=swarm_ai@$(hostname -f)
  
  if [ -n "$RELEASE_COOKIE" ]; then
    export RELEASE_COOKIE=$RELEASE_COOKIE
  else
    echo "Warning: RELEASE_COOKIE not set, using default (insecure!)"
  fi
fi

# Configure SSL if certificates are provided
if [ -f "/app/certs/cert.pem" ] && [ -f "/app/certs/key.pem" ]; then
  echo "SSL certificates found, enabling HTTPS..."
  export PHX_SERVER=true
  export FORCE_SSL=true
fi

# Set memory limits for BEAM VM
if [ -n "$MEMORY_LIMIT_MB" ]; then
  export ERL_MAX_ETS_TABLES=50000
  export ERL_MAX_PORTS=65536
  export ELIXIR_ERL_OPTIONS="+S 4:4 +stbt db +K true +A 128 +hms ${MEMORY_LIMIT_MB}"
else
  export ELIXIR_ERL_OPTIONS="+S 4:4 +stbt db +K true +A 128"
fi

# Execute the command
case "$1" in
  start)
    echo "Starting SwarmAI application..."
    exec /app/bin/swarm_ai start
    ;;
  start_iex)
    echo "Starting SwarmAI with interactive shell..."
    exec /app/bin/swarm_ai start_iex
    ;;
  daemon)
    echo "Starting SwarmAI as daemon..."
    exec /app/bin/swarm_ai daemon
    ;;
  daemon_iex)
    echo "Starting SwarmAI daemon with IEx..."
    exec /app/bin/swarm_ai daemon_iex
    ;;
  eval)
    echo "Evaluating: $2"
    exec /app/bin/swarm_ai eval "$2"
    ;;
  remote)
    echo "Connecting to remote console..."
    exec /app/bin/swarm_ai remote
    ;;
  restart)
    echo "Restarting SwarmAI..."
    exec /app/bin/swarm_ai restart
    ;;
  stop)
    echo "Stopping SwarmAI..."
    exec /app/bin/swarm_ai stop
    ;;
  pid)
    exec /app/bin/swarm_ai pid
    ;;
  version)
    exec /app/bin/swarm_ai version
    ;;
  *)
    echo "Usage: $0 {start|start_iex|daemon|daemon_iex|eval|remote|restart|stop|pid|version}"
    exit 1
    ;;
esac
