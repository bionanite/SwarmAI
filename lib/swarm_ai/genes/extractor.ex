
defmodule SwarmAI.Genes.Extractor do
  @moduledoc """
  Small text extraction helpers.
  """
  
  def word_count(t) when is_binary(t), do: t |> String.split() |> length()
  def numbers(t) when is_binary(t), do: Regex.scan(~r/-?\d+(?:\.\d+)?/, t) |> Enum.map(&List.first/1)
end
