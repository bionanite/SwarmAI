defmodule SwarmAI.EnvLoader do
  @moduledoc """
  Loads environment variables from .env file on application start.
  """

  def load_dotenv do
    if File.exists?(".env") do
      IO.puts("Loading environment variables from .env file...")
      
      # Read and parse .env file
      ".env"
      |> File.read!()
      |> String.split("\n")
      |> Enum.each(&parse_and_set_env_line/1)
      
      IO.puts("Environment variables loaded successfully!")
    else
      IO.puts("No .env file found, using system environment variables only.")
    end
  end

  defp parse_and_set_env_line(line) do
    line = String.trim(line)
    
    # Skip empty lines and comments
    if line != "" and not String.starts_with?(line, "#") do
      case String.split(line, "=", parts: 2) do
        [key, value] ->
          key = String.trim(key)
          value = String.trim(value) |> remove_quotes()
          System.put_env(key, value)
          IO.puts("  Set #{key}=***")
        _ ->
          :ok
      end
    end
  end

  defp remove_quotes(value) do
    value
    |> String.trim_leading("\"")
    |> String.trim_trailing("\"")
    |> String.trim_leading("'")
    |> String.trim_trailing("'")
  end
end
