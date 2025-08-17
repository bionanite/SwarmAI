defmodule SwarmAI.Security.AuthenticationTest do
  use ExUnit.Case, async: true
  use Plug.Test
  
  alias SwarmAI.Security.Authentication
  
  describe "generate_token/2" do
    test "generates a valid JWT token" do
      user_id = "user123"
      {:ok, token} = Authentication.generate_token(user_id)
      
      assert is_binary(token)
      assert String.split(token, ".") |> length() == 3  # JWT has 3 parts
    end
    
    test "includes additional claims" do
      user_id = "user456"
      claims = %{"role" => "admin", "org_id" => "org789"}
      {:ok, token} = Authentication.generate_token(user_id, claims)
      
      assert is_binary(token)
    end
  end
  
  describe "validate_token/1" do
    test "validates a valid token" do
      user_id = "user789"
      {:ok, token} = Authentication.generate_token(user_id)
      
      conn = conn(:get, "/")
             |> put_req_header("authorization", "Bearer #{token}")
      
      assert {:ok, claims} = Authentication.validate_token(conn)
      assert claims["sub"] == user_id
    end
    
    test "rejects an invalid token" do
      conn = conn(:get, "/")
             |> put_req_header("authorization", "Bearer invalid.token.here")
      
      assert {:error, :invalid_token} = Authentication.validate_token(conn)
    end
    
    test "rejects an expired token" do
      # Create a token with past expiry
      claims = %{
        "sub" => "user123",
        "exp" => System.system_time(:second) - 3600,  # 1 hour ago
        "iat" => System.system_time(:second) - 7200   # 2 hours ago
      }
      
      # This would need proper token generation with custom claims
      # For now, we'll skip this test or mock it
      # TODO: Implement with proper mocking
    end
    
    test "handles missing token" do
      conn = conn(:get, "/")
      
      assert {:error, :missing_token} = Authentication.validate_token(conn)
    end
    
    test "extracts token from query params as fallback" do
      {:ok, token} = Authentication.generate_token("user123")
      
      conn = conn(:get, "/?api_token=#{token}")
      
      assert {:ok, claims} = Authentication.validate_token(conn)
      assert claims["sub"] == "user123"
    end
  end
  
  describe "require_auth/2" do
    test "allows authenticated requests" do
      {:ok, token} = Authentication.generate_token("user123")
      
      conn = conn(:get, "/")
             |> put_req_header("authorization", "Bearer #{token}")
             |> Authentication.require_auth([])
      
      assert conn.assigns[:current_user] == "user123"
      assert conn.assigns[:token_claims]["sub"] == "user123"
      refute conn.halted
    end
    
    test "blocks unauthenticated requests" do
      conn = conn(:get, "/")
             |> Authentication.require_auth([])
      
      assert conn.status == 401
      assert conn.halted
      
      {:ok, body} = Jason.decode(conn.resp_body)
      assert body["error"] == "Authentication required"
    end
  end
end
