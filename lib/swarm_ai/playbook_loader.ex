
defmodule SwarmAI.PlaybookLoader do
  @moduledoc """
  Enhanced PlaybookLoader with better error handling and validation.
  """
  
  require Logger
  
  def load!(path) do
    case load(path) do
      {:ok, playbook} -> playbook
      {:error, reason} -> raise("Failed to load playbook '#{path}': #{reason}")
    end
  end
  
  def load(path) do
    with {:ok, base_dir} <- get_base_dir(),
         {:ok, abs_path} <- validate_path(path, base_dir),
         {:ok, content} <- read_file(abs_path),
         {:ok, playbook} <- parse_yaml(content, abs_path) do
      {:ok, playbook}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  def load_with_dag!(path) do
    case load_with_dag(path) do
      {:ok, {pb, dag}} -> {pb, dag}
      {:error, reason} -> raise("Failed to load DAG playbook '#{path}': #{reason}")
    end
  end
  
  def load_with_dag(path) do
    with {:ok, pb} <- load(path),
         {:ok, dag} <- validate_dag(pb) do
      {:ok, {pb, dag}}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Private helper functions
  
  defp get_base_dir do
    try do
      base_dir = Path.join(to_string(:code.priv_dir(:swarm_ai)), "playbooks")
      {:ok, base_dir}
    rescue
      _ -> {:error, "Cannot access priv/playbooks directory"}
    end
  end
  
  defp validate_path(path, base_dir) do
    abs_path = Path.expand(path)
    ext = Path.extname(abs_path)
    
    cond do
      not String.starts_with?(abs_path, base_dir) -> 
        {:error, "Invalid path: outside priv/playbooks directory"}
      ext not in [".yml", ".yaml"] -> 
        {:error, "Invalid extension: must be .yml or .yaml"}
      not File.exists?(abs_path) ->
        {:error, "File not found: #{abs_path}"}
      true -> 
        {:ok, abs_path}
    end
  end
  
  defp read_file(abs_path) do
    case File.read(abs_path) do
      {:ok, content} -> {:ok, content}
      {:error, reason} -> {:error, "Failed to read file: #{reason}"}
    end
  end
  
  defp parse_yaml(content, path) do
    try do
      playbook = YamlElixir.read_from_string!(content)
      if is_map(playbook) do
        {:ok, playbook}
      else
        {:error, "Invalid YAML: root must be a map"}
      end
    rescue
      e -> {:error, "YAML parse error in #{Path.basename(path)}: #{Exception.message(e)}"}
    end
  end
  
  defp validate_dag(pb) do
    try do
      allowed_roles = SwarmAI.Orchestrator.roles() |> Map.keys() |> MapSet.new()
      case SwarmAI.DAG.parse(pb, allowed_roles) do
        {:ok, dag} -> {:ok, dag}
        {:error, reason} -> {:error, "Invalid workflow DAG: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "DAG validation failed: #{Exception.message(e)}"}
    end
  end
end
