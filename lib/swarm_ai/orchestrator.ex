
defmodule SwarmAI.Orchestrator do
  alias SwarmAI.AgentRole
  alias SwarmAI.PlaybookLoader
  alias SwarmAI.Policy
  @roles %{
    "tender_scout" => SwarmAI.Agents.TenderScout,
    "bid_analyst" => SwarmAI.Agents.BidAnalyst,
    "proposal_builder" => SwarmAI.Agents.ProposalBuilder,
    "competitor_ad_analyzer" => SwarmAI.Agents.CompetitorAdAnalyzer
  }
  def roles, do: @roles
  def run_playbook!(yaml_path, tenant \\ nil) do
    pb = PlaybookLoader.load!(yaml_path)
    case detect_engine(pb) do
      :dag -> SwarmAI.DAGRunner.run(yaml_path, tenant)
      :linear ->
        base_ctx = %{
          allow: (pb["policies"]["allowlist"] || []),
          budget: ((pb["policies"]["budgets"]["default_tokens_per_day"] || 50000)),
          approvals: Enum.map((pb["policies"]["approvals"] || []), fn s ->
            case s do
              "proposal_build" -> :proposal_build
              other -> {:unknown, other}
            end
          end)
        }
        llm_from_pb = extract_llm(pb)
        llm_from_tenant = tenant_llm(tenant)
        ctx = Map.put(base_ctx, :llm, Map.merge(llm_from_tenant, llm_from_pb, fn _k,v1,v2 -> v2 || v1 end))
        steps = (pb["workflow"] || %{})["steps"] || []
        maxc = (pb["workflow"] || %{})["max_concurrency"] || 8
        cond do
          steps == [] -> [%{"error"=>"No workflow steps defined"}]
          true ->
            first = hd(steps)
            urls = [get_in(first, ["params","url"]) || "https://www.python.org/"]
            Enum.each(urls, fn url -> Policy.ensure_allowed!(url, ctx.allow) end)
            Task.async_stream(urls, fn url -> exec(steps, %{"url"=>url}, ctx) end, max_concurrency: maxc)
            |> Enum.map(fn {:ok, r} -> r end)
        end
    end
  end
  defp exec([step|rest], acc, ctx) do
    role = Map.fetch!(@roles, step["role"])
    input = Map.merge(acc, step["params"] || %{}) |> to_safe_keys()
    case AgentRole.with(input, ctx, role) do
      {:ok, %{ctx: next_ctx} = out} -> next(rest, Map.delete(out, :ctx), next_ctx)
      {:ok, out} -> next(rest, out, ctx)
      {:error, e} -> %{"error"=>e}
    end
  end
  defp exec([], acc, _ctx), do: acc
  defp next(rest, out, ctx), do: exec(rest, out |> stringify_keys(), ctx)
  # keep keys as strings to avoid atom leaks
  defp stringify_keys(map), do: for({k,v} <- map, into: %{}, do: {to_string(k), v})
  defp to_safe_keys(map), do: for({k,v} <- map, into: %{}, do: {safe_to_atom(k), v})
  defp safe_to_atom(k) when is_atom(k), do: k
  defp safe_to_atom(k) when is_binary(k) do
    try do
      String.to_existing_atom(k)
    rescue
      ArgumentError -> k
    end
  end
  defp extract_llm(pb) do
    budgets = (pb["policies"] || %{})["budgets"] || %{}
    llm = (pb["llm"] || %{})
    %{
      enabled: Map.get(llm,"enabled"),
      provider: (case Map.get(llm,"provider") do "openai"->:openai; "anthropic"->:anthropic; _->nil end),
      api_key: Map.get(llm,"api_key"),
      model: Map.get(llm,"model"),
      daily_usd_cap: budgets["llm_max_cost_usd"],
      price_per_1k_usd: budgets["llm_price_per_1k_tokens_usd"],
      spend_usd: 0.0
    }
  end
  def detect_engine(pb) do
    engine = get_in(pb, ["workflow","engine"]) || ""
    steps = get_in(pb, ["workflow","steps"]) || []
    cond do
      engine == "dag" -> :dag
      Enum.any?(steps, &Map.has_key?(&1, "deps")) -> :dag
      Enum.all?(steps, fn s -> is_binary(s["id"]) end) and steps != [] -> :dag
      true -> :linear
    end
  end
  defp tenant_llm(nil), do: %{enabled: false, spend_usd: 0.0}
  defp tenant_llm(_t), do: %{enabled: false, spend_usd: 0.0} # simple demo; wire real DB later
end
