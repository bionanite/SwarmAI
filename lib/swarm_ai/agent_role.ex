
defmodule SwarmAI.AgentRole do
  @callback call(map(), map()) :: {:ok, map()} | {:error, term()}

  def with(input, ctx, mod) do
    try do
      mod.call(input, ctx)
    rescue
      e -> {:error, Exception.message(e)}
    end
  end

  def run_gene_supervised(agent_ctx, gene_module, params, timeout_ms \\ 30_000) do
    case SwarmAI.Runtime.GeneSupervisor.start_gene_process(gene_module, params, agent_ctx, self()) do
      {:ok, pid} ->
        ref = Process.monitor(pid)
        receive do
          {:gene_result, ^pid, result} ->
            Process.demonitor(ref, [:flush])
            result
          {:DOWN, ^ref, :process, ^pid, reason} ->
            {:error, {:gene_crashed, reason}}
        after timeout_ms ->
          SwarmAI.Runtime.GeneSupervisor.terminate_gene_process(pid)
          {:error, :timeout}
        end

      {:error, reason} -> 
        {:error, {:supervisor_start_failed, reason}}
    end
  end
end
