defmodule SwarmAI.Genes.SentimentAnalysis do
  @moduledoc """
  Sentiment via Azure or Google if configured; falls back to lexicon heuristic.
  """
  alias SwarmAI.Genes.HttpClient

  @pos ~w(love great excellent amazing wonderful happy good)
  @neg ~w(hate terrible bad awful horrible sad poor)

  def analyze(text) when is_binary(text) do
    cond do
      key = System.get_env("AZURE_TEXT_KEY") -> azure(text, key, System.get_env("AZURE_TEXT_ENDPOINT"))
      key = System.get_env("GOOGLE_NLP_KEY") -> google(text, key)
      true -> heuristic(text)
    end
  end

  defp heuristic(text) do
    low = String.downcase(text)
    p = Enum.count(@pos, &String.contains?(low, &1))
    n = Enum.count(@neg, &String.contains?(low, &1))
    cond do
      p > n -> {:ok, :positive}
      n > p -> {:ok, :negative}
      true -> {:ok, :neutral}
    end
  end

  defp azure(text, key, endpoint) when is_binary(endpoint) do
    url = String.trim_trailing(endpoint, "/") <> "/text/analytics/v3.2/sentiment"
    headers = [{"Ocp-Apim-Subscription-Key", key}, {"content-type", "application/json"}]
    body = %{"documents" => [%{"id" => "1", "language" => "en", "text" => text}]}
    case Req.post(url: url, headers: headers, json: body) do
      {:ok, %{status: 200, body: %{"documents" => [%{"sentiment" => s}]}}} -> {:ok, String.to_atom(s)}
      {:ok, %{status: s}} -> {:error, {:http_error, s}}
      {:error, reason} -> {:error, reason}
    end
  end
  defp azure(_text, _key, _), do: {:error, :missing_endpoint}

  defp google(text, key) do
    url = "https://language.googleapis.com/v1/documents:analyzeSentiment?key=" <> key
    body = %{"document" => %{"type" => "PLAIN_TEXT", "content" => text}}
    case HttpClient.post!(url, body, [{"content-type", "application/json"}]) do
      %{"documentSentiment" => %{"score" => score}} ->
        cond do
          score >= 0.2 -> {:ok, :positive}
          score <= -0.2 -> {:ok, :negative}
          true -> {:ok, :neutral}
        end
      _ -> {:error, :bad_response}
    end
  end
end
