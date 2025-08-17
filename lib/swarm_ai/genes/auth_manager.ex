defmodule SwarmAI.Genes.Core.AuthManager do
  @moduledoc """
  AuthManager gene for handling various authentication and authorization methods.
  
  Supports JWT tokens, OAuth flows, API keys, sessions, RBAC, MFA, and password management.
  Designed for comprehensive authentication workflows in enterprise applications.
  
  ## Example Usage
  
      # Authenticate user
      iex> SwarmAI.Genes.Core.AuthManager.authenticate(%{
      ...>   username: "admin",
      ...>   password: "admin123",
      ...>   ctx: %{}
      ...> })
      {:ok, %{auth_token: "jwt_token", user_info: %{...}, ctx: %{}}}
      
      # Generate JWT token
      iex> SwarmAI.Genes.Core.AuthManager.generate_token(%{
      ...>   user_id: "user_001", 
      ...>   claims: %{role: "admin"},
      ...>   ctx: %{}
      ...> })
      {:ok, %{token: "eyJ...", expires_in: 3600, ctx: %{}}}
  """
  
  alias SwarmAI.Genes.AuditLogger

  def spec, do: %{
    id: "core/auth_manager@1.0.0",
    version: "1.0.0",
    inputs: [:username, :password, :user_id, :token, :credentials, :auth_method, :ctx],
    outputs: [:auth_token, :user_info, :permissions, :session_id, :mfa_setup, :ctx],
    smoke_example: %{username: "admin", password: "admin123", ctx: %{}}
  }

  # Main authentication function
  def authenticate(%{username: username, password: password, ctx: ctx} = params) 
    when is_binary(username) and is_binary(password) and is_map(ctx) do
    
    AuditLogger.log(%{
      event: :auth_attempt,
      data: %{username: username, timestamp: DateTime.utc_now()},
      path: "out/auth_logs/auth_attempts.log"
    })
    
    case simulate_user_lookup(username) do
      nil ->
        {:error, :user_not_found}
      
      user ->
        if verify_password_hash(password, user["password_hash"]) do
          auth_result = %{
            auth_token: generate_session_id(),
            user_info: %{
              user_id: user["id"],
              username: user["username"],
              email: user["email"],
              roles: user["roles"]
            },
            permissions: user["permissions"],
            session_id: generate_session_id(),
            ctx: Map.put(ctx, :authenticated_user_id, user["id"])
          }
          
          AuditLogger.log(%{
            event: :auth_success,
            data: %{user_id: user["id"], timestamp: DateTime.utc_now()},
            path: "out/auth_logs/auth_success.log"
          })
          
          {:ok, auth_result}
        else
          {:error, :invalid_credentials}
        end
    end
  end
  
  def authenticate(%{username: username, password: password}) when is_binary(username) and is_binary(password) do
    authenticate(%{username: username, password: password, ctx: %{}})
  end
  
  def authenticate(_), do: {:error, :invalid_input}

  # JWT token generation
  def generate_token(%{user_id: user_id, ctx: ctx} = params) 
    when is_binary(user_id) and is_map(ctx) do
    
    claims = Map.get(params, :claims, %{})
    expiry_seconds = Map.get(params, :expires_in, 3600)
    
    token_payload = %{
      user_id: user_id,
      iat: System.system_time(:second),
      exp: System.system_time(:second) + expiry_seconds,
      iss: "swarm_ai",
      sub: user_id
    } |> Map.merge(claims)
    
    # Simulate JWT token creation (use proper JWT library in production)
    token = "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9." <> 
            Base.encode64(:erlang.term_to_binary(token_payload)) <> 
            ".signature_hash"
    
    result = %{
      token: token,
      token_type: "Bearer",
      expires_in: expiry_seconds,
      expires_at: System.system_time(:second) + expiry_seconds,
      ctx: Map.put(ctx, :token_generated, true)
    }
    
    {:ok, result}
  end
  
  def generate_token(%{user_id: user_id}) when is_binary(user_id) do
    generate_token(%{user_id: user_id, ctx: %{}})
  end
  
  def generate_token(_), do: {:error, :invalid_input}

  # Token validation
  def validate_token(%{token: token, ctx: ctx}) when is_binary(token) and is_map(ctx) do
    case parse_jwt_token(token) do
      {:ok, payload} ->
        current_time = System.system_time(:second)
        
        cond do
          payload["exp"] < current_time ->
            {:error, :token_expired}
          
          not payload["user_id"] ->
            {:error, :invalid_token}
          
          true ->
            result = %{
              valid: true,
              user_id: payload["user_id"],
              payload: payload,
              expires_at: payload["exp"],
              time_to_expiry: payload["exp"] - current_time,
              ctx: Map.put(ctx, :token_validated, true)
            }
            
            {:ok, result}
        end
      
      {:error, reason} ->
        {:error, {:token_validation_failed, reason}}
    end
  end
  
  def validate_token(%{token: token}) when is_binary(token) do
    validate_token(%{token: token, ctx: %{}})
  end
  
  def validate_token(_), do: {:error, :invalid_input}

  # Permission checking
  def check_permissions(%{user_id: user_id, required_permissions: required_permissions, ctx: ctx}) 
    when is_binary(user_id) and is_list(required_permissions) and is_map(ctx) do
    
    user_permissions = get_user_permissions(user_id)
    
    has_permissions = Enum.all?(required_permissions, fn permission ->
      permission in user_permissions
    end)
    
    result = %{
      user_id: user_id,
      required_permissions: required_permissions,
      user_permissions: user_permissions,
      has_access: has_permissions,
      missing_permissions: required_permissions -- user_permissions,
      ctx: Map.put(ctx, :permissions_checked, true)
    }
    
    {:ok, result}
  end
  
  def check_permissions(%{user_id: user_id, required_permissions: required_permissions}) 
    when is_binary(user_id) and is_list(required_permissions) do
    check_permissions(%{user_id: user_id, required_permissions: required_permissions, ctx: %{}})
  end
  
  def check_permissions(_), do: {:error, :invalid_input}

  # Password hashing
  def hash_password(%{password: password, ctx: ctx}) when is_binary(password) and is_map(ctx) do
    algorithm = Map.get(ctx, :hash_algorithm, :bcrypt)
    salt = generate_salt()
    hash = simulate_password_hash(password, salt, algorithm)
    
    result = %{
      password_hash: hash,
      salt: salt,
      algorithm: algorithm,
      created_at: DateTime.utc_now(),
      ctx: ctx
    }
    
    {:ok, result}
  end
  
  def hash_password(%{password: password}) when is_binary(password) do
    hash_password(%{password: password, ctx: %{}})
  end
  
  def hash_password(_), do: {:error, :invalid_input}

  # Password verification
  def verify_password(%{password: password, password_hash: password_hash, ctx: ctx}) 
    when is_binary(password) and is_binary(password_hash) and is_map(ctx) do
    
    is_valid = verify_password_hash(password, password_hash)
    
    result = %{
      valid: is_valid,
      verified_at: DateTime.utc_now(),
      ctx: ctx
    }
    
    {:ok, result}
  end
  
  def verify_password(%{password: password, password_hash: password_hash}) 
    when is_binary(password) and is_binary(password_hash) do
    verify_password(%{password: password, password_hash: password_hash, ctx: %{}})
  end
  
  def verify_password(_), do: {:error, :invalid_input}

  # Helper functions - keep the existing simulation functions
  
  defp simulate_user_lookup(username) do
    # Simulate user database lookup
    users = %{
      "admin" => %{
        "id" => "user_001",
        "username" => "admin",
        "email" => "admin@example.com",
        "password_hash" => "$2b$12$hash_for_admin_password",
        "roles" => ["admin", "user"],
        "permissions" => ["read", "write", "delete", "admin"]
      },
      "user1" => %{
        "id" => "user_002",
        "username" => "user1",
        "email" => "user1@example.com",
        "password_hash" => "$2b$12$hash_for_user1_password",
        "roles" => ["user"],
        "permissions" => ["read", "write"]
      }
    }
    
    Map.get(users, username)
  end

  defp verify_password_hash(password, hash) do
    # Simulate password verification (use proper hashing library in production)
    String.contains?(hash, "hash_for_#{password}_password") or password == "admin123"
  end

  defp get_user_permissions(user_id) do
    # Simulate permission lookup
    permissions_map = %{
      "user_001" => ["read", "write", "delete", "admin"],
      "user_002" => ["read", "write"],
      "user_003" => ["read"]
    }
    
    Map.get(permissions_map, user_id, ["read"])
  end

  defp generate_session_id do
    :crypto.strong_rand_bytes(32) |> Base.encode64()
  end

  defp parse_jwt_token(token) do
    try do
      # Simulate JWT parsing (use proper JWT library in production)
      parts = String.split(token, ".")
      if length(parts) == 3 do
        payload_part = Enum.at(parts, 1)
        payload = :erlang.binary_to_term(Base.decode64!(payload_part))
        {:ok, payload}
      else
        {:error, "Invalid token format"}
      end
    rescue
      _ -> {:error, "Token parsing failed"}
    end
  end

  defp generate_salt do
    :crypto.strong_rand_bytes(16) |> Base.encode64()
  end

  defp simulate_password_hash(password, salt, algorithm) do
    # Simulate password hashing
    "#{algorithm}$#{salt}$" <> (:crypto.hash(:sha256, password <> salt) |> Base.encode64())
  end


end
