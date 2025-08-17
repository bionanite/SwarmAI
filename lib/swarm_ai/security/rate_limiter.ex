defmodule SwarmAI.Security.RateLimiter do
  @moduledoc """
  Token bucket rate limiting implementation for API endpoints.
  Prevents abuse and ensures fair usage of system resources.
  """

  use GenServer
  require Logger

  @default_rate 100  # requests per minute
  @default_burst 10  # burst allowance
  @cleanup_interval 60_000  # 1 minute in milliseconds
  @bucket_ttl 300_000  # 5 minutes in milliseconds

  defstruct [:max_tokens, :refill_rate, :buckets, :last_cleanup]

  # Client API

  @doc """
  Starts the rate limiter GenServer
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Checks if a request is allowed for the given identifier (IP or user_id)
  Returns {:ok, remaining_tokens} or {:error, :rate_limited}
  """
  def check_rate(identifier, tokens_requested \\ 1) do
    GenServer.call(__MODULE__, {:check_rate, identifier, tokens_requested})
  end

  @doc """
  Gets current rate limit status for an identifier
  """
  def get_status(identifier) do
    GenServer.call(__MODULE__, {:get_status, identifier})
  end

  @doc """
  Resets rate limit for a specific identifier (admin action)
  """
  def reset(identifier) do
    GenServer.cast(__MODULE__, {:reset, identifier})
  end

  @doc """
  Plug middleware for rate limiting
  """
  def rate_limit_plug(conn, opts \\ []) do
    identifier = get_identifier(conn, opts)
    
    case check_rate(identifier) do
      {:ok, remaining} ->
        conn
        |> Plug.Conn.put_resp_header("x-ratelimit-limit", to_string(@default_rate))
        |> Plug.Conn.put_resp_header("x-ratelimit-remaining", to_string(remaining))
        |> Plug.Conn.put_resp_header("x-ratelimit-reset", to_string(next_reset_time()))
      
      {:error, :rate_limited} ->
        Logger.warn("Rate limit exceeded for #{identifier}")
        
        conn
        |> Plug.Conn.put_status(:too_many_requests)
        |> Plug.Conn.put_resp_header("retry-after", "60")
        |> Phoenix.Controller.json(%{
          error: "Rate limit exceeded",
          message: "Too many requests. Please try again later.",
          retry_after: 60
        })
        |> Plug.Conn.halt()
    end
  end

  # Server Callbacks

  @impl true
  def init(opts) do
    max_tokens = Keyword.get(opts, :max_tokens, @default_rate)
    refill_rate = Keyword.get(opts, :refill_rate, @default_rate / 60)  # per second
    
    # Schedule periodic cleanup
    Process.send_after(self(), :cleanup, @cleanup_interval)
    
    {:ok, %__MODULE__{
      max_tokens: max_tokens,
      refill_rate: refill_rate,
      buckets: %{},
      last_cleanup: System.monotonic_time(:millisecond)
    }}
  end

  @impl true
  def handle_call({:check_rate, identifier, tokens_requested}, _from, state) do
    now = System.monotonic_time(:millisecond)
    bucket = get_or_create_bucket(state.buckets, identifier, state.max_tokens, now)
    
    # Refill tokens based on time elapsed
    elapsed_seconds = (now - bucket.last_refill) / 1000
    tokens_to_add = elapsed_seconds * state.refill_rate
    current_tokens = min(bucket.tokens + tokens_to_add, state.max_tokens)
    
    if current_tokens >= tokens_requested do
      # Allow request
      updated_bucket = %{
        bucket | 
        tokens: current_tokens - tokens_requested,
        last_refill: now,
        last_request: now
      }
      
      new_buckets = Map.put(state.buckets, identifier, updated_bucket)
      {:reply, {:ok, trunc(updated_bucket.tokens)}, %{state | buckets: new_buckets}}
    else
      # Deny request but update last_request time
      updated_bucket = %{bucket | last_request: now}
      new_buckets = Map.put(state.buckets, identifier, updated_bucket)
      {:reply, {:error, :rate_limited}, %{state | buckets: new_buckets}}
    end
  end

  @impl true
  def handle_call({:get_status, identifier}, _from, state) do
    now = System.monotonic_time(:millisecond)
    bucket = get_or_create_bucket(state.buckets, identifier, state.max_tokens, now)
    
    status = %{
      tokens_available: trunc(bucket.tokens),
      max_tokens: state.max_tokens,
      refill_rate: state.refill_rate,
      next_refill: next_reset_time()
    }
    
    {:reply, status, state}
  end

  @impl true
  def handle_cast({:reset, identifier}, state) do
    new_buckets = Map.delete(state.buckets, identifier)
    {:noreply, %{state | buckets: new_buckets}}
  end

  @impl true
  def handle_info(:cleanup, state) do
    now = System.monotonic_time(:millisecond)
    
    # Remove inactive buckets (no requests in last TTL period)
    active_buckets = 
      state.buckets
      |> Enum.filter(fn {_id, bucket} ->
        now - bucket.last_request < @bucket_ttl
      end)
      |> Enum.into(%{})
    
    removed_count = map_size(state.buckets) - map_size(active_buckets)
    if removed_count > 0 do
      Logger.debug("Rate limiter cleanup: removed #{removed_count} inactive buckets")
    end
    
    # Schedule next cleanup
    Process.send_after(self(), :cleanup, @cleanup_interval)
    
    {:noreply, %{state | buckets: active_buckets, last_cleanup: now}}
  end

  # Private functions

  defp get_or_create_bucket(buckets, identifier, max_tokens, now) do
    Map.get(buckets, identifier, %{
      tokens: max_tokens,
      last_refill: now,
      last_request: now
    })
  end

  defp get_identifier(conn, opts) do
    case Keyword.get(opts, :by, :ip) do
      :ip ->
        conn.remote_ip
        |> Tuple.to_list()
        |> Enum.join(".")
      
      :user ->
        conn.assigns[:current_user] || get_ip_identifier(conn)
      
      :token ->
        conn.assigns[:api_token] || get_ip_identifier(conn)
      
      _ ->
        get_ip_identifier(conn)
    end
  end

  defp get_ip_identifier(conn) do
    conn.remote_ip
    |> Tuple.to_list()
    |> Enum.join(".")
  end

  defp next_reset_time do
    System.system_time(:second) + 60
  end
end
