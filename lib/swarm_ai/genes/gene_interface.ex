defmodule SwarmAI.Genes.GeneInterface do
  @moduledoc """
  Enhanced Gene Interface for SwarmAI - Core infrastructure gene providing standardized
  interface utilities, UGDI format support, and gene interoperability functions.
  
  This gene serves as the foundation for all gene operations, providing:
  - UGDI format standardization and conversion
  - Gene chaining and composition utilities
  - Context propagation and management
  - Legacy format support and migration
  - Performance monitoring and health checks
  - Error handling and validation utilities
  
  ## Example Usage
  ```elixir
  # Chain multiple genes with UGDI format
  result = SwarmAI.Genes.GeneInterface.chain_genes(%{
    "genes" => [
      {"module" => "SwarmAI.Genes.Core.Extractor", "function" => "extract_text", "params" => %{}},
      {"module" => "SwarmAI.Genes.AI.LLM", "function" => "summarize", "params" => %{}}
    ],
    "initial_data" => %{"text" => "Sample content to process..."},
    "context" => %{"user_id" => "user123", "budget" => 1000}
  })
  
  # Convert legacy format to UGDI
  ugdi_result = SwarmAI.Genes.GeneInterface.normalize_format(%{
    "input" => {:ok, "legacy result"},
    "target_format" => "ugdi",
    "context" => %{}
  })
  ```
  """
  
  alias SwarmAI.Genes.UGDIFormat
  alias SwarmAI.Genes.UGDIValidator
  
  @behaviour SwarmAI.Genes.GeneBehaviour
  
  @doc """
  Enhanced gene specification with comprehensive interface utilities.
  """
  def spec do
    %{
      dna_id: "core/gene_interface@3.0.0",
      name: "Gene Interface",
      description: "Core infrastructure gene providing standardized interface utilities and UGDI format support for gene interoperability",
      category: :core,
      tags: [:interface, :infrastructure, :ugdi, :chaining, :interoperability],
      version: "3.0.0",
      inputs: [
        %{name: "operation", type: "string", description: "Interface operation to perform", required: true},
        %{name: "genes", type: "list", description: "List of genes to chain (for chain_genes operation)", required: false},
        %{name: "initial_data", type: "map", description: "Initial data for gene chaining", required: false},
        %{name: "input", type: "any", description: "Input to normalize (for normalize_format operation)", required: false},
        %{name: "target_format", type: "string", description: "Target format for normalization", required: false},
        %{name: "contexts", type: "list", description: "List of contexts to merge", required: false},
        %{name: "spec", type: "map", description: "Gene specification for validation", required: false},
        %{name: "output", type: "map", description: "Output to validate against spec", required: false},
        %{name: "context", type: "map", description: "Execution context with user state, budget, and tracking info", required: false}
      ],
      outputs: [
        %{name: "result", type: "any", description: "Operation result in UGDI format"},
        %{name: "performance_metrics", type: "map", description: "Operation performance and timing data"},
        %{name: "execution_path", type: "list", description: "Trace of executed operations"},
        %{name: "context", type: "map", description: "Updated execution context"}
      ],
      functions: [
        %{name: "chain_genes", description: "Chain multiple genes with UGDI format support and error handling"},
        %{name: "normalize_format", description: "Convert any format to standardized UGDI format"},
        %{name: "merge_contexts", description: "Merge multiple execution contexts with intelligent conflict resolution"},
        %{name: "validate_output", description: "Validate gene output against specification with detailed reporting"},
        %{name: "transform_data", description: "Transform data between formats with validation"}
      ],
      dependencies: [
        "SwarmAI.Genes.UGDIFormat",
        "SwarmAI.Genes.UGDIValidator"
      ],
      health_check: true,
      migration_support: true,
      smoke_test: %{
        inputs: %{
          "operation" => "normalize_format",
          "input" => {:ok, "test data"},
          "target_format" => "ugdi",
          "context" => %{"user_id" => "test_user"}
        },
        expected_output_type: "map"
      }
    }
  end
  
  @doc """
  Chain multiple genes together with enhanced UGDI format support.
  Provides comprehensive error handling, context propagation, and performance monitoring.
  """
  def chain_genes(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, genes} <- extract_genes_list(validated_input),
         {:ok, initial_data} <- extract_initial_data(validated_input) do
      
      # Execute gene chain with enhanced error handling
      result = execute_gene_chain(genes, initial_data, context)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case result do
        {:ok, chain_result} ->
          UGDIFormat.success(
            Map.get(chain_result, "data", chain_result),
            "chained_result",
            %{
              "genes_executed" => length(genes),
              "processing_time_ms" => processing_time,
              "execution_path" => Map.get(chain_result, "execution_path", []),
              "final_context" => Map.get(chain_result, "context", context)
            },
            Map.get(chain_result, "context", context)
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "gene_chain_execution_failed",
            "Failed to execute gene chain: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "genes_attempted" => length(genes),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_chain_input",
          "Invalid input for gene chaining: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Normalize any format to standardized UGDI format with legacy support.
  Handles conversion from various legacy formats to UGDI standard.
  """
  def normalize_format(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, source_input} <- extract_source_input(validated_input),
         {:ok, target_format} <- extract_target_format(validated_input) do
      
      # Perform format normalization
      result = convert_to_ugdi_format(source_input, target_format, context)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case result do
        {:ok, normalized_data} ->
          UGDIFormat.success(
            normalized_data,
            "normalized_#{target_format}",
            %{
              "processing_time_ms" => processing_time,
              "source_format" => detect_input_format(source_input),
              "target_format" => target_format,
              "conversion_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "format_normalization_failed",
            "Failed to normalize format: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "source_format" => detect_input_format(source_input),
              "target_format" => target_format,
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_normalization_input",
          "Invalid input for format normalization: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Merge multiple execution contexts with intelligent conflict resolution.
  Handles numeric aggregation, priority-based merging, and context preservation.
  """
  def merge_contexts(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, contexts_list} <- extract_contexts_list(validated_input) do
      
      # Perform intelligent context merging
      merged_context = perform_context_merge(contexts_list)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      UGDIFormat.success(
        merged_context,
        "merged_context",
        %{
          "processing_time_ms" => processing_time,
          "contexts_merged" => length(contexts_list),
          "merge_strategy" => "intelligent_conflict_resolution",
          "keys_merged" => Map.keys(merged_context) |> length()
        },
        context
      )
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_merge_input",
          "Invalid input for context merging: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Validate gene output against specification with detailed reporting.
  Provides comprehensive validation with missing field detection and type checking.
  """
  def validate_output(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, gene_spec} <- extract_gene_spec(validated_input),
         {:ok, output_data} <- extract_output_data(validated_input) do
      
      # Perform comprehensive validation
      validation_result = perform_output_validation(output_data, gene_spec)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case validation_result do
        {:ok, validation_details} ->
          UGDIFormat.success(
            %{
              "valid" => true,
              "output" => output_data,
              "validation_details" => validation_details
            },
            "validated_output",
            %{
              "processing_time_ms" => processing_time,
              "fields_validated" => Map.keys(output_data) |> length(),
              "validation_passed" => true
            },
            context
          )
        
        {:error, validation_errors} ->
          UGDIFormat.error(
            "output_validation_failed",
            "Output validation failed: #{inspect(validation_errors)}",
            %{
              "processing_time_ms" => processing_time,
              "validation_errors" => validation_errors,
              "fields_checked" => Map.keys(output_data) |> length()
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_validation_input",
          "Invalid input for output validation: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Transform data between different formats with comprehensive validation.
  Supports multiple format conversions with error handling and type safety.
  """
  def transform_data(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data} <- extract_transform_data(validated_input),
         {:ok, from_type} <- extract_from_type(validated_input),
         {:ok, to_type} <- extract_to_type(validated_input) do
      
      # Perform data transformation
      result = perform_data_transformation(data, from_type, to_type)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case result do
        {:ok, transformed_data} ->
          UGDIFormat.success(
            transformed_data,
            "transformed_#{to_type}",
            %{
              "processing_time_ms" => processing_time,
              "from_format" => from_type,
              "to_format" => to_type,
              "transformation_successful" => true,
              "data_size" => calculate_data_size(transformed_data)
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "data_transformation_failed",
            "Failed to transform data from #{from_type} to #{to_type}: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "from_format" => from_type,
              "to_format" => to_type,
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_transform_input",
          "Invalid input for data transformation: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Health check function to validate gene interface functionality.
  """
  def health_check do
    try do
      # Test basic UGDI format operations
      test_input = %{
        "operation" => "normalize_format",
        "input" => {:ok, "test"},
        "target_format" => "ugdi",
        "context" => %{"user_id" => "health_check"}
      }
      
      case normalize_format(test_input) do
        %{"status" => "success"} ->
          %{
            status: :healthy,
            latency_ms: 0,
            details: %{
              ugdi_format: :operational,
              validation: :operational,
              transformations: :operational
            }
          }
        
        _ ->
          %{
            status: :degraded,
            latency_ms: 0,
            details: %{
              ugdi_format: :error,
              issue: "UGDI format operations failing"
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
        # Migrate from legacy success/error format to UGDI
        case data do
          {:ok, result} when is_map(result) ->
            UGDIFormat.success(
              Map.get(result, :data, result),
              Map.get(result, :type, "migrated_data"),
              Map.get(result, :metadata, %{}),
              %{}
            )
          
          {:error, error} when is_map(error) ->
            UGDIFormat.error(
              "migrated_error",
              Map.get(error, :message, "Unknown error"),
              %{"reason" => Map.get(error, :reason, "unknown")},
              %{}
            )
          
          _ ->
            UGDIFormat.success(data, "migrated_data", %{}, %{})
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
  
  defp extract_genes_list(input) do
    case Map.get(input, "genes") do
      genes when is_list(genes) -> {:ok, genes}
      nil -> {:error, "Missing required 'genes' list"}
      _ -> {:error, "Invalid genes format - must be a list"}
    end
  end
  
  defp extract_initial_data(input) do
    {:ok, Map.get(input, "initial_data", %{})}
  end
  
  defp extract_source_input(input) do
    case Map.get(input, "input") do
      nil -> {:error, "Missing required 'input' field"}
      data -> {:ok, data}
    end
  end
  
  defp extract_target_format(input) do
    case Map.get(input, "target_format", "ugdi") do
      format when is_binary(format) -> {:ok, format}
      _ -> {:error, "Invalid target_format - must be a string"}
    end
  end
  
  defp extract_contexts_list(input) do
    case Map.get(input, "contexts") do
      contexts when is_list(contexts) -> {:ok, contexts}
      nil -> {:error, "Missing required 'contexts' list"}
      _ -> {:error, "Invalid contexts format - must be a list"}
    end
  end
  
  defp extract_gene_spec(input) do
    case Map.get(input, "spec") do
      spec when is_map(spec) -> {:ok, spec}
      nil -> {:error, "Missing required 'spec' field"}
      _ -> {:error, "Invalid spec format - must be a map"}
    end
  end
  
  defp extract_output_data(input) do
    case Map.get(input, "output") do
      output when is_map(output) -> {:ok, output}
      nil -> {:error, "Missing required 'output' field"}
      _ -> {:error, "Invalid output format - must be a map"}
    end
  end
  
  defp extract_transform_data(input) do
    case Map.get(input, "data") do
      nil -> {:error, "Missing required 'data' field"}
      data -> {:ok, data}
    end
  end
  
  defp extract_from_type(input) do
    case Map.get(input, "from") do
      type when is_binary(type) or is_atom(type) -> {:ok, type}
      nil -> {:error, "Missing required 'from' type"}
      _ -> {:error, "Invalid 'from' type - must be string or atom"}
    end
  end
  
  defp extract_to_type(input) do
    case Map.get(input, "to") do
      type when is_binary(type) or is_atom(type) -> {:ok, type}
      nil -> {:error, "Missing required 'to' type"}
      _ -> {:error, "Invalid 'to' type - must be string or atom"}
    end
  end
  
  defp execute_gene_chain(genes, initial_data, context) do
    execution_path = []
    updated_context = Map.put(context, "execution_path", execution_path)
    
    result = Enum.reduce_while(genes, {:ok, %{"data" => initial_data, "context" => updated_context}}, fn
      gene_config, {:ok, acc} ->
        case execute_single_gene(gene_config, acc) do
          {:ok, result} -> {:cont, {:ok, result}}
          {:error, _} = error -> {:halt, error}
        end
      
      _, acc -> {:cont, acc}
    end)
    
    result
  end
  
  defp execute_single_gene(gene_config, acc) do
    module_name = Map.get(gene_config, "module")
    function_name = Map.get(gene_config, "function")
    params = Map.get(gene_config, "params", %{})
    
    case {module_name, function_name} do
      {mod, func} when is_binary(mod) and is_binary(func) ->
        try do
          module = String.to_existing_atom("Elixir.#{mod}")
          function = String.to_atom(func)
          
          input_data = Map.merge(acc, params)
          
          case apply(module, function, [input_data]) do
            %{"status" => "success"} = result ->
              updated_context = Map.update(
                Map.get(acc, "context", %{}),
                "execution_path",
                [],
                &(["#{mod}.#{func}" | &1])
              )
              {:ok, Map.put(result, "context", updated_context)}
            
            %{"status" => "error"} = error ->
              {:error, error}
            
            {:ok, result} ->
              # Handle legacy format
              updated_context = Map.update(
                Map.get(acc, "context", %{}),
                "execution_path",
                [],
                &(["#{mod}.#{func}" | &1])
              )
              {:ok, %{"data" => result, "context" => updated_context}}
            
            {:error, reason} ->
              {:error, %{"reason" => reason, "gene" => "#{mod}.#{func}"}}
            
            result ->
              # Handle direct result
              updated_context = Map.update(
                Map.get(acc, "context", %{}),
                "execution_path",
                [],
                &(["#{mod}.#{func}" | &1])
              )
              {:ok, %{"data" => result, "context" => updated_context}}
          end
        rescue
          error -> {:error, %{"reason" => inspect(error), "gene" => "#{mod}.#{func}"}}
        end
      
      _ ->
        {:error, "Invalid gene configuration - missing module or function"}
    end
  end
  
  defp convert_to_ugdi_format(source_input, target_format, context) do
    case target_format do
      "ugdi" ->
        case source_input do
          %{"status" => _} = ugdi_data ->
            # Already UGDI format
            {:ok, ugdi_data}
          
          {:ok, data} ->
            # Convert legacy {:ok, data} format
            {:ok, UGDIFormat.success(data, "converted_data", %{}, context)}
          
          {:error, reason} ->
            # Convert legacy {:error, reason} format
            {:ok, UGDIFormat.error("converted_error", inspect(reason), %{}, context)}
          
          data ->
            # Convert raw data
            {:ok, UGDIFormat.success(data, "raw_data", %{}, context)}
        end
      
      _ ->
        {:error, "Unsupported target format: #{target_format}"}
    end
  end
  
  defp detect_input_format(input) do
    case input do
      %{"status" => _} -> "ugdi"
      {:ok, _} -> "legacy_ok_tuple"
      {:error, _} -> "legacy_error_tuple"
      _ when is_map(input) -> "raw_map"
      _ when is_binary(input) -> "raw_string"
      _ when is_list(input) -> "raw_list"
      _ -> "unknown"
    end
  end
  
  defp perform_context_merge(contexts_list) do
    Enum.reduce(contexts_list, %{}, fn ctx, acc ->
      Map.merge(acc, ctx, fn
        _key, v1, v2 when is_number(v1) and is_number(v2) ->
          # Aggregate numeric values
          v1 + v2
        
        _key, _v1, v2 ->
          # Prefer newer values for non-numeric data
          v2
      end)
    end)
  end
  
  defp perform_output_validation(output_data, gene_spec) do
    expected_outputs = Map.get(gene_spec, :outputs, [])
    output_keys = Map.keys(output_data)
    
    missing_keys = Enum.filter(expected_outputs, fn expected ->
      expected_name = Map.get(expected, :name)
      not Enum.member?(output_keys, expected_name) and not Enum.member?(output_keys, to_string(expected_name))
    end)
    
    extra_keys = output_keys -- Enum.map(expected_outputs, &Map.get(&1, :name)) -- Enum.map(expected_outputs, &(Map.get(&1, :name) |> to_string()))
    
    cond do
      length(missing_keys) > 0 ->
        {:error, %{"missing_keys" => Enum.map(missing_keys, &Map.get(&1, :name)), "extra_keys" => extra_keys}}
      
      true ->
        {:ok, %{"validated_keys" => output_keys, "extra_keys" => extra_keys}}
    end
  end
  
  defp perform_data_transformation(data, from_type, to_type) do
    case {normalize_type(from_type), normalize_type(to_type)} do
      {same, same} ->
        {:ok, data}
      
      {:text, :json} ->
        case Jason.decode(data) do
          {:ok, decoded} -> {:ok, decoded}
          {:error, _} = error -> error
        end
      
      {:json, :text} ->
        case Jason.encode(data) do
          {:ok, encoded} -> {:ok, encoded}
          {:error, _} = error -> error
        end
      
      {:map, :json} ->
        Jason.encode(data)
      
      {:json, :map} ->
        if is_binary(data) do
          Jason.decode(data)
        else
          {:ok, data}
        end
      
      {:list, :text} ->
        {:ok, Enum.join(data, "\n")}
      
      {:text, :list} ->
        {:ok, String.split(data, "\n")}
      
      {from, to} ->
        {:error, "Unsupported transformation: #{from} -> #{to}"}
    end
  end
  
  defp normalize_type(type) when is_atom(type), do: type
  defp normalize_type(type) when is_binary(type) do
    case type do
      "text" -> :text
      "json" -> :json
      "map" -> :map
      "list" -> :list
      "string" -> :text
      _ -> String.to_atom(type)
    end
  end
  
  defp calculate_data_size(data) do
    try do
      data
      |> Jason.encode!()
      |> byte_size()
    rescue
      _ -> 0
    end
  end
  
  # Legacy functions for backward compatibility
  @doc """
  Legacy success function - Use UGDIFormat.success instead.
  """
  def success(data, type, metadata \\ %{}) do
    IO.warn("SwarmAI.Genes.GeneInterface.success/3 is deprecated. Use UGDIFormat.success/4 instead.")
    UGDIFormat.success(data, type, metadata, %{})
  end

  @doc """
  Legacy error function - Use UGDIFormat.error instead.
  """
  def error(message, reason) do
    IO.warn("SwarmAI.Genes.GeneInterface.error/2 is deprecated. Use UGDIFormat.error/4 instead.")
    UGDIFormat.error("legacy_error", message, %{"reason" => reason}, %{})
  end

  @doc """
  Legacy chain function - Use chain_genes instead.
  """
  def chain(%{genes: genes, initial_data: data, ctx: ctx}) do
    IO.warn("SwarmAI.Genes.GeneInterface.chain/1 is deprecated. Use chain_genes/1 instead.")
    
    # Convert legacy format to new format
    new_input = %{
      "genes" => Enum.map(genes, fn {module, function, opts} ->
        %{
          "module" => inspect(module),
          "function" => to_string(function),
          "params" => opts
        }
      end),
      "initial_data" => data,
      "context" => ctx
    }
    
    chain_genes(new_input)
  end
end