defmodule SwarmAI.Genes.ComplianceChecker do
  @moduledoc """Keyword/regex compliance checks with overridable rules."""

  @default_blocked ~w(confidential password ssn secret api_key)
  @default_required []

  @doc """Check text against blocked/required lists and optional regexes.
  opts: %{blocked: [...], required: [...], blocked_regex: ~r/.../i}
  """
  def check(text, opts \\ %{}) when is_binary(text) do
    blocked = Map.get(opts, :blocked, @default_blocked)
    required = Map.get(opts, :required, @default_required)
    blocked_re = Map.get(opts, :blocked_regex)

    low = String.downcase(text)

    blocked_hits = Enum.filter(blocked, &String.contains?(low, &1))
    required_missing = Enum.filter(required, &(not String.contains?(low, &1)))
    rx_hit = case blocked_re do
      %Regex{} -> Regex.scan(blocked_re, text)
      _ -> []
    end

    cond do
      blocked_hits != [] -> {:error, {:blocked_terms, blocked_hits}}
      rx_hit != [] -> {:error, {:blocked_regex, length(rx_hit)}}
      required_missing != [] -> {:error, {:required_missing, required_missing}}
      true -> {:ok, :compliant}
    end
  end
end
