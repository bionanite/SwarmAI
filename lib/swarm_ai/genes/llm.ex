defmodule SwarmAI.Genes.LLM do
  @moduledoc """
  Minimal LLM wrapper with provider selection and budget metering.
  
  ## Example Usage
  
      iex> params = %{text: "Long text...", num_sentences: 2, ctx: %{llm: %{enabled: false}}}
      iex> SwarmAI.Genes.LLM.summarize(params)
      {:ok, %{summary: "Short summary.", updated_ctx: %{llm: %{enabled: false}}}}
  """

  alias SwarmAI.Policy
  alias SwarmAI.LLM.Providers.{OpenAI, Anthropic}

  @default_temperature 0.3

  def spec, do: %{
    id: "core/llm@1.0.0",
    version: "1.0.0",
    inputs: [:text, :num_sentences, :ctx],
    outputs: [:summary, :updated_ctx],
    smoke_example: %{
      text: "This is a test text for summarization.", 
      num_sentences: 1, 
      ctx: %{llm: %{enabled: false}}
    }
  }

  @doc """
  Summarize text to approximately `num_sentences` sentences.

  Returns `{:ok, %{summary: summary, updated_ctx: updated_ctx}}`.
  """
  def summarize(%{text: text, num_sentences: num_sentences, ctx: ctx}) 
      when is_binary(text) and is_integer(num_sentences) and is_map(ctx) do
    _summarize_internal(text, num_sentences, ctx)
  end
  
  def summarize(_), do: {:error, :invalid_input}
  
  defp _summarize_internal(text, num_sentences, ctx) when is_binary(text) do
    llm = Map.get(ctx, :llm, %{})
    enabled = Map.get(llm, :enabled)
    provider = Map.get(llm, :provider)
    api_key = Map.get(llm, :api_key)
    model = Map.get(llm, :model)
    price_per_1k = Map.get(llm, :price_per_1k_usd) || 0.0

    unless enabled and provider in [:openai, :anthropic] and is_binary(api_key) and is_binary(model) do
      # LLM disabled or misconfigured; return simple heuristic summary and unchanged ctx
      simple = text |> String.split(~r/[.!?]+\s*/, trim: true) |> Enum.take(num_sentences) |> Enum.join(". ")
      {:ok, %{summary: simple, updated_ctx: ctx}}
    else
      prompt = "Summarize the following text into about #{num_sentences} sentences, focusing on key facts.\n\n" <> text
      result = case provider do
        :openai -> OpenAI.chat(%{api_key: api_key, model: model, prompt: prompt, temperature: @default_temperature})
        :anthropic -> Anthropic.chat(%{api_key: api_key, model: model, prompt: prompt, temperature: @default_temperature})
      end

      case result do
        {:ok, %{content: content, usage: usage}} ->
          tokens = estimate_tokens(usage)
          cost = tokens / 1000.0 * price_per_1k
          ctx2 = Policy.llm_charge!(ctx, cost)
          {:ok, %{summary: content, updated_ctx: ctx2}}
        {:error, _reason} ->
          # fallback to basic summary without charging
          simple = text |> String.split(~r/[.!?]+\s*/, trim: true) |> Enum.take(num_sentences) |> Enum.join(". ")
          {:ok, %{summary: simple, updated_ctx: ctx}}
      end
    end
  end

  defp estimate_tokens(%{"total_tokens" => t}) when is_integer(t), do: t
  defp estimate_tokens(%{"input_tokens" => i, "output_tokens" => o}) when is_integer(i) and is_integer(o), do: i + o
  defp estimate_tokens(%{"prompt_tokens" => i, "completion_tokens" => o}) when is_integer(i) and is_integer(o), do: i + o
  defp estimate_tokens(_), do: 0
end


