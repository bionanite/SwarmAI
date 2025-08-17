defmodule SwarmAI.Genes.MLModel do
  @moduledoc """
  Generic wrapper for Hugging Face Inference API (if token set).
  """

  def run(model, input) when is_binary(model) do
    case System.get_env("HF_API_TOKEN") do
      nil -> {:error, :no_token}
      token -> do_hf(model, input, token)
    end
  end

  defp do_hf(model, input, token) do
    url = "https://api-inference.huggingface.co/models/" <> URI.encode(model)
    headers = [{"authorization", "Bearer " <> token}, {"content-type", "application/json"}]
    body = %{"inputs" => input}
    case Req.post(url: url, headers: headers, json: body) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: s}} -> {:error, {:http_error, s}}
      {:error, reason} -> {:error, reason}
    end
  end
end
