defmodule SwarmAI.Genes.DocumentGenerator do
  @moduledoc """
  Generates documents from EEx templates; can write to disk.
  """
  require EEx

  @doc """
  Render a string template with assigns (map).
  """
  def render_string!(template_str, assigns) when is_binary(template_str) and is_map(assigns) do
    EEx.eval_string(template_str, assigns: assigns)
  end

  @doc """
  Render template string and write to path (returns {:ok, path}).
  """
  def render_to_file!(template_str, assigns, path) do
    content = render_string!(template_str, assigns)
    File.write!(path, content)
    {:ok, path}
  end
end
