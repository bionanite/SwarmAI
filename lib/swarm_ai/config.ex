defmodule SwarmAI.Config do
  @moduledoc """
  Centralized configuration management for SwarmAI.
  Provides type-safe configuration access with validation and defaults.
  """
  
  require Logger
  
  @default_config %{
    # Runtime configuration
    max_gene_timeout: 30_000,
    max_dag_concurrency: 8,
    max_gene_processes: 100,
    
    # Security configuration
    default_allowlist: ["localhost", "127.0.0.1"],
    max_budget_per_run: 10_000,
    
    # LLM configuration
    llm_default_model: "gpt-4o-mini",
    llm_default_timeout: 30_000,
    llm_max_daily_cost: 10.0,
    
    # Database configuration
    db_pool_size: 10,
    db_timeout: 15_000,
    
    # Web configuration
    web_timeout: 5_000,
    max_request_size: 10_485_760  # 10MB
  }
  
  @doc """
  Get configuration value with type validation and defaults.
  """
  def get(key, default \\ nil) when is_atom(key) do
    value = Application.get_env(:swarm_ai, key, Map.get(@default_config, key, default))
    validate_config_value(key, value)
  end
  
  @doc """
  Get all configuration as a map.
  """
  def get_all do
    app_config = Application.get_all_env(:swarm_ai) |> Map.new()
    Map.merge(@default_config, app_config)
  end
  
  @doc """
  Set configuration value with validation.
  """
  def put(key, value) when is_atom(key) do
    case validate_config_value(key, value) do
      {:ok, validated_value} ->
        Application.put_env(:swarm_ai, key, validated_value)
        :ok
      {:error, reason} ->
        {:error, reason}
    end
  end
  
  @doc """
  Load configuration from environment variables.
  """
  def load_from_env do
    env_mappings = %{
      "SWARMAI_MAX_GENE_TIMEOUT" => {:max_gene_timeout, :integer},
      "SWARMAI_MAX_DAG_CONCURRENCY" => {:max_dag_concurrency, :integer},
      "SWARMAI_MAX_GENE_PROCESSES" => {:max_gene_processes, :integer},
      "SWARMAI_MAX_BUDGET_PER_RUN" => {:max_budget_per_run, :integer},
      "SWARMAI_LLM_DEFAULT_MODEL" => {:llm_default_model, :string},
      "SWARMAI_LLM_MAX_DAILY_COST" => {:llm_max_daily_cost, :float},
      "SWARMAI_DB_POOL_SIZE" => {:db_pool_size, :integer},
      "SWARMAI_WEB_TIMEOUT" => {:web_timeout, :integer}
    }
    
    loaded_count = Enum.reduce(env_mappings, 0, fn {env_var, {config_key, type}}, acc ->
      case System.get_env(env_var) do
        nil -> acc
        value ->
          case parse_env_value(value, type) do
            {:ok, parsed_value} ->
              Application.put_env(:swarm_ai, config_key, parsed_value)
              acc + 1
            {:error, reason} ->
              Logger.warning("Invalid environment variable #{env_var}: #{reason}")
              acc
          end
      end
    end)
    
    Logger.info("Loaded #{loaded_count} configuration values from environment")
    :ok
  end
  
  @doc """
  Validate the entire configuration.
  """
  def validate_all do
    config = get_all()
    
    validation_results = Enum.map(config, fn {key, value} ->
      case validate_config_value(key, value) do
        {:ok, _} -> {:ok, key}
        {:error, reason} -> {:error, {key, reason}}
      end
    end)
    
    errors = Enum.filter(validation_results, &match?({:error, _}, &1))
    
    if errors == [] do
      :ok
    else
      {:error, errors}
    end
  end
  
  # Private helper functions
  
  defp validate_config_value(key, value) do
    case {key, value} do
      # Timeout values
      {k, v} when k in [:max_gene_timeout, :llm_default_timeout, :db_timeout, :web_timeout] and is_integer(v) and v > 0 ->
        {:ok, v}
      
      # Numeric limits
      {k, v} when k in [:max_dag_concurrency, :max_gene_processes, :db_pool_size] and is_integer(v) and v > 0 ->
        {:ok, v}
      
      # Budget values
      {k, v} when k in [:max_budget_per_run] and is_number(v) and v > 0 ->
        {:ok, v}
      
      # Cost values  
      {k, v} when k in [:llm_max_daily_cost] and is_number(v) and v >= 0 ->
        {:ok, v}
      
      # String values
      {k, v} when k in [:llm_default_model] and is_binary(v) and byte_size(v) > 0 ->
        {:ok, v}
      
      # List values
      {k, v} when k in [:default_allowlist] and is_list(v) ->
        {:ok, v}
      
      # Size values
      {k, v} when k in [:max_request_size] and is_integer(v) and v > 0 ->
        {:ok, v}
      
      # Unknown or invalid
      {key, value} ->
        {:error, "Invalid value for #{key}: #{inspect(value)}"}
    end
  end
  
  defp parse_env_value(value, :integer) do
    case Integer.parse(value) do
      {int, ""} -> {:ok, int}
      _ -> {:error, "not a valid integer"}
    end
  end
  
  defp parse_env_value(value, :float) do
    case Float.parse(value) do
      {float, ""} -> {:ok, float}
      _ -> {:error, "not a valid float"}
    end
  end
  
  defp parse_env_value(value, :string) when is_binary(value) do
    {:ok, value}
  end
  
  defp parse_env_value(_, type) do
    {:error, "unsupported type #{type}"}
  end
end