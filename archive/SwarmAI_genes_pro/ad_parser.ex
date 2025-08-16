defmodule SwarmAI.Genes.AdParser do
  @moduledoc """Extracts basic ad claims/benefits/social-proof snippets from text."""
  def extract(text) when is_binary(text) do
    claims =
      Regex.scan(~r/\b(SPF ?\d+|broad[- ]spectrum|dermatolog(?:ist|ically) tested|fragrance[- ]free|non[- ]comedogenic)\b/i, text)
      |> Enum.map(&Enum.at(&1, 0)) |> Enum.uniq()

    benefits =
      text
      |> String.split(~r/[.\n]/)
      |> Enum.filter(&(String.length(&1) in 40..220))
      |> Enum.take(6)

    social_proof =
      Regex.scan(~r/\b(\d{3,} reviews?|rating[s]?:? ?[4-5](?:\.\d)?\/5)\b/i, text)
      |> Enum.map(&Enum.at(&1, 0)) |> Enum.uniq()

    %{claims: claims, benefits: benefits, social_proof: social_proof}
  end
end
