defmodule SwarmAI.Genes.Core.SystemMonitor do
  @moduledoc """
  SystemMonitor gene for comprehensive infrastructure monitoring and alerting.
  
  Provides system resource monitoring (CPU, memory, disk, network), service availability,
  performance metrics collection, alert generation, and capacity planning insights.
  
  ## Example Usage
  
      # Perform health check
      iex> SwarmAI.Genes.Core.SystemMonitor.health_check(%{
      ...>   services: ["database", "web_server", "cache"],
      ...>   ctx: %{}
      ...> })
      {:ok, %{overall_health: "healthy", service_status: [...], ctx: %{}}}
      
      # Monitor system resources
      iex> SwarmAI.Genes.Core.SystemMonitor.monitor_resources(%{
      ...>   metrics: [:cpu, :memory, :disk],
      ...>   ctx: %{}
      ...> })
      {:ok, %{resource_metrics: %{cpu: 25.5, memory: 60.2}, ctx: %{}}}
  """
  
  alias SwarmAI.Genes.AuditLogger

  def spec, do: %{
    id: "core/system_monitor@1.0.0",
    version: "1.0.0",
    inputs: [:services, :metrics, :thresholds, :nodes, :time_range, :alert_rules, :ctx],
    outputs: [:overall_health, :service_status, :resource_metrics, :alerts, :performance_data, :capacity_analysis, :ctx],
    smoke_example: %{services: ["web_server"], ctx: %{}}
  }

  # Health check operations
  def health_check(%{services: services, ctx: ctx}) 
    when is_list(services) and is_map(ctx) do
    
    AuditLogger.log(%{
      event: :health_check_started,
      data: %{services: services, timestamp: DateTime.utc_now()},
      path: "out/monitoring_logs/health_checks.log"
    })
    
    service_results = Enum.map(services, fn service ->
      simulate_service_health_check(service)
    end)
    
    healthy_services = Enum.count(service_results, fn result -> result.status == :healthy end)
    total_services = length(services)
    
    overall_health = determine_overall_health(healthy_services, total_services)
    
    result = %{
      overall_health: overall_health,
      service_status: service_results,
      healthy_services: healthy_services,
      total_services: total_services,
      health_score: if(total_services > 0, do: healthy_services / total_services, else: 1.0),
      checked_at: DateTime.utc_now(),
      ctx: Map.put(ctx, :health_check_completed, true)
    }
    
    AuditLogger.log(%{
      event: :health_check_completed,
      data: %{overall_health: overall_health, healthy_services: healthy_services, total_services: total_services},
      path: "out/monitoring_logs/health_checks.log"
    })
    
    {:ok, result}
  end
  
  def health_check(%{services: services}) when is_list(services) do
    health_check(%{services: services, ctx: %{}})
  end
  
  def health_check(%{ctx: ctx}) when is_map(ctx) do
    # Default services to monitor if none specified
    default_services = ["system", "memory", "disk", "network"]
    health_check(%{services: default_services, ctx: ctx})
  end
  
  def health_check(_), do: health_check(%{ctx: %{}})

  # Resource monitoring
  def monitor_resources(%{metrics: metrics, ctx: ctx}) 
    when is_list(metrics) and is_map(ctx) do
    
    thresholds = Map.get(ctx, :thresholds, %{})
    
    resource_data = Enum.reduce(metrics, %{}, fn metric, acc ->
      metric_value = simulate_resource_metric(metric)
      Map.put(acc, metric, metric_value)
    end)
    
    alerts = check_resource_thresholds(resource_data, thresholds)
    
    result = %{
      resource_metrics: resource_data,
      alerts: alerts,
      monitored_metrics: metrics,
      alert_count: length(alerts),
      collected_at: DateTime.utc_now(),
      ctx: Map.merge(ctx, %{resource_monitoring_completed: true, alert_count: length(alerts)})
    }
    
    {:ok, result}
  end
  
  def monitor_resources(%{metrics: metrics}) when is_list(metrics) do
    monitor_resources(%{metrics: metrics, ctx: %{}})
  end
  
  def monitor_resources(%{ctx: ctx}) when is_map(ctx) do
    # Default metrics to monitor
    default_metrics = [:cpu, :memory, :disk_usage, :network_io]
    monitor_resources(%{metrics: default_metrics, ctx: ctx})
  end
  
  def monitor_resources(_), do: monitor_resources(%{ctx: %{}})

  # Performance metrics collection
  def collect_metrics(%{time_range: time_range, ctx: ctx}) 
    when is_map(time_range) and is_map(ctx) do
    
    metrics_types = Map.get(ctx, :metrics_types, [:system, :application, :network])
    
    performance_data = Enum.reduce(metrics_types, %{}, fn metric_type, acc ->
      metrics = simulate_performance_metrics(metric_type, time_range)
      Map.put(acc, metric_type, metrics)
    end)
    
    summary_stats = calculate_summary_statistics(performance_data)
    
    result = %{
      performance_data: performance_data,
      summary_statistics: summary_stats,
      time_range: time_range,
      metrics_types: metrics_types,
      data_points: count_data_points(performance_data),
      collected_at: DateTime.utc_now(),
      ctx: Map.put(ctx, :metrics_collected, true)
    }
    
    {:ok, result}
  end
  
  def collect_metrics(%{time_range: time_range}) when is_map(time_range) do
    collect_metrics(%{time_range: time_range, ctx: %{}})
  end
  
  def collect_metrics(%{ctx: ctx}) when is_map(ctx) do
    # Default time range - last hour
    default_time_range = %{
      start_time: DateTime.add(DateTime.utc_now(), -3600, :second),
      end_time: DateTime.utc_now()
    }
    collect_metrics(%{time_range: default_time_range, ctx: ctx})
  end
  
  def collect_metrics(_), do: collect_metrics(%{ctx: %{}})

  # Alert checking
  def check_alerts(%{alert_rules: alert_rules, ctx: ctx}) 
    when is_list(alert_rules) and is_map(ctx) do
    
    current_metrics = simulate_current_system_metrics()
    
    triggered_alerts = Enum.reduce(alert_rules, [], fn rule, acc ->
      case evaluate_alert_rule(rule, current_metrics) do
        {:triggered, alert} -> [alert | acc]
        :not_triggered -> acc
      end
    end)
    
    alert_summary = %{
      total_rules: length(alert_rules),
      triggered_alerts: length(triggered_alerts),
      severity_breakdown: count_alerts_by_severity(triggered_alerts)
    }
    
    result = %{
      alerts: triggered_alerts,
      alert_summary: alert_summary,
      alert_rules: alert_rules,
      current_metrics: current_metrics,
      checked_at: DateTime.utc_now(),
      ctx: Map.merge(ctx, %{alerts_checked: true, active_alerts: length(triggered_alerts)})
    }
    
    {:ok, result}
  end
  
  def check_alerts(%{alert_rules: alert_rules}) when is_list(alert_rules) do
    check_alerts(%{alert_rules: alert_rules, ctx: %{}})
  end
  
  def check_alerts(%{ctx: ctx}) when is_map(ctx) do
    # Default alert rules
    default_rules = [
      %{name: "High CPU Usage", metric: :cpu_usage, threshold: 80, severity: :warning},
      %{name: "High Memory Usage", metric: :memory_usage, threshold: 85, severity: :critical},
      %{name: "Low Disk Space", metric: :disk_usage, threshold: 90, severity: :critical},
      %{name: "High Network Latency", metric: :network_latency, threshold: 500, severity: :warning}
    ]
    check_alerts(%{alert_rules: default_rules, ctx: ctx})
  end
  
  def check_alerts(_), do: check_alerts(%{ctx: %{}})

  # Capacity analysis
  def analyze_capacity(%{nodes: nodes, ctx: ctx}) 
    when is_list(nodes) and is_map(ctx) do
    
    time_range = Map.get(ctx, :analysis_time_range, %{days: 7})
    
    capacity_data = Enum.map(nodes, fn node ->
      simulate_node_capacity_analysis(node, time_range)
    end)
    
    cluster_capacity = calculate_cluster_capacity(capacity_data)
    recommendations = generate_capacity_recommendations(cluster_capacity)
    
    result = %{
      capacity_analysis: capacity_data,
      cluster_capacity: cluster_capacity,
      recommendations: recommendations,
      analyzed_nodes: nodes,
      analysis_period: time_range,
      analyzed_at: DateTime.utc_now(),
      ctx: Map.put(ctx, :capacity_analysis_completed, true)
    }
    
    {:ok, result}
  end
  
  def analyze_capacity(%{nodes: nodes}) when is_list(nodes) do
    analyze_capacity(%{nodes: nodes, ctx: %{}})
  end
  
  def analyze_capacity(%{ctx: ctx}) when is_map(ctx) do
    # Default to single local node
    default_nodes = ["local_node"]
    analyze_capacity(%{nodes: default_nodes, ctx: ctx})
  end
  
  def analyze_capacity(_), do: analyze_capacity(%{ctx: %{}})

  # Helper functions for simulation
  
  defp simulate_service_health_check(service) do
    # Simulate service health check
    is_healthy = :rand.uniform(10) > 1  # 90% healthy rate
    response_time = :rand.uniform(200) + 10
    
    %{
      service: service,
      status: if(is_healthy, do: :healthy, else: :unhealthy),
      response_time_ms: response_time,
      last_check: DateTime.utc_now(),
      details: %{
        uptime_seconds: :rand.uniform(86400) + 3600,
        memory_usage_mb: :rand.uniform(500) + 100,
        cpu_usage_percent: :rand.uniform(50) + 5
      }
    }
  end
  
  defp simulate_resource_metric(metric) do
    case metric do
      :cpu -> %{
        usage_percent: :rand.uniform(80) + 5.0,
        load_average: [:rand.uniform(4) + 0.5, :rand.uniform(4) + 0.5, :rand.uniform(4) + 0.5],
        core_count: 8
      }
      :memory -> %{
        usage_percent: :rand.uniform(70) + 10.0,
        used_gb: :rand.uniform(12) + 2.0,
        available_gb: :rand.uniform(8) + 4.0,
        total_gb: 16.0
      }
      :disk_usage -> %{
        usage_percent: :rand.uniform(60) + 20.0,
        used_gb: :rand.uniform(400) + 50.0,
        available_gb: :rand.uniform(200) + 100.0,
        total_gb: 500.0
      }
      :network_io -> %{
        bytes_in_per_sec: :rand.uniform(1_000_000) + 100_000,
        bytes_out_per_sec: :rand.uniform(800_000) + 80_000,
        packets_in_per_sec: :rand.uniform(1000) + 100,
        packets_out_per_sec: :rand.uniform(800) + 80
      }
      _ -> %{
        value: :rand.uniform(100),
        unit: "percent",
        timestamp: DateTime.utc_now()
      }
    end
  end
  
  defp check_resource_thresholds(resource_data, thresholds) do
    Enum.reduce(resource_data, [], fn {metric, data}, alerts ->
      threshold = Map.get(thresholds, metric)
      
      if threshold && is_map(data) && Map.has_key?(data, :usage_percent) do
        if data.usage_percent > threshold do
          alert = %{
            metric: metric,
            current_value: data.usage_percent,
            threshold: threshold,
            severity: determine_alert_severity(data.usage_percent, threshold),
            triggered_at: DateTime.utc_now()
          }
          [alert | alerts]
        else
          alerts
        end
      else
        alerts
      end
    end)
  end
  
  defp determine_overall_health(healthy_services, total_services) do
    if total_services == 0 do
      :unknown
    else
      health_ratio = healthy_services / total_services
      cond do
        health_ratio == 1.0 -> :healthy
        health_ratio >= 0.8 -> :degraded
        health_ratio >= 0.5 -> :unhealthy
        true -> :critical
      end
    end
  end
  
  defp simulate_performance_metrics(metric_type, time_range) do
    # Generate time series data
    start_time = time_range.start_time
    end_time = time_range.end_time
    interval_minutes = 5
    
    time_points = generate_time_series(start_time, end_time, interval_minutes)
    
    Enum.map(time_points, fn timestamp ->
      %{
        timestamp: timestamp,
        value: simulate_metric_value(metric_type),
        metric_type: metric_type
      }
    end)
  end
  
  defp generate_time_series(start_time, end_time, interval_minutes) do
    interval_seconds = interval_minutes * 60
    total_seconds = DateTime.diff(end_time, start_time)
    point_count = div(total_seconds, interval_seconds)
    
    Enum.map(0..point_count, fn i ->
      DateTime.add(start_time, i * interval_seconds, :second)
    end)
  end
  
  defp simulate_metric_value(metric_type) do
    case metric_type do
      :system -> :rand.uniform(80) + 10.0
      :application -> :rand.uniform(60) + 20.0
      :network -> :rand.uniform(100) + 50.0
      _ -> :rand.uniform(100)
    end
  end
  
  defp calculate_summary_statistics(performance_data) do
    all_values = Enum.flat_map(performance_data, fn {_type, metrics} ->
      Enum.map(metrics, & &1.value)
    end)
    
    if length(all_values) > 0 do
      sorted_values = Enum.sort(all_values)
      count = length(all_values)
      
      %{
        count: count,
        min: Enum.min(sorted_values),
        max: Enum.max(sorted_values),
        mean: Enum.sum(sorted_values) / count,
        median: Enum.at(sorted_values, div(count, 2)),
        p95: Enum.at(sorted_values, round(count * 0.95)),
        p99: Enum.at(sorted_values, round(count * 0.99))
      }
    else
      %{count: 0, min: 0, max: 0, mean: 0, median: 0, p95: 0, p99: 0}
    end
  end
  
  defp count_data_points(performance_data) do
    Enum.reduce(performance_data, 0, fn {_type, metrics}, acc ->
      acc + length(metrics)
    end)
  end
  
  defp simulate_current_system_metrics do
    %{
      cpu_usage: :rand.uniform(80) + 10.0,
      memory_usage: :rand.uniform(70) + 15.0,
      disk_usage: :rand.uniform(60) + 30.0,
      network_latency: :rand.uniform(200) + 50.0,
      load_average: :rand.uniform(4) + 1.0
    }
  end
  
  defp evaluate_alert_rule(rule, current_metrics) do
    metric_value = Map.get(current_metrics, rule.metric, 0)
    
    if metric_value > rule.threshold do
      alert = %{
        rule_name: rule.name,
        metric: rule.metric,
        current_value: metric_value,
        threshold: rule.threshold,
        severity: rule.severity,
        triggered_at: DateTime.utc_now(),
        description: "#{rule.name}: #{metric_value} > #{rule.threshold}"
      }
      {:triggered, alert}
    else
      :not_triggered
    end
  end
  
  defp count_alerts_by_severity(alerts) do
    Enum.reduce(alerts, %{critical: 0, warning: 0, info: 0}, fn alert, acc ->
      severity = alert.severity
      Map.update(acc, severity, 1, &(&1 + 1))
    end)
  end
  
  defp simulate_node_capacity_analysis(node, time_range) do
    %{
      node: node,
      current_capacity: %{
        cpu_utilization: :rand.uniform(70) + 15.0,
        memory_utilization: :rand.uniform(65) + 20.0,
        disk_utilization: :rand.uniform(50) + 25.0,
        network_utilization: :rand.uniform(40) + 10.0
      },
      projected_capacity: %{
        cpu_trend: (:rand.uniform(10) - 5) / 10.0,  # -0.5 to 0.5% per day
        memory_trend: (:rand.uniform(8) - 2) / 10.0,
        disk_trend: (:rand.uniform(6) + 2) / 10.0,  # 0.2 to 0.8% per day
        estimated_days_until_full: :rand.uniform(180) + 30
      },
      recommendations: generate_node_recommendations()
    }
  end
  
  defp calculate_cluster_capacity(capacity_data) do
    node_count = length(capacity_data)
    
    if node_count > 0 do
      avg_cpu = Enum.sum(Enum.map(capacity_data, & &1.current_capacity.cpu_utilization)) / node_count
      avg_memory = Enum.sum(Enum.map(capacity_data, & &1.current_capacity.memory_utilization)) / node_count
      avg_disk = Enum.sum(Enum.map(capacity_data, & &1.current_capacity.disk_utilization)) / node_count
      
      %{
        total_nodes: node_count,
        average_utilization: %{
          cpu: avg_cpu,
          memory: avg_memory,
          disk: avg_disk
        },
        cluster_health_score: calculate_cluster_health_score(avg_cpu, avg_memory, avg_disk)
      }
    else
      %{total_nodes: 0, average_utilization: %{}, cluster_health_score: 0}
    end
  end
  
  defp generate_capacity_recommendations(cluster_capacity) do
    recommendations = []
    
    recommendations = if cluster_capacity.average_utilization.cpu > 70 do
      ["Consider adding CPU capacity or optimizing CPU-intensive processes" | recommendations]
    else
      recommendations
    end
    
    recommendations = if cluster_capacity.average_utilization.memory > 80 do
      ["Memory usage is high - consider adding RAM or optimizing memory usage" | recommendations]
    else
      recommendations
    end
    
    recommendations = if cluster_capacity.average_utilization.disk > 85 do
      ["Disk usage is critical - add storage capacity immediately" | recommendations]
    else
      recommendations
    end
    
    if length(recommendations) == 0 do
      ["System capacity looks healthy - continue monitoring"]
    else
      recommendations
    end
  end
  
  defp generate_node_recommendations do
    recommendations = [
      "Monitor CPU usage trends",
      "Consider memory optimization",
      "Plan for storage expansion",
      "Optimize network configuration"
    ]
    
    Enum.take_random(recommendations, :rand.uniform(3) + 1)
  end
  
  defp calculate_cluster_health_score(cpu, memory, disk) do
    # Simple health score calculation (0-100)
    cpu_score = max(0, 100 - cpu)
    memory_score = max(0, 100 - memory)
    disk_score = max(0, 100 - disk)
    
    (cpu_score + memory_score + disk_score) / 3
  end
  
  defp determine_alert_severity(current_value, threshold) do
    if current_value > threshold * 1.5 do
      :critical
    else
      :warning
    end
  end
end