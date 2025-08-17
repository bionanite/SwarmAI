defmodule SwarmAI.Security.RateLimiter do
  @moduledoc """
  Rate limiting implementation using token bucket algorithm
  Protects API endpoints from abuse and DDoS attacks
  """

  use GenServer
  require Logger

  @default_rate 100  # requests
  @default_period 60 # seconds
  @cleanup_interval 300_000 # 5 minutes

  defstruct [:max_tokens, :refill_rate, :buckets, :period]

  @doc """
  Start the rate limiter GenServer
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Check if request is allowed for given identifier
  """
  def check_rate(identifier, opts \\ []) do
    GenServer.call(__MODULE__, {:check_rate, identifier, opts})
  end

  @doc """
  Get current rate limit status for identifier
  """
  def get_status(identifier) do
    GenServer.call(__MODULE__, {:get_status, identifier})
  end

  @doc """
  Reset rate limit for identifier (admin function)
  """
  def reset(identifier) do
    GenServer.cast(__MODULE__, {:reset, identifier})
  end

  @doc """
  Plug middleware for rate limiting
  """
  def rate_limit_plug(conn, opts \\ []) do
    identifier = get_identifier(conn, opts)
    
    case check_rate(identifier, opts) do
      {:ok, status} ->
        conn
        |> Plug.Conn.put_resp_header("x-ratelimit-limit", to_string(status.limit))
        |> Plug.Conn.put_resp_header("x-ratelimit-remaining", to_string(status.remaining))
        |> Plug.Conn.put_resp_header("x-ratelimit-reset", to_string(status.reset_at))
      
      {:error, :rate_limited} ->
        Logger.warn("Rate limit exceeded for #{identifier}")
        conn
        |> Plug.Conn.put_status(:too_many_requests)
        |> Plug.Conn.put_resp_header("retry-after", to_string(@default_period))
        |> Phoenix.Controller.json(%{
          error: "Rate limit exceeded",
          message: "Too many requests. Please try again later."
        })
        |> Plug.Conn.halt()
    end
  end

  # GenServer callbacks

  @impl true
  def init(opts) do
    max_tokens = Keyword.get(opts, :max_tokens, @default_rate)
    period = Keyword.get(opts, :period, @default_period)
    refill_rate = max_tokens / period
    
    # Schedule periodic cleanup
    Process.send_after(self(), :cleanup, @cleanup_interval)
    
    state = %__MODULE__{
      max_tokens: max_tokens,
      refill_rate: refill_rate,
      period: period,
      buckets: %{}
    }
    
    {:ok, state}
  end

  @impl true
  def handle_call({:check_rate, identifier, opts}, _from, state) do
    max_tokens = Keyword.get(opts, :max_tokens, state.max_tokens)
    cost = Keyword.get(opts, :cost, 1)
    
    now = System.system_time(:millisecond)
    bucket = get_or_create_bucket(state.buckets, identifier, max_tokens, now)
    
    # Refill tokens based on time elapsed
    elapsed = (now - bucket.last_refill) / 1000.0
    tokens_to_add = elapsed * state.refill_rate
    current_tokens = min(bucket.tokens + tokens_to_add, max_tokens)
    
    if current_tokens >= cost do
      # Allow request
      updated_bucket = %{
        bucket |
        tokens: current_tokens - cost,
        last_refill: now,
        last_request: now
      }
      
      updated_buckets = Map.put(state.buckets, identifier, updated_bucket)
      updated_state = %{state | buckets: updated_buckets}
      
      status = %{
        limit: max_tokens,
        remaining: trunc(updated_bucket.tokens),
        reset_at: now + (state.period * 1000)
      }
      
      {:reply, {:ok, status}, updated_state}
    else
      # Rate limited
      {:reply, {:error, :rate_limited}, state}
    end
  end

  @impl true
  def handle_call({:get_status, identifier}, _from, state) do
    now = System.system_time(:millisecond)
    bucket = get_or_create_bucket(state.buckets, identifier, state.max_tokens, now)
    
    # Calculate current tokens with refill
    elapsed = (now - bucket.last_refill) / 1000.0
    tokens_to_add = elapsed * state.refill_rate
    current_tokens = min(bucket.tokens + tokens_to_add, state.max_tokens)
    
    status = %{
      limit: state.max_tokens,
      remaining: trunc(current_tokens),
      reset_at: now + (state.period * 1000)
    }
    
    {:reply, {:ok, status}, state}
  end

  @impl true
  def handle_cast({:reset, identifier}, state) do
    updated_buckets = Map.delete(state.buckets, identifier)
    {:noreply, %{state | buckets: updated_buckets}}
  end

  @impl true
  def handle_info(:cleanup, state) do
    now = System.system_time(:millisecond)
    stale_threshold = now - (@cleanup_interval * 2)
    
    # Remove buckets that haven't been used recently
    cleaned_buckets = state.buckets
    |> Enum.filter(fn {_id, bucket} ->
      bucket.last_request > stale_threshold
    end)
    |> Enum.into(%{})
    
    removed_count = map_size(state.buckets) - map_size(cleaned_buckets)
    if removed_count > 0 do
      Logger.info("Rate limiter cleanup: removed #{removed_count} stale buckets")
    end
    
    # Schedule next cleanup
    Process.send_after(self(), :cleanup, @cleanup_interval)
    
    {:noreply, %{state | buckets: cleaned_buckets}}
  end

  # Private functions

  defp get_identifier(conn, opts) do
    case Keyword.get(opts, :by, :ip) do
      :ip ->
        conn.remote_ip
        |> Tuple.to_list()
        |> Enum.join(".")
      
      :api_key ->
        conn.assigns[:api_key] || "anonymous"
      
      :user ->
        conn.assigns[:current_user] || "anonymous"
      
      custom when is_function(custom) ->
        custom.(conn)
      
      _ ->
        "global"
    end
  end

  defp get_or_create_bucket(buckets, identifier, max_tokens, now) do
    Map.get(buckets, identifier, %{
      tokens: max_tokens,
      last_refill: now,
      last_request: now
    })
  end
end