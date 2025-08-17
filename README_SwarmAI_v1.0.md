# SwarmAI v1.0 (LLM-Integrated)

SwarmAI is a **multi-agent AI automation platform** with:
- DNA-style reusable agent roles
- Industry-specific playbooks
- LLM integration (OpenAI/Anthropic) with per-playbook enable, hard cost caps, and fallback
- Dockerized for quick local launch

---

## 🚀 Quick Start

### 1. Prerequisites
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed & running
- [Make](https://www.gnu.org/software/make/) installed (comes with most dev setups)

---

### 2. Clone or Extract
If you downloaded the ZIP, extract it:
```
unzip SwarmAI_v1.0_full_LLMintegrated.zip
cd SwarmAI_v1.0
```

---

### 3. Configure Environment
Copy the example `.env` file:
```bash
cp .env.example .env
```

Generate a secret key and add it to `.env`:
```bash
make gen-secret
```
Paste the generated value into:
```
SECRET_KEY_BASE=your_generated_secret
```

(Optional) Add your LLM key for AI features:
```
OPENAI_API_KEY=your_openai_key_here
```

---

### 4. Launch SwarmAI
```bash
make up
```
This will:
- Build and run the app in Docker
- Start Postgres
- Run the release setup (demo seed)

---

### 5. Open the Control Room
Visit:
```
http://localhost:4000
```
Default view shows the Control Room UI.

---

### 6. Run a Playbook
From Control Room:
1. Keep the path as:
   ```
   priv/playbooks/security.yml
   ```
2. Click **Run Playbook**.

Or via API:
```bash
curl -X POST http://localhost:4000/api/jobs   -H 'Content-Type: application/json'   -d '{"playbook":"priv/playbooks/security.yml"}'
```

---

### 7. Enable LLM in a Playbook
To use OpenAI/Anthropic with hard cost caps:
Edit `priv/playbooks/security.yml`:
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
Restart:
```bash
make down && make up
```

---

### 8. Stop SwarmAI
```bash
make down
```

---

## 📁 Key Files
- `priv/playbooks/security.yml` — example Security Services workflow
- `lib/swarm_ai/agents/` — agent role definitions
- `priv/gene_registry.yaml` — machine-readable registry of genes/roles
- `lib/swarm_ai/planner.ex` — LLM-assisted planner that proposes DAG playbooks; plans are validated before run

---

## 🧭 DAG Workflows (Advanced)

SwarmAI supports both linear and DAG engines. The engine is auto-detected, but you can force DAG by adding `engine: "dag"` under `workflow:`.

Example DAG playbook snippet:

```yaml
workflow:
  engine: "dag"
  max_concurrency: 2
  steps:
    - id: fetch
      role: tender_scout
      params: { url: "https://www.python.org/" }
      deps: []
    - id: analyze
      role: bid_analyst
      deps: ["fetch"]
    - id: propose
      role: proposal_builder
      params: { client: "GuardianFM" }
      deps: ["analyze"]
```

Rules:
- Each step must have a unique string `id` and a `role`.
- `deps` defaults to an empty list. Cycles are rejected.
- `max_concurrency` limits parallel node execution.

The orchestrator auto-selects the engine based on `engine` or the presence of `deps`/`id`. Linear playbooks continue to work unchanged.
- `lib/swarm_ai/genes/` — reusable logic modules
- `lib/swarm_ai/genes/llm.ex` — LLM integration with caps & fallback

---

## 🛡️ Notes
- LLM usage is optional — disabled by default.
- When caps are exceeded or LLM is off, agents use deterministic summaries.
- For production, store API keys securely (not in `.env`).

---

**Enjoy automating with SwarmAI!** 🚀
