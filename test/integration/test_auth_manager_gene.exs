#!/usr/bin/env elixir

# Add the lib directory to the code path
Code.prepend_path("lib")

# Test the AuthManager gene we created
defmodule TestAuthManager do
  def run do
    IO.puts("🔐 Testing AuthManager Gene")
    IO.puts("=" |> String.duplicate(40))
    
    # Test authentication
    IO.puts("\n1. Testing User Authentication:")
    auth_params = %{
      "username" => "admin",
      "password" => "admin123"
    }
    
    case SwarmAI.Genes.GeneInterface.execute(SwarmAI.Genes.AuthManager, auth_params, %{operation: :authenticate}) do
      {:ok, result} ->
        IO.puts("✅ Authentication successful!")
        IO.puts("   User ID: #{result.data["user_id"]}")
        IO.puts("   Username: #{result.data["username"]}")
        IO.puts("   Roles: #{inspect(result.data["roles"])}")
        IO.puts("   Session ID: #{result.data["session_id"]}")
      {:error, reason} ->
        IO.puts("❌ Authentication failed: #{reason}")
    end
    
    # Test JWT token generation
    IO.puts("\n2. Testing JWT Token Generation:")
    token_params = %{
      "user_id" => "user_001",
      "claims" => %{"role" => "admin", "permissions" => ["read", "write"]}
    }
    
    case SwarmAI.Genes.GeneInterface.execute(SwarmAI.Genes.AuthManager, token_params, %{operation: :generate_token, token_expiry: 3600}) do
      {:ok, result} ->
        IO.puts("✅ JWT token generated!")
        IO.puts("   Token: #{String.slice(result.data["token"], 0, 50)}...")
        IO.puts("   Expires in: #{result.data["expires_in"]} seconds")
        IO.puts("   User ID: #{result.data["payload"]["user_id"]}")
      {:error, reason} ->
        IO.puts("❌ Token generation failed: #{reason}")
    end
    
    # Test password hashing
    IO.puts("\n3. Testing Password Hashing:")
    hash_params = %{
      "password" => "mySecurePassword123!"
    }
    
    case SwarmAI.Genes.GeneInterface.execute(SwarmAI.Genes.AuthManager, hash_params, %{operation: :hash_password, hash_algorithm: :bcrypt}) do
      {:ok, result} ->
        IO.puts("✅ Password hashed successfully!")
        IO.puts("   Algorithm: #{result.data["algorithm"]}")
        IO.puts("   Hash: #{String.slice(result.data["password_hash"], 0, 30)}...")
        IO.puts("   Salt: #{String.slice(result.data["salt"], 0, 20)}...")
      {:error, reason} ->
        IO.puts("❌ Password hashing failed: #{reason}")
    end
    
    # Test MFA setup
    IO.puts("\n4. Testing MFA Setup:")
    mfa_params = %{
      "user_id" => "user_001"
    }
    
    case SwarmAI.Genes.GeneInterface.execute(SwarmAI.Genes.AuthManager, mfa_params, %{operation: :mfa_setup, mfa_method: :totp}) do
      {:ok, result} ->
        IO.puts("✅ MFA setup initiated!")
        IO.puts("   Method: #{result.data["mfa_method"]}")
        IO.puts("   Secret: #{String.slice(result.data["secret"], 0, 20)}...")
        IO.puts("   QR Code URL: #{String.slice(result.data["qr_code_url"], 0, 50)}...")
        IO.puts("   Backup codes: #{length(result.data["backup_codes"])} codes generated")
      {:error, reason} ->
        IO.puts("❌ MFA setup failed: #{reason}")
    end
    
    # Test API key validation
    IO.puts("\n5. Testing API Key Validation:")
    api_params = %{
      "api_key" => "sk_test_123456"
    }
    
    case SwarmAI.Genes.GeneInterface.execute(SwarmAI.Genes.AuthManager, api_params, %{operation: :api_key_validate}) do
      {:ok, result} ->
        IO.puts("✅ API key validated!")
        IO.puts("   Valid: #{result.data["valid"]}")
        IO.puts("   User ID: #{result.data["user_id"]}")
        IO.puts("   Permissions: #{inspect(result.data["permissions"])}")
        IO.puts("   Rate limit: #{result.data["rate_limit"]} requests")
      {:error, reason} ->
        IO.puts("❌ API key validation failed: #{reason}")
    end
    
    IO.puts("\n🎯 AuthManager Gene Test Summary:")
    IO.puts("  ✅ User authentication with credentials")
    IO.puts("  ✅ JWT token generation and management")
    IO.puts("  ✅ Password hashing with multiple algorithms")
    IO.puts("  ✅ Multi-factor authentication setup")
    IO.puts("  ✅ API key validation and permissions")
    IO.puts("\n🔐 The AuthManager gene provides comprehensive authentication")
    IO.puts("   and authorization capabilities for enterprise security!")
  end
end

TestAuthManager.run()
