defmodule SwarmAI.Genes.JSONProcessor do
  @moduledoc """
  JSONProcessor gene for parsing, validating, transforming, and querying JSON data.
  
  Capabilities:
  - Parse JSON strings to Elixir data structures
  - Validate JSON against schemas
  - Transform JSON data structures
  - Query JSON using JSONPath-like syntax
  - Generate JSON from Elixir data
  """

  @behaviour SwarmAI.Genes.GeneInterface
  
  alias SwarmAI.Genes.{DataFormat, GeneInterface}

  @impl true
  def process(%DataFormat{data: data, type: type}, options) do
    operation = Map.get(options, :operation, :parse)
    
    case {type, operation} do
      {:text, :parse} -> handle_parse(data, options)
      {:json_string, :parse} -> handle_parse(data, options)
      {:json, :encode} -> handle_encode(data, options)
      {:json, :query} -> handle_query(data, options)
      {:json, :validate} -> handle_validate(data, options)
      {:json, :transform} -> handle_transform(data, options)
      {:json, :merge} -> handle_merge(data, options)
      _ -> GeneInterface.error("Unsupported operation: #{operation} for type: #{type}", :invalid_operation)
    end
  end

  def process(raw_data, options) do
    data_type = DataFormat.detect_type(raw_data)
    envelope = DataFormat.wrap(raw_data, data_type)
    process(envelope, options)
  end

  @impl true
  def info do
    %{
      name: "JSONProcessor",
      description: "Parse, validate, transform, and query JSON data structures",
      input_types: [:text, :json_string, :json],
      output_types: [:json, :text],
      options: %{
        operation: {:enum, [:parse, :encode, :query, :validate, :transform, :merge]},
        query_path: :string,
        schema: :map,
        transform_rules: :map,
        merge_objects: :list
      }
    }
  end

  @impl true
  def validate_input(%DataFormat{data: data, type: :text}) when is_binary(data) do
    {:ok, DataFormat.wrap(data, :text)}
  end

  def validate_input(%DataFormat{data: data, type: :json_string}) when is_binary(data) do
    {:ok, DataFormat.wrap(data, :json_string)}
  end

  def validate_input(%DataFormat{data: data, type: :json}) when is_map(data) or is_list(data) do
    {:ok, DataFormat.wrap(data, :json)}
  end

  def validate_input(%DataFormat{type: type}) do
    {:error, "JSONProcessor accepts text, json_string, or json input, got: #{type}"}
  end

  # Private operation handlers

  defp handle_parse(json_string, _options) do
    case parse(json_string) do
      {:ok, parsed_data} -> 
        GeneInterface.success(parsed_data, :json, %{
          operation: :parse,
          original_size: String.length(json_string)
        })
      {:error, reason} -> 
        GeneInterface.error(reason, :parse_error)
    end
  end

  defp handle_encode(json_data, _options) do
    case encode(json_data) do
      {:ok, json_string} -> 
        GeneInterface.success(json_string, :text, %{
          operation: :encode,
          encoded_size: String.length(json_string)
        })
      {:error, reason} -> 
        GeneInterface.error(reason, :encode_error)
    end
  end

  defp handle_query(json_data, options) do
    query_path = Map.get(options, :query_path)
    if query_path do
      case query(json_data, query_path) do
        {:ok, result} -> 
          GeneInterface.success(result, DataFormat.detect_type(result), %{
            operation: :query,
            query_path: query_path
          })
        {:error, reason} -> 
          GeneInterface.error(reason, :query_error)
      end
    else
      GeneInterface.error("Query operation requires query_path option", :missing_parameter)
    end
  end

  defp handle_validate(json_data, options) do
    schema = Map.get(options, :schema)
    if schema do
      case validate(json_data, schema) do
        {:ok, true} -> 
          GeneInterface.success(true, :boolean, %{
            operation: :validate,
            schema_keys: Map.keys(schema)
          })
        {:error, reason} -> 
          GeneInterface.error(reason, :validation_error)
      end
    else
      GeneInterface.error("Validate operation requires schema option", :missing_parameter)
    end
  end

  defp handle_transform(json_data, options) do
    transform_rules = Map.get(options, :transform_rules)
    if transform_rules do
      case transform(json_data, transform_rules) do
        {:ok, transformed} -> 
          GeneInterface.success(transformed, :json, %{
            operation: :transform,
            rules_applied: Map.keys(transform_rules)
          })
        {:error, reason} -> 
          GeneInterface.error(reason, :transform_error)
      end
    else
      GeneInterface.error("Transform operation requires transform_rules option", :missing_parameter)
    end
  end

  defp handle_merge(json_data, options) do
    merge_objects = Map.get(options, :merge_objects, [])
    objects_to_merge = [json_data | merge_objects]
    
    case merge(objects_to_merge) do
      {:ok, merged} -> 
        GeneInterface.success(merged, :json, %{
          operation: :merge,
          objects_merged: length(objects_to_merge)
        })
      {:error, reason} -> 
        GeneInterface.error(reason, :merge_error)
    end
  end

  @doc """
  Parse JSON string to Elixir data structure.
  
  ## Examples
  
      iex> JSONProcessor.parse("{\"name\": \"John\", \"age\": 30}")
      {:ok, %{"name" => "John", "age" => 30}}
      
      iex> JSONProcessor.parse("invalid json")
      {:error, "JSON parsing failed: ..."}
  """
  def parse(json_string) when is_binary(json_string) do
    try do
      case Jason.decode(json_string) do
        {:ok, data} -> {:ok, data}
        {:error, reason} -> {:error, "JSON parsing failed: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "JSON parsing failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Encode Elixir data structure to JSON string.
  
  ## Examples
  
      iex> JSONProcessor.encode(%{"name" => "John", "age" => 30})
      {:ok, "{\"age\":30,\"name\":\"John\"}"}
  """
  def encode(data) do
    try do
      case Jason.encode(data) do
        {:ok, json} -> {:ok, json}
        {:error, reason} -> {:error, "JSON encoding failed: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "JSON encoding failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Query JSON data using a simple path syntax.
  
  ## Examples
  
      iex> data = %{"user" => %{"name" => "John", "profile" => %{"age" => 30}}}
      iex> JSONProcessor.query(data, "user.name")
      {:ok, "John"}
      
      iex> JSONProcessor.query(data, "user.profile.age")
      {:ok, 30}
  """
  def query(data, path) when is_binary(path) do
    try do
      result = path
      |> String.split(".")
      |> Enum.reduce(data, fn key, acc ->
        case acc do
          %{} -> Map.get(acc, key)
          _ -> nil
        end
      end)
      
      {:ok, result}
    rescue
      e -> {:error, "JSON query failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Validate JSON data against a simple schema.
  
  ## Examples
  
      iex> data = %{"name" => "John", "age" => 30}
      iex> schema = %{"name" => :string, "age" => :integer}
      iex> JSONProcessor.validate(data, schema)
      {:ok, true}
  """
  def validate(data, schema) when is_map(data) and is_map(schema) do
    try do
      errors = validate_against_schema(data, schema, [])
      
      case errors do
        [] -> {:ok, true}
        _ -> {:error, "Validation failed: #{Enum.join(errors, ", ")}"}
      end
    rescue
      e -> {:error, "JSON validation failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Transform JSON data using transformation rules.
  
  ## Examples
  
      iex> data = %{"firstName" => "John", "lastName" => "Doe"}
      iex> rules = %{"name" => ["firstName", "lastName"], "fullName" => :concat}
      iex> JSONProcessor.transform(data, rules)
      {:ok, %{"name" => ["John", "Doe"], "fullName" => "John Doe"}}
  """
  def transform(data, rules) when is_map(data) and is_map(rules) do
    try do
      transformed = Enum.reduce(rules, %{}, fn {new_key, rule}, acc ->
        value = apply_transformation_rule(data, rule)
        Map.put(acc, new_key, value)
      end)
      
      {:ok, transformed}
    rescue
      e -> {:error, "JSON transformation failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Merge multiple JSON objects.
  
  ## Examples
  
      iex> JSONProcessor.merge([%{"a" => 1}, %{"b" => 2}, %{"c" => 3}])
      {:ok, %{"a" => 1, "b" => 2, "c" => 3}}
  """
  def merge(json_objects) when is_list(json_objects) do
    try do
      merged = Enum.reduce(json_objects, %{}, fn obj, acc ->
        Map.merge(acc, obj)
      end)
      
      {:ok, merged}
    rescue
      e -> {:error, "JSON merge failed: #{Exception.message(e)}"}
    end
  end

  # Private helper functions

  defp validate_against_schema(data, schema, errors) do
    Enum.reduce(schema, errors, fn {key, expected_type}, acc ->
      case Map.get(data, key) do
        nil -> ["Missing required field: #{key}" | acc]
        value -> validate_type(key, value, expected_type, acc)
      end
    end)
  end

  defp validate_type(key, value, :string, errors) when is_binary(value), do: errors
  defp validate_type(key, value, :integer, errors) when is_integer(value), do: errors
  defp validate_type(key, value, :float, errors) when is_float(value), do: errors
  defp validate_type(key, value, :number, errors) when is_number(value), do: errors
  defp validate_type(key, value, :boolean, errors) when is_boolean(value), do: errors
  defp validate_type(key, value, :list, errors) when is_list(value), do: errors
  defp validate_type(key, value, :map, errors) when is_map(value), do: errors
  defp validate_type(key, _value, expected_type, errors) do
    ["Field #{key} has invalid type, expected #{expected_type}" | errors]
  end

  defp apply_transformation_rule(data, rule) when is_binary(rule) do
    Map.get(data, rule)
  end
  
  defp apply_transformation_rule(data, rule) when is_list(rule) do
    Enum.map(rule, &Map.get(data, &1))
  end
  
  defp apply_transformation_rule(data, :concat) do
    data
    |> Map.values()
    |> Enum.filter(&is_binary/1)
    |> Enum.join(" ")
  end
  
  defp apply_transformation_rule(_data, rule), do: rule
end
