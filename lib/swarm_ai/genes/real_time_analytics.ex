defmodule SwarmAI.Genes.RealTimeAnalytics do
  @moduledoc """
  In-memory counters via ETS. Call `incr/1` and `snapshot/0`.
  """

  @table :swarmai_metrics

  def ensure! do
    case :ets.info(@table) do
      :undefined -> :ets.new(@table, [:named_table, :public, read_concurrency: true])
      _ -> :ok
    end
    :ok
  end

  def incr(name) when is_atom(name) do
    ensure!()
    :ets.update_counter(@table, name, {2, 1}, {name, 0})
    :ok
  end

  def snapshot do
    ensure!()
    :ets.tab2list(@table) |> Enum.into(%{}, fn {k, v} -> {k, v} end)
  end
end
