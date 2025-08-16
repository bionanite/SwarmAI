defmodule SwarmAI.Genes.DataValidator do
  @moduledoc """
  Validates a map against simple rules.
  
  ## Example Usage
  
      iex> rules = %{name: %{required: true, type: :string, min: 2}}
      iex> SwarmAI.Genes.DataValidator.validate(%{data: %{name: "John"}, rules: rules})
      {:ok, %{name: "John"}}
  """
  
  def spec, do: %{
    id: "core/data_validator@1.0.0",
    version: "1.0.0",
    inputs: [:data, :rules],
    outputs: [:validated_data],
    smoke_example: %{
      data: %{name: "test"}, 
      rules: %{name: %{required: true, type: :string}}
    }
  }
  
  def validate(%{data: data, rules: rules}) when is_map(data) and is_map(rules) do
    _validate_internal(data, rules)
  end
  
  def validate(_), do: {:error, :invalid_input}
  
  defp _validate_internal(data, rules) when is_map(data) and is_map(rules) do
    errors =
      for {key, rule} <- rules, reduce: [] do
        acc ->
          val = Map.get(data, key)
          acc
          |> require_check(key, val, rule)
          |> type_check(key, val, rule)
          |> length_check(key, val, rule)
          |> enum_check(key, val, rule)
          |> regex_check(key, val, rule)
      end
      |> List.flatten()

    if errors == [], do: {:ok, data}, else: {:error, Enum.reverse(errors)}
  end

  defp require_check(acc, key, val, %{required: true}) when is_nil(val) or val == "", do: [{key, :missing} | acc]
  defp require_check(acc, _key, _val, _), do: acc

  defp type_check(acc, key, val, %{type: :string}) when not (is_nil(val) or is_binary(val)), do: [{key, :type_string} | acc]
  defp type_check(acc, key, val, %{type: :integer}) when not (is_nil(val) or is_integer(val)), do: [{key, :type_integer} | acc]
  defp type_check(acc, key, val, %{type: :number}) when not (is_nil(val) or is_number(val)), do: [{key, :type_number} | acc]
  defp type_check(acc, _key, _val, _), do: acc

  defp length_check(acc, key, val, %{min: m}) when is_binary(val) and byte_size(val) < m, do: [{key, {:min, m}} | acc]
  defp length_check(acc, key, val, %{max: m}) when is_binary(val) and byte_size(val) > m, do: [{key, {:max, m}} | acc]
  defp length_check(acc, _key, _val, _), do: acc

  defp enum_check(acc, key, val, %{one_of: list}) when not is_nil(val) and is_list(list) do
    if val in list, do: acc, else: [{key, {:one_of, list}} | acc]
  end
  defp enum_check(acc, _key, _val, _), do: acc

  defp regex_check(acc, key, val, %{regex: re}) when is_binary(val) and is_struct(re, Regex) do
    if Regex.match?(re, val), do: acc, else: [{key, :regex_no_match} | acc]
  end
  defp regex_check(acc, _key, _val, _), do: acc
end
