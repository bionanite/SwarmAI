defmodule SwarmAI.Security.Authentication do
  @moduledoc """
  Authentication module for API token validation and JWT support.
  Provides secure authentication mechanisms for the SwarmAI platform.
  """

  import Plug.Conn
  require Logger

  @secret_key Application.compile_env(:swarm_ai, :secret_key_base) || System.get_env("SECRET_KEY_BASE")
  @token_expiry_hours 24
  @algorithm "HS256"

  @doc """
  Validates API token from request headers
  """
  def validate_token(conn) do
    with {:ok, token} <- extract_token(conn),
         {:ok, claims} <- verify_token(token),
         :ok <- validate_expiry(claims) do
      {:ok, claims}
    else
      {:error, reason} ->
        Logger.warn("Authentication failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @doc """
  Generates a new JWT token for authenticated users
  """
  def generate_token(user_id, additional_claims \\ %{}) do
    claims = Map.merge(%{
      "sub" => user_id,
      "iat" => System.system_time(:second),
      "exp" => System.system_time(:second) + (@token_expiry_hours * 3600),
      "iss" => "swarm_ai"
    }, additional_claims)

    case Joken.generate_and_sign(claims, signer()) do
      {:ok, token, _claims} -> {:ok, token}
      error -> {:error, error}
    end
  end

  @doc """
  Plug for requiring authentication on routes
  """
  def require_auth(conn, _opts) do
    case validate_token(conn) do
      {:ok, claims} ->
        conn
        |> assign(:current_user, claims["sub"])
        |> assign(:token_claims, claims)
      
      {:error, _reason} ->
        conn
        |> put_status(:unauthorized)
        |> Phoenix.Controller.json(%{error: "Authentication required"})
        |> halt()
    end
  end

  # Private functions

  defp extract_token(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] -> {:ok, token}
      ["bearer " <> token] -> {:ok, token}
      [token] -> {:ok, token}
      _ ->
        # Fallback to query params for backwards compatibility
        case conn.params["api_token"] do
          nil -> {:error, :missing_token}
          token -> {:ok, token}
        end
    end
  end

  defp verify_token(token) do
    case Joken.verify_and_validate(token, signer()) do
      {:ok, claims} -> {:ok, claims}
      {:error, _} -> {:error, :invalid_token}
    end
  end

  defp validate_expiry(%{"exp" => exp}) when is_integer(exp) do
    if exp > System.system_time(:second) do
      :ok
    else
      {:error, :token_expired}
    end
  end
  defp validate_expiry(_), do: {:error, :invalid_claims}

  defp signer do
    Joken.Signer.create(@algorithm, @secret_key || generate_default_key())
  end

  defp generate_default_key do
    Logger.warn("Using default secret key - configure SECRET_KEY_BASE for production!")
    "default_development_key_change_in_production"
  end
end
