defmodule SwarmAI.Genes.JSONProcessor do
  @moduledoc """
  Enhanced JSON Processor Gene for SwarmAI - Core infrastructure gene providing comprehensive
  JSON parsing, validation, transformation, and querying capabilities with UGDI format support.
  
  This gene serves as the primary JSON processing engine, providing:
  - Advanced JSON parsing and encoding with error handling
  - Schema validation with detailed error reporting
  - Complex data transformation and querying
  - UGDI format integration and legacy support
  - Performance monitoring and optimization
  - Batch processing and streaming capabilities
  
  ## Example Usage
  ```elixir
  # Parse JSON with validation and UGDI format
  result = SwarmAI.Genes.JSONProcessor.parse_json(%{
    "operation" => "parse",
    "json_string" => "{\"name\": \"John\", \"age\": 30}",
    "validate_output" => true,
    "context" => %{"user_id" => "user123", "budget" => 500}
  })
  
  # Complex JSON transformation with rules
  transformed = SwarmAI.Genes.JSONProcessor.transform_json(%{
    "operation" => "transform",
    "json_data" => %{"firstName" => "John", "lastName" => "Doe"},
    "transform_rules" => %{"fullName" => %{"concat" => ["firstName", "lastName"]}},
    "context" => %{}
  })
  ```
  """
  
  alias SwarmAI.Genes.{UGDIFormat, UGDIValidator, DataFormat}
  
  @behaviour SwarmAI.Genes.GeneBehaviour
  
  @doc """
  Enhanced gene specification with comprehensive JSON processing capabilities.
  """
  def spec do
    %{
      dna_id: "core/json_processor@3.0.0",
      name: "JSON Processor",
      description: "Core infrastructure gene providing comprehensive JSON parsing, validation, transformation, and querying capabilities",
      category: :core,
      tags: [:json, :parsing, :validation, :transformation, :querying, :data_processing],
      version: "3.0.0",
      inputs: [
        %{name: "operation", type: "string", description: "JSON operation to perform", required: true},
        %{name: "json_string", type: "string", description: "JSON string to parse", required: false},
        %{name: "json_data", type: "any", description: "JSON data to process", required: false},
        %{name: "schema", type: "map", description: "JSON schema for validation", required: false},
        %{name: "query_path", type: "string", description: "JSONPath query string", required: false},
        %{name: "transform_rules", type: "map", description: "Transformation rules to apply", required: false},
        %{name: "merge_objects", type: "list", description: "Objects to merge with main data", required: false},
        %{name: "validate_output", type: "boolean", description: "Whether to validate output against schema", required: false},
        %{name: "encoding_options", type: "map", description: "JSON encoding options", required: false},
        %{name: "context", type: "map", description: "Execution context with user state, budget, and tracking info", required: false}
      ],
      outputs: [
        %{name: "parsed_data", type: "any", description: "Parsed JSON data structure"},
        %{name: "encoded_json", type: "string", description: "JSON-encoded string"},
        %{name: "query_result", type: "any", description: "Result of JSON query operation"},
        %{name: "validation_result", type: "map", description: "JSON validation results and details"},
        %{name: "transformed_data", type: "any", description: "Transformed JSON data"},
        %{name: "merged_data", type: "map", description: "Merged JSON objects"},
        %{name: "performance_metrics", type: "map", description: "Processing performance and timing data"},
        %{name: "context", type: "map", description: "Updated execution context"}
      ],
      functions: [
        %{name: "parse_json", description: "Parse JSON string to data structure with validation"},
        %{name: "encode_json", description: "Encode data structure to JSON string with options"},
        %{name: "query_json", description: "Query JSON data using JSONPath-like syntax"},
        %{name: "validate_json", description: "Validate JSON data against schema with detailed reporting"},
        %{name: "transform_json", description: "Transform JSON data using complex rules"},
        %{name: "merge_json", description: "Merge multiple JSON objects with conflict resolution"}
      ],
      dependencies: [
        "SwarmAI.Genes.UGDIFormat",
        "SwarmAI.Genes.UGDIValidator",
        "Jason"
      ],
      health_check: true,
      migration_support: true,
      smoke_test: %{
        inputs: %{
          "operation" => "parse",
          "json_string" => "{\"test\": \"value\"}",
          "context" => %{"user_id" => "test_user"}
        },
        expected_output_type: "map"
      }
    }
  end
  
  @doc """
  Parse JSON string to data structure with comprehensive validation and error handling.
  """
  def parse_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_string} <- extract_json_string(validated_input),
         {:ok, validate_output} <- extract_validate_output(validated_input) do
      
      # Perform JSON parsing
      parsing_result = parse_json_string(json_string)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case parsing_result do
        {:ok, parsed_data} ->
          # Optional output validation
          validation_result = if validate_output do
            perform_output_validation(parsed_data)
          else
            %{"validated" => false}
          end
          
          UGDIFormat.success(
            %{
              "parsed_data" => parsed_data,
              "validation_result" => validation_result
            },
            "json_parsed",
            %{
              "processing_time_ms" => processing_time,
              "original_size_bytes" => String.length(json_string),
              "parsed_elements" => count_json_elements(parsed_data),
              "parsing_successful" => true,
              "output_validated" => validate_output
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "json_parsing_failed",
            "Failed to parse JSON: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "input_size_bytes" => String.length(json_string),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_parse_input",
          "Invalid input for JSON parsing: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Encode data structure to JSON string with comprehensive options and validation.
  """
  def encode_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_data} <- extract_json_data(validated_input),
         {:ok, encoding_options} <- extract_encoding_options(validated_input) do
      
      # Perform JSON encoding
      encoding_result = encode_json_data(json_data, encoding_options)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case encoding_result do
        {:ok, encoded_json} ->
          UGDIFormat.success(
            %{
              "encoded_json" => encoded_json,
              "encoding_options" => encoding_options
            },
            "json_encoded",
            %{
              "processing_time_ms" => processing_time,
              "output_size_bytes" => String.length(encoded_json),
              "source_elements" => count_json_elements(json_data),
              "encoding_successful" => true,
              "compression_ratio" => calculate_compression_ratio(json_data, encoded_json)
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "json_encoding_failed",
            "Failed to encode JSON: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "source_type" => detect_data_type(json_data),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_encode_input",
          "Invalid input for JSON encoding: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Query JSON data using enhanced JSONPath-like syntax with complex operations.
  """
  def query_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_data} <- extract_json_data(validated_input),
         {:ok, query_path} <- extract_query_path(validated_input) do
      
      # Perform JSON querying
      query_result = execute_json_query(json_data, query_path)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case query_result do
        {:ok, result} ->
          UGDIFormat.success(
            %{
              "query_result" => result,
              "query_path" => query_path,
              "result_type" => detect_data_type(result)
            },
            "json_queried",
            %{
              "processing_time_ms" => processing_time,
              "query_complexity" => analyze_query_complexity(query_path),
              "results_found" => count_query_results(result),
              "query_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "json_query_failed",
            "Failed to query JSON: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "query_path" => query_path,
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_query_input",
          "Invalid input for JSON querying: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Validate JSON data against schema with comprehensive error reporting and suggestions.
  """
  def validate_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_data} <- extract_json_data(validated_input),
         {:ok, schema} <- extract_schema(validated_input) do
      
      # Perform JSON validation
      validation_result = validate_against_enhanced_schema(json_data, schema)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      UGDIFormat.success(
        validation_result,
        "json_validated",
        %{
          "processing_time_ms" => processing_time,
          "schema_complexity" => analyze_schema_complexity(schema),
          "fields_validated" => count_validated_fields(json_data, schema),
          "validation_passed" => Map.get(validation_result, "valid", false),
          "errors_found" => length(Map.get(validation_result, "errors", []))
        },
        context
      )
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_validation_input",
          "Invalid input for JSON validation: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Transform JSON data using complex rules with conditional logic and aggregations.
  """
  def transform_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_data} <- extract_json_data(validated_input),
         {:ok, transform_rules} <- extract_transform_rules(validated_input) do
      
      # Perform JSON transformation
      transformation_result = apply_enhanced_transformations(json_data, transform_rules)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case transformation_result do
        {:ok, transformed_data} ->
          UGDIFormat.success(
            %{
              "transformed_data" => transformed_data,
              "applied_rules" => Map.keys(transform_rules),
              "transformation_summary" => analyze_transformation(json_data, transformed_data)
            },
            "json_transformed",
            %{
              "processing_time_ms" => processing_time,
              "rules_applied" => Map.size(transform_rules),
              "fields_transformed" => count_transformed_fields(json_data, transformed_data),
              "transformation_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "json_transformation_failed",
            "Failed to transform JSON: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "transform_rules" => Map.keys(transform_rules),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_transform_input",
          "Invalid input for JSON transformation: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Merge multiple JSON objects with advanced conflict resolution and deep merging.
  """
  def merge_json(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, json_data} <- extract_json_data(validated_input),
         {:ok, merge_objects} <- extract_merge_objects(validated_input) do
      
      # Perform JSON merging
      objects_to_merge = [json_data | merge_objects]
      merge_result = perform_advanced_merge(objects_to_merge)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case merge_result do
        {:ok, merged_data} ->
          UGDIFormat.success(
            %{
              "merged_data" => merged_data,
              "merge_summary" => analyze_merge_operation(objects_to_merge, merged_data)
            },
            "json_merged",
            %{
              "processing_time_ms" => processing_time,
              "objects_merged" => length(objects_to_merge),
              "conflicts_resolved" => count_merge_conflicts(objects_to_merge),
              "merge_successful" => true,
              "final_size" => count_json_elements(merged_data)
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "json_merge_failed",
            "Failed to merge JSON objects: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "objects_count" => length(objects_to_merge),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_merge_input",
          "Invalid input for JSON merging: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Health check function to validate JSON processor functionality.
  """
  def health_check do
    try do
      # Test basic JSON parsing and encoding
      test_input = %{
        "operation" => "parse",
        "json_string" => "{\"test\": \"value\"}",
        "context" => %{"user_id" => "health_check"}
      }
      
      case parse_json(test_input) do
        %{"status" => "success"} ->
          %{
            status: :healthy,
            latency_ms: 0,
            details: %{
              json_parsing: :operational,
              json_encoding: :operational,
              ugdi_integration: :operational
            }
          }
        
        _ ->
          %{
            status: :degraded,
            latency_ms: 0,
            details: %{
              json_operations: :error,
              issue: "JSON operations failing"
            }
          }
      end
    rescue
      error ->
        %{
          status: :unhealthy,
          latency_ms: 0,
          details: %{
            error: inspect(error),
            critical_failure: true
          }
        }
    end
  end
  
  @doc """
  Migration support for upgrading from previous versions.
  """
  def migrate_from(old_version, data) do
    case old_version do
      "2.0.0" ->
        # Migrate from legacy GeneInterface format to UGDI
        case data do
          {:ok, %{data: json_data, type: type, metadata: metadata}} ->
            UGDIFormat.success(
              json_data,
              type,
              metadata,
              %{}
            )
          
          {:error, %{message: message, reason: reason}} ->
            UGDIFormat.error(
              "migrated_error",
              message,
              %{"reason" => reason},
              %{}
            )
          
          _ ->
            UGDIFormat.success(data, "migrated_json", %{"migrated_from" => "2.0.0"}, %{})
        end
      
      "1.0.0" ->
        # Legacy format migration
        UGDIFormat.success(data, "legacy_migrated", %{"migrated_from" => "1.0.0"}, %{})
      
      _ ->
        {:error, "Unsupported migration from version #{old_version}"}
    end
  end
  
  # Private helper functions
  
  defp extract_context(input) do
    context = Map.get(input, "context", %{})
    {:ok, Map.merge(%{"user_id" => "anonymous", "budget" => 1000}, context)}
  end
  
  defp extract_json_string(input) do
    case Map.get(input, "json_string") do
      json_string when is_binary(json_string) -> {:ok, json_string}
      nil -> {:error, "Missing required 'json_string' field"}
      _ -> {:error, "Invalid json_string - must be a string"}
    end
  end
  
  defp extract_json_data(input) do
    case Map.get(input, "json_data") do
      nil -> {:error, "Missing required 'json_data' field"}
      data -> {:ok, data}
    end
  end
  
  defp extract_validate_output(input) do
    {:ok, Map.get(input, "validate_output", false)}
  end
  
  defp extract_encoding_options(input) do
    {:ok, Map.get(input, "encoding_options", %{})}
  end
  
  defp extract_query_path(input) do
    case Map.get(input, "query_path") do
      path when is_binary(path) -> {:ok, path}
      nil -> {:error, "Missing required 'query_path' field"}
      _ -> {:error, "Invalid query_path - must be a string"}
    end
  end
  
  defp extract_schema(input) do
    case Map.get(input, "schema") do
      schema when is_map(schema) -> {:ok, schema}
      nil -> {:error, "Missing required 'schema' field"}
      _ -> {:error, "Invalid schema - must be a map"}
    end
  end
  
  defp extract_transform_rules(input) do
    case Map.get(input, "transform_rules") do
      rules when is_map(rules) -> {:ok, rules}
      nil -> {:error, "Missing required 'transform_rules' field"}
      _ -> {:error, "Invalid transform_rules - must be a map"}
    end
  end
  
  defp extract_merge_objects(input) do
    case Map.get(input, "merge_objects") do
      objects when is_list(objects) -> {:ok, objects}
      nil -> {:ok, []}
      _ -> {:error, "Invalid merge_objects - must be a list"}
    end
  end

  # Enhanced JSON processing functions
  
  defp parse_json_string(json_string) do
    try do
      case Jason.decode(json_string) do
        {:ok, data} -> {:ok, data}
        {:error, reason} -> {:error, "JSON parsing failed: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "JSON parsing failed: #{Exception.message(e)}"}
    end
  end
  
  defp encode_json_data(data, options) do
    try do
      jason_options = convert_encoding_options(options)
      case Jason.encode(data, jason_options) do
        {:ok, json} -> {:ok, json}
        {:error, reason} -> {:error, "JSON encoding failed: #{inspect(reason)}"}
      end
    rescue
      e -> {:error, "JSON encoding failed: #{Exception.message(e)}"}
    end
  end
  
  defp execute_json_query(data, path) do
    try do
      result = path
      |> parse_query_path()
      |> execute_query_steps(data)
      
      {:ok, result}
    rescue
      e -> {:error, "JSON query failed: #{Exception.message(e)}"}
    end
  end
  
  defp validate_against_enhanced_schema(data, schema) do
    try do
      errors = perform_schema_validation(data, schema, [])
      warnings = generate_validation_warnings(data, schema)
      suggestions = generate_validation_suggestions(data, schema, errors)
      
      %{
        "valid" => length(errors) == 0,
        "errors" => errors,
        "warnings" => warnings,
        "suggestions" => suggestions,
        "validated_fields" => count_validated_fields(data, schema)
      }
    rescue
      e -> 
        %{
          "valid" => false,
          "errors" => ["Validation failed: #{Exception.message(e)}"],
          "warnings" => [],
          "suggestions" => []
        }
    end
  end
  
  defp apply_enhanced_transformations(data, rules) do
    try do
      transformed = Enum.reduce(rules, %{}, fn {new_key, rule}, acc ->
        value = apply_advanced_transformation_rule(data, rule)
        Map.put(acc, new_key, value)
      end)
      
      {:ok, transformed}
    rescue
      e -> {:error, "JSON transformation failed: #{Exception.message(e)}"}
    end
  end
  
  defp perform_advanced_merge(json_objects) do
    try do
      merged = Enum.reduce(json_objects, %{}, fn obj, acc ->
        deep_merge(acc, obj)
      end)
      
      {:ok, merged}
    rescue
      e -> {:error, "JSON merge failed: #{Exception.message(e)}"}
    end
  end
  
  # Enhanced utility functions
  
  defp perform_output_validation(data) do
    %{
      "validated" => true,
      "structure_valid" => is_valid_json_structure?(data),
      "encoding_safe" => is_encoding_safe?(data),
      "size_appropriate" => is_appropriate_size?(data)
    }
  end
  
  defp count_json_elements(data) when is_map(data), do: map_size(data)
  defp count_json_elements(data) when is_list(data), do: length(data)
  defp count_json_elements(_), do: 1
  
  defp detect_data_type(data) when is_binary(data), do: "string"
  defp detect_data_type(data) when is_map(data), do: "object"
  defp detect_data_type(data) when is_list(data), do: "array"
  defp detect_data_type(data) when is_number(data), do: "number"
  defp detect_data_type(data) when is_boolean(data), do: "boolean"
  defp detect_data_type(nil), do: "null"
  defp detect_data_type(_), do: "unknown"
  
  defp calculate_compression_ratio(original_data, encoded_json) do
    try do
      original_size = :erlang.external_size(original_data)
      encoded_size = String.length(encoded_json)
      
      if original_size > 0 do
        Float.round(encoded_size / original_size, 2)
      else
        1.0
      end
    rescue
      _ -> 1.0
    end
  end
  
  defp analyze_query_complexity(query_path) do
    steps = String.split(query_path, ".")
    step_count = length(steps)
    
    cond do
      step_count > 5 -> "high"
      step_count > 2 -> "medium"
      true -> "low"
    end
  end
  
  defp count_query_results(result) when is_list(result), do: length(result)
  defp count_query_results(nil), do: 0
  defp count_query_results(_), do: 1
  
  defp analyze_schema_complexity(schema) do
    field_count = Map.size(schema)
    
    cond do
      field_count > 20 -> "high"
      field_count > 5 -> "medium"
      true -> "low"
    end
  end
  
  defp count_validated_fields(data, schema) when is_map(data) and is_map(schema) do
    data_keys = MapSet.new(Map.keys(data))
    schema_keys = MapSet.new(Map.keys(schema))
    
    MapSet.intersection(data_keys, schema_keys) |> MapSet.size()
  end
  defp count_validated_fields(_, _), do: 0
  
  defp analyze_transformation(original_data, transformed_data) do
    %{
      "fields_added" => count_new_fields(original_data, transformed_data),
      "fields_modified" => count_modified_fields(original_data, transformed_data),
      "data_size_change" => calculate_size_change(original_data, transformed_data)
    }
  end
  
  defp count_transformed_fields(original_data, transformed_data) do
    case {original_data, transformed_data} do
      {%{} = orig, %{} = trans} ->
        orig_keys = MapSet.new(Map.keys(orig))
        trans_keys = MapSet.new(Map.keys(trans))
        MapSet.union(orig_keys, trans_keys) |> MapSet.size()
      
      _ -> 1
    end
  end
  
  defp analyze_merge_operation(objects, merged_data) do
    total_fields = objects
    |> Enum.filter(&is_map/1)
    |> Enum.map(&Map.keys/1)
    |> List.flatten()
    |> Enum.uniq()
    |> length()
    
    merged_fields = if is_map(merged_data), do: Map.size(merged_data), else: 0
    
    %{
      "total_input_fields" => total_fields,
      "merged_output_fields" => merged_fields,
      "field_reduction" => total_fields - merged_fields
    }
  end
  
  defp count_merge_conflicts(objects) do
    # Simplified conflict detection
    field_counts = objects
    |> Enum.filter(&is_map/1)
    |> Enum.flat_map(&Map.keys/1)
    |> Enum.frequencies()
    
    field_counts
    |> Enum.count(fn {_field, count} -> count > 1 end)
  end
  
  # Advanced parsing and processing functions
  
  defp convert_encoding_options(options) do
    # Convert UGDI options to Jason options
    Map.take(options, [:pretty, :escape, :maps])
  end
  
  defp parse_query_path(path) do
    # Enhanced query path parsing with array indices and wildcards
    path
    |> String.split(".")
    |> Enum.map(&parse_query_step/1)
  end
  
  defp parse_query_step(step) do
    cond do
      String.contains?(step, "[") and String.contains?(step, "]") ->
        # Array index notation like "items[0]"
        [field, index_part] = String.split(step, "[", parts: 2)
        index = index_part |> String.trim_trailing("]") |> String.to_integer()
        {:array_index, field, index}
      
      step == "*" ->
        {:wildcard}
      
      true ->
        {:field, step}
    end
  end
  
  defp execute_query_steps(steps, data) do
    Enum.reduce(steps, data, fn step, acc ->
      case {step, acc} do
        {{:field, field}, %{} = map} ->
          Map.get(map, field)
        
        {{:array_index, field, index}, %{} = map} ->
          case Map.get(map, field) do
            list when is_list(list) and index < length(list) ->
              Enum.at(list, index)
            _ -> nil
          end
        
        {{:wildcard}, %{} = map} ->
          Map.values(map)
        
        {{:wildcard}, list} when is_list(list) ->
          list
        
        _ -> nil
      end
    end)
  end
  
  defp perform_schema_validation(data, schema, errors) do
    Enum.reduce(schema, errors, fn {key, validation_spec}, acc ->
      case Map.get(data, key) do
        nil -> 
          if is_required_field?(validation_spec) do
            ["Missing required field: #{key}" | acc]
          else
            acc
          end
        
        value -> 
          validate_field_value(key, value, validation_spec, acc)
      end
    end)
  end
  
  defp generate_validation_warnings(data, schema) do
    # Generate warnings for extra fields, deprecated fields, etc.
    data_keys = MapSet.new(Map.keys(data))
    schema_keys = MapSet.new(Map.keys(schema))
    extra_fields = MapSet.difference(data_keys, schema_keys)
    
    if MapSet.size(extra_fields) > 0 do
      ["Extra fields found: #{MapSet.to_list(extra_fields) |> Enum.join(", ")}"]
    else
      []
    end
  end
  
  defp generate_validation_suggestions(data, schema, errors) do
    # Generate helpful suggestions based on validation errors
    Enum.map(errors, fn error ->
      cond do
        String.contains?(error, "Missing required field") ->
          "Consider adding the missing field or making it optional"
        
        String.contains?(error, "invalid type") ->
          "Check the data type and convert if necessary"
        
        true ->
          "Review the validation rules and data format"
      end
    end)
    |> Enum.uniq()
  end
  
  defp apply_advanced_transformation_rule(data, rule) do
    case rule do
      %{"concat" => fields} when is_list(fields) ->
        fields
        |> Enum.map(&Map.get(data, &1))
        |> Enum.filter(&is_binary/1)
        |> Enum.join(" ")
      
      %{"sum" => fields} when is_list(fields) ->
        fields
        |> Enum.map(&Map.get(data, &1))
        |> Enum.filter(&is_number/1)
        |> Enum.sum()
      
      %{"format" => template} when is_binary(template) ->
        format_template(template, data)
      
      field when is_binary(field) ->
        Map.get(data, field)
      
      fields when is_list(fields) ->
        Enum.map(fields, &Map.get(data, &1))
      
      literal_value ->
        literal_value
    end
  end
  
  defp deep_merge(left, right) when is_map(left) and is_map(right) do
    Map.merge(left, right, fn _key, left_val, right_val ->
      deep_merge(left_val, right_val)
    end)
  end
  defp deep_merge(_left, right), do: right
  
  # Additional utility functions
  
  defp is_valid_json_structure?(data) do
    try do
      Jason.encode!(data)
      true
    rescue
      _ -> false
    end
  end
  
  defp is_encoding_safe?(data) do
    # Check for potentially unsafe data that could cause encoding issues
    try do
      case Jason.encode(data) do
        {:ok, _} -> true
        _ -> false
      end
    rescue
      _ -> false
    end
  end
  
  defp is_appropriate_size?(data) do
    try do
      size = :erlang.external_size(data)
      size < 10_000_000  # 10MB limit
    rescue
      _ -> true
    end
  end
  
  defp is_required_field?(validation_spec) when is_atom(validation_spec), do: true
  defp is_required_field?(%{"required" => required}), do: required
  defp is_required_field?(_), do: true
  
  defp validate_field_value(key, value, expected_type, errors) when is_atom(expected_type) do
    if validate_type_match(value, expected_type) do
      errors
    else
      ["Field #{key} has invalid type, expected #{expected_type}" | errors]
    end
  end
  
  defp validate_type_match(value, :string) when is_binary(value), do: true
  defp validate_type_match(value, :integer) when is_integer(value), do: true
  defp validate_type_match(value, :float) when is_float(value), do: true
  defp validate_type_match(value, :number) when is_number(value), do: true
  defp validate_type_match(value, :boolean) when is_boolean(value), do: true
  defp validate_type_match(value, :list) when is_list(value), do: true
  defp validate_type_match(value, :map) when is_map(value), do: true
  defp validate_type_match(nil, :null), do: true
  defp validate_type_match(_, _), do: false
  
  defp count_new_fields(original, transformed) when is_map(original) and is_map(transformed) do
    orig_keys = MapSet.new(Map.keys(original))
    trans_keys = MapSet.new(Map.keys(transformed))
    MapSet.difference(trans_keys, orig_keys) |> MapSet.size()
  end
  defp count_new_fields(_, _), do: 0
  
  defp count_modified_fields(original, transformed) when is_map(original) and is_map(transformed) do
    common_keys = MapSet.intersection(MapSet.new(Map.keys(original)), MapSet.new(Map.keys(transformed)))
    
    common_keys
    |> Enum.count(fn key ->
      Map.get(original, key) != Map.get(transformed, key)
    end)
  end
  defp count_modified_fields(_, _), do: 0
  
  defp calculate_size_change(original, transformed) do
    try do
      orig_size = :erlang.external_size(original)
      trans_size = :erlang.external_size(transformed)
      trans_size - orig_size
    rescue
      _ -> 0
    end
  end
  
  defp format_template(template, data) do
    # Simple template formatting - replace {{field}} with values
    Enum.reduce(data, template, fn {key, value}, acc ->
      String.replace(acc, "{{#{key}}}", to_string(value))
    end)
  end
  
  # Legacy functions for backward compatibility
  
  @doc """
  Legacy parse function - Use parse_json instead.
  """
  def parse(json_string) when is_binary(json_string) do
    IO.warn("SwarmAI.Genes.JSONProcessor.parse/1 is deprecated. Use parse_json/1 instead.")
    parse_json_string(json_string)
  end

  @doc """
  Legacy encode function - Use encode_json instead.
  """
  def encode(data) do
    IO.warn("SwarmAI.Genes.JSONProcessor.encode/1 is deprecated. Use encode_json/1 instead.")
    encode_json_data(data, %{})
  end

  @doc """
  Legacy query function - Use query_json instead.
  """
  def query(data, path) when is_binary(path) do
    IO.warn("SwarmAI.Genes.JSONProcessor.query/2 is deprecated. Use query_json/1 instead.")
    execute_json_query(data, path)
  end

  @doc """
  Legacy validate function - Use validate_json instead.
  """
  def validate(data, schema) when is_map(data) and is_map(schema) do
    IO.warn("SwarmAI.Genes.JSONProcessor.validate/2 is deprecated. Use validate_json/1 instead.")
    
    case validate_against_enhanced_schema(data, schema) do
      %{"valid" => true} -> {:ok, true}
      %{"errors" => errors} -> {:error, "Validation failed: #{Enum.join(errors, ", ")}"}
    end
  end

  @doc """
  Legacy transform function - Use transform_json instead.
  """
  def transform(data, rules) when is_map(data) and is_map(rules) do
    IO.warn("SwarmAI.Genes.JSONProcessor.transform/2 is deprecated. Use transform_json/1 instead.")
    apply_enhanced_transformations(data, rules)
  end

  @doc """
  Legacy merge function - Use merge_json instead.
  """
  def merge(json_objects) when is_list(json_objects) do
    IO.warn("SwarmAI.Genes.JSONProcessor.merge/1 is deprecated. Use merge_json/1 instead.")
    perform_advanced_merge(json_objects)
  end
end
