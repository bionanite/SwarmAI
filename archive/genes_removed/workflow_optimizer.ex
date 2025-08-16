defmodule SwarmAI.Genes.WorkflowOptimizer do
  @moduledoc """
  Suggests optimizations for a playbook/workflow map.
  """
  def optimize(%{steps: steps, max_concurrency: mc} = wf) when is_list(steps) do
    suggestions =
      []
      |> maybe_batch_http(steps)
      |> maybe_raise_concurrency(steps, mc)
      |> maybe_trim_llm_usage(steps)

    {:ok, Map.put(wf, :suggestions, suggestions)}
  end
  def optimize(wf), do: {:ok, Map.put(wf, :suggestions, [])}

  defp maybe_batch_http(acc, steps) do
    httpy = Enum.count(steps, fn s -> String.contains?(s["role"] || "", "scout") end)
    if httpy >= 3, do: ["Batch external HTTP fetches to reduce round trips" | acc], else: acc
  end
  defp maybe_raise_concurrency(acc, steps, mc) do
    if length(steps) > mc * 2, do: ["Increase max_concurrency to #{mc + 2}" | acc], else: acc
  end
  defp maybe_trim_llm_usage(acc, steps) do
    llm_steps = Enum.count(steps, fn s -> String.contains?(s["role"] || "", "proposal") end)
    if llm_steps > 1, do: ["Limit LLM-heavy steps to reduce spend" | acc], else: acc
  end
end
