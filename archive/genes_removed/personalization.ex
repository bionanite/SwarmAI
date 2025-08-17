defmodule SwarmAI.Genes.Personalization do
  @moduledoc """
  Lightweight personalization transforms (tone, audience).
  """

  def rewrite_tone(text, :formal), do: add_prefix(text, "[Formal] ")
  def rewrite_tone(text, :casual), do: add_prefix(text, "[Casual] ")
  def rewrite_tone(text, _), do: {:ok, text}

  defp add_prefix(text, pfx) when is_binary(text), do: {:ok, pfx <> text}
end
