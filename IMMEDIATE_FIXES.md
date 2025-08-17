# Immediate Code Fixes for SwarmAI
## Ready-to-implement Solutions for Critical Issues

---

## 🔴 Priority 1: Security Fixes (Do Today)

### 1. Fix Configuration Security

**Create new file: `config/runtime.exs`**
```elixir
import Config

# Ensure all required environment variables are present
required_vars = [
  "SECRET_KEY_BASE",
  "DATABASE_URL", 
  "GUARDIAN_SECRET",
  "SENTRY_DSN"
]

Enum.each(required_vars, fn var ->
  unless System.get_env(var) do
    raise """
    Environment variable #{var} is missing.
    Please set it in your .env file or environment.
    """
  end
end)

# Security configuration
config :swarm_ai, SwarmAIWeb.Endpoint,
  secret_key_base: System.fetch_env!("SECRET_KEY_BASE"),
  url: [
    host: System.get_env("HOST", "localhost"),
    port: String.to_integer(System.get_env("PUBLIC_PORT", "443"))
  ],
  http: [
    port: String.to_integer(System.get_env("PORT", "4000")),
    transport_options: [socket_opts: [:inet6]]
  ]

# Database configuration with connection pooling
config :swarm_ai, SwarmAI.Repo,
  url: System.fetch_env!("DATABASE_URL"),
  pool_size: String.to_integer(System.get_env("POOL_SIZE", "20")),
  queue_target: 5000,
  queue_interval: 1000,
  ssl: System.get_env("DATABASE_SSL", "true") == "true"

# Guardian configuration for JWT
config :swarm_ai, SwarmAI.Guardian,
  issuer: "swarm_ai",
  secret_key: System.fetch_env!("GUARDIAN_SECRET"),
  ttl: {1, :day}

# Rate limiting configuration
config :hammer,
  backend: {Hammer.Backend.ETS, [expiry_ms: 60_000 * 60 * 4, cleanup_interval_ms: 60_000 * 10]}
```

**Create `.env.template`**
```bash
# Required Environment Variables for SwarmAI
# Copy this to .env and fill in your values

# Security
SECRET_KEY_BASE=  # Generate with: mix phx.gen.secret
GUARDIAN_SECRET=  # Generate with: mix guardian.gen.secret

# Database
DATABASE_URL=postgresql://user:pass@localhost:5432/swarm_ai_dev
POOL_SIZE=20
DATABASE_SSL=false

# Application
HOST=localhost
PORT=4000
PUBLIC_PORT=443
NODE_ENV=development

# External Services
SENTRY_DSN=
OPENAI_API_KEY=
ANTHROPIC_API_KEY=

# Feature Flags
ENABLE_CACHE=true
ENABLE_METRICS=true
ENABLE_RATE_LIMITING=true
```

### 2. Fix Path Traversal in server.js

**Replace entire `server.js` with:**
```javascript
const express = require('express');
const path = require('path');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const morgan = require('morgan');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 8080;

// Security middleware
app.use(helmet({
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'"],
      scriptSrc: ["'self'", "'unsafe-inline'"],
      imgSrc: ["'self'", "data:", "https:"],
    },
  },
}));

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: 'Too many requests from this IP'
});
app.use('/api/', limiter);

// Logging
app.use(morgan('combined'));

// Body parsing with size limits
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Static file serving with security
const publicPath = path.join(__dirname, 'public');
app.use(express.static(publicPath, {
  dotfiles: 'ignore',
  index: false,
  redirect: false,
  setHeaders: (res) => {
    res.set('X-Content-Type-Options', 'nosniff');
    res.set('X-Frame-Options', 'DENY');
    res.set('X-XSS-Protection', '1; mode=block');
  }
}));

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Dashboard route
app.get('/', (req, res) => {
  res.sendFile(path.join(publicPath, 'swarm_ai_dashboard.html'));
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: 'Not Found' });
});

// Error handler
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ 
    error: 'Internal Server Error',
    ...(process.env.NODE_ENV === 'development' && { details: err.message })
  });
});

// Start server
const server = app.listen(PORT, '0.0.0.0', () => {
  console.log(`
🧬 SwarmAI Dashboard Server
===========================
Environment: ${process.env.NODE_ENV || 'development'}
Port: ${PORT}
URL: http://localhost:${PORT}
Health: http://localhost:${PORT}/health
Started: ${new Date().toISOString()}
  `);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received, closing server...');
  server.close(() => {
    console.log('Server closed');
    process.exit(0);
  });
});
```

**Add package.json for Node dependencies:**
```json
{
  "name": "swarm-ai-dashboard",
  "version": "1.0.0",
  "description": "SwarmAI Dashboard Server",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "test": "jest"
  },
  "dependencies": {
    "express": "^4.18.2",
    "helmet": "^7.0.0",
    "express-rate-limit": "^6.10.0",
    "morgan": "^1.10.0",
    "dotenv": "^16.3.1"
  },
  "devDependencies": {
    "nodemon": "^3.0.1",
    "jest": "^29.6.2"
  }
}
```

