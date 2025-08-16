
defmodule SwarmAI.Policy do
  def allowed_host?(url, allow) do
    uri = URI.parse(url)
    host = uri.host
    scheme = uri.scheme
    ip = (host && :inet.parse_address(String.to_charlist(host)) |> case do {:ok, addr} -> addr; _ -> nil end)
    private_ip? = case ip do
      {10,_,_,_} -> true
      {172,a,_,_} when a >= 16 and a <= 31 -> true
      {192,168,_,_} -> true
      {127,_,_,_} -> true
      {0,0,0,0} -> true
      {_,_,_,_,_,_,_,_} -> true # treat v6 as private unless explicitly allowed by hostname
      _ -> false
    end
    scheme in ["http","https"] and host in allow and not private_ip?
  end
  def ensure_allowed!(url, allow), do:
    if(allowed_host?(url, allow), do: :ok, else: raise("Host not allowlisted: #{url}"))
  def charge!(%{budget: b}=ctx, cost) when is_number(b) and b >= cost, do: %{ctx | budget: b - cost}
  def charge!(_ctx, _), do: raise("Budget exceeded")
  def require_approval!(ctx, tag) do
    if Map.get(ctx, :approvals, []) |> Enum.member?(tag), do: :ok, else: raise("Approval required: #{tag}")
  end
  def llm_charge!(ctx, cost_usd) do
    llm = Map.get(ctx, :llm, %{})
    cap = Map.get(llm, :daily_usd_cap, 0) || 0
    spend = Map.get(llm, :spend_usd, 0) || 0
    if cap > 0 and spend + cost_usd > cap, do: raise("LLM daily cap exceeded"), else: put_in(ctx.llm[:spend_usd], spend + cost_usd)
  end
end
