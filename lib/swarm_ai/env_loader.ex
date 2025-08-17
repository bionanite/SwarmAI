defmodule SwarmAI.EnvLoader do
  @moduledoc """
  Enhanced environment variable loader with validation and error handling.
  """
  
  require Logger

  @required_vars [
    "SECRET_KEY_BASE",
    "DATABASE_URL"
  ]
  
  @optional_vars_with_defaults %{
    "HOST" => "localhost",
    "PORT" => "4000",
    "PGUSER" => "postgres",
    "PGPASSWORD" => "postgres",
    "PGHOST" => "localhost",
    "PGDATABASE" => "swarmai_dev",
    "PGPORT" => "5432"
  }

  def load_dotenv do
    case load_env_file() do
      :ok -> 
        validate_environment()
      {:error, reason} -> 
        Logger.warning("Environment loading issue: #{reason}")
        validate_environment()
    end
  end
  
  defp load_env_file do
    if File.exists?(".env") do
      Logger.info("Loading environment variables from .env file...")
      
      try do
        ".env"
        |> File.read!()
        |> String.split("\n")
        |> Enum.each(&parse_and_set_env_line/1)
        
        Logger.info("Environment variables loaded successfully!")
        :ok
      rescue
        e -> 
          {:error, "Failed to read .env file: #{Exception.message(e)}"}
      end
    else
      Logger.info("No .env file found, using system environment variables only.")
      :ok
    end
  end
  
  defp validate_environment do
    missing_required = check_required_vars()
    set_default_vars()
    
    if missing_required == [] do
      Logger.info("Environment validation completed successfully")
      :ok
    else
      error_msg = "Missing required environment variables: #{Enum.join(missing_required, ", ")}"
      Logger.error(error_msg)
      {:error, error_msg}
    end
  end
  
  defp check_required_vars do
    Enum.filter(@required_vars, fn var ->
      System.get_env(var) in [nil, ""]
    end)
  end
  
  defp set_default_vars do
    Enum.each(@optional_vars_with_defaults, fn {var, default} ->
      if System.get_env(var) in [nil, ""] do
        System.put_env(var, default)
        Logger.debug("Set default #{var}=#{default}")
      end
    end)
  end

  defp parse_and_set_env_line(line) do
    line = String.trim(line)
    
    # Skip empty lines and comments
    if line != "" and not String.starts_with?(line, "#") do
      case String.split(line, "=", parts: 2) do
        [key, value] ->
          key = String.trim(key)
          value = String.trim(value) |> remove_quotes()
          
          if valid_env_var_name?(key) do
            System.put_env(key, value)
            Logger.debug("Set #{key}=***")
          else
            Logger.warning("Skipping invalid environment variable name: #{key}")
          end
        _ ->
          Logger.warning("Skipping malformed .env line: #{line}")
      end
    end
  end
  
  defp valid_env_var_name?(name) when is_binary(name) do
    # Environment variable names should contain only uppercase letters, numbers, and underscores
    String.match?(name, ~r/^[A-Z_][A-Z0-9_]*$/)
  end

  defp remove_quotes(value) do
    value
    |> String.trim_leading("\"")
    |> String.trim_trailing("\"")
    |> String.trim_leading("'")
    |> String.trim_trailing("'")
  end
end
