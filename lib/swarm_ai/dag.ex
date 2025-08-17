defmodule SwarmAI.DAG do
  @moduledoc """
  DAG representation and parser for playbook workflows.

  YAML shape (example):

    workflow:
      max_concurrency: 8
      steps:
        - id: fetch
          role: "tender_scout"
          params: { url: "https://example.com" }
          deps: []
        - id: analyze
          role: "bid_analyst"
          params: { text_key: "text" }
          deps: ["fetch"]

  • Each step must have a unique string `id` and a string `role`.
  • `deps` defaults to [] when omitted.
  • Cycles are rejected.
  • `max_concurrency` defaults to 8.

  Role validation can be performed by passing a set of allowed role names
  to `parse/2`. If not provided, roles are only checked for presence.
  """

  defmodule Node do
    @moduledoc false
    defstruct id: nil, role: nil, params: %{}, deps: []
  end

  defstruct nodes: %{}, roots: [], max_concurrency: 8

  @type t :: %__MODULE__{
          nodes: %{optional(String.t()) => Node.t()},
          roots: [String.t()],
          max_concurrency: pos_integer()
        }

  @spec parse(map()) :: {:ok, t()} | {:error, term()}
  def parse(%{} = playbook), do: parse(playbook, nil)

  @spec parse(map(), MapSet.t() | nil) :: {:ok, t()} | {:error, term()}
  def parse(%{} = playbook, allowed_roles) do
    steps = get_in(playbook, ["workflow", "steps"]) || []
    maxc = get_in(playbook, ["workflow", "max_concurrency"]) || 8

    with :ok <- ensure_list(steps),
         {:ok, nodes} <- build_nodes(steps, allowed_roles),
         :ok <- validate_deps_exist(nodes),
         :ok <- validate_acyclic(nodes) do
      roots = nodes |> Enum.filter(fn {_id, n} -> n.deps == [] end) |> Enum.map(fn {id, _} -> id end)
      {:ok, %__MODULE__{nodes: nodes, roots: roots, max_concurrency: max(1, maxc)}}
    end
  end

  @spec parse!(map()) :: t()
  def parse!(%{} = playbook) do
    case parse(playbook) do
      {:ok, dag} -> dag
      {:error, reason} -> raise("DAG parse error: #{inspect(reason)}")
    end
  end

  defp ensure_list(l) when is_list(l), do: :ok
  defp ensure_list(_), do: {:error, :steps_not_list}

  defp build_nodes(steps, allowed_roles) do
    ids = steps |> Enum.map(&Map.get(&1, "id"))
    if Enum.any?(ids, &(!is_binary(&1))) do
      {:error, :missing_or_nonstring_id}
    else
      case find_dup(ids) do
        nil ->
          nodes =
            steps
            |> Enum.map(fn step ->
              id = step["id"]
              role = step["role"]
              params = step["params"] || %{}
              deps = step["deps"] || []
              {id, %Node{id: id, role: role, params: params, deps: deps}}
            end)
            |> Map.new()

          with :ok <- validate_roles_present(nodes),
               :ok <- maybe_validate_roles_allowed(nodes, allowed_roles),
               :ok <- validate_deps_shape(nodes) do
            {:ok, nodes}
          end

        dup -> {:error, {:duplicate_id, dup}}
      end
    end
  end

  defp validate_roles_present(nodes) do
    case Enum.find(nodes, fn {_id, n} -> not is_binary(n.role) or n.role == "" end) do
      nil -> :ok
      {bad_id, _} -> {:error, {:missing_role, bad_id}}
    end
  end

  defp maybe_validate_roles_allowed(_nodes, nil), do: :ok
  defp maybe_validate_roles_allowed(nodes, %MapSet{} = allowed) do
    case Enum.find(nodes, fn {_id, n} -> not MapSet.member?(allowed, n.role) end) do
      nil -> :ok
      {bad_id, n} -> {:error, {:role_not_allowed, {bad_id, n.role}}}
    end
  end

  defp validate_deps_shape(nodes) do
    case Enum.find(nodes, fn {_id, n} -> not is_list(n.deps) or Enum.any?(n.deps, &(!is_binary(&1))) end) do
      nil -> :ok
      {bad_id, _} -> {:error, {:invalid_deps, bad_id}}
    end
  end

  defp validate_deps_exist(nodes) do
    ids = Map.keys(nodes) |> MapSet.new()
    case Enum.find(nodes, fn {_id, n} -> Enum.any?(n.deps, fn d -> not MapSet.member?(ids, d) end) end) do
      nil -> :ok
      {bad_id, n} -> {:error, {:missing_dep, {bad_id, n.deps}}}
    end
  end

  defp validate_acyclic(nodes) do
    graph = Enum.into(nodes, %{}, fn {id, n} -> {id, n.deps} end)
    case has_cycle?(graph) do
      true -> {:error, :cycle_detected}
      false -> :ok
    end
  end

  defp has_cycle?(graph) do
    visit_states = :maps.new()
    Enum.any?(Map.keys(graph), fn node -> 
      {has_cycle, _} = dfs_cycle?(node, graph, visit_states)
      has_cycle
    end)
  end

  # DFS with recursion stack detection - Fixed to properly track state
  defp dfs_cycle?(node, graph, visit_states) do
    case Map.get(visit_states, node, :unvisited) do
      :visiting -> 
        {true, visit_states}  # Cycle detected
      :visited -> 
        {false, visit_states}  # Already processed, no cycle
      :unvisited ->
        # Mark as visiting
        visit_states = Map.put(visit_states, node, :visiting)
        deps = Map.get(graph, node, [])
        
        # Check all dependencies for cycles
        {has_cycle, final_states} = Enum.reduce_while(deps, {false, visit_states}, fn dep, {_cycle, states} ->
          case dfs_cycle?(dep, graph, states) do
            {true, new_states} -> {:halt, {true, new_states}}
            {false, new_states} -> {:cont, {false, new_states}}
          end
        end)
        
        if has_cycle do
          {true, final_states}
        else
          # Mark as visited and return
          final_states = Map.put(final_states, node, :visited)
          {false, final_states}
        end
    end
  end

  defp find_dup(list) do
    list
    |> Enum.reduce_while({MapSet.new(), nil}, fn x, {set, _} ->
      if MapSet.member?(set, x), do: {:halt, {set, x}}, else: {:cont, {MapSet.put(set, x), nil}}
    end)
    |> elem(1)
  end
end


