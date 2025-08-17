
.PHONY: up down logs seed gen-secret
up:
	docker compose --env-file .env up -d --build
	docker compose exec app bin/swarm_ai eval "SwarmAI.ReleaseTasks.db_setup()"
logs:
	docker compose logs -f --tail=200
down:
	docker compose down -v
seed:
	docker compose exec app bin/swarm_ai eval "SwarmAI.ReleaseTasks.seed()"
gen-secret:
	elixir -e 'IO.puts(:crypto.strong_rand_bytes(48)|>Base.encode64())'
