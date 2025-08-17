defmodule SwarmAI.Runtime.Supervisor do
  @moduledoc """
  Main supervisor for the SwarmAI runtime system.
  Manages gene execution supervisors and other runtime components.
  """
  
  use Supervisor
  
  require Logger

  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  def init(_arg) do
    children = [
      # Dynamic supervisor for gene execution processes
      {SwarmAI.Runtime.GeneSupervisor, []},
      # Task supervisor for DAG execution (already started in DAGRunner)
      {Task.Supervisor, name: SwarmAI.Runtime.DAGTaskSupervisor}
    ]

    # Use rest_for_one strategy - if GeneSupervisor crashes, restart DAGTaskSupervisor too
    Supervisor.init(children, strategy: :rest_for_one, max_restarts: 3, max_seconds: 5)
  end
  
  @doc """
  Get runtime system status and metrics.
  """
  def status do
    gene_count = SwarmAI.Runtime.GeneSupervisor.gene_process_count()
    
    %{
      gene_processes: gene_count,
      supervisor_status: :running,
      uptime: System.system_time(:second)
    }
  end
  
  @doc """
  Gracefully shutdown all runtime processes.
  """
  def shutdown_runtime do
    Logger.info("Shutting down SwarmAI runtime...")
    SwarmAI.Runtime.GeneSupervisor.terminate_all_gene_processes()
    :ok
  end
end


