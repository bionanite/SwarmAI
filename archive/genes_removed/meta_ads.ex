defmodule SwarmAI.Genes.MetaAds do
  @moduledoc """
  Fetches public ad library HTML text (best-effort) for analysis.
  """
  alias SwarmAI.Genes.{HttpClient, Scraper}

  def fetch_text!(%{q: q}) when is_binary(q) do
    fetch_text!(%{q: q, country: "GB"})
  end

  def fetch_text!(%{q: q, country: country}) when is_binary(q) do
    url = "https://www.facebook.com/ads/library/?active_status=all&ad_type=all&country=#{country}&q=" <> URI.encode(q)
    html = HttpClient.get!(url, "SafeSwarm")
    %{url: url, text: Scraper.html_to_text!(html)}
  end
end
