defmodule SwarmAI.Security.CORS do
  @moduledoc """
  CORS (Cross-Origin Resource Sharing) configuration and middleware
  Handles preflight requests and sets appropriate CORS headers
  """

  import Plug.Conn
  require Logger

  @default_origins ["http://localhost:3000", "http://localhost:4000"]
  @default_methods ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]
  @default_headers ["Authorization", "Content-Type", "Accept", "Origin", "X-Api-Key", "X-Requested-With"]
  @max_age 86400 # 24 hours

  @doc """
  CORS plug middleware
  """
  def cors_plug(conn, opts \\ []) do
    if preflight_request?(conn) do
      handle_preflight(conn, opts)
    else
      add_cors_headers(conn, opts)
    end
  end

  @doc """
  Check if request is a preflight request
  """
  def preflight_request?(conn) do
    conn.method == "OPTIONS" &&
      get_req_header(conn, "access-control-request-method") != []
  end

  @doc """
  Handle preflight OPTIONS request
  """
  def handle_preflight(conn, opts) do
    conn
    |> add_cors_headers(opts)
    |> put_resp_header("access-control-max-age", to_string(@max_age))
    |> send_resp(:no_content, "")
    |> halt()
  end

  @doc """
  Add CORS headers to response
  """
  def add_cors_headers(conn, opts) do
    origin = get_origin(conn)
    allowed_origins = get_allowed_origins(opts)
    
    if origin_allowed?(origin, allowed_origins) do
      conn
      |> put_resp_header("access-control-allow-origin", origin || "*")
      |> put_resp_header("access-control-allow-methods", get_methods_header(opts))
      |> put_resp_header("access-control-allow-headers", get_headers_header(opts))
      |> put_resp_header("access-control-allow-credentials", "true")
      |> put_resp_header("access-control-expose-headers", get_expose_headers(opts))
      |> maybe_add_vary_header()
    else
      Logger.warn("CORS: Blocked request from origin: #{origin}")
      conn
    end
  end

  @doc """
  Validate origin against allowed origins
  """
  def origin_allowed?(nil, _allowed_origins), do: true
  def origin_allowed?(_origin, ["*"]), do: true
  def origin_allowed?(origin, allowed_origins) do
    Enum.any?(allowed_origins, fn allowed ->
      case allowed do
        # Exact match
        ^origin -> true
        
        # Regex pattern
        %Regex{} = regex -> Regex.match?(regex, origin)
        
        # Function check
        func when is_function(func) -> func.(origin)
        
        # Wildcard subdomain (e.g., "*.example.com")
        "*." <> domain ->
          origin_domain = URI.parse(origin).host || ""
          String.ends_with?(origin_domain, domain)
        
        _ -> false
      end
    end)
  end

  # Private functions

  defp get_origin(conn) do
    case get_req_header(conn, "origin") do
      [origin] -> origin
      _ -> nil
    end
  end

  defp get_allowed_origins(opts) do
    case Keyword.get(opts, :origins) do
      nil -> 
        # Get from environment or use defaults
        case System.get_env("CORS_ALLOWED_ORIGINS") do
          nil -> @default_origins
          env_origins -> String.split(env_origins, ",") |> Enum.map(&String.trim/1)
        end
      
      origins -> origins
    end
  end

  defp get_methods_header(opts) do
    methods = Keyword.get(opts, :methods, @default_methods)
    Enum.join(methods, ", ")
  end

  defp get_headers_header(opts) do
    headers = Keyword.get(opts, :headers, @default_headers)
    Enum.join(headers, ", ")
  end

  defp get_expose_headers(opts) do
    expose = Keyword.get(opts, :expose, ["X-RateLimit-Limit", "X-RateLimit-Remaining", "X-RateLimit-Reset"])
    Enum.join(expose, ", ")
  end

  defp maybe_add_vary_header(conn) do
    case get_resp_header(conn, "vary") do
      [] -> put_resp_header(conn, "vary", "Origin")
      [existing] -> put_resp_header(conn, "vary", "#{existing}, Origin")
      _ -> conn
    end
  end
end

defmodule SwarmAI.Security.CORS.Router do
  @moduledoc """
  Router plug to handle CORS for all routes
  """

  use Plug.Builder
  alias SwarmAI.Security.CORS

  plug :cors

  def cors(conn, _opts) do
    CORS.cors_plug(conn, origins: get_configured_origins())
  end

  defp get_configured_origins do
    # In production, this should come from configuration
    case Application.get_env(:swarm_ai, :cors_origins) do
      nil -> ["*"]  # Be more restrictive in production
      origins -> origins
    end
  end
end