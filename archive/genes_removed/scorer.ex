
defmodule SwarmAI.Genes.Scorer do
  @moduledoc """
  Example scoring utilities (domain-specific scoring belongs in agents).
  """
  
  def tender(%{est_value: v, compliance: c}) when is_number(v) and is_number(c) do
    base = (min(v, 1_000_000) / 1_000_000) * 0.6
    comp = (c / 100) * 0.4
    Float.round(base + comp, 3)
  end
end
