
defmodule SwarmAI.Agents.ProposalBuilder do
  @behaviour SwarmAI.AgentRole
  alias SwarmAI.{Policy}
  alias SwarmAI.Genes.LLM
  def call(%{text: t, client: client}, ctx) do
    Policy.require_approval!(ctx, :proposal_build)
    ctx = Policy.charge!(ctx, 150)
    {:ok, %{summary: summary, updated_ctx: ctx2}} = LLM.summarize(%{text: t, num_sentences: 8, ctx: ctx})
    doc = "## #{client} – Bid Proposal (Draft)\nExecutive Summary:\n" <> summary
    {:ok, %{doc: doc, ctx: ctx2}}
  end
end
