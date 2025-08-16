
defmodule SwarmAI.LLM.Providers.Anthropic do
  def chat(%{api_key: key, model: model, prompt: prompt, temperature: temp}) do
    chat(%{api_key: key, model: model, prompt: prompt, temperature: temp}, 0.3)
  end
  
  def chat(%{api_key: key, model: model, prompt: prompt}, temp \\ 0.3) do
    url = "https://api.anthropic.com/v1/messages"
    headers = [{"x-api-key", key},{"anthropic-version","2023-06-01"},{"content-type","application/json"}]
    body = %{"model"=>model,"max_tokens"=>512,"temperature"=>temp,"messages"=>[%{"role"=>"user","content"=>prompt}]}
    resp = Req.post!(url: url, headers: headers, json: body, receive_timeout: 30_000, retry: :transient).body
    content = (resp["content"] || [%{}]) |> List.first() |> Map.get("text","")
    usage = resp["usage"] || %{} # %{input_tokens, output_tokens}
    {:ok, %{content: content, usage: usage}}
  rescue e -> {:error, Exception.message(e)} end
end
