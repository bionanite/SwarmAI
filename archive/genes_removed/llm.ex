
defmodule SwarmAI.Genes.LLM do
  alias SwarmAI.Policy
  alias SwarmAI.LLM.Providers.{OpenAI, Anthropic}
  def fallback_summarize(text, sentences \\ 6),
    do: text |> String.split(~r/[.!?]\s+/) |> Enum.take(sentences) |> Enum.join(". ")
  
  def summarize(text, sentences \\ 6, ctx \\ %{}) do
    llm = Map.get(ctx, :llm, %{enabled: false})
    if Map.get(llm, :enabled) && llm[:api_key] && llm[:provider] do
      prompt = "Summarize in #{sentences} sentences:\n\n" <> String.slice(text, 0, 16000)
      case route(llm, prompt) do
        {:ok, %{content: content, usage: usage}} ->
          cost = estimate_cost(usage, llm[:price_per_1k_usd] || 0.0)
          ctx2 = Policy.llm_charge!(ctx, cost)
          {content, ctx2}
        _ -> {fallback_summarize(text, sentences), ctx}
      end
    else
      {fallback_summarize(text, sentences), ctx}
    end
  end
  defp route(%{provider: :openai}=llm, prompt), do: OpenAI.chat(%{api_key: llm.api_key, model: llm.model, prompt: prompt, temperature: llm[:temperature] || 0.3})
  defp route(%{provider: :anthropic}=llm, prompt), do: Anthropic.chat(%{api_key: llm.api_key, model: llm.model, prompt: prompt, temperature: llm[:temperature] || 0.3})
  defp route(_, _), do: {:error, "Unknown provider"}
  defp estimate_cost(%{"total_tokens" => t}, price_per_1k) when is_number(t), do: (t/1000.0) * price_per_1k
  defp estimate_cost(%{"input_tokens" => i, "output_tokens" => o}, price_per_1k) when is_number(i) and is_number(o), do: ((i+o)/1000.0) * price_per_1k
  defp estimate_cost(_, _), do: 0.0
end
