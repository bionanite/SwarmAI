defmodule SwarmAI.Genes.Translation do
  @moduledoc """
  Translation via DeepL or Azure if keys present; otherwise identity.
  """
  alias SwarmAI.Genes.HttpClient

  def translate(text, from, to) when is_binary(text) and is_binary(from) and is_binary(to) do
    cond do
      key = System.get_env("DEEPL_API_KEY") -> deepl(text, from, to, key)
      key = System.get_env("AZURE_TRANSLATOR_KEY") -> azure(text, from, to, key, System.get_env("AZURE_TRANSLATOR_REGION"))
      true -> {:ok, text}
    end
  end

  defp deepl(text, from, to, key) do
    url = "https://api-free.deepl.com/v2/translate"
    headers = [{"Authorization", "DeepL-Auth-Key " <> key}]
    form = [text: text, source_lang: String.upcase(from), target_lang: String.upcase(to)]
    case Req.post(url: url, headers: headers, form: form) do
      {:ok, %{status: 200, body: %{"translations" => [%{"text" => out}]}}} -> {:ok, out}
      {:ok, %{status: s}} -> {:error, {:http_error, s}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp azure(text, _from, to, key, region) do
    url = "https://api.cognitive.microsofttranslator.com/translate?api-version=3.0&to=" <> URI.encode(to)
    headers = [{"Ocp-Apim-Subscription-Key", key}] ++ (if region, do: [{"Ocp-Apim-Subscription-Region", region}], else: [])
    body = [%{"text" => text}]
    case Req.post(url: url, headers: headers, json: body) do
      {:ok, %{status: 200, body: [%{"translations" => [%{"text" => out} | _]} | _]}} -> {:ok, out}
      {:ok, %{status: s}} -> {:error, {:http_error, s}}
      {:error, reason} -> {:error, reason}
    end
  end
end
