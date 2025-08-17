defmodule SwarmAI.Genes.AuditLogger do
  @moduledoc """
  JSONL audit log writer to file path (env: SWARMAI_AUDIT_LOG, default: ./audit.log).
  """

  def log(event, meta \\ %{}) when is_binary(event) and is_map(meta) do
    path = System.get_env("SWARMAI_AUDIT_LOG") || "audit.log"
    line = Jason.encode!(%{ts: DateTime.utc_now() |> DateTime.to_iso8601(), event: event, meta: meta}) <> "\n"
    :ok = File.write(path, line, [:append])
    :ok
  end
end
