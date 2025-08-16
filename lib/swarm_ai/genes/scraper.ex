
defmodule SwarmAI.Genes.Scraper do
  @moduledoc """
  HTML -> text extraction using Floki, removing extra whitespace.
  """
  
  def html_to_text!(html) when is_binary(html) do
    {:ok, doc} = Floki.parse_document(html)
    doc
    |> Floki.text(sep: " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end
end
