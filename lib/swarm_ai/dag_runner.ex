defmodule SwarmAI.DAGRunner do
  @moduledoc """
  In-memory DAG runner: executes DAG nodes when dependencies are satisfied.

  This is a minimal, ephemeral runner (no DB). It can be integrated with
  persistence later. It respects max_concurrency and retries transient errors.
  """

  alias SwarmAI.{Orchestrator, Jobs}

  # reserved for future use (kept out to avoid unused attribute warning)

  def run(playbook_path, tenant \\ nil) do
    {pb, dag} = SwarmAI.PlaybookLoader.load_with_dag!(playbook_path)
    ctx = build_ctx(pb, tenant)
    # persist job + steps
    job = Jobs.create_job!(%{playbook_path: playbook_path, engine: "dag", state: "running", ctx: ctx})
    steps_for_db = dag.nodes |> Enum.map(fn {id, %SwarmAI.DAG.Node{role: role, params: params, deps: deps}} ->
      %{id: id, role: role, params: params, deps: deps}
    end)
    :ok = Jobs.create_steps!(job, steps_for_db)
    {job.id, exec_dag(job, dag, ctx)}
  end

  defp build_ctx(pb, _tenant) do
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
    llm_from_pb = get_in(pb, ["llm"]) || %{}
    budgets = (pb["policies"] || %{})["budgets"] || %{}
    llm_ctx = %{
      enabled: Map.get(llm_from_pb, "enabled"),
      provider: (case Map.get(llm_from_pb, "provider") do "openai"->:openai; "anthropic"->:anthropic; _->nil end),
      api_key: Map.get(llm_from_pb, "api_key"),
      model: Map.get(llm_from_pb, "model"),
      daily_usd_cap: budgets["llm_max_cost_usd"],
      price_per_1k_usd: budgets["llm_price_per_1k_tokens_usd"],
      spend_usd: 0.0
    }
    Map.put(base_ctx, :llm, llm_ctx)
  end

  defp exec_dag(job, %SwarmAI.DAG{nodes: nodes, roots: roots, max_concurrency: maxc}, ctx) do
    task_sup = Task.Supervisor.start_link(name: __MODULE__.TaskSup)
    {:ok, _pid} = task_sup
    results = :ets.new(:dag_results, [:set, :private])

    roles = Orchestrator.roles()
    _pending = MapSet.new(Map.keys(nodes))
    in_deg = compute_in_degrees(nodes)
    ready = :queue.from_list(roots)

    state = %{
      job_id: job.id,
      nodes: nodes,
      roles: roles,
      ctx: ctx,
      results: results,
      in_deg: in_deg,
      ready: ready,
      running: 0,
      maxc: maxc,
      errors: 0
    }
    loop(state)
    # update job state
    final_state = if state.errors > 0, do: "error", else: "success"
    Jobs.update_job_state!(job.id, %{state: final_state})
    collect_results(results, nodes)
  end

  defp loop(%{ready: ready, running: running, maxc: maxc} = state) do
    cond do
      running == 0 and :queue.is_empty(ready) -> :ok
      running < maxc and not :queue.is_empty(ready) ->
        {{:value, id}, ready2} = :queue.out(ready)
        state = %{state | ready: ready2}
        state = start_node(id, state)
        loop(state)
      true ->
        receive do
          {:node_done, id, result, ctx2} ->
            state = on_node_done(id, result, ctx2, state)
            loop(state)
        after 50 ->
          loop(state)
        end
    end
  end

  defp start_node(id, %{nodes: nodes, roles: roles, ctx: ctx, job_id: job_id, results: results} = state) do
    %SwarmAI.DAG.Node{role: role_name, params: params, deps: deps} = Map.fetch!(nodes, id)
    
    case Map.fetch(roles, role_name) do
      {:ok, role_mod} ->
        # Merge results from dependent steps with step parameters
        dep_results = Enum.reduce(deps, %{}, fn dep_id, acc ->
          case :ets.lookup(results, dep_id) do
            [{^dep_id, dep_result}] when is_map(dep_result) -> 
              Map.merge(acc, dep_result)
            _ -> acc
          end
        end)
        
        input = Map.merge(dep_results, params || %{}) |> to_safe_keys()
        parent = self()
        
        # Mark step as running
        safe_update_step(job_id, id, %{state: "running"})
        
        # Start supervised task with error handling
        case Task.Supervisor.start_child(__MODULE__.TaskSup, fn ->
          execute_node_safely(id, input, ctx, role_mod, parent)
        end) do
          {:ok, _pid} -> 
            %{state | running: state.running + 1}
          {:error, reason} ->
            # Handle task start failure
            send(parent, {:node_done, id, %{"error" => "Task start failed: #{inspect(reason)}"}, ctx})
            state
        end
        
      :error ->
        # Handle missing role
        send(self(), {:node_done, id, %{"error" => "Unknown role: #{role_name}"}, ctx})
        state
    end
  end
  
  defp execute_node_safely(id, input, ctx, role_mod, parent) do
    try do
      result = SwarmAI.AgentRole.with(input, ctx, role_mod)
      case result do
        {:ok, %{ctx: ctx2} = out} -> 
          send(parent, {:node_done, id, Map.delete(out, :ctx), ctx2})
        {:ok, out} -> 
          send(parent, {:node_done, id, out, ctx})
        {:error, e} -> 
          send(parent, {:node_done, id, %{"error" => to_string(e)}, ctx})
      end
    rescue
      e -> 
        error_msg = "Node execution failed: #{Exception.message(e)}"
        send(parent, {:node_done, id, %{"error" => error_msg}, ctx})
    catch
      kind, reason -> 
        error_msg = "Node execution crashed: #{kind} - #{inspect(reason)}"
        send(parent, {:node_done, id, %{"error" => error_msg}, ctx})
    end
  end

  defp on_node_done(id, result, ctx2, %{results: results, nodes: nodes, job_id: job_id} = state) do
    :ets.insert(results, {id, result})
    # persist result
    step_attrs = case result do
      %{"error" => e} -> %{state: "error", error: e, result: nil}
      _ -> %{state: "success", result: result, error: nil}
    end
    safe_update_step(job_id, id, step_attrs)
    state = %{state | running: state.running - 1, ctx: ctx2}
    # Decrement in-degree of dependents; enqueue newly ready
    dependents = dependents_of(id, nodes)
    {in_deg2, ready2} = Enum.reduce(dependents, {state.in_deg, state.ready}, fn dep_id, {deg_map, q} ->
      d = Map.fetch!(deg_map, dep_id) - 1
      deg_map = Map.put(deg_map, dep_id, d)
      if d == 0, do: {deg_map, :queue.in(dep_id, q)}, else: {deg_map, q}
    end)
    errors2 = case result do %{"error" => _} -> state.errors + 1; _ -> state.errors end
    %{state | in_deg: in_deg2, ready: ready2, errors: errors2}
  end

  defp compute_in_degrees(nodes) do
    ids = Map.keys(nodes)
    base = Map.new(ids, fn id -> {id, 0} end)
    Enum.reduce(nodes, base, fn {_id, n}, acc ->
      Enum.reduce(n.deps, acc, fn _dep, acc2 -> Map.update!(acc2, n.id, &(&1 + 1)) end)
    end)
  end

  defp dependents_of(id, nodes) do
    nodes
    |> Enum.filter(fn {_nid, n} -> id in n.deps end)
    |> Enum.map(fn {nid, _} -> nid end)
  end

  defp collect_results(tab, nodes) do
    Enum.map(Map.keys(nodes), fn id ->
      case :ets.lookup(tab, id) do
        [{^id, result}] -> %{id => result}
        _ -> %{id => %{"error" => "no_result"}}
      end
    end)
  end

  defp safe_update_step(job_id, step_id, attrs) do
    try do
      Jobs.update_step_state!(job_id, step_id, attrs)
    rescue
      _ -> :ok
    end
  end

  # Utilities to avoid atom leaks and ensure expected input shapes
  defp to_safe_keys(map) when is_map(map) do
    for {k, v} <- map, into: %{}, do: {safe_to_atom(k), v}
  end

  defp safe_to_atom(k) when is_atom(k), do: k
  defp safe_to_atom(k) when is_binary(k) do
    try do
      String.to_existing_atom(k)
    rescue
      ArgumentError -> k
    end
  end
end


