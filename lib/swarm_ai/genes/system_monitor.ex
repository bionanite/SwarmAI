defmodule SwarmAI.Genes.SystemMonitor do
  @moduledoc """
  SystemMonitor gene for comprehensive infrastructure monitoring and alerting.
  
  Capabilities:
  - System resource monitoring (CPU, memory, disk, network)
  - Service availability monitoring
  - Performance metrics collection
  - Alert generation and management
  - Health check orchestration
  - Capacity planning insights
  - Trend analysis and forecasting
  - Multi-node cluster monitoring
  """

  @behaviour SwarmAI.Genes.GeneInterface
  
  alias SwarmAI.Genes.{DataFormat, GeneInterface}

  @impl true
  def process(%DataFormat{data: params, type: :json}, options) do
    operation = Map.get(options, :operation, :health_check)
    
    case operation do
      :health_check -> perform_health_check(params, options)
      :resource_monitor -> monitor_resources(params, options)
      :service_monitor -> monitor_services(params, options)
      :alert_check -> check_alerts(params, options)
      :performance_metrics -> collect_performance_metrics(params, options)
      :capacity_analysis -> analyze_capacity(params, options)
      :trend_analysis -> analyze_trends(params, options)
      :cluster_status -> check_cluster_status(params, options)
      :custom_metrics -> collect_custom_metrics(params, options)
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
      name: "SystemMonitor",
      description: "Comprehensive infrastructure monitoring with alerting and analytics",
      input_types: [:json],
      output_types: [:json],
      options: %{
        operation: {:enum, [:health_check, :resource_monitor, :service_monitor, :alert_check, :performance_metrics, :capacity_analysis, :trend_analysis, :cluster_status, :custom_metrics]},
        monitoring_interval: :integer,
        alert_thresholds: :map,
        include_historical: :boolean,
        time_range: :string
      }
    }
  end

  @impl true
  def validate_input(%DataFormat{data: data, type: :json}) when is_map(data) do
    # SystemMonitor can work with minimal input, system info is gathered automatically
    {:ok, DataFormat.wrap(data, :json)}
  end

  def validate_input(%DataFormat{type: type}) do
    {:error, "SystemMonitor expects JSON input, got: #{type}"}
  end

  # Private operation handlers

  defp perform_health_check(params, options) do
    include_historical = Map.get(options, :include_historical, false)
    
    # Simulate comprehensive health check
    health_data = %{
      "overall_status" => determine_overall_health(),
      "system_info" => get_system_info(),
      "resource_status" => get_resource_status(),
      "service_status" => get_service_status(),
      "network_status" => get_network_status(),
      "storage_status" => get_storage_status(),
      "security_status" => get_security_status(),
      "performance_score" => calculate_performance_score(),
      "uptime_hours" => :rand.uniform(720),
      "last_reboot" => "2023-11-15T14:30:00Z",
      "health_trends" => (if include_historical, do: get_health_trends(), else: nil),
      "recommendations" => generate_health_recommendations(),
      "checked_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(health_data, :json, %{
      operation: :health_check,
      overall_status: health_data["overall_status"],
      performance_score: health_data["performance_score"]
    })
  end

  defp monitor_resources(params, options) do
    monitoring_interval = Map.get(options, :monitoring_interval, 60)
    time_range = Map.get(options, :time_range, "1h")
    
    # Simulate resource monitoring
    resource_data = %{
      "monitoring_interval_seconds" => monitoring_interval,
      "time_range" => time_range,
      "cpu" => %{
        "usage_percent" => 25 + :rand.uniform(50),
        "load_average" => [0.45, 0.52, 0.48],
        "cores" => 8,
        "temperature_celsius" => 45 + :rand.uniform(20),
        "frequency_mhz" => 2400 + :rand.uniform(800),
        "processes" => 180 + :rand.uniform(50)
      },
      "memory" => %{
        "total_gb" => 32.0,
        "used_gb" => 12.5 + :rand.uniform() * 8,
        "free_gb" => 19.5 - :rand.uniform() * 8,
        "cached_gb" => 6.2 + :rand.uniform() * 2,
        "swap_total_gb" => 16.0,
        "swap_used_gb" => :rand.uniform() * 2,
        "usage_percent" => 39 + :rand.uniform(30)
      },
      "disk" => %{
        "total_gb" => 1000.0,
        "used_gb" => 350.0 + :rand.uniform(200),
        "free_gb" => 650.0 - :rand.uniform(200),
        "usage_percent" => 35 + :rand.uniform(20),
        "read_iops" => 100 + :rand.uniform(300),
        "write_iops" => 80 + :rand.uniform(200),
        "read_mbps" => 50 + :rand.uniform(100),
        "write_mbps" => 40 + :rand.uniform(80),
        "queue_depth" => :rand.uniform(10)
      },
      "network" => %{
        "interfaces" => [
          %{
            "name" => "eth0",
            "status" => "up",
            "speed_mbps" => 1000,
            "bytes_in_per_sec" => 1024 * (100 + :rand.uniform(500)),
            "bytes_out_per_sec" => 1024 * (80 + :rand.uniform(300)),
            "packets_in_per_sec" => 200 + :rand.uniform(800),
            "packets_out_per_sec" => 150 + :rand.uniform(600),
            "errors_per_sec" => :rand.uniform(5),
            "drops_per_sec" => :rand.uniform(3),
            "utilization_percent" => 5 + :rand.uniform(20)
          }
        ],
        "connections" => %{
          "established" => 50 + :rand.uniform(200),
          "time_wait" => 10 + :rand.uniform(50),
          "listen" => 5 + :rand.uniform(15)
        }
      },
      "monitored_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(resource_data, :json, %{
      operation: :resource_monitor,
      cpu_usage: resource_data["cpu"]["usage_percent"],
      memory_usage: resource_data["memory"]["usage_percent"]
    })
  end

  defp monitor_services(params, options) do
    services_to_monitor = Map.get(params, "services", get_default_services())
    
    # Simulate service monitoring
    service_results = Enum.map(services_to_monitor, fn service ->
      status = if :rand.uniform() > 0.05, do: "running", else: get_random_error_status()
      
      %{
        "name" => service,
        "status" => status,
        "health" => (if status == "running", do: "healthy", else: "unhealthy"),
        "pid" => (if status == "running", do: 1000 + :rand.uniform(30000), else: nil),
        "uptime_seconds" => (if status == "running", do: :rand.uniform(86400 * 30), else: 0),
        "memory_mb" => (if status == "running", do: 50 + :rand.uniform(1000), else: 0),
        "cpu_percent" => (if status == "running", do: :rand.uniform(25), else: 0),
        "port" => get_service_port(service),
        "response_time_ms" => (if status == "running", do: 1 + :rand.uniform(100), else: nil),
        "last_restart" => (if status == "running", do: generate_recent_timestamp(), else: nil),
        "error_count_24h" => :rand.uniform(10),
        "dependencies" => get_service_dependencies(service),
        "monitored_at" => NaiveDateTime.utc_now()
      }
    end)
    
    healthy_count = Enum.count(service_results, & &1["status"] == "running")
    total_count = length(service_results)
    
    result = %{
      "services" => service_results,
      "summary" => %{
        "total_services" => total_count,
        "healthy_services" => healthy_count,
        "unhealthy_services" => total_count - healthy_count,
        "overall_health" => (if healthy_count == total_count, do: "healthy", else: "degraded"),
        "availability_percent" => (healthy_count / total_count) * 100
      },
      "monitored_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(result, :json, %{
      operation: :service_monitor,
      services_monitored: total_count,
      healthy_services: healthy_count
    })
  end

  defp check_alerts(params, options) do
    alert_thresholds = Map.get(options, :alert_thresholds, get_default_thresholds())
    
    # Simulate alert checking
    current_metrics = get_current_metrics()
    alerts = generate_alerts_from_metrics(current_metrics, alert_thresholds)
    
    alert_summary = %{
      "total_alerts" => length(alerts),
      "critical_alerts" => Enum.count(alerts, & &1["severity"] == "critical"),
      "warning_alerts" => Enum.count(alerts, & &1["severity"] == "warning"),
      "info_alerts" => Enum.count(alerts, & &1["severity"] == "info")
    }
    
    result = %{
      "alerts" => alerts,
      "alert_summary" => alert_summary,
      "current_metrics" => current_metrics,
      "thresholds" => alert_thresholds,
      "system_status" => determine_system_status_from_alerts(alerts),
      "checked_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(result, :json, %{
      operation: :alert_check,
      total_alerts: length(alerts),
      critical_alerts: alert_summary["critical_alerts"]
    })
  end

  defp collect_performance_metrics(params, options) do
    time_range = Map.get(options, :time_range, "1h")
    
    # Simulate performance metrics collection
    metrics = %{
      "time_range" => time_range,
      "system_performance" => %{
        "cpu_efficiency" => 85 + :rand.uniform(10),
        "memory_efficiency" => 80 + :rand.uniform(15),
        "disk_efficiency" => 90 + :rand.uniform(8),
        "network_efficiency" => 88 + :rand.uniform(10),
        "overall_efficiency" => 86 + :rand.uniform(12)
      },
      "application_performance" => %{
        "response_time_p50_ms" => 50 + :rand.uniform(100),
        "response_time_p95_ms" => 200 + :rand.uniform(300),
        "response_time_p99_ms" => 500 + :rand.uniform(500),
        "throughput_rps" => 100 + :rand.uniform(500),
        "error_rate_percent" => :rand.uniform() * 2,
        "availability_percent" => 99.5 + :rand.uniform() * 0.5
      },
      "database_performance" => %{
        "query_time_avg_ms" => 10 + :rand.uniform(50),
        "connection_pool_usage" => 30 + :rand.uniform(40),
        "cache_hit_ratio" => 0.85 + :rand.uniform() * 0.1,
        "slow_queries_count" => :rand.uniform(20),
        "deadlocks_count" => :rand.uniform(5)
      },
      "infrastructure_performance" => %{
        "load_balancer_efficiency" => 92 + :rand.uniform(6),
        "cdn_hit_ratio" => 0.75 + :rand.uniform() * 0.2,
        "ssl_handshake_time_ms" => 10 + :rand.uniform(20),
        "dns_resolution_time_ms" => 5 + :rand.uniform(15)
      },
      "collected_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(metrics, :json, %{
      operation: :performance_metrics,
      overall_efficiency: metrics["system_performance"]["overall_efficiency"],
      time_range: time_range
    })
  end

  defp analyze_capacity(params, options) do
    time_range = Map.get(options, :time_range, "30d")
    
    # Simulate capacity analysis
    capacity_analysis = %{
      "time_range" => time_range,
      "current_capacity" => %{
        "cpu_capacity_percent" => 65 + :rand.uniform(20),
        "memory_capacity_percent" => 70 + :rand.uniform(15),
        "disk_capacity_percent" => 45 + :rand.uniform(25),
        "network_capacity_percent" => 30 + :rand.uniform(20)
      },
      "growth_trends" => %{
        "cpu_growth_percent_per_month" => 2 + :rand.uniform() * 3,
        "memory_growth_percent_per_month" => 1.5 + :rand.uniform() * 2,
        "disk_growth_percent_per_month" => 5 + :rand.uniform() * 5,
        "network_growth_percent_per_month" => 3 + :rand.uniform() * 4
      },
      "forecasts" => %{
        "cpu_exhaustion_date" => generate_future_date(180 + :rand.uniform(365)),
        "memory_exhaustion_date" => generate_future_date(120 + :rand.uniform(300)),
        "disk_exhaustion_date" => generate_future_date(60 + :rand.uniform(180)),
        "network_exhaustion_date" => generate_future_date(200 + :rand.uniform(400))
      },
      "recommendations" => [
        "Consider upgrading CPU resources within 6 months",
        "Monitor disk usage closely - may need expansion soon",
        "Network capacity is adequate for current growth",
        "Memory usage is stable but trending upward"
      ],
      "cost_projections" => %{
        "current_monthly_cost" => 1500 + :rand.uniform(1000),
        "projected_6_month_cost" => 1800 + :rand.uniform(1200),
        "projected_12_month_cost" => 2200 + :rand.uniform(1500)
      },
      "analyzed_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(capacity_analysis, :json, %{
      operation: :capacity_analysis,
      cpu_capacity: capacity_analysis["current_capacity"]["cpu_capacity_percent"],
      time_range: time_range
    })
  end

  defp analyze_trends(params, options) do
    time_range = Map.get(options, :time_range, "7d")
    
    # Simulate trend analysis
    trend_analysis = %{
      "time_range" => time_range,
      "performance_trends" => %{
        "response_time_trend" => generate_trend_data("response_time"),
        "throughput_trend" => generate_trend_data("throughput"),
        "error_rate_trend" => generate_trend_data("error_rate"),
        "availability_trend" => generate_trend_data("availability")
      },
      "resource_trends" => %{
        "cpu_usage_trend" => generate_trend_data("cpu"),
        "memory_usage_trend" => generate_trend_data("memory"),
        "disk_usage_trend" => generate_trend_data("disk"),
        "network_usage_trend" => generate_trend_data("network")
      },
      "anomalies_detected" => [
        %{
          "type" => "cpu_spike",
          "timestamp" => generate_recent_timestamp(),
          "severity" => "warning",
          "description" => "CPU usage spiked to 95% for 10 minutes"
        },
        %{
          "type" => "memory_leak",
          "timestamp" => generate_recent_timestamp(),
          "severity" => "info",
          "description" => "Gradual memory increase detected in service X"
        }
      ],
      "insights" => [
        "System performance is stable with minor fluctuations",
        "CPU usage shows weekly patterns correlating with business hours",
        "Memory usage has increased 5% over the past week",
        "Network traffic peaks align with expected user activity"
      ],
      "analyzed_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(trend_analysis, :json, %{
      operation: :trend_analysis,
      anomalies_detected: length(trend_analysis["anomalies_detected"]),
      time_range: time_range
    })
  end

  defp check_cluster_status(params, options) do
    cluster_nodes = Map.get(params, "nodes", get_default_cluster_nodes())
    
    # Simulate cluster monitoring
    node_statuses = Enum.map(cluster_nodes, fn node ->
      status = if :rand.uniform() > 0.1, do: "healthy", else: "unhealthy"
      
      %{
        "node_id" => node,
        "status" => status,
        "role" => get_node_role(node),
        "cpu_usage" => 20 + :rand.uniform(60),
        "memory_usage" => 30 + :rand.uniform(50),
        "disk_usage" => 25 + :rand.uniform(40),
        "network_latency_ms" => 1 + :rand.uniform(10),
        "uptime_hours" => :rand.uniform(720),
        "services_running" => 5 + :rand.uniform(10),
        "last_heartbeat" => NaiveDateTime.utc_now(),
        "version" => "1.0.#{:rand.uniform(10)}"
      }
    end)
    
    healthy_nodes = Enum.count(node_statuses, & &1["status"] == "healthy")
    total_nodes = length(node_statuses)
    
    cluster_health = %{
      "cluster_id" => "swarm-cluster-01",
      "total_nodes" => total_nodes,
      "healthy_nodes" => healthy_nodes,
      "unhealthy_nodes" => total_nodes - healthy_nodes,
      "cluster_status" => (if healthy_nodes == total_nodes, do: "healthy", else: "degraded"),
      "consensus_status" => "active",
      "leader_node" => Enum.random(cluster_nodes),
      "data_replication" => %{
        "replication_factor" => 3,
        "in_sync_replicas" => 3,
        "under_replicated_partitions" => :rand.uniform(5)
      },
      "load_distribution" => %{
        "balanced" => :rand.uniform() > 0.2,
        "max_load_difference" => 5 + :rand.uniform(15)
      }
    }
    
    result = %{
      "cluster_health" => cluster_health,
      "node_statuses" => node_statuses,
      "checked_at" => NaiveDateTime.utc_now()
    }
    
    GeneInterface.success(result, :json, %{
      operation: :cluster_status,
      total_nodes: total_nodes,
      healthy_nodes: healthy_nodes
    })
  end

  defp collect_custom_metrics(params, options) do
    metric_definitions = Map.get(params, "metrics", [])
    
    if Enum.empty?(metric_definitions) do
      GeneInterface.error("No custom metrics defined", :missing_parameter)
    else
      # Simulate custom metrics collection
      custom_metrics = Enum.map(metric_definitions, fn metric_def ->
        %{
          "name" => metric_def["name"],
          "type" => metric_def["type"],
          "value" => generate_metric_value(metric_def["type"]),
          "unit" => metric_def["unit"],
          "tags" => metric_def["tags"] || %{},
          "timestamp" => NaiveDateTime.utc_now(),
          "source" => metric_def["source"] || "system"
        }
      end)
      
      result = %{
        "custom_metrics" => custom_metrics,
        "metrics_count" => length(custom_metrics),
        "collected_at" => NaiveDateTime.utc_now()
      }
      
      GeneInterface.success(result, :json, %{
        operation: :custom_metrics,
        metrics_collected: length(custom_metrics)
      })
    end
  end

  # Helper functions

  defp determine_overall_health do
    health_scores = [:rand.uniform(100), :rand.uniform(100), :rand.uniform(100)]
    avg_score = Enum.sum(health_scores) / length(health_scores)
    
    cond do
      avg_score >= 90 -> "excellent"
      avg_score >= 75 -> "good"
      avg_score >= 60 -> "fair"
      avg_score >= 40 -> "poor"
      true -> "critical"
    end
  end

  defp get_system_info do
    %{
      "hostname" => "swarm-monitor-01",
      "os" => "Linux Ubuntu 22.04 LTS",
      "kernel" => "5.15.0-91-generic",
      "architecture" => "x86_64",
      "cpu_model" => "Intel Xeon E5-2686 v4",
      "total_memory_gb" => 32.0,
      "total_disk_gb" => 1000.0
    }
  end

  defp get_resource_status do
    %{
      "cpu_status" => "normal",
      "memory_status" => "normal",
      "disk_status" => "normal",
      "network_status" => "normal"
    }
  end

  defp get_service_status do
    %{
      "total_services" => 12,
      "running_services" => 11,
      "stopped_services" => 1,
      "critical_services_down" => 0
    }
  end

  defp get_network_status do
    %{
      "connectivity" => "good",
      "latency_ms" => 5 + :rand.uniform(10),
      "packet_loss_percent" => :rand.uniform() * 0.5,
      "bandwidth_utilization" => 15 + :rand.uniform(20)
    }
  end

  defp get_storage_status do
    %{
      "disk_health" => "good",
      "raid_status" => "healthy",
      "backup_status" => "current",
      "free_space_percent" => 65 + :rand.uniform(20)
    }
  end

  defp get_security_status do
    %{
      "firewall_status" => "active",
      "antivirus_status" => "updated",
      "ssl_certificates" => "valid",
      "security_updates" => "current",
      "failed_login_attempts" => :rand.uniform(10)
    }
  end

  defp calculate_performance_score do
    # Simulate performance score calculation
    85 + :rand.uniform(10)
  end

  defp get_health_trends do
    # Simulate historical health trends
    Enum.map(1..24, fn hour ->
      %{
        "hour" => hour,
        "health_score" => 80 + :rand.uniform(15),
        "cpu_usage" => 20 + :rand.uniform(40),
        "memory_usage" => 30 + :rand.uniform(30)
      }
    end)
  end

  defp generate_health_recommendations do
    recommendations = [
      "Consider upgrading memory to handle peak loads",
      "Disk usage is approaching 80% - plan for expansion",
      "Network latency is within acceptable limits",
      "All critical services are running normally",
      "Security status is good - no immediate concerns"
    ]
    
    Enum.take_random(recommendations, 3)
  end

  defp get_default_services do
    ["nginx", "postgresql", "redis", "elasticsearch", "rabbitmq", "docker", "prometheus", "grafana"]
  end

  defp get_random_error_status do
    Enum.random(["stopped", "failed", "restarting", "crashed"])
  end

  defp get_service_port(service) do
    ports = %{
      "nginx" => 80,
      "postgresql" => 5432,
      "redis" => 6379,
      "elasticsearch" => 9200,
      "rabbitmq" => 5672,
      "prometheus" => 9090,
      "grafana" => 3000
    }
    
    Map.get(ports, service, nil)
  end

  defp get_service_dependencies(service) do
    dependencies = %{
      "nginx" => [],
      "postgresql" => [],
      "redis" => [],
      "elasticsearch" => ["java"],
      "rabbitmq" => ["erlang"],
      "prometheus" => [],
      "grafana" => ["postgresql"]
    }
    
    Map.get(dependencies, service, [])
  end

  defp generate_recent_timestamp do
    hours_ago = :rand.uniform(24)
    NaiveDateTime.add(NaiveDateTime.utc_now(), -hours_ago * 3600, :second)
  end

  defp get_default_thresholds do
    %{
      "cpu_percent" => 80,
      "memory_percent" => 85,
      "disk_percent" => 90,
      "load_average" => 2.0,
      "response_time_ms" => 1000,
      "error_rate_percent" => 5.0
    }
  end

  defp get_current_metrics do
    %{
      "cpu_percent" => 25 + :rand.uniform(50),
      "memory_percent" => 40 + :rand.uniform(40),
      "disk_percent" => 35 + :rand.uniform(30),
      "load_average" => 0.5 + :rand.uniform() * 1.5,
      "response_time_ms" => 50 + :rand.uniform(200),
      "error_rate_percent" => :rand.uniform() * 3
    }
  end

  defp generate_alerts_from_metrics(metrics, thresholds) do
    alerts = []
    
    # Check CPU threshold
    alerts = if metrics["cpu_percent"] > thresholds["cpu_percent"] do
      [create_alert("cpu_high", "critical", "CPU usage is #{metrics["cpu_percent"]}%", metrics["cpu_percent"], thresholds["cpu_percent"]) | alerts]
    else
      alerts
    end
    
    # Check memory threshold
    alerts = if metrics["memory_percent"] > thresholds["memory_percent"] do
      [create_alert("memory_high", "warning", "Memory usage is #{metrics["memory_percent"]}%", metrics["memory_percent"], thresholds["memory_percent"]) | alerts]
    else
      alerts
    end
    
    # Check disk threshold
    alerts = if metrics["disk_percent"] > thresholds["disk_percent"] do
      [create_alert("disk_full", "critical", "Disk usage is #{metrics["disk_percent"]}%", metrics["disk_percent"], thresholds["disk_percent"]) | alerts]
    else
      alerts
    end
    
    alerts
  end

  defp create_alert(type, severity, message, current_value, threshold) do
    %{
      "type" => type,
      "severity" => severity,
      "message" => message,
      "current_value" => current_value,
      "threshold" => threshold,
      "timestamp" => NaiveDateTime.utc_now(),
      "acknowledged" => false
    }
  end

  defp determine_system_status_from_alerts(alerts) do
    critical_count = Enum.count(alerts, & &1["severity"] == "critical")
    warning_count = Enum.count(alerts, & &1["severity"] == "warning")
    
    cond do
      critical_count > 0 -> "critical"
      warning_count > 2 -> "warning"
      warning_count > 0 -> "caution"
      true -> "healthy"
    end
  end

  defp generate_future_date(days_from_now) do
    NaiveDateTime.add(NaiveDateTime.utc_now(), days_from_now * 24 * 3600, :second)
    |> NaiveDateTime.to_date()
    |> Date.to_string()
  end

  defp generate_trend_data(metric_type) do
    # Generate sample trend data points
    Enum.map(1..24, fn hour ->
      base_value = case metric_type do
        "response_time" -> 50 + :rand.uniform(50)
        "throughput" -> 100 + :rand.uniform(200)
        "error_rate" -> :rand.uniform() * 2
        "availability" -> 99 + :rand.uniform()
        "cpu" -> 20 + :rand.uniform(40)
        "memory" -> 30 + :rand.uniform(30)
        "disk" -> 35 + :rand.uniform(20)
        "network" -> 10 + :rand.uniform(30)
        _ -> :rand.uniform(100)
      end
      
      %{
        "timestamp" => NaiveDateTime.add(NaiveDateTime.utc_now(), -hour * 3600, :second),
        "value" => base_value
      }
    end)
  end

  defp get_default_cluster_nodes do
    ["node-01", "node-02", "node-03", "node-04"]
  end

  defp get_node_role(node) do
    roles = ["master", "worker", "worker", "worker"]
    index = (String.last(node) |> String.to_integer()) - 1
    Enum.at(roles, index, "worker")
  end

  defp generate_metric_value(metric_type) do
    case metric_type do
      "counter" -> :rand.uniform(10000)
      "gauge" -> :rand.uniform(100)
      "histogram" -> %{"p50" => 10, "p95" => 50, "p99" => 100}
      "timer" -> 5 + :rand.uniform(100)
      _ -> :rand.uniform(1000)
    end
  end
end
