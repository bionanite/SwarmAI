
defmodule SwarmAI.Agents.BidAnalyst do
  @behaviour SwarmAI.AgentRole
  alias SwarmAI.{Policy}
  alias SwarmAI.Genes.{Extractor, Scorer}
  @re ~r/(Value|Budget)[:\s]*£?([0-9,]+)/i
  def call(%{text: t}, ctx) do
    ctx = Policy.charge!(ctx, 80)
    est_value = case Regex.run(@re, t) do [_,_,num] -> String.replace(num,",","") |> String.to_integer(); _ -> 100_000 end
    score = Scorer.tender(%{est_value: est_value, compliance: 90})
    {:ok, %{metrics: %{words: Extractor.word_count(t), est_value: est_value, score: score}, text: t, ctx: ctx}}
  end
end
