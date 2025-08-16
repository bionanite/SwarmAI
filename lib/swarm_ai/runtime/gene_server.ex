defmodule SwarmAI.Runtime.GeneServer do
  use GenServer

  def start_link({gene_module, params, agent_ctx, caller}) do
    GenServer.start_link(__MODULE__, {gene_module, params, agent_ctx, caller})
  end

  @impl true
  def init({gene_module, params, agent_ctx, caller}) do
    Process.flag(:trap_exit, true)
    self_pid = self()
    Task.start(fn ->
      result = safe_call_gene(gene_module, params, agent_ctx)
      send(caller, {:gene_result, self_pid, result})
      GenServer.stop(self_pid, :normal)
    end)
    {:ok, %{}}
  end

  defp safe_call_gene(gene_module, params, agent_ctx) do
    try do
      apply(gene_module, :call, [params, agent_ctx])
    rescue
      e -> {:error, {:exception, Exception.message(e)}}
    catch
      :exit, reason -> {:error, {:exit, reason}}
      kind, reason -> {:error, {kind, reason}}
    end
  end
end


