defmodule SwarmAI.Security.Authentication do
  @moduledoc """
  Authentication module for API security
  Implements JWT token validation and API key authentication
  """

  import Plug.Conn
  require Logger

  @jwt_secret System.get_env("JWT_SECRET") || :crypto.strong_rand_bytes(32) |> Base.encode64()
  @api_key_header "x-api-key"
  @auth_header "authorization"

  @doc """
  Plug to authenticate API requests
  """
  def authenticate(conn, opts \\ []) do
    strategy = Keyword.get(opts, :strategy, :jwt)
    
    case strategy do
      :jwt -> authenticate_jwt(conn)
      :api_key -> authenticate_api_key(conn)
      :both -> authenticate_both(conn)
      _ -> send_unauthorized(conn, "Invalid authentication strategy")
    end
  end

  @doc """
  Authenticate using JWT token
  """
  def authenticate_jwt(conn) do
    with {:ok, token} <- get_bearer_token(conn),
         {:ok, claims} <- verify_jwt(token) do
      conn
      |> assign(:current_user, claims["sub"])
      |> assign(:user_claims, claims)
    else
      {:error, reason} ->
        Logger.warn("JWT authentication failed: #{reason}")
        send_unauthorized(conn, "Invalid or expired token")
    end
  end

  @doc """
  Authenticate using API key
  """
  def authenticate_api_key(conn) do
    api_key = get_req_header(conn, @api_key_header) |> List.first()
    
    if valid_api_key?(api_key) do
      conn
      |> assign(:api_key, api_key)
      |> assign(:api_client, get_client_by_key(api_key))
    else
      Logger.warn("API key authentication failed for key: #{inspect(api_key)}")
      send_unauthorized(conn, "Invalid API key")
    end
  end

  @doc """
  Authenticate using either JWT or API key
  """
  def authenticate_both(conn) do
    if has_bearer_token?(conn) do
      authenticate_jwt(conn)
    else
      authenticate_api_key(conn)
    end
  end

  @doc """
  Generate a new JWT token
  """
  def generate_jwt(user_id, claims \\ %{}) do
    now = System.system_time(:second)
    
    payload = Map.merge(%{
      "sub" => user_id,
      "iat" => now,
      "exp" => now + 3600, # 1 hour expiry
      "iss" => "swarm_ai"
    }, claims)
    
    Joken.generate_and_sign(payload, signer())
  end

  @doc """
  Verify and decode JWT token
  """
  def verify_jwt(token) do
    case Joken.verify_and_validate(token, signer()) do
      {:ok, claims} -> {:ok, claims}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Create a new API key
  """
  def generate_api_key do
    :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
  end

  @doc """
  Hash an API key for storage
  """
  def hash_api_key(key) do
    :crypto.hash(:sha256, key) |> Base.encode16(case: :lower)
  end

  # Private functions

  defp get_bearer_token(conn) do
    case get_req_header(conn, @auth_header) do
      ["Bearer " <> token] -> {:ok, token}
      _ -> {:error, "No bearer token found"}
    end
  end

  defp has_bearer_token?(conn) do
    case get_req_header(conn, @auth_header) do
      ["Bearer " <> _] -> true
      _ -> false
    end
  end

  defp valid_api_key?(nil), do: false
  defp valid_api_key?(key) do
    # In production, this should check against database
    # For now, check against environment variable
    expected_key = System.get_env("SWARMAI_API_KEY")
    expected_key && Plug.Crypto.secure_compare(key, expected_key)
  end

  defp get_client_by_key(key) do
    # In production, fetch from database
    # For now, return a mock client
    %{
      id: hash_api_key(key),
      name: "API Client",
      permissions: ["read", "write"]
    }
  end

  defp send_unauthorized(conn, message) do
    conn
    |> put_status(:unauthorized)
    |> put_resp_header("www-authenticate", "Bearer realm=\"SwarmAI\"")
    |> Phoenix.Controller.json(%{error: message})
    |> halt()
  end

  defp signer do
    Joken.Signer.create("HS256", @jwt_secret)
  end
end