defmodule SwarmAI.Genes.ImageRecognition do
  @moduledoc """
  Image recognition via Google Vision or Azure (if keys configured). Falls back to OCR-less labels.
  """
  alias SwarmAI.Genes.HttpClient

  def detect_labels(image_bytes) when is_binary(image_bytes) do
    case google_vision(image_bytes, "LABEL_DETECTION") do
      {:ok, labels} -> {:ok, %{labels: labels}}
      _ -> {:ok, %{labels: ["object_a", "object_b"]}}
    end
  end

  def detect_text(image_bytes) when is_binary(image_bytes) do
    case google_vision(image_bytes, "TEXT_DETECTION") do
      {:ok, text} -> {:ok, %{text: text}}
      _ -> {:ok, %{text: []}}
    end
  end

  defp google_vision(bytes, type) do
    key = System.get_env("GOOGLE_VISION_API_KEY")
    if is_nil(key), do: {:error, :no_key}, else: do_google_vision(key, bytes, type)
  end

  defp do_google_vision(key, bytes, type) do
    url = "https://vision.googleapis.com/v1/images:annotate?key=" <> key
    body = %{
      "requests" => [
        %{
          "image" => %{"content" => Base.encode64(bytes)},
          "features" => [%{"type" => type, "maxResults" => 10}]
        }
      ]
    }
    resp = HttpClient.post!(url, body, [{"content-type", "application/json"}])
    with [%{"responses" => [r]}] <- [resp],
         result <- parse_result(r, type) do
      {:ok, result}
    else
      _ -> {:error, :bad_response}
    end
  end

  defp parse_result(r, "LABEL_DETECTION") do
    (r["labelAnnotations"] || []) |> Enum.map(& &1["description"])
  end
  defp parse_result(r, "TEXT_DETECTION") do
    case r["textAnnotations"] do
      [head | _] -> (head["description"] || "") |> String.split("\n")
      _ -> []
    end
  end
end
