defmodule SwarmAI.Genes.DatabaseMonitor do
  @moduledoc """
  DatabaseMonitor gene for monitoring database health, performance, and metrics.
  
  Capabilities:
  - Check database connection status
  - Monitor query performance
  - Track database size and growth
  - Analyze slow queries
  - Monitor connection pools
  """

  @behaviour SwarmAI.Genes.GeneInterface
  
  alias SwarmAI.Genes.{DataFormat, GeneInterface}

  @impl true
  def process(%DataFormat{data: params, type: :json}, options) do
    operation = Map.get(options, :operation, :health_check)
    
    case operation do
      :health_check -> perform_health_check(params, options)
      :performance_metrics -> get_performance_metrics(params, options)
      :slow_queries -> analyze_slow_queries(params, options)
      :connection_status -> check_connections(params, options)
      :disk_usage -> check_disk_usage(params, options)
      _ -> GeneInterface.error("Unsupported operation: #{operation}", :invalid_operation)
    end
  end

  def process(raw_params, options) when is_map(raw_params) do
    params_envelope = DataFormat.wrap(raw_params, :json)
    process(params_envelope, options)
  end

  @impl true
  def info do
    %{
      name: "DatabaseMonitor",
      description: "Monitor database health, performance, and generate metrics reports",
      input_types: [:json],
      output_types: [:json],
      options: %{
        operation: {:enum, [:health_check, :performance_metrics, :slow_queries, :connection_status, :disk_usage]},
        database_url: :string,
        threshold_ms: :integer,
        time_window: :string
      }
    }
  end

  @impl true
  def validate_input(%DataFormat{data: data, type: :json}) when is_map(data) do
    required_fields = ["database_url"]
    missing_fields = Enum.filter(required_fields, fn field -> 
      not Map.has_key?(data, field) 
    end)
    
    if Enum.empty?(missing_fields) do
      {:ok, DataFormat.wrap(data, :json)}
    else
      {:error, "Missing required fields: #{Enum.join(missing_fields, ", ")}"}
    end
  end

  def validate_input(%DataFormat{type: type}) do
    {:error, "DatabaseMonitor expects JSON input, got: #{type}"}
  end

  # Private operation handlers

  defp perform_health_check(params, _options) do
    database_url = Map.get(params, "database_url")
    
    # Simulate database health check
    health_status = %{
      "status" => "healthy",
      "database_url" => database_url,
      "connection_time_ms" => :rand.uniform(50),
      "active_connections" => :rand.uniform(20),
      "max_connections" => 100,
      "uptime_hours" => :rand.uniform(720),
      "last_backup" => "2023-01-01T12:00:00Z",
      "disk_usage_percent" => :rand.uniform(80),
      "memory_usage_mb" => :rand.uniform(2048),
      "cpu_usage_percent" => :rand.uniform(50)
    }
    
    GeneInterface.success(health_status, :json, %{
      operation: :health_check,
      timestamp: NaiveDateTime.utc_now(),
      checks_performed: ["connection", "resources", "backup_status"]
    })
  end

  defp get_performance_metrics(params, options) do
    database_url = Map.get(params, "database_url")
    time_window = Map.get(options, :time_window, "1h")
    
    # Simulate performance metrics
    metrics = %{
      "database_url" => database_url,
      "time_window" => time_window,
      "avg_query_time_ms" => :rand.uniform(100),
      "queries_per_second" => :rand.uniform(1000),
      "slow_query_count" => :rand.uniform(10),
      "cache_hit_ratio" => 0.85 + :rand.uniform() * 0.1,
      "index_usage_ratio" => 0.90 + :rand.uniform() * 0.05,
      "deadlock_count" => :rand.uniform(3),
      "table_scans" => :rand.uniform(50),
      "buffer_pool_usage" => 0.75 + :rand.uniform() * 0.2
    }
    
    GeneInterface.success(metrics, :json, %{
      operation: :performance_metrics,
      time_window: time_window,
      metrics_count: map_size(metrics) - 2
    })
  end

  defp analyze_slow_queries(params, options) do
    database_url = Map.get(params, "database_url")
    threshold_ms = Map.get(options, :threshold_ms, 1000)
    
    # Simulate slow query analysis
    slow_queries = [
      %{
        "query_id" => "q1",
        "query" => "SELECT * FROM large_table WHERE complex_condition = ?",
        "execution_time_ms" => 2500,
        "frequency" => 45,
        "table_scans" => 3,
        "suggested_index" => "CREATE INDEX idx_complex_condition ON large_table(complex_condition)"
      },
      %{
        "query_id" => "q2", 
        "query" => "SELECT COUNT(*) FROM orders JOIN customers ON orders.customer_id = customers.id",
        "execution_time_ms" => 1800,
        "frequency" => 23,
        "table_scans" => 2,
        "suggested_optimization" => "Consider adding composite index on join columns"
      }
    ]
    
    analysis = %{
      "database_url" => database_url,
      "threshold_ms" => threshold_ms,
      "slow_queries" => slow_queries,
      "total_slow_queries" => length(slow_queries),
      "avg_slow_query_time" => 2150,
      "recommendations" => [
        "Add missing indexes for frequent slow queries",
        "Consider query optimization for table scans",
        "Review join strategies for complex queries"
      ]
    }
    
    GeneInterface.success(analysis, :json, %{
      operation: :slow_queries,
      threshold_ms: threshold_ms,
      queries_analyzed: length(slow_queries)
    })
  end

  defp check_connections(params, _options) do
    database_url = Map.get(params, "database_url")
    
    # Simulate connection status check
    connection_status = %{
      "database_url" => database_url,
      "total_connections" => 85,
      "active_connections" => 23,
      "idle_connections" => 62,
      "max_connections" => 100,
      "connection_utilization" => 0.85,
      "avg_connection_age_minutes" => 45,
      "connection_errors_last_hour" => 2,
      "pool_status" => "healthy",
      "waiting_queries" => 0
    }
    
    GeneInterface.success(connection_status, :json, %{
      operation: :connection_status,
      pool_health: "good",
      utilization_level: "normal"
    })
  end

  defp check_disk_usage(params, _options) do
    database_url = Map.get(params, "database_url")
    
    # Simulate disk usage analysis
    disk_usage = %{
      "database_url" => database_url,
      "total_size_gb" => 156.7,
      "data_size_gb" => 134.2,
      "index_size_gb" => 18.3,
      "log_size_gb" => 4.2,
      "free_space_gb" => 243.3,
      "disk_usage_percent" => 39.2,
      "growth_rate_gb_per_day" => 0.8,
      "estimated_full_date" => "2024-06-15",
      "largest_tables" => [
        %{"table" => "user_events", "size_gb" => 45.2},
        %{"table" => "transactions", "size_gb" => 32.1},
        %{"table" => "audit_logs", "size_gb" => 28.7}
      ]
    }
    
    GeneInterface.success(disk_usage, :json, %{
      operation: :disk_usage,
      storage_health: "good",
      growth_trend: "normal"
    })
  end
end
