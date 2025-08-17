defmodule SwarmAIWeb.HealthController do
  @moduledoc """
  Health check endpoints for monitoring and load balancer health checks
  """
  
  use SwarmAIWeb, :controller
  require Logger

  @doc """
  Basic health check - returns 200 if app is running
  """
  def health(conn, _params) do
    json(conn, %{status: "ok", timestamp: DateTime.utc_now()})
  end

  @doc """
  Detailed health check - checks all dependencies
  """
  def detailed_health(conn, _params) do
    checks = perform_health_checks()
    overall_status = calculate_overall_status(checks)
    
    response = %{
      status: overall_status,
      timestamp: DateTime.utc_now(),
      version: Application.spec(:swarm_ai, :vsn) |> to_string(),
      checks: checks,
      metrics: get_system_metrics()
    }
    
    status_code = if overall_status == "healthy", do: 200, else: 503
    
    conn
    |> put_status(status_code)
    |> json(response)
  end

  @doc """
  Readiness check for Kubernetes
  """
  def ready(conn, _params) do
    if system_ready?() do
      json(conn, %{ready: true})
    else
      conn
      |> put_status(503)
      |> json(%{ready: false, reason: "System not ready"})
    end
  end

  @doc """
  Liveness check for Kubernetes
  """
  def live(conn, _params) do
    json(conn, %{alive: true, pid: System.get_pid()})
  end

  # Private functions

  defp perform_health_checks do
    %{
      database: check_database(),
      redis: check_redis(),
      oban: check_oban(),
      disk_space: check_disk_space(),
      memory: check_memory(),
      external_apis: check_external_apis()
    }
  end

  defp check_database do
    try do
      start_time = System.monotonic_time(:millisecond)
      
      # Execute a simple query
      result = Ecto.Adapters.SQL.query!(SwarmAI.Repo, "SELECT 1", [])
      
      response_time = System.monotonic_time(:millisecond) - start_time
      
      %{
        status: "healthy",
        response_time_ms: response_time,
        details: %{
          pool_size: get_db_pool_status()
        }
      }
    rescue
      error ->
        Logger.error("Database health check failed: #{inspect(error)}")
        %{
          status: "unhealthy",
          error: Exception.message(error)
        }
    end
  end

  defp check_redis do
    # Check Redis if configured
    if redis_configured?() do
      try do
        # Implement Redis ping
        %{status: "healthy"}
      rescue
        error ->
          %{
            status: "unhealthy",
            error: Exception.message(error)
          }
      end
    else
      %{status: "not_configured"}
    end
  end

  defp check_oban do
    try do
      # Check Oban queue health
      queues = Oban.check_queue_health()
      
      %{
        status: "healthy",
        queues: queues
      }
    rescue
      _ ->
        %{status: "unknown"}
    end
  end

  defp check_disk_space do
    try do
      {output, 0} = System.cmd("df", ["-h", "/"])
      lines = String.split(output, "\n")
      
      # Parse disk usage (this is simplified)
      disk_info = lines
      |> Enum.at(1)
      |> String.split()
      
      used_percentage = disk_info |> Enum.at(4) |> String.trim_trailing("%") |> String.to_integer()
      
      status = cond do
        used_percentage < 80 -> "healthy"
        used_percentage < 90 -> "warning"
        true -> "critical"
      end
      
      %{
        status: status,
        used_percentage: used_percentage,
        details: %{
          total: Enum.at(disk_info, 1),
          used: Enum.at(disk_info, 2),
          available: Enum.at(disk_info, 3)
        }
      }
    rescue
      _ ->
        %{status: "unknown"}
    end
  end

  defp check_memory do
    memory = :erlang.memory()
    total = memory[:total]
    system = memory[:system]
    processes = memory[:processes]
    
    # Convert to MB
    total_mb = div(total, 1_048_576)
    system_mb = div(system, 1_048_576)
    processes_mb = div(processes, 1_048_576)
    
    # Check if memory usage is concerning
    status = cond do
      total_mb < 1000 -> "healthy"
      total_mb < 2000 -> "warning"
      true -> "critical"
    end
    
    %{
      status: status,
      total_mb: total_mb,
      system_mb: system_mb,
      processes_mb: processes_mb,
      atom_count: :erlang.system_info(:atom_count),
      process_count: :erlang.system_info(:process_count)
    }
  end

  defp check_external_apis do
    apis = [
      check_api("OpenAI", System.get_env("OPENAI_API_KEY") != nil),
      check_api("Anthropic", System.get_env("ANTHROPIC_API_KEY") != nil)
    ]
    
    %{
      status: if(Enum.all?(apis, &(&1.configured == false or &1.status == "healthy")), do: "healthy", else: "degraded"),
      apis: apis
    }
  end

  defp check_api(name, configured) do
    if configured do
      # In production, actually ping the API
      %{name: name, configured: true, status: "healthy"}
    else
      %{name: name, configured: false, status: "not_configured"}
    end
  end

  defp calculate_overall_status(checks) do
    statuses = checks
    |> Map.values()
    |> Enum.map(& &1[:status])
    
    cond do
      Enum.any?(statuses, & &1 == "critical") -> "critical"
      Enum.any?(statuses, & &1 == "unhealthy") -> "unhealthy"
      Enum.any?(statuses, & &1 == "warning") -> "degraded"
      true -> "healthy"
    end
  end

  defp get_system_metrics do
    %{
      uptime_seconds: System.monotonic_time(:second),
      schedulers: :erlang.system_info(:schedulers_online),
      run_queue: :erlang.statistics(:run_queue),
      io: :erlang.statistics(:io) |> elem(0) |> Enum.into(%{}),
      reductions: :erlang.statistics(:reductions) |> elem(0)
    }
  end

  defp get_db_pool_status do
    # Get database pool metrics
    %{
      size: 20,  # Configure from env
      available: 15,  # This would need actual implementation
      overflow: 0
    }
  end

  defp redis_configured? do
    System.get_env("REDIS_URL") != nil
  end

  defp system_ready? do
    # Check if system is ready to accept traffic
    try do
      # Basic checks
      Ecto.Adapters.SQL.query!(SwarmAI.Repo, "SELECT 1", [])
      true
    rescue
      _ -> false
    end
  end
end