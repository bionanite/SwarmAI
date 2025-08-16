
defmodule SwarmAI.PlaybookLoader do
  def load!(path) do
    base_dir = Path.join(to_string(:code.priv_dir(:swarm_ai)), "playbooks")
    abs_path = Path.expand(path)
    ext = Path.extname(abs_path)
    cond do
      not String.starts_with?(abs_path, base_dir) -> raise("Invalid playbook path: outside priv/playbooks")
      ext not in [".yml", ".yaml"] -> raise("Invalid playbook extension: must be .yml or .yaml")
      true -> abs_path |> File.read!() |> YamlElixir.read_from_string!()
    end
  end

  def load_with_dag!(path) do
    pb = load!(path)
    allowed_roles = SwarmAI.Orchestrator.roles() |> Map.keys() |> MapSet.new()
    case SwarmAI.DAG.parse(pb, allowed_roles) do
      {:ok, dag} -> {pb, dag}
      {:error, reason} -> raise("Invalid workflow DAG: #{inspect(reason)}")
    end
  end
end
