defmodule SwarmAI.HealthCheck do
  @moduledoc """
  Comprehensive health check system for SwarmAI.
  Monitors system components and provides detailed health status.
  """
  
  require Logger
  
  @doc """
  Perform a comprehensive health check of all system components.
  """
  def check_health do
    checks = [
      {"Database", &check_database/0},
      {"Gene Supervisor", &check_gene_supervisor/0},
      {"Runtime System", &check_runtime_system/0},
      {"Memory Usage", &check_memory_usage/0},
      {"Configuration", &check_configuration/0},
      {"Environment", &check_environment/0}
    ]
    
    start_time = System.monotonic_time()
    
    results = Enum.map(checks, fn {name, check_func} ->
      check_start = System.monotonic_time()
      
      result = try do
        check_func.()
      rescue
        e -> {:error, Exception.message(e)}
      catch
        kind, reason -> {:error, "#{kind}: #{inspect(reason)}"}
      end
      
      check_duration = System.monotonic_time() - check_start
      check_duration_ms = System.convert_time_unit(check_duration, :native, :millisecond)
      
      {name, result, check_duration_ms}
    end)
    
    total_duration = System.monotonic_time() - start_time
    total_duration_ms = System.convert_time_unit(total_duration, :native, :millisecond)
    
    {overall_status, summary} = analyze_health_results(results)
    
    %{
      status: overall_status,
      timestamp: DateTime.utc_now(),
      duration_ms: total_duration_ms,
      summary: summary,
      checks: format_check_results(results)
    }
  end
  
  @doc """
  Quick health check for liveness probes.
  """
  def quick_check do
    try do
      # Basic checks that should be fast
      database_ok? = check_database_connection()
      supervisor_ok? = check_supervisor_alive()
      
      if database_ok? and supervisor_ok? do
        {:ok, %{status: :healthy, timestamp: DateTime.utc_now()}}
      else
        {:error, %{status: :unhealthy, timestamp: DateTime.utc_now()}}
      end
    rescue
      _ -> {:error, %{status: :error, timestamp: DateTime.utc_now()}}
    end
  end
  
  # Individual health check functions
  
  defp check_database do
    try do
      case SwarmAI.Repo.query("SELECT 1", [], timeout: 5000) do
        {:ok, _} -> 
          {:ok, "Database connection healthy"}
        {:error, reason} -> 
          {:error, "Database query failed: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "Database check failed: #{Exception.message(e)}"}
    end
  end
  
  defp check_gene_supervisor do
    try do
      if Process.whereis(SwarmAI.Runtime.GeneSupervisor) do
        count = SwarmAI.Runtime.GeneSupervisor.gene_process_count()
        {:ok, "Gene supervisor healthy, #{count} active processes"}
      else
        {:error, "Gene supervisor not running"}
      end
    rescue
      e -> {:error, "Gene supervisor check failed: #{Exception.message(e)}"}
    end
  end
  
  defp check_runtime_system do
    try do
      if Process.whereis(SwarmAI.Runtime.Supervisor) do
        status = SwarmAI.Runtime.Supervisor.status()
        {:ok, "Runtime system healthy: #{inspect(status)}"}
      else
        {:error, "Runtime supervisor not running"}
      end
    rescue
      e -> {:error, "Runtime system check failed: #{Exception.message(e)}"}
    end
  end
  
  defp check_memory_usage do
    try do
      memory = :erlang.memory()
      total_mb = div(memory[:total], 1024 * 1024)
      process_mb = div(memory[:processes], 1024 * 1024)
      
      # Alert if memory usage is very high (> 1GB)
      if total_mb > 1024 do
        {:warning, "High memory usage: #{total_mb}MB total, #{process_mb}MB processes"}
      else
        {:ok, "Memory usage normal: #{total_mb}MB total, #{process_mb}MB processes"}
      end
    rescue
      e -> {:error, "Memory check failed: #{Exception.message(e)}"}
    end
  end
  
  defp check_configuration do
    try do
      case SwarmAI.Config.validate_all() do
        :ok -> {:ok, "Configuration valid"}
        {:error, errors} -> {:error, "Configuration errors: #{inspect(errors)}"}
      end
    rescue
      e -> {:error, "Configuration check failed: #{Exception.message(e)}"}
    end
  end
  
  defp check_environment do
    try do
      required_vars = ["SECRET_KEY_BASE"]
      missing = Enum.filter(required_vars, fn var ->
        System.get_env(var) in [nil, ""]
      end)
      
      if missing == [] do
        {:ok, "Required environment variables present"}
      else
        {:error, "Missing environment variables: #{Enum.join(missing, ", ")}"}
      end
    rescue
      e -> {:error, "Environment check failed: #{Exception.message(e)}"}
    end
  end
  
  # Helper functions for quick checks
  
  defp check_database_connection do
    case SwarmAI.Repo.query("SELECT 1", [], timeout: 2000) do
      {:ok, _} -> true
      _ -> false
    end
  rescue
    _ -> false
  end
  
  defp check_supervisor_alive do
    Process.whereis(SwarmAI.Runtime.Supervisor) != nil
  rescue
    _ -> false
  end
  
  # Result analysis and formatting
  
  defp analyze_health_results(results) do
    statuses = Enum.map(results, fn {_name, result, _duration} ->
      case result do
        {:ok, _} -> :healthy
        {:warning, _} -> :warning
        {:error, _} -> :error
      end
    end)
    
    overall_status = cond do
      Enum.any?(statuses, &(&1 == :error)) -> :error
      Enum.any?(statuses, &(&1 == :warning)) -> :warning
      true -> :healthy
    end
    
    healthy_count = Enum.count(statuses, &(&1 == :healthy))
    warning_count = Enum.count(statuses, &(&1 == :warning))
    error_count = Enum.count(statuses, &(&1 == :error))
    
    summary = "#{healthy_count} healthy, #{warning_count} warnings, #{error_count} errors"
    
    {overall_status, summary}
  end
  
  defp format_check_results(results) do
    Enum.map(results, fn {name, result, duration_ms} ->
      {status, message} = case result do
        {:ok, msg} -> {:healthy, msg}
        {:warning, msg} -> {:warning, msg}
        {:error, msg} -> {:error, msg}
      end
      
      %{
        name: name,
        status: status,
        message: message,
        duration_ms: duration_ms
      }
    end)
  end
end