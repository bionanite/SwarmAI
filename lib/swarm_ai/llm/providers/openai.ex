
defmodule SwarmAI.LLM.Providers.OpenAI do
  def chat(%{api_key: key, model: model, prompt: prompt, temperature: temp}) do
    chat(%{api_key: key, model: model, prompt: prompt, temperature: temp}, 0.3)
  end
  
  def chat(%{api_key: key, model: model, prompt: prompt}, temp \\ 0.3) do
    url = "https://api.openai.com/v1/chat/completions"
    headers = [{"authorization", "Bearer " <> key}, {"content-type", "application/json"}]
    body = %{"model"=>model,"messages"=>[%{"role"=>"system","content"=>"You are concise."},%{"role"=>"user","content"=>prompt}],"temperature"=>temp}
    resp = Req.post!(url: url, headers: headers, json: body, receive_timeout: 30_000, retry: :transient).body
    content = get_in(resp, ["choices", Access.at(0), "message", "content"]) || ""
    usage = get_in(resp, ["usage"]) || %{}
    {:ok, %{content: content, usage: usage}}
  rescue e -> {:error, Exception.message(e)} end
end
