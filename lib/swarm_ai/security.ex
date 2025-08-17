defmodule SwarmAI.Security do
  @moduledoc """
  Main security module that coordinates authentication, rate limiting, and CORS.
  Provides a unified interface for security features across the SwarmAI platform.
  """

  alias SwarmAI.Security.{Authentication, RateLimiter, CORS}
  require Logger

  @doc """
  Security pipeline plug that combines all security measures.
  Should be used in the router pipeline for API endpoints.
  """
  def security_pipeline(conn, opts \\ []) do
    conn
    |> CORS.cors_plug(opts[:cors] || [])
    |> CORS.add_security_headers()
    |> apply_rate_limiting(opts[:rate_limit] || [])
    |> apply_authentication(opts[:auth] || [])
  end

  @doc """
  API security pipeline for protected endpoints.
  Enforces authentication and stricter rate limiting.
  """
  def api_security_pipeline(conn, opts \\ []) do
    conn
    |> CORS.cors_plug(opts[:cors] || [])
    |> CORS.add_security_headers()
    |> RateLimiter.rate_limit_plug(opts[:rate_limit] || [by: :token])
    |> Authentication.require_auth(opts[:auth] || [])
  end

  @doc """
  Public security pipeline for open endpoints.
  Applies CORS and basic rate limiting without authentication.
  """
  def public_security_pipeline(conn, opts \\ []) do
    conn
    |> CORS.cors_plug(opts[:cors] || [])
    |> CORS.add_security_headers()
    |> RateLimiter.rate_limit_plug(opts[:rate_limit] || [by: :ip])
  end

  @doc """
  Validates and sanitizes user input to prevent injection attacks.
  """
  def sanitize_input(input) when is_binary(input) do
    input
    |> String.trim()
    |> HtmlSanitizeEx.strip_tags()
    |> escape_sql()
    |> validate_length()
  end
  
  def sanitize_input(input) when is_map(input) do
    input
    |> Enum.map(fn {k, v} -> {k, sanitize_input(v)} end)
    |> Enum.into(%{})
  end
  
  def sanitize_input(input) when is_list(input) do
    Enum.map(input, &sanitize_input/1)
  end
  
  def sanitize_input(input), do: input

  @doc """
  Validates request parameters against a schema.
  """
  def validate_params(params, schema) do
    case Ecto.Changeset.cast({%{}, schema}, params, Map.keys(schema)) do
      %Ecto.Changeset{valid?: true} = changeset ->
        {:ok, Ecto.Changeset.apply_changes(changeset)}
      
      changeset ->
        errors = translate_errors(changeset)
        {:error, errors}
    end
  end

  @doc """
  Checks if the current user has the required permission.
  """
  def authorize(conn, permission) do
    user = conn.assigns[:current_user]
    
    if has_permission?(user, permission) do
      {:ok, conn}
    else
      {:error, :forbidden}
    end
  end

  @doc """
  Generates a secure random token.
  """
  def generate_secure_token(length \\ 32) do
    :crypto.strong_rand_bytes(length)
    |> Base.url_encode64(padding: false)
  end

  @doc """
  Hashes sensitive data using Argon2.
  """
  def hash_sensitive_data(data) do
    Argon2.hash_pwd_salt(data)
  end

  @doc """
  Verifies hashed data.
  """
  def verify_hash(data, hash) do
    Argon2.verify_pass(data, hash)
  end

  @doc """
  Encrypts sensitive data for storage.
  """
  def encrypt_data(plaintext) do
    key = get_encryption_key()
    iv = :crypto.strong_rand_bytes(16)
    
    {ciphertext, tag} = 
      :crypto.crypto_one_time_aead(
        :aes_256_gcm,
        key,
        iv,
        plaintext,
        "",
        16,
        true
      )
    
    Base.encode64(iv <> tag <> ciphertext)
  end

  @doc """
  Decrypts previously encrypted data.
  """
  def decrypt_data(encrypted) do
    key = get_encryption_key()
    
    with {:ok, decoded} <- Base.decode64(encrypted),
         <<iv::binary-16, tag::binary-16, ciphertext::binary>> <- decoded do
      case :crypto.crypto_one_time_aead(
        :aes_256_gcm,
        key,
        iv,
        ciphertext,
        "",
        tag,
        false
      ) do
        plaintext when is_binary(plaintext) -> {:ok, plaintext}
        _ -> {:error, :decryption_failed}
      end
    else
      _ -> {:error, :invalid_encrypted_data}
    end
  end

  @doc """
  Audit logs security events.
  """
  def audit_log(event_type, details, conn \\ nil) do
    event = %{
      type: event_type,
      timestamp: DateTime.utc_now(),
      details: details,
      ip: get_ip(conn),
      user_id: get_user_id(conn),
      request_id: get_request_id(conn)
    }
    
    Logger.info("Security Audit: #{inspect(event)}", event: event)
    
    # Store in database if needed
    if Application.get_env(:swarm_ai, :audit_persistence, false) do
      store_audit_event(event)
    end
  end

  # Private functions

  defp apply_rate_limiting(conn, opts) do
    if Keyword.get(opts, :enabled, true) do
      RateLimiter.rate_limit_plug(conn, opts)
    else
      conn
    end
  end

  defp apply_authentication(conn, opts) do
    if Keyword.get(opts, :required, false) do
      Authentication.require_auth(conn, opts)
    else
      # Optional authentication - check but don't require
      case Authentication.validate_token(conn) do
        {:ok, claims} ->
          conn
          |> Plug.Conn.assign(:current_user, claims["sub"])
          |> Plug.Conn.assign(:token_claims, claims)
        
        _ ->
          conn
      end
    end
  end

  defp escape_sql(input) do
    input
    |> String.replace("'", "''")
    |> String.replace("\\", "\\\\")
    |> String.replace("\0", "")
  end

  defp validate_length(input, max_length \\ 10_000) do
    if String.length(input) > max_length do
      String.slice(input, 0, max_length)
    else
      input
    end
  end

  defp translate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end

  defp has_permission?(_user, _permission) do
    # TODO: Implement permission checking logic
    # For now, return true for development
    true
  end

  defp get_encryption_key do
    key = Application.get_env(:swarm_ai, :encryption_key) || System.get_env("ENCRYPTION_KEY")
    
    if key do
      Base.decode64!(key)
    else
      Logger.warn("No encryption key configured - using default (INSECURE!)")
      :crypto.hash(:sha256, "default_development_key_change_in_production")
    end
  end

  defp get_ip(nil), do: nil
  defp get_ip(conn) do
    conn.remote_ip
    |> Tuple.to_list()
    |> Enum.join(".")
  end

  defp get_user_id(nil), do: nil
  defp get_user_id(conn), do: conn.assigns[:current_user]

  defp get_request_id(nil), do: nil
  defp get_request_id(conn), do: conn.assigns[:request_id]

  defp store_audit_event(_event) do
    # TODO: Implement database storage for audit events
    # This would typically use Ecto to insert into an audit_logs table
    :ok
  end
end
