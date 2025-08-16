
# SwarmAI v1.0 (with LLM integration)

Slim runnable bundle with agents, playbooks, and LLM caps/fallbacks.

## Run
1) `cp .env.example .env`
2) `make gen-secret` → paste into `.env` as `SECRET_KEY_BASE`
3) `make up`
4) open http://localhost:4000

## LLM
- Default is disabled. Enable per-playbook in YAML (`llm.enabled: true`) and set `provider` + `model`.
- Hard cap via `policies.budgets.llm_max_cost_usd` and price via `llm_price_per_1k_tokens_usd`.
- Falls back automatically if cap would be exceeded or if keys are absent.
