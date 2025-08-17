defmodule SwarmAI.Security.AuthenticationTest do
  use ExUnit.Case, async: true
  use Plug.Test
  
  alias SwarmAI.Security.Authentication

  describe "JWT authentication" do
    test "generates valid JWT token" do
      user_id = "user123"
      {:ok, token} = Authentication.generate_jwt(user_id)
      
      assert is_binary(token)
      assert String.length(token) > 0
    end

    test "verifies valid JWT token" do
      user_id = "user123"
      {:ok, token} = Authentication.generate_jwt(user_id)
      {:ok, claims} = Authentication.verify_jwt(token)
      
      assert claims["sub"] == user_id
      assert claims["iss"] == "swarm_ai"
      assert is_number(claims["exp"])
      assert is_number(claims["iat"])
    end

    test "rejects expired JWT token" do
      user_id = "user123"
      past_time = System.system_time(:second) - 7200 # 2 hours ago
      
      {:ok, token} = Authentication.generate_jwt(user_id, %{
        "exp" => past_time
      })
      
      assert {:error, _} = Authentication.verify_jwt(token)
    end

    test "rejects invalid JWT token" do
      assert {:error, _} = Authentication.verify_jwt("invalid.token.here")
    end

    test "authenticates request with valid Bearer token" do
      user_id = "user123"
      {:ok, token} = Authentication.generate_jwt(user_id)
      
      conn = conn(:get, "/api/test")
             |> put_req_header("authorization", "Bearer #{token}")
             |> Authentication.authenticate_jwt()
      
      assert conn.assigns[:current_user] == user_id
      assert conn.assigns[:user_claims]["sub"] == user_id
    end

    test "rejects request without Bearer token" do
      conn = conn(:get, "/api/test")
             |> Authentication.authenticate_jwt()
      
      assert conn.status == 401
      assert conn.halted
    end
  end

  describe "API key authentication" do
    setup do
      # Set up test API key
      System.put_env("SWARMAI_API_KEY", "test_api_key_12345")
      on_exit(fn -> System.delete_env("SWARMAI_API_KEY") end)
    end

    test "generates secure API key" do
      key1 = Authentication.generate_api_key()
      key2 = Authentication.generate_api_key()
      
      assert is_binary(key1)
      assert String.length(key1) > 30
      assert key1 != key2  # Keys should be unique
    end

    test "hashes API key consistently" do
      key = "test_key"
      hash1 = Authentication.hash_api_key(key)
      hash2 = Authentication.hash_api_key(key)
      
      assert hash1 == hash2
      assert String.length(hash1) == 64  # SHA256 hex length
    end

    test "authenticates request with valid API key" do
      conn = conn(:get, "/api/test")
             |> put_req_header("x-api-key", "test_api_key_12345")
             |> Authentication.authenticate_api_key()
      
      assert conn.assigns[:api_key] == "test_api_key_12345"
      assert conn.assigns[:api_client]
    end

    test "rejects request with invalid API key" do
      conn = conn(:get, "/api/test")
             |> put_req_header("x-api-key", "invalid_key")
             |> Authentication.authenticate_api_key()
      
      assert conn.status == 401
      assert conn.halted
    end

    test "rejects request without API key" do
      conn = conn(:get, "/api/test")
             |> Authentication.authenticate_api_key()
      
      assert conn.status == 401
      assert conn.halted
    end
  end

  describe "combined authentication" do
    setup do
      System.put_env("SWARMAI_API_KEY", "test_api_key_12345")
      on_exit(fn -> System.delete_env("SWARMAI_API_KEY") end)
    end

    test "authenticates with JWT when both are present" do
      user_id = "user123"
      {:ok, token} = Authentication.generate_jwt(user_id)
      
      conn = conn(:get, "/api/test")
             |> put_req_header("authorization", "Bearer #{token}")
             |> put_req_header("x-api-key", "test_api_key_12345")
             |> Authentication.authenticate_both()
      
      assert conn.assigns[:current_user] == user_id
      refute conn.assigns[:api_key]  # JWT takes precedence
    end

    test "falls back to API key when no JWT present" do
      conn = conn(:get, "/api/test")
             |> put_req_header("x-api-key", "test_api_key_12345")
             |> Authentication.authenticate_both()
      
      assert conn.assigns[:api_key] == "test_api_key_12345"
      refute conn.assigns[:current_user]
    end
  end
end