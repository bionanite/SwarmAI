defmodule SwarmAI.Genes.LLM do
  @moduledoc """Local fallback LLM utilities. (External provider integration can live elsewhere.)"""

  @doc """Simple extractive summarizer: take the first N sentences."""
  def summarize(text, sentences \\ 6) when is_binary(text) do
    text
    |> String.split(~r/[.!?]\s+/, trim: true)
    |> Enum.take(sentences)
    |> Enum.join(". ")
  end
end
