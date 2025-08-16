
defmodule SwarmAI.Genes.AdParser do
  @moduledoc """
  Extracts basic ad claims/benefits/social-proof snippets from text.
  
  ## Example Usage
  
      iex> SwarmAI.Genes.AdParser.extract("SPF 30 sunscreen with 1000 reviews")
      {:ok, %{claims: ["SPF 30"], benefits: [], social_proof: ["1000 reviews"]}}
  """
  
  def spec, do: %{
    id: "language/ad_parser@1.0.0",
    version: "1.0.0",
    inputs: [:text],
    outputs: [:claims, :benefits, :social_proof],
    smoke_example: %{text: "SPF 30 dermatologist tested with 500 reviews"}
  }
  
  def extract(%{text: text}) when is_binary(text) do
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

    {:ok, %{claims: claims, benefits: benefits, social_proof: social_proof}}
  end
  
  def extract(_), do: {:error, :invalid_input}
end
