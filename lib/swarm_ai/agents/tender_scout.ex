
defmodule SwarmAI.Agents.TenderScout do
  @behaviour SwarmAI.AgentRole
  alias SwarmAI.{Policy}
  alias SwarmAI.Genes.{HttpClient, Scraper}
  def call(%{url: url}, ctx) do
    Policy.ensure_allowed!(url, ctx.allow)
    ctx = Policy.charge!(ctx, 100)
    text = HttpClient.get!(url) |> Scraper.html_to_text!()
    {:ok, %{text: text, ctx: ctx}}
  end
end
