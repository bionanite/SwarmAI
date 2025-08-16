
defmodule SwarmAI.Agents.CompetitorAdAnalyzer do
  @behaviour SwarmAI.AgentRole
  alias SwarmAI.{Policy}
  alias SwarmAI.Genes.{HttpClient, Scraper, AdParser, LLM}
  def call(%{url: url, brand: brand}, ctx) do
    Policy.ensure_allowed!(url, ctx.allow)
    ctx = Policy.charge!(ctx, 140)
    text = HttpClient.get!(url) |> Scraper.html_to_text!()
    {:ok, feats} = AdParser.extract(%{text: text})
    hooks = ["#{brand} — Dermatologist-tested light feel.","#{brand} — High-SPF, no white cast.","#{brand} — Hydrating shield."]
    angles = ["Clinical-first proof.","Texture sells.","Sensitive-skin safe."]
    {:ok, %{summary: summary, updated_ctx: ctx2}} = LLM.summarize(%{text: text, num_sentences: 5, ctx: ctx})
    {:ok, %{url: url, features: feats, hooks: hooks, angles: angles, summary: summary, ctx: ctx2}}
  end
end
