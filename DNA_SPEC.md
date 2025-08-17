
# 🧬 SwarmAI DNA Specification

This document defines the **naming convention**, **DNA manifests**, **QA evaluators**, and **deployment setup** for SwarmAI.

---

## 1. What Are Genes?
- **Genes** are atomic logic units in SwarmAI (like reusable DNA building blocks).
- **Agents** are composed of genes.
- **Playbooks** define which agents run and when.

Genes must:
- Declare clear **inputs** and **outputs**
- Return only `{:ok, map}` or `{:error, term}`
- Be reusable across industries

---

## 2. DNA-Based Naming Convention

### Format
```
<category>/<gene_name>@<semver>
```

- `category`: lowercase (e.g., `core`, `language`, `web`, `quant`)
- `gene_name`: lowercase snake_case (e.g., `audit_logger`)
- `@<semver>`: semantic version (e.g., `1.0.0`)

### Example
```
ID:       core/audit_logger@1.0.0
Module:   SwarmAI.Genes.Core.AuditLogger
File:     lib/swarmai/genes/core/audit_logger.ex
```

### spec/0 Contract
```elixir
def spec, do: %{
  id: "core/audit_logger@1.0.0",
  version: "1.0.0",
  inputs: [:event, :data, :path],
  outputs: [:ok]
}
```

---

## 3. DNA Manifests

Agents declare required genes in YAML:

```yaml
dna_id: finance/agent.accountant@1.0.0
version: 1.0.0
requires:
  - { id: core/csv_parser@0.1.0 }
  - { id: language/document_generator@1.0.0 }
  - { id: core/audit_logger@1.0.0 }
  - { id: core/real_time_analytics@1.0.0 }
```

---

## 4. QA Evaluators

### Gene Evaluator
- Ensures `id` format is valid
- Confirms `spec.version == id.version`
- Module and file path match DNA ID
- Optional smoke test via `:smoke_example`

Run:
```bash
mix swarmai.qa.gene MODULE=SwarmAI.Genes.Core.AuditLogger
```

### Agent Evaluator
- Runs agent with default params
- Validates return shape and artifacts

Run:
```bash
mix swarmai.qa.agent ROLE=accountant
```

### Linter
Check all genes:
```bash
mix swarmai.lint.genes
```

Reports are written under `out/qa/`.

---

## 5. Gene Testing Hub

A browser interface exists for testing genes at `/genes`.

- Preconfigured inputs per gene
- Supports external API genes
- Displays structured outputs

Example input for `AuditLogger`:
```json
{ "event": "test_run", "data": {"user":"Sheraz"} }
```

---

## 6. LLM Integration

Optional LLM gene with hard cost caps:

```yaml
llm:
  enabled: true
  provider: "openai"
  model: "gpt-4o-mini"
policies:
  budgets:
    llm_max_cost_usd: 2.00
    llm_price_per_1k_tokens_usd: 0.005
```

Fallback to deterministic logic when disabled.

---

## 7. Deployment Setup

SwarmAI ships with Docker + Compose:

```yaml
services:
  db:
    image: postgres:15
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
      POSTGRES_DB: swarm_ai_prod

  app:
    build: .
    depends_on: [db]
    environment:
      MIX_ENV: prod
      DATABASE_URL: ecto://postgres:postgres@db:5432/swarm_ai_prod
      PHX_SERVER: true
    ports: ["4000:4000"]
```

Run:
```bash
make gen-secret
make up
# open http://localhost:4000
```

---

## 8. Advanced Features
- **DAG Playbooks** with dependencies and concurrency
- **Natural Language Orchestrator** maps prompts to agents
- **Control Room UI** for playbooks and genes

---

## 9. Example DNA

**Stock Analyst Agent**
```yaml
dna_id: finance/agent.stock_analyst@1.0.0
version: 1.0.0
requires:
  - { id: quant/ta_indicators@1.0.0 }
  - { id: language/document_generator@1.0.0 }
  - { id: core/audit_logger@1.0.0 }
  - { id: core/real_time_analytics@1.0.0 }
```

**Prompt → Agent Mapping**
- “Generate signals for AAPL, TSLA” → runs Stock Analyst with `{symbols: ["AAPL","TSLA"]}`

---

## 10. Standards Recap
- IDs: `category/gene_name@version`
- Deterministic return shape
- File writes only in `out/`
- AuditLogger used for all logs
- RealTimeAnalytics counters updated per agent

---

✅ With this spec:
- Genes are reusable and deterministic
- Agents are composable via DNA
- QA gates enforce quality
- Deployment is consistent
