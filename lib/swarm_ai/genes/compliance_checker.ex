defmodule SwarmAI.Genes.ComplianceChecker do
  @moduledoc """
  Keyword/regex compliance checks with overridable rules.
  
  ## Example Usage
  
      iex> SwarmAI.Genes.ComplianceChecker.check(%{text: "This is safe content"})
      {:ok, %{status: :compliant}}
  """

  @default_blocked ~w(confidential password ssn secret api_key)
  @default_required []

  def spec, do: %{
    id: "core/compliance_checker@1.0.0",
    version: "1.0.0",
    inputs: [:text, :opts],
    outputs: [:status],
    smoke_example: %{text: "This is compliant content", opts: %{}}
  }

  @doc """
  Check text against blocked/required lists and optional regexes.
  opts: %{blocked: [...], required: [...], blocked_regex: ~r/.../i}
  """
  def check(%{text: text, opts: opts}) when is_binary(text) and is_map(opts) do
    _check_internal(text, opts)
  end
  
  def check(%{text: text}) when is_binary(text) do
    _check_internal(text, %{})
  end
  
  def check(_), do: {:error, :invalid_input}
  
  defp _check_internal(text, opts) when is_binary(text) do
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
      true -> {:ok, %{status: :compliant}}
    end
  end
end
