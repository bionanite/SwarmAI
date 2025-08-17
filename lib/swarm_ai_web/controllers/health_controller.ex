defmodule SwarmAIWeb.HealthController do
  @moduledoc """
  Health check controller for monitoring system status and dependencies.
  Provides comprehensive health checks for all critical system components.
  """
  
  use SwarmAIWeb, :controller
  
  alias SwarmAI.Repo
  alias SwarmAI.Genes.SystemMonitor
  require Logger
  
  @version Mix.Project.config()[:version] || "unknown"
  
  @doc """
  Basic health check endpoint - returns 200 if service is running.
  """
  def health(conn, _params) do
    json(conn, %{
      status: "ok",
      service: "SwarmAI",
      version: @version,
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    })
  end
  
  @doc """
  Liveness probe for Kubernetes - checks if the service is alive.
  """
  def liveness(conn, _params) do
    # Basic check - if we can respond, we're alive
    conn
    |> put_status(:ok)
    |> json(%{alive: true})
  end
  
  @doc """
  Readiness probe for Kubernetes - checks if service is ready to accept traffic.
  """
  def readiness(conn, _params) do
    checks = %{
      database: check_database(),
      cache: check_cache(),
      background_jobs: check_oban()
    }
    
    all_ready = Enum.all?(checks, fn {_, %{status: status}} -> status == :ok end)
    
    conn
    |> put_status(if all_ready, do: :ok, else: :service_unavailable)
    |> json(%{
      ready: all_ready,
      checks: checks,
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    })
  end
  
  @doc """
  Comprehensive health check with detailed status of all components.
  """
  def detailed(conn, _params) do
    start_time = System.monotonic_time(:millisecond)
    
    # Run all checks
    checks = %{
      database: check_database(),
      cache: check_cache(),
      redis: check_redis(),
      disk_space: check_disk_space(),
      memory: check_memory(),
      cpu: check_cpu(),
      background_jobs: check_oban(),
      llm_services: check_llm_services(),
      genes: check_critical_genes()
    }
    
    # Calculate overall status
    status = calculate_overall_status(checks)
    elapsed = System.monotonic_time(:millisecond) - start_time
    
    response = %{
      status: status,
      service: "SwarmAI",
      version: @version,
      environment: Application.get_env(:swarm_ai, :env, :dev),
      uptime_seconds: get_uptime(),
      checks: checks,
      metrics: %{
        check_duration_ms: elapsed,
        total_checks: map_size(checks),
        failed_checks: count_failed_checks(checks)
      },
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    }
    
    # Log if unhealthy
    if status != :healthy do
      Logger.warning("Health check returned unhealthy status: #{inspect(response)}")
    end
    
    # Set appropriate HTTP status
    http_status = case status do
      :healthy -> :ok
      :degraded -> :ok  # Still return 200 for degraded
      :unhealthy -> :service_unavailable
    end
    
    conn
    |> put_status(http_status)
    |> json(response)
  end
  
  @doc """
  Metrics endpoint for Prometheus scraping.
  """
  def metrics(conn, _params) do
    metrics = collect_metrics()
    
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(200, format_prometheus_metrics(metrics))
  end
  
  # Private check functions
  
  defp check_database do
    start = System.monotonic_time(:millisecond)
    
    try do
      # Simple query to check database connectivity
      result = Repo.query("SELECT 1")
      elapsed = System.monotonic_time(:millisecond) - start
      
      case result do
        {:ok, _} ->
          %{
            status: :ok,
            message: "Database is reachable",
            response_time_ms: elapsed
          }
        {:error, error} ->
          %{
            status: :error,
            message: "Database query failed",
            error: inspect(error),
            response_time_ms: elapsed
          }
      end
    rescue
      error ->
        elapsed = System.monotonic_time(:millisecond) - start
        %{
          status: :error,
          message: "Database connection failed",
          error: Exception.message(error),
          response_time_ms: elapsed
        }
    end
  end
  
  defp check_cache do
    # Check if cache is configured and working
    if Application.get_env(:swarm_ai, :cache)[:enabled] do
      try do
        # Test cache operations
        key = "health_check_#{:rand.uniform(1000)}"
        value = "test_value"
        
        # Try to set and get a value
        :ok = SwarmAI.Cache.put(key, value, ttl: 10)
        
        case SwarmAI.Cache.get(key) do
          ^value ->
            SwarmAI.Cache.delete(key)
            %{status: :ok, message: "Cache is operational"}
          _ ->
            %{status: :error, message: "Cache read/write failed"}
        end
      rescue
        _ -> %{status: :warning, message: "Cache not available"}
      end
    else
      %{status: :disabled, message: "Cache is disabled"}
    end
  end
  
  defp check_redis do
    if redis_url = Application.get_env(:swarm_ai, :cache)[:conn_opts][:url] do
      try do
        # Attempt Redis ping
        {:ok, conn} = Redix.start_link(redis_url)
        {:ok, "PONG"} = Redix.command(conn, ["PING"])
        Process.exit(conn, :normal)
        
        %{status: :ok, message: "Redis is reachable"}
      rescue
        _ -> %{status: :error, message: "Redis connection failed"}
      end
    else
      %{status: :not_configured, message: "Redis not configured"}
    end
  end
  
  defp check_disk_space do
    case System.cmd("df", ["-h", "/"]) do
      {output, 0} ->
        # Parse disk usage
        lines = String.split(output, "\n")
        disk_line = Enum.at(lines, 1, "")
        parts = String.split(disk_line, ~r/\s+/)
        
        if length(parts) >= 5 do
          usage_percent = Enum.at(parts, 4, "0%")
            |> String.trim_trailing("%")
            |> String.to_integer()
          
          status = cond do
            usage_percent < 80 -> :ok
            usage_percent < 90 -> :warning
            true -> :critical
          end
          
          %{
            status: status,
            message: "Disk usage at #{usage_percent}%",
            usage_percent: usage_percent
          }
        else
          %{status: :unknown, message: "Could not parse disk usage"}
        end
        
      _ ->
        %{status: :unknown, message: "Could not check disk space"}
    end
  end
  
  defp check_memory do
    memory_data = :erlang.memory()
    total = Keyword.get(memory_data, :total, 0)
    processes = Keyword.get(memory_data, :processes, 0)
    system = Keyword.get(memory_data, :system, 0)
    
    total_mb = div(total, 1_048_576)
    usage_percent = div(processes + system, div(total, 100))
    
    status = cond do
      usage_percent < 70 -> :ok
      usage_percent < 85 -> :warning
      true -> :critical
    end
    
    %{
      status: status,
      message: "Memory usage at #{usage_percent}%",
      total_mb: total_mb,
      usage_percent: usage_percent,
      details: %{
        processes_mb: div(processes, 1_048_576),
        system_mb: div(system, 1_048_576)
      }
    }
  end
  
  defp check_cpu do
    # Get scheduler utilization
    utilization = :scheduler.utilization(1) |> Enum.map(fn {_, util, _} -> util end)
    avg_utilization = if length(utilization) > 0 do
      Enum.sum(utilization) / length(utilization) * 100
    else
      0.0
    end
    
    status = cond do
      avg_utilization < 70 -> :ok
      avg_utilization < 85 -> :warning
      true -> :critical
    end
    
    %{
      status: status,
      message: "CPU utilization at #{Float.round(avg_utilization, 2)}%",
      utilization_percent: Float.round(avg_utilization, 2),
      schedulers: length(utilization)
    }
  end
  
  defp check_oban do
    try do
      # Check if Oban is running
      case Oban.check_queue(SwarmAI.Oban, queue: :default) do
        {:ok, _} ->
          %{status: :ok, message: "Background job processor is running"}
        _ ->
          %{status: :error, message: "Background job processor not responding"}
      end
    rescue
      _ -> %{status: :error, message: "Oban not available"}
    end
  end
  
  defp check_llm_services do
    services = %{
      openai: check_openai_service(),
      anthropic: check_anthropic_service()
    }
    
    all_ok = Enum.all?(services, fn {_, status} -> status == :ok end)
    
    %{
      status: if(all_ok, do: :ok, else: :degraded),
      message: "LLM services status",
      services: services
    }
  end
  
  defp check_openai_service do
    if Application.get_env(:swarm_ai, :llm)[:openai_api_key] do
      # Could make a lightweight API call to check service
      # For now, just check if configured
      :configured
    else
      :not_configured
    end
  end
  
  defp check_anthropic_service do
    if Application.get_env(:swarm_ai, :llm)[:anthropic_api_key] do
      :configured
    else
      :not_configured
    end
  end
  
  defp check_critical_genes do
    critical_genes = [
      SwarmAI.Genes.Core.AuditLogger,
      SwarmAI.Genes.DataValidator,
      SwarmAI.Genes.ComplianceChecker
    ]
    
    results = Enum.map(critical_genes, fn gene ->
      try do
        # Check if gene module is loaded and has spec/0
        if function_exported?(gene, :spec, 0) do
          spec = gene.spec()
          {gene, :ok, spec[:id]}
        else
          {gene, :error, "Missing spec/0 function"}
        end
      rescue
        _ -> {gene, :error, "Module not available"}
      end
    end)
    
    all_ok = Enum.all?(results, fn {_, status, _} -> status == :ok end)
    
    %{
      status: if(all_ok, do: :ok, else: :error),
      message: "Critical genes status",
      genes: Enum.map(results, fn {gene, status, info} ->
        %{
          gene: inspect(gene),
          status: status,
          info: info
        }
      end)
    }
  end
  
  defp calculate_overall_status(checks) do
    statuses = Enum.map(checks, fn {_, %{status: status}} -> status end)
    
    cond do
      Enum.any?(statuses, &(&1 in [:error, :critical])) -> :unhealthy
      Enum.any?(statuses, &(&1 == :warning)) -> :degraded
      true -> :healthy
    end
  end
  
  defp count_failed_checks(checks) do
    Enum.count(checks, fn {_, %{status: status}} -> 
      status in [:error, :critical]
    end)
  end
  
  defp get_uptime do
    {uptime, _} = :erlang.statistics(:wall_clock)
    div(uptime, 1000)  # Convert to seconds
  end
  
  defp collect_metrics do
    %{
      # System metrics
      memory_usage_bytes: :erlang.memory(:total),
      process_count: :erlang.system_info(:process_count),
      scheduler_count: :erlang.system_info(:schedulers_online),
      
      # Application metrics
      http_requests_total: get_telemetry_metric([:phoenix, :endpoint, :stop], :count),
      http_request_duration_ms: get_telemetry_metric([:phoenix, :endpoint, :stop], :duration),
      
      # Database metrics
      db_pool_size: get_db_pool_size(),
      db_pool_available: get_db_pool_available(),
      
      # Custom metrics
      gene_executions_total: get_telemetry_metric([:swarm_ai, :gene, :execution], :count),
      errors_total: get_telemetry_metric([:swarm_ai, :error], :count)
    }
  end
  
  defp format_prometheus_metrics(metrics) do
    Enum.map(metrics, fn {name, value} ->
      "swarm_ai_#{name} #{value}"
    end)
    |> Enum.join("\n")
  end
  
  defp get_telemetry_metric(_event, _measurement) do
    # This would integrate with your telemetry system
    # For now, return a placeholder
    0
  end
  
  defp get_db_pool_size do
    # Get configured pool size
    Application.get_env(:swarm_ai, SwarmAI.Repo)[:pool_size] || 10
  end
  
  defp get_db_pool_available do
    # This would check actual pool availability
    # Placeholder for now
    10
  end
end
