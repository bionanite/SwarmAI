defmodule SwarmAI.Planner do
  @moduledoc """
  LLM-assisted planner that proposes a DAG playbook given a user goal and a gene registry.
  The proposal is validated strictly before being returned.
  """

  alias SwarmAI.Genes.LLM
  alias SwarmAI.DAG

  def propose_playbook(goal_text, opts \\ %{}) when is_binary(goal_text) do
    with {:ok, registry} <- load_gene_registry(),
         {:ok, llm_ctx} <- build_llm_context(opts),
         {:ok, content} <- generate_plan(goal_text, registry, llm_ctx),
         {:ok, yaml_content} <- extract_and_validate_yaml(content) do
      {:ok, yaml_content}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_plan}
    end
  end
  
  defp load_gene_registry do
    try do
      registry_path = priv_path("gene_registry.yaml")
      case File.read(registry_path) do
        {:ok, content} -> {:ok, content}
        {:error, _} -> {:error, "Failed to load gene registry"}
      end
    rescue
      _ -> {:error, "Gene registry not accessible"}
    end
  end
  
  defp build_llm_context(opts) do
    api_key = System.get_env("OPENAI_API_KEY") || Map.get(opts, :api_key)
    model = System.get_env("OPENAI_MODEL") || Map.get(opts, :model) || "gpt-4o-mini"
    
    if api_key do
      llm_ctx = %{
        llm: %{
          enabled: true,
          provider: :openai,
          api_key: api_key,
          model: model,
          daily_usd_cap: Map.get(opts, :daily_cap, 1.0),
          price_per_1k_usd: Map.get(opts, :price_per_1k, 0.005),
          spend_usd: 0.0
        }
      }
      {:ok, llm_ctx}
    else
      {:error, "OpenAI API key not configured"}
    end
  end
  
  defp generate_plan(goal_text, registry, llm_ctx) do
    try do
      prompt = build_prompt(goal_text, registry, %{})
      {content, _ctx} = LLM.summarize(prompt, 6, llm_ctx)
      {:ok, content}
    rescue
      e -> {:error, "Failed to generate plan: #{Exception.message(e)}"}
    end
  end
  
  defp extract_and_validate_yaml(content) do
    yaml_content = extract_yaml_block(content)
    with {:ok, pb} <- decode_yaml(yaml_content),
         {:ok, _dag} <- DAG.parse(pb, allowed_roles()) do
      {:ok, yaml_content}
    else
      {:error, reason} -> {:error, "YAML validation failed: #{inspect(reason)}"}
      _ -> {:error, "Invalid YAML structure"}
    end
  end

  defp allowed_roles do
    SwarmAI.Orchestrator.roles() |> Map.keys() |> MapSet.new()
  end

  defp decode_yaml(yaml) when is_binary(yaml) do
    try do
      {:ok, YamlElixir.read_from_string!(yaml)}
    rescue
      _ -> {:error, :yaml_parse_error}
    end
  end

  defp build_prompt(goal, registry_yaml, _opts) do
    ~s|
You are a planning assistant. Given the following gene/role registry and a user goal,
propose a complete SwarmAI playbook in YAML format.

Available roles from registry:
- tender_scout: Fetch a page and extract readable text (requires: url)
- bid_analyst: Estimate tender value and score (requires: text)  
- proposal_builder: Summarize and draft a proposal (requires: text, client)
- competitor_ad_analyzer: Analyze competitor ad page (requires: url, brand)

YAML Schema (adapt roles and params based on the goal):
```yaml
policies:
  allowlist: ["relevant-domain.com"]
  budgets:
    llm_max_cost_usd: 0.10
  approvals: []

workflow:
  engine: "dag"
  max_concurrency: 2
  steps:
    - id: "step1"
      role: "choose_appropriate_role"
      params:
        # Add required params for the chosen role
      deps: []
    - id: "step2"
      role: "choose_next_role"
      params:
        # Add required params
      deps: ["step1"]
    # Add more steps as needed (2-4 steps total)
```

Registry (YAML):
---
#{registry_yaml}
---

Goal:
#{goal}

Instructions:
- Analyze the goal and choose the most appropriate roles from the registry
- Create a logical workflow where each step builds on previous ones
- Use realistic URLs in allowlist and params (not example.com)
- Include all required parameters for each role
- Create 2-4 steps that accomplish the goal
- Return ONLY the YAML wrapped in triple backticks
    |
  end

  defp extract_yaml_block(content) do
    # Extract YAML from triple backticks
    case Regex.run(~r/```(?:yaml)?\n([\s\S]*?)\n```/m, content) do
      [_, yaml] -> yaml
      _ -> content  # fallback to full content if no backticks found
    end
  end

  defp priv_path(rel) when is_binary(rel) do
    # Compute at runtime to avoid stale compile-time paths in releases
    Application.app_dir(:swarm_ai, Path.join(["priv", rel]))
  end
end


