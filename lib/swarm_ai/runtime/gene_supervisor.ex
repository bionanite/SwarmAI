defmodule SwarmAI.Runtime.GeneSupervisor do
  @moduledoc """
  Dynamic supervisor for managing gene execution processes.
  Provides isolated, supervised execution of gene modules with timeouts and error handling.
  """
  
  use DynamicSupervisor
  
  require Logger
  
  def start_link(init_arg) do
    DynamicSupervisor.start_link(__MODULE__, init_arg, name: __MODULE__)
  end

  @impl true
  def init(_init_arg) do
    DynamicSupervisor.init(strategy: :one_for_one, max_restarts: 3, max_seconds: 5)
  end
  
  @doc """
  Start a supervised gene execution process.
  Returns {:ok, pid} or {:error, reason}.
  """
  def start_gene_process(gene_module, params, agent_ctx, caller_pid) do
    child_spec = %{
      id: SwarmAI.Runtime.GeneServer,
      start: {SwarmAI.Runtime.GeneServer, :start_link, [{gene_module, params, agent_ctx, caller_pid}]},
      restart: :transient,
      shutdown: 5000,
      type: :worker
    }
    
    case DynamicSupervisor.start_child(__MODULE__, child_spec) do
      {:ok, pid} -> 
        Logger.debug("Started gene process for #{inspect(gene_module)}")
        {:ok, pid}
      {:error, reason} -> 
        Logger.error("Failed to start gene process for #{inspect(gene_module)}: #{inspect(reason)}")
        {:error, reason}
    end
  end
  
  @doc """
  Terminate a gene process gracefully.
  """
  def terminate_gene_process(pid) when is_pid(pid) do
    case DynamicSupervisor.terminate_child(__MODULE__, pid) do
      :ok -> 
        Logger.debug("Terminated gene process #{inspect(pid)}")
        :ok
      {:error, reason} -> 
        Logger.warning("Failed to terminate gene process #{inspect(pid)}: #{inspect(reason)}")
        {:error, reason}
    end
  end
  
  @doc """
  Get count of currently running gene processes.
  """
  def gene_process_count do
    case DynamicSupervisor.count_children(__MODULE__) do
      %{active: count} -> count
      _ -> 0
    end
  end
  
  @doc """
  Get list of currently running gene processes.
  """
  def list_gene_processes do
    DynamicSupervisor.which_children(__MODULE__)
    |> Enum.map(fn {_, pid, _, _} -> pid end)
    |> Enum.filter(&Process.alive?/1)
  end
  
  @doc """
  Terminate all gene processes (for cleanup).
  """
  def terminate_all_gene_processes do
    __MODULE__
    |> DynamicSupervisor.which_children()
    |> Enum.each(fn {_, pid, _, _} ->
      if Process.alive?(pid) do
        DynamicSupervisor.terminate_child(__MODULE__, pid)
      end
    end)
    
    Logger.info("Terminated all gene processes")
    :ok
  end
end