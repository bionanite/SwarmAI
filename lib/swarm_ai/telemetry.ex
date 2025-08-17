defmodule SwarmAI.Telemetry do
  @moduledoc """
  Enhanced telemetry system for SwarmAI with comprehensive metrics and instrumentation.
  """
  
  use Supervisor
  import Telemetry.Metrics
  
  require Logger

  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  def init(_arg) do
    children = [
      {TelemetryMetricsPrometheus, metrics: metrics()}
    ]
    
    # Attach telemetry handlers
    attach_handlers()
    
    Supervisor.init(children, strategy: :one_for_one)
  end

  def metrics do
    [
      # Phoenix/Web metrics
      summary("phoenix.endpoint.stop.duration",
        unit: {:native, :millisecond},
        tags: [:method, :status]
      ),
      counter("phoenix.endpoint.stop.count",
        tags: [:method, :status]
      ),
      
      # DAG execution metrics
      summary("swarm_ai.dag.execution.duration",
        unit: {:native, :millisecond},
        tags: [:playbook, :status]
      ),
      counter("swarm_ai.dag.execution.count",
        tags: [:playbook, :status]
      ),
      
      # Gene execution metrics
      summary("swarm_ai.gene.execution.duration",
        unit: {:native, :millisecond},
        tags: [:gene_module, :status]
      ),
      counter("swarm_ai.gene.execution.count",
        tags: [:gene_module, :status]
      ),
      
      # Agent execution metrics
      summary("swarm_ai.agent.execution.duration",
        unit: {:native, :millisecond},
        tags: [:agent_role, :status]
      ),
      counter("swarm_ai.agent.execution.count",
        tags: [:agent_role, :status]
      ),
      
      # System resource metrics
      last_value("swarm_ai.system.gene_processes.count"),
      last_value("swarm_ai.system.memory.usage", unit: :byte),
      
      # Database metrics (Ecto)
      summary("swarm_ai.repo.query.total_time",
        unit: {:native, :millisecond},
        tags: [:source, :command]
      ),
      counter("swarm_ai.repo.query.count",
        tags: [:source, :command, :result]
      ),
      
      # Job queue metrics (Oban)
      counter("oban.job.start.count",
        tags: [:worker, :queue]
      ),
      counter("oban.job.stop.count",
        tags: [:worker, :queue, :result]
      ),
      summary("oban.job.stop.duration",
        unit: {:native, :millisecond},
        tags: [:worker, :queue, :result]
      ),
      
      # Error metrics
      counter("swarm_ai.error.count",
        tags: [:error_type, :module]
      )
    ]
  end
  
  def attach_handlers do
    events = [
      [:swarm_ai, :dag, :execution, :start],
      [:swarm_ai, :dag, :execution, :stop],
      [:swarm_ai, :gene, :execution, :start],
      [:swarm_ai, :gene, :execution, :stop],
      [:swarm_ai, :agent, :execution, :start],
      [:swarm_ai, :agent, :execution, :stop],
      [:swarm_ai, :system, :metrics],
      [:swarm_ai, :error]
    ]
    
    :telemetry.attach_many(
      "swarm-ai-telemetry-handler",
      events,
      &handle_event/4,
      nil
    )
    
    Logger.info("SwarmAI telemetry handlers attached")
  end
  
  def handle_event([:swarm_ai, :dag, :execution, :start], measurements, metadata, _config) do
    Logger.debug("DAG execution started", playbook: metadata.playbook)
  end
  
  def handle_event([:swarm_ai, :dag, :execution, :stop], measurements, metadata, _config) do
    duration_ms = System.convert_time_unit(measurements.duration, :native, :millisecond)
    Logger.info("DAG execution completed", 
      playbook: metadata.playbook, 
      duration_ms: duration_ms,
      status: metadata.status
    )
  end
  
  def handle_event([:swarm_ai, :gene, :execution, :stop], measurements, metadata, _config) do
    duration_ms = System.convert_time_unit(measurements.duration, :native, :millisecond)
    
    if duration_ms > 5000 do  # Log slow gene executions
      Logger.warning("Slow gene execution detected",
        gene: metadata.gene_module,
        duration_ms: duration_ms
      )
    end
  end
  
  def handle_event([:swarm_ai, :error], _measurements, metadata, _config) do
    Logger.error("SwarmAI error occurred",
      error_type: metadata.error_type,
      module: metadata.module,
      message: metadata.message
    )
  end
  
  def handle_event(_event, _measurements, _metadata, _config) do
    # Default handler for unmatched events
    :ok
  end
  
  # Helper functions for emitting telemetry events
  
  def emit_dag_start(playbook) do
    :telemetry.execute(
      [:swarm_ai, :dag, :execution, :start],
      %{timestamp: System.monotonic_time()},
      %{playbook: playbook}
    )
  end
  
  def emit_dag_stop(playbook, start_time, status) do
    :telemetry.execute(
      [:swarm_ai, :dag, :execution, :stop],
      %{duration: System.monotonic_time() - start_time},
      %{playbook: playbook, status: status}
    )
  end
  
  def emit_gene_start(gene_module) do
    :telemetry.execute(
      [:swarm_ai, :gene, :execution, :start],
      %{timestamp: System.monotonic_time()},
      %{gene_module: gene_module}
    )
  end
  
  def emit_gene_stop(gene_module, start_time, status) do
    :telemetry.execute(
      [:swarm_ai, :gene, :execution, :stop],
      %{duration: System.monotonic_time() - start_time},
      %{gene_module: gene_module, status: status}
    )
  end
  
  def emit_error(error_type, module, message) do
    :telemetry.execute(
      [:swarm_ai, :error],
      %{count: 1},
      %{error_type: error_type, module: module, message: message}
    )
  end
  
  def emit_system_metrics do
    gene_count = SwarmAI.Runtime.GeneSupervisor.gene_process_count()
    memory_usage = :erlang.memory(:total)
    
    :telemetry.execute(
      [:swarm_ai, :system, :metrics],
      %{
        gene_processes_count: gene_count,
        memory_usage: memory_usage
      },
      %{}
    )
  end
end


