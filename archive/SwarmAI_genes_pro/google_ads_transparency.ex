defmodule SwarmAI.Genes.GoogleAdsTransparency do
  @moduledoc """Fetches Google's Ads Transparency page text for a brand/advertiser."""
  alias SwarmAI.Genes.{HttpClient, Scraper}

  def fetch_text!(%{q: q, country: country \\ "GB"}) when is_binary(q) do
    url = "https://adstransparency.google.com/advertiser/" <> URI.encode(q) <> "?region=" <> country
    html = HttpClient.get!(url, "SafeSwarm")
    %{url: url, text: Scraper.html_to_text!(html)}
  end
end
