defmodule SwarmAI.Genes.Scorer do
  @moduledoc """
  Simple heuristic scoring utilities used by agents.
  """

  @doc """
  Score tenders by estimated value and compliance (0-100 each).
  Returns 0-100.
  """
  def tender(%{est_value: est_value, compliance: compliance}) do
    est_component = normalize(est_value, 0, 1_000_000)
    comp_component = (compliance |> clamp(0, 100)) / 100.0
    score = 0.6 * est_component + 0.4 * comp_component
    round(score * 100)
  end

  defp normalize(value, min, max) when is_number(value) do
    v = clamp(value, min, max)
    if max > min, do: (v - min) / (max - min), else: 0.0
  end

  defp clamp(value, min, _max) when value < min, do: min
  defp clamp(value, _min, max) when value > max, do: max
  defp clamp(value, _min, _max), do: value
end


