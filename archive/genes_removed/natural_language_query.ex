defmodule SwarmAI.Genes.NaturalLanguageQuery do
  @moduledoc """
  Extracts a tiny set of filters from a natural-language phrase.
  Returns a map like: %{date_from: ~D[2025-08-01], status: :open, country: "UK"}
  """
  def query(nl) when is_binary(nl) do
    low = String.downcase(nl)
    %{
      date_from: parse_date_from(low),
      date_to: parse_date_to(low),
      status: parse_status(low),
      country: parse_country(low)
    }
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Map.new()
    |> then(&{:ok, &1})
  end

  defp parse_date_from(s) do
    cond do
      String.contains?(s, "last 7 days") -> Date.add(Date.utc_today(), -7)
      String.contains?(s, "last 30 days") -> Date.add(Date.utc_today(), -30)
      true -> nil
    end
  end

  defp parse_date_to(_s), do: nil

  defp parse_status(s) do
    cond do
      String.contains?(s, "open") -> :open
      String.contains?(s, "closed") -> :closed
      true -> nil
    end
  end

  defp parse_country(s) do
    if String.contains?(s, "uk"), do: "UK", else: nil
  end
end