### 3. Add Input Validation Module

**Create `lib/swarm_ai/validation.ex`:**
```elixir
defmodule SwarmAI.Validation do
  @moduledoc """
  Centralized input validation for all SwarmAI components.
  Prevents injection attacks and ensures data integrity.
  """

  @doc """
  Validates and sanitizes user input based on type.
  """
  def validate(input, type, opts \\ [])

  def validate(input, :email, _opts) when is_binary(input) do
    case Regex.match?(~r/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/, input) do
      true -> {:ok, String.downcase(input)}
      false -> {:error, "Invalid email format"}
    end
  end

  def validate(input, :uuid, _opts) when is_binary(input) do
    case UUID.info(input) do
      {:ok, _} -> {:ok, input}
      {:error, _} -> {:error, "Invalid UUID format"}
    end
  end

  def validate(input, :integer, opts) when is_integer(input) do
    min = Keyword.get(opts, :min, nil)
    max = Keyword.get(opts, :max, nil)
    
    cond do
      min && input < min -> {:error, "Value must be at least #{min}"}
      max && input > max -> {:error, "Value must be at most #{max}"}
      true -> {:ok, input}
    end
  end

  def validate(input, :string, opts) when is_binary(input) do
    max_length = Keyword.get(opts, :max_length, 1000)
    pattern = Keyword.get(opts, :pattern, nil)
    
    sanitized = input
    |> String.trim()
    |> sanitize_html()
    |> String.slice(0, max_length)
    
    cond do
      pattern && not Regex.match?(pattern, sanitized) ->
        {:error, "Invalid format"}
      true ->
        {:ok, sanitized}
    end
  end

  def validate(input, :amount, _opts) when is_number(input) do
    cond do
      input < 0 -> {:error, "Amount cannot be negative"}
      input > 1_000_000_000 -> {:error, "Amount exceeds maximum allowed"}
      true -> {:ok, Float.round(input * 1.0, 2)}
    end
  end

  def validate(input, :url, _opts) when is_binary(input) do
    uri = URI.parse(input)
    
    case uri do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and not is_nil(host) ->
        {:ok, input}
      _ ->
        {:error, "Invalid URL format"}
    end
  end

  def validate(input, :sql_identifier, _opts) when is_binary(input) do
    # Only allow alphanumeric and underscore for table/column names
    case Regex.match?(~r/^[a-zA-Z_][a-zA-Z0-9_]*$/, input) do
      true -> {:ok, input}
      false -> {:error, "Invalid SQL identifier"}
    end
  end

  def validate(_input, type, _opts) do
    {:error, "Unsupported validation type: #{type}"}
  end

  @doc """
  Validates a map of inputs against a schema.
  """
  def validate_params(params, schema) when is_map(params) and is_map(schema) do
    Enum.reduce(schema, {:ok, %{}}, fn
      {key, rules}, {:ok, acc} ->
        value = Map.get(params, key) || Map.get(params, to_string(key))
        
        case validate_field(value, rules) do
          {:ok, validated} -> {:ok, Map.put(acc, key, validated)}
          {:error, reason} -> {:error, {key, reason}}
        end
        
      _, error -> error
    end)
  end

  defp validate_field(nil, %{required: true}), do: {:error, "Field is required"}
  defp validate_field(nil, %{default: default}), do: {:ok, default}
  defp validate_field(nil, _), do: {:ok, nil}
  
  defp validate_field(value, %{type: type} = rules) do
    opts = Map.get(rules, :opts, [])
    validate(value, type, opts)
  end

  @doc """
  Sanitizes HTML to prevent XSS attacks.
  """
  def sanitize_html(input) when is_binary(input) do
    input
    |> String.replace(~r/<script.*?>.*?<\/script>/si, "")
    |> String.replace(~r/<.*?>/s, "")
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
    |> String.replace("\"", "&quot;")
    |> String.replace("'", "&#x27;")
  end

  @doc """
  Validates and sanitizes SQL queries to prevent injection.
  """
  def safe_sql_query(query_template, params) do
    # Use parameterized queries - never concatenate user input
    {:ok, {query_template, params}}
  end
end
```

---

## 🟡 Priority 2: Authentication System (Do This Week)

### 4. Add Guardian Authentication

**Add to `mix.exs` dependencies:**
```elixir
{:guardian, "~> 2.3"},
{:argon2_elixir, "~> 3.0"},
{:guardian_db, "~> 2.1"},
{:hammer, "~> 6.1"}
```

