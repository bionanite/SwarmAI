defmodule SwarmAI.Security.CORS do
  @moduledoc """
  CORS (Cross-Origin Resource Sharing) configuration and middleware.
  Provides secure cross-origin request handling for the SwarmAI API.
  """

  import Plug.Conn
  require Logger

  @default_origins ["http://localhost:4000", "http://localhost:3000"]
  @default_max_age 86400  # 24 hours in seconds

  @doc """
  CORS plug middleware for handling cross-origin requests
  """
  def cors_plug(conn, opts \\ []) do
    origin = get_req_header(conn, "origin") |> List.first()
    
    if origin && is_allowed_origin?(origin, opts) do
      conn
      |> put_cors_headers(origin, opts)
      |> handle_preflight()
    else
      conn
    end
  end

  @doc """
  Checks if an origin is allowed based on configuration
  """
  def is_allowed_origin?(origin, opts \\ []) do
    allowed_origins = get_allowed_origins(opts)
    
    cond do
      # Allow all origins (use with caution in production)
      "*" in allowed_origins -> true
      
      # Check exact match
      origin in allowed_origins -> true
      
      # Check pattern matching for subdomains
      Enum.any?(allowed_origins, &origin_matches_pattern?(origin, &1)) -> true
      
      # Default deny
      true -> false
    end
  end

  @doc """
  Gets the list of allowed origins from configuration
  """
  def get_allowed_origins(opts \\ []) do
    origins = Keyword.get(opts, :origins)
    
    cond do
      origins != nil -> List.wrap(origins)
      Application.get_env(:swarm_ai, :cors_origins) != nil ->
        Application.get_env(:swarm_ai, :cors_origins) |> List.wrap()
      System.get_env("CORS_ORIGINS") != nil ->
        System.get_env("CORS_ORIGINS") |> String.split(",") |> Enum.map(&String.trim/1)
      true -> @default_origins
    end
  end

  @doc """
  Adds security headers to the response
  """
  def add_security_headers(conn) do
    conn
    |> put_resp_header("x-frame-options", "DENY")
    |> put_resp_header("x-content-type-options", "nosniff")
    |> put_resp_header("x-xss-protection", "1; mode=block")
    |> put_resp_header("referrer-policy", "strict-origin-when-cross-origin")
    |> put_resp_header("permissions-policy", "geolocation=(), microphone=(), camera=()")
    |> add_csp_header()
    |> add_hsts_header()
  end

  # Private functions

  defp put_cors_headers(conn, origin, opts) do
    allowed_methods = Keyword.get(opts, :methods, ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"])
    allowed_headers = Keyword.get(opts, :headers, ["Authorization", "Content-Type", "Accept", "Origin", "X-Requested-With"])
    exposed_headers = Keyword.get(opts, :expose, ["X-RateLimit-Limit", "X-RateLimit-Remaining", "X-RateLimit-Reset"])
    max_age = Keyword.get(opts, :max_age, @default_max_age)
    credentials = Keyword.get(opts, :credentials, true)
    
    conn
    |> put_resp_header("access-control-allow-origin", origin)
    |> put_resp_header("access-control-allow-methods", Enum.join(allowed_methods, ", "))
    |> put_resp_header("access-control-allow-headers", Enum.join(allowed_headers, ", "))
    |> put_resp_header("access-control-expose-headers", Enum.join(exposed_headers, ", "))
    |> put_resp_header("access-control-max-age", to_string(max_age))
    |> maybe_add_credentials_header(credentials)
    |> put_resp_header("vary", "Origin")
  end

  defp maybe_add_credentials_header(conn, true) do
    put_resp_header(conn, "access-control-allow-credentials", "true")
  end
  defp maybe_add_credentials_header(conn, _), do: conn

  defp handle_preflight(conn) do
    if conn.method == "OPTIONS" do
      conn
      |> send_resp(204, "")
      |> halt()
    else
      conn
    end
  end

  defp origin_matches_pattern?(origin, pattern) do
    cond do
      # Subdomain wildcard pattern (*.example.com)
      String.starts_with?(pattern, "*.") ->
        domain = String.replace_prefix(pattern, "*.", "")
        String.ends_with?(origin, domain)
      
      # Regex pattern
      String.starts_with?(pattern, "~") ->
        regex_str = String.replace_prefix(pattern, "~", "")
        case Regex.compile(regex_str) do
          {:ok, regex} -> Regex.match?(regex, origin)
          _ -> false
        end
      
      # Exact match
      true -> origin == pattern
    end
  end

  defp add_csp_header(conn) do
    csp_directives = [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net",
      "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com",
      "font-src 'self' https://fonts.gstatic.com",
      "img-src 'self' data: https:",
      "connect-src 'self' wss: https:",
      "frame-ancestors 'none'",
      "base-uri 'self'",
      "form-action 'self'"
    ]
    
    put_resp_header(conn, "content-security-policy", Enum.join(csp_directives, "; "))
  end

  defp add_hsts_header(conn) do
    # Only add HSTS in production with HTTPS
    if Application.get_env(:swarm_ai, :force_ssl, false) do
      # max-age=31536000 (1 year), includeSubDomains, preload
      put_resp_header(conn, "strict-transport-security", "max-age=31536000; includeSubDomains; preload")
    else
      conn
    end
  end
end