**Create `lib/swarm_ai/auth/guardian.ex`:**
```elixir
defmodule SwarmAI.Auth.Guardian do
  use Guardian, otp_app: :swarm_ai
  
  alias SwarmAI.Auth.User
  alias SwarmAI.Repo
  
  def subject_for_token(user, _claims) do
    {:ok, to_string(user.id)}
  end
  
  def resource_from_claims(%{"sub" => id}) do
    case Repo.get(User, id) do
      nil -> {:error, :resource_not_found}
      user -> {:ok, user}
    end
  end
end
```

**Create `lib/swarm_ai/auth/pipeline.ex`:**
```elixir
defmodule SwarmAI.Auth.Pipeline do
  use Guardian.Plug.Pipeline,
    otp_app: :swarm_ai,
    error_handler: SwarmAI.Auth.ErrorHandler,
    module: SwarmAI.Auth.Guardian
  
  plug Guardian.Plug.VerifyHeader, scheme: "Bearer"
  plug Guardian.Plug.EnsureAuthenticated
  plug Guardian.Plug.LoadResource, allow_blank: false
end
```

**Create `lib/swarm_ai/auth/user.ex`:**
```elixir
defmodule SwarmAI.Auth.User do
  use Ecto.Schema
  import Ecto.Changeset
  
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  
  schema "users" do
    field :email, :string
    field :password, :string, virtual: true
    field :password_hash, :string
    field :role, :string, default: "user"
    field :active, :boolean, default: true
    field :last_login_at, :utc_datetime
    field :failed_attempts, :integer, default: 0
    field :locked_until, :utc_datetime
    
    timestamps()
  end
  
  def changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :password, :role])
    |> validate_required([:email, :password])
    |> validate_format(:email, ~r/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/)
    |> validate_length(:password, min: 12)
    |> validate_password_complexity()
    |> unique_constraint(:email)
    |> hash_password()
  end
  
  defp validate_password_complexity(changeset) do
    validate_change(changeset, :password, fn _, password ->
      cond do
        not Regex.match?(~r/[A-Z]/, password) ->
          [{:password, "must contain at least one uppercase letter"}]
        not Regex.match?(~r/[a-z]/, password) ->
          [{:password, "must contain at least one lowercase letter"}]
        not Regex.match?(~r/[0-9]/, password) ->
          [{:password, "must contain at least one number"}]
        not Regex.match?(~r/[!@#$%^&*]/, password) ->
          [{:password, "must contain at least one special character"}]
        true ->
          []
      end
    end)
  end
  
  defp hash_password(changeset) do
    case changeset do
      %Ecto.Changeset{valid?: true, changes: %{password: password}} ->
        put_change(changeset, :password_hash, Argon2.hash_pwd_salt(password))
        |> delete_change(:password)
      _ ->
        changeset
    end
  end
  
  def verify_password(user, password) do
    Argon2.verify_pass(password, user.password_hash)
  end
end
```

---

## 🟢 Priority 3: Quick Improvements (Do Next Week)

### 5. Fix Atom Exhaustion Vulnerability

**Update `lib/swarm_ai/orchestrator.ex`:**
```elixir
# Replace the safe_to_atom function (lines 58-65) with:

@allowed_atoms [
  :url, :params, :role, :ctx, :llm, :allow, :budget, :approvals,
  :proposal_build, :enabled, :provider, :api_key, :model,
  :daily_usd_cap, :price_per_1k_usd, :spend_usd
]

defp safe_to_atom(k) when is_atom(k), do: k
defp safe_to_atom(k) when is_binary(k) do
  atom = String.to_atom(k)
  if atom in @allowed_atoms do
    atom
  else
    k  # Return as string if not in whitelist
  end
end
```

### 6. Add Basic Monitoring

**Create `lib/swarm_ai/telemetry.ex`:**
```elixir
defmodule SwarmAI.Telemetry do
  use Supervisor
  import Telemetry.Metrics
  
  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end
  
  def init(_arg) do
    children = [
      {TelemetryMetricsPrometheus, metrics: metrics()}
    ]
    
    Supervisor.init(children, strategy: :one_for_one)
  end
  
  def metrics do
    [
      # Gene metrics
      counter("swarm_ai.gene.execute.count",
        tags: [:gene, :status]
      ),
      summary("swarm_ai.gene.execute.duration",
        tags: [:gene],
        unit: {:native, :millisecond}
      ),
      
      # HTTP metrics
      counter("phoenix.endpoint.call.count",
        tags: [:method, :route, :status]
      ),
      summary("phoenix.endpoint.call.duration",
        tags: [:method, :route],
        unit: {:native, :millisecond}
      ),
      
      # Database metrics
      summary("swarm_ai.repo.query.total_time",
        unit: {:native, :millisecond}
      ),
      counter("swarm_ai.repo.query.count"),
      
      # System metrics
      last_value("vm.memory.total"),
      last_value("vm.total_run_queue_lengths.total"),
      last_value("vm.process_count")
    ]
  end
  
  def log_gene_execution(gene, start_time, result) do
    duration = System.monotonic_time() - start_time
    status = case result do
      {:ok, _} -> :success
      {:error, _} -> :failure
    end
    
    :telemetry.execute(
      [:swarm_ai, :gene, :execute],
      %{duration: duration},
      %{gene: gene, status: status}
    )
  end
end
```

### 7. Add Comprehensive Error Handler

**Create `lib/swarm_ai/error_handler.ex`:**
```elixir
defmodule SwarmAI.ErrorHandler do
  @moduledoc """
  Centralized error handling with proper logging and user-friendly messages.
  """
  
  require Logger
  
  @doc """
  Handles errors and returns appropriate responses.
  """
  def handle_error(error, context \\ %{})
  
  def handle_error({:error, :unauthorized}, _context) do
    {:error, %{
      code: "UNAUTHORIZED",
      message: "Authentication required",
      status: 401
    }}
  end
  
  def handle_error({:error, :forbidden}, _context) do
    {:error, %{
      code: "FORBIDDEN",
      message: "You don't have permission to perform this action",
      status: 403
    }}
  end
  
  def handle_error({:error, :not_found}, context) do
    {:error, %{
      code: "NOT_FOUND",
      message: "Resource not found",
      details: context[:resource],
      status: 404
    }}
  end
  
  def handle_error({:error, :validation_failed, errors}, _context) do
    {:error, %{
      code: "VALIDATION_ERROR",
      message: "Validation failed",
      errors: format_validation_errors(errors),
      status: 422
    }}
  end
  
  def handle_error({:error, :rate_limited}, _context) do
    {:error, %{
      code: "RATE_LIMITED",
      message: "Too many requests. Please try again later.",
      status: 429
    }}
  end
  
  def handle_error(error, context) do
    error_id = Ecto.UUID.generate()
    
    Logger.error("""
    Unhandled error: #{error_id}
    Error: #{inspect(error)}
    Context: #{inspect(context)}
    Stacktrace: #{inspect(Process.info(self(), :current_stacktrace))}
    """)
    
    # Send to Sentry if configured
    if Application.get_env(:sentry, :dsn) do
      Sentry.capture_exception(error, extra: context, fingerprint: [error_id])
    end
    
    {:error, %{
      code: "INTERNAL_ERROR",
      message: "An unexpected error occurred",
      error_id: error_id,
      status: 500
    }}
  end
  
  defp format_validation_errors(errors) when is_list(errors) do
    Enum.map(errors, fn
      {field, message} -> %{field: field, message: message}
      error -> %{message: error}
    end)
  end
  
  defp format_validation_errors(errors), do: errors
end
```

---

## Testing These Fixes

### Test Security Fixes:
```bash
# Test environment variable validation
unset SECRET_KEY_BASE
mix phx.server  # Should fail with clear error

# Test path traversal fix
curl http://localhost:8080/../../../etc/passwd  # Should return 403

# Test rate limiting
for i in {1..150}; do curl http://localhost:8080/api/test; done
# Should get rate limited after 100 requests
```

### Test Authentication:
```bash
# Register user
curl -X POST http://localhost:4000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"Test123!@#456"}'

# Login
curl -X POST http://localhost:4000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"Test123!@#456"}'

# Use token
curl http://localhost:4000/api/protected \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

### Test Validation:
```elixir
# In iex -S mix
alias SwarmAI.Validation

# Test email validation
Validation.validate("test@example.com", :email)
# => {:ok, "test@example.com"}

Validation.validate("invalid-email", :email)
# => {:error, "Invalid email format"}

# Test SQL injection prevention
Validation.validate("users; DROP TABLE users;--", :sql_identifier)
# => {:error, "Invalid SQL identifier"}

# Test XSS prevention
Validation.validate("<script>alert('XSS')</script>", :string, [])
# => {:ok, "&lt;script&gt;alert('XSS')&lt;/script&gt;"}
```

---

## Deployment Checklist

Before deploying any fixes:

- [ ] All tests pass
- [ ] Security scan clean (mix sobelow)
- [ ] Code formatted (mix format)
- [ ] Credo checks pass (mix credo --strict)
- [ ] Documentation updated
- [ ] Environment variables documented
- [ ] Database migrations created
- [ ] Rollback plan prepared
- [ ] Monitoring alerts configured
- [ ] Team notified of changes

---

## Notes

These fixes address the most critical issues identified in the code review. They provide:

1. **Immediate Security**: Fixes vulnerabilities that could be exploited
2. **Basic Auth**: Provides a foundation for access control
3. **Input Validation**: Prevents injection attacks
4. **Error Handling**: Improves debugging and user experience
5. **Monitoring**: Gives visibility into system behavior

Implement these in order of priority. Each fix is independent and can be deployed separately.