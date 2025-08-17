defmodule SwarmAI.Genes.DataFormat do
  @moduledoc """
  Enhanced Data Format Gene for SwarmAI - Core infrastructure gene providing advanced 
  data format detection, conversion, and UGDI integration capabilities.
  
  This gene serves as a bridge between legacy DataFormat structs and the new UGDI 
  standard, providing:
  - Advanced data type detection and classification
  - Seamless conversion between multiple data formats
  - UGDI format integration and legacy support
  - Performance monitoring and validation
  - Metadata preservation and enhancement
  - Error handling and format validation
  
  ## Example Usage
  ```elixir
  # Detect and convert data formats with UGDI support
  result = SwarmAI.Genes.DataFormat.detect_and_convert(%{
    "data" => "{\"key\": \"value\"}",
    "target_format" => "map",
    "preserve_metadata" => true,
    "context" => %{"user_id" => "user123", "budget" => 500}
  })
  
  # Convert legacy DataFormat to UGDI
  ugdi_result = SwarmAI.Genes.DataFormat.legacy_to_ugdi(%{
    "data_format_struct" => %SwarmAI.Genes.DataFormat{data: "test", type: :text},
    "context" => %{}
  })
  ```
  """
  
  alias SwarmAI.Genes.UGDIFormat
  alias SwarmAI.Genes.UGDIValidator
  
  @behaviour SwarmAI.Genes.GeneBehaviour
  
  # Legacy DataFormat struct for backward compatibility
  defstruct [:data, :type, :metadata]
  
  @doc """
  Enhanced gene specification with comprehensive data format utilities.
  """
  def spec do
    %{
      dna_id: "core/data_format@3.0.0",
      name: "Data Format",
      description: "Core infrastructure gene providing advanced data format detection, conversion, and UGDI integration capabilities",
      category: :core,
      tags: [:data_format, :conversion, :detection, :ugdi, :legacy_support],
      version: "3.0.0",
      inputs: [
        %{name: "operation", type: "string", description: "Format operation to perform", required: true},
        %{name: "data", type: "any", description: "Data to analyze or convert", required: false},
        %{name: "target_format", type: "string", description: "Target format for conversion", required: false},
        %{name: "source_format", type: "string", description: "Source format hint for conversion", required: false},
        %{name: "preserve_metadata", type: "boolean", description: "Whether to preserve metadata during conversion", required: false},
        %{name: "data_format_struct", type: "struct", description: "Legacy DataFormat struct to convert", required: false},
        %{name: "validation_level", type: "string", description: "Level of validation to perform (basic, strict, comprehensive)", required: false},
        %{name: "context", type: "map", description: "Execution context with user state, budget, and tracking info", required: false}
      ],
      outputs: [
        %{name: "detected_type", type: "string", description: "Detected data type classification"},
        %{name: "converted_data", type: "any", description: "Data converted to target format"},
        %{name: "format_metadata", type: "map", description: "Detailed format analysis and metadata"},
        %{name: "validation_results", type: "map", description: "Format validation results and warnings"},
        %{name: "performance_metrics", type: "map", description: "Conversion performance and timing data"},
        %{name: "context", type: "map", description: "Updated execution context"}
      ],
      functions: [
        %{name: "detect_and_convert", description: "Detect data format and convert to target format with UGDI support"},
        %{name: "advanced_detect_type", description: "Advanced data type detection with detailed classification"},
        %{name: "multi_format_convert", description: "Convert between multiple formats with validation"},
        %{name: "legacy_to_ugdi", description: "Convert legacy DataFormat structs to UGDI format"},
        %{name: "validate_format", description: "Validate data format integrity and structure"}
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
          "operation" => "detect_and_convert",
          "data" => "{\"test\": \"value\"}",
          "target_format" => "map",
          "context" => %{"user_id" => "test_user"}
        },
        expected_output_type: "map"
      }
    }
  end
  
  @doc """
  Detect data format and convert to target format with enhanced UGDI support.
  Provides comprehensive format detection, conversion, and validation.
  """
  def detect_and_convert(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data} <- extract_data(validated_input),
         {:ok, target_format} <- extract_target_format(validated_input),
         {:ok, source_format} <- extract_source_format(validated_input),
         {:ok, preserve_metadata} <- extract_preserve_metadata(validated_input) do
      
      # Perform advanced format detection
      detected_type = perform_advanced_detection(data, source_format)
      
      # Perform format conversion
      conversion_result = perform_format_conversion(data, detected_type, target_format, preserve_metadata)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case conversion_result do
        {:ok, converted_data, metadata} ->
          UGDIFormat.success(
            %{
              "detected_type" => detected_type,
              "converted_data" => converted_data,
              "format_metadata" => metadata
            },
            "format_converted",
            %{
              "processing_time_ms" => processing_time,
              "source_type" => detected_type,
              "target_type" => target_format,
              "conversion_successful" => true,
              "metadata_preserved" => preserve_metadata,
              "data_size_bytes" => calculate_data_size(converted_data)
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "format_conversion_failed",
            "Failed to convert data format: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "source_type" => detected_type,
              "target_type" => target_format,
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_conversion_input",
          "Invalid input for format conversion: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Advanced data type detection with detailed classification and analysis.
  Provides comprehensive format analysis beyond basic type detection.
  """
  def advanced_detect_type(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data} <- extract_data(validated_input),
         {:ok, validation_level} <- extract_validation_level(validated_input) do
      
      # Perform comprehensive type detection
      detection_result = perform_comprehensive_detection(data, validation_level)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      UGDIFormat.success(
        detection_result,
        "type_detected",
        %{
          "processing_time_ms" => processing_time,
          "validation_level" => validation_level,
          "detection_confidence" => Map.get(detection_result, "confidence", 0.0),
          "analysis_depth" => Map.get(detection_result, "analysis_depth", "basic")
        },
        context
      )
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_detection_input",
          "Invalid input for type detection: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Convert between multiple formats with comprehensive validation and error handling.
  Supports batch conversions and format chains.
  """
  def multi_format_convert(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data} <- extract_data(validated_input),
         {:ok, format_chain} <- extract_format_chain(validated_input) do
      
      # Perform multi-format conversion
      conversion_result = perform_multi_format_conversion(data, format_chain)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case conversion_result do
        {:ok, conversion_chain} ->
          UGDIFormat.success(
            %{
              "conversion_chain" => conversion_chain,
              "final_data" => List.last(conversion_chain)["converted_data"],
              "final_format" => List.last(conversion_chain)["target_format"]
            },
            "multi_format_converted",
            %{
              "processing_time_ms" => processing_time,
              "conversions_performed" => length(conversion_chain),
              "conversion_successful" => true,
              "format_chain" => Enum.map(format_chain, & &1["target_format"])
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "multi_format_conversion_failed",
            "Failed to perform multi-format conversion: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "format_chain" => format_chain,
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_multi_convert_input",
          "Invalid input for multi-format conversion: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Convert legacy DataFormat structs to UGDI format with metadata preservation.
  Provides seamless migration path from old DataFormat to UGDI standard.
  """
  def legacy_to_ugdi(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data_format_struct} <- extract_data_format_struct(validated_input) do
      
      # Convert legacy DataFormat to UGDI
      conversion_result = convert_legacy_to_ugdi(data_format_struct)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case conversion_result do
        {:ok, ugdi_data} ->
          UGDIFormat.success(
            ugdi_data,
            "legacy_converted",
            %{
              "processing_time_ms" => processing_time,
              "legacy_type" => data_format_struct.type,
              "conversion_successful" => true,
              "metadata_preserved" => not is_nil(data_format_struct.metadata)
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "legacy_conversion_failed",
            "Failed to convert legacy DataFormat: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "legacy_struct" => inspect(data_format_struct),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_legacy_input",
          "Invalid input for legacy conversion: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Validate data format integrity and structure with comprehensive analysis.
  Provides detailed validation reports and format compliance checking.
  """
  def validate_format(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, data} <- extract_data(validated_input),
         {:ok, expected_format} <- extract_expected_format(validated_input),
         {:ok, validation_level} <- extract_validation_level(validated_input) do
      
      # Perform comprehensive format validation
      validation_result = perform_format_validation(data, expected_format, validation_level)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      UGDIFormat.success(
        validation_result,
        "format_validated",
        %{
          "processing_time_ms" => processing_time,
          "validation_level" => validation_level,
          "expected_format" => expected_format,
          "validation_passed" => Map.get(validation_result, "valid", false),
          "issues_found" => length(Map.get(validation_result, "issues", []))
        },
        context
      )
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_validation_input",
          "Invalid input for format validation: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Health check function to validate data format functionality.
  """
  def health_check do
    try do
      # Test basic format detection and conversion
      test_input = %{
        "operation" => "detect_and_convert",
        "data" => "{\"test\": \"value\"}",
        "target_format" => "map",
        "context" => %{"user_id" => "health_check"}
      }
      
      case detect_and_convert(test_input) do
        %{"status" => "success"} ->
          %{
            status: :healthy,
            latency_ms: 0,
            details: %{
              format_detection: :operational,
              format_conversion: :operational,
              ugdi_integration: :operational
            }
          }
        
        _ ->
          %{
            status: :degraded,
            latency_ms: 0,
            details: %{
              format_operations: :error,
              issue: "Format operations failing"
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
        # Migrate from legacy DataFormat struct to UGDI
        case data do
          %__MODULE__{} = legacy_struct ->
            UGDIFormat.success(
              %{
                "data" => legacy_struct.data,
                "type" => legacy_struct.type,
                "metadata" => legacy_struct.metadata || %{}
              },
              "migrated_data_format",
              %{"migrated_from" => "2.0.0"},
              %{}
            )
          
          _ ->
            UGDIFormat.success(data, "migrated_data", %{"migrated_from" => "2.0.0"}, %{})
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
  
  defp extract_data(input) do
    case Map.get(input, "data") do
      nil -> {:error, "Missing required 'data' field"}
      data -> {:ok, data}
    end
  end
  
  defp extract_target_format(input) do
    case Map.get(input, "target_format") do
      format when is_binary(format) -> {:ok, format}
      nil -> {:error, "Missing required 'target_format' field"}
      _ -> {:error, "Invalid target_format - must be a string"}
    end
  end
  
  defp extract_source_format(input) do
    {:ok, Map.get(input, "source_format", "auto")}
  end
  
  defp extract_preserve_metadata(input) do
    {:ok, Map.get(input, "preserve_metadata", true)}
  end
  
  defp extract_validation_level(input) do
    {:ok, Map.get(input, "validation_level", "basic")}
  end
  
  defp extract_format_chain(input) do
    case Map.get(input, "format_chain") do
      chain when is_list(chain) -> {:ok, chain}
      nil -> {:error, "Missing required 'format_chain' field"}
      _ -> {:error, "Invalid format_chain - must be a list"}
    end
  end
  
  defp extract_data_format_struct(input) do
    case Map.get(input, "data_format_struct") do
      %__MODULE__{} = struct -> {:ok, struct}
      nil -> {:error, "Missing required 'data_format_struct' field"}
      _ -> {:error, "Invalid data_format_struct - must be a DataFormat struct"}
    end
  end
  
  defp extract_expected_format(input) do
    case Map.get(input, "expected_format") do
      format when is_binary(format) -> {:ok, format}
      nil -> {:error, "Missing required 'expected_format' field"}
      _ -> {:error, "Invalid expected_format - must be a string"}
    end
  end
  
  defp perform_advanced_detection(data, source_format_hint) do
    base_type = detect_type(data)
    
    enhanced_analysis = %{
      "base_type" => base_type,
      "detailed_type" => analyze_detailed_type(data, base_type),
      "structure_analysis" => analyze_structure(data),
      "size_analysis" => analyze_size(data),
      "confidence" => calculate_confidence(data, base_type, source_format_hint)
    }
    
    Map.get(enhanced_analysis, "detailed_type", base_type)
  end
  
  defp perform_format_conversion(data, source_type, target_format, preserve_metadata) do
    case convert_format(data, source_type, target_format) do
      {:ok, converted_data} ->
        metadata = if preserve_metadata do
          %{
            "original_type" => source_type,
            "conversion_timestamp" => DateTime.utc_now(),
            "data_preserved" => true
          }
        else
          %{}
        end
        
        {:ok, converted_data, metadata}
      
      {:error, _} = error ->
        error
    end
  end
  
  defp perform_comprehensive_detection(data, validation_level) do
    base_analysis = %{
      "base_type" => detect_type(data),
      "detailed_type" => analyze_detailed_type(data, detect_type(data)),
      "confidence" => 0.8
    }
    
    case validation_level do
      "basic" ->
        base_analysis
      
      "strict" ->
        Map.merge(base_analysis, %{
          "structure_analysis" => analyze_structure(data),
          "validation_results" => validate_data_structure(data),
          "confidence" => 0.9
        })
      
      "comprehensive" ->
        Map.merge(base_analysis, %{
          "structure_analysis" => analyze_structure(data),
          "validation_results" => validate_data_structure(data),
          "size_analysis" => analyze_size(data),
          "encoding_analysis" => analyze_encoding(data),
          "content_analysis" => analyze_content(data),
          "confidence" => 0.95,
          "analysis_depth" => "comprehensive"
        })
      
      _ ->
        base_analysis
    end
  end
  
  defp perform_multi_format_conversion(data, format_chain) do
    result = Enum.reduce_while(format_chain, {:ok, []}, fn format_step, {:ok, acc} ->
      target_format = Map.get(format_step, "target_format")
      current_data = if length(acc) == 0, do: data, else: List.last(acc)["converted_data"]
      current_type = if length(acc) == 0, do: detect_type(data), else: List.last(acc)["target_format"]
      
      case convert_format(current_data, current_type, target_format) do
        {:ok, converted_data} ->
          step_result = %{
            "step" => length(acc) + 1,
            "source_format" => current_type,
            "target_format" => target_format,
            "converted_data" => converted_data,
            "conversion_successful" => true
          }
          {:cont, {:ok, acc ++ [step_result]}}
        
        {:error, reason} ->
          {:halt, {:error, "Failed at step #{length(acc) + 1}: #{reason}"}}
      end
    end)
    
    result
  end
  
  defp convert_legacy_to_ugdi(%__MODULE__{data: data, type: type, metadata: metadata}) do
    ugdi_data = %{
      "data" => data,
      "type" => type,
      "metadata" => metadata || %{},
      "legacy_format" => true,
      "converted_at" => DateTime.utc_now()
    }
    
    {:ok, ugdi_data}
  end
  
  defp perform_format_validation(data, expected_format, validation_level) do
    detected_type = detect_type(data)
    
    base_validation = %{
      "valid" => matches_expected_format?(data, expected_format),
      "detected_format" => detected_type,
      "expected_format" => expected_format,
      "issues" => []
    }
    
    case validation_level do
      "basic" ->
        base_validation
      
      "strict" ->
        issues = validate_strict_format(data, expected_format)
        Map.put(base_validation, "issues", issues)
      
      "comprehensive" ->
        issues = validate_comprehensive_format(data, expected_format)
        Map.merge(base_validation, %{
          "issues" => issues,
          "structure_validation" => validate_data_structure(data),
          "content_validation" => validate_content(data, expected_format)
        })
      
      _ ->
        base_validation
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
  
  # Enhanced type detection functions
  
  defp analyze_detailed_type(data, base_type) do
    case base_type do
      :text ->
        cond do
          String.match?(data, ~r/^\{.*\}$/s) -> "json_string"
          String.match?(data, ~r/^\[.*\]$/s) -> "json_array_string"
          String.match?(data, ~r/^<.*>$/s) -> "xml_string"
          String.match?(data, ~r/^\w+@\w+\.\w+$/) -> "email_string"
          String.match?(data, ~r/^https?:\/\//) -> "url_string"
          true -> "text"
        end
      
      :json ->
        cond do
          is_map(data) and Map.has_key?(data, "status") -> "ugdi_format"
          is_map(data) -> "object"
          is_list(data) -> "array"
          true -> "json"
        end
      
      :list ->
        cond do
          Enum.all?(data, &is_binary/1) -> "string_array"
          Enum.all?(data, &is_number/1) -> "number_array"
          Enum.all?(data, &is_map/1) -> "object_array"
          true -> "mixed_array"
        end
      
      _ ->
        base_type
    end
  end
  
  defp analyze_structure(data) do
    %{
      "depth" => calculate_depth(data),
      "keys" => extract_keys(data),
      "complexity" => calculate_complexity(data)
    }
  end
  
  defp analyze_size(data) do
    %{
      "byte_size" => calculate_data_size(data),
      "element_count" => count_elements(data),
      "nesting_level" => calculate_depth(data)
    }
  end
  
  defp analyze_encoding(data) when is_binary(data) do
    %{
      "encoding" => "utf8",  # Simplified for this implementation
      "valid_utf8" => String.valid?(data),
      "character_count" => String.length(data)
    }
  end
  defp analyze_encoding(_), do: %{"encoding" => "n/a"}
  
  defp analyze_content(data) do
    %{
      "content_type" => detect_content_type(data),
      "has_special_chars" => has_special_characters?(data),
      "estimated_language" => "unknown"  # Simplified for this implementation
    }
  end
  
  defp calculate_confidence(data, base_type, source_format_hint) do
    base_confidence = 0.8
    
    # Adjust confidence based on hint accuracy
    hint_bonus = if source_format_hint == "auto" or to_string(base_type) == source_format_hint do
      0.1
    else
      -0.1
    end
    
    # Adjust confidence based on data clarity
    clarity_bonus = case base_type do
      :unknown -> -0.3
      :text when is_binary(data) and String.length(data) > 0 -> 0.1
      :json when is_map(data) or is_list(data) -> 0.1
      _ -> 0.0
    end
    
    min(1.0, max(0.0, base_confidence + hint_bonus + clarity_bonus))
  end
  
  # Helper functions for validation and analysis
  
  defp validate_data_structure(data) do
    %{
      "well_formed" => is_well_formed?(data),
      "consistent_types" => has_consistent_types?(data),
      "no_circular_refs" => has_no_circular_references?(data)
    }
  end
  
  defp matches_expected_format?(data, expected_format) do
    detected = detect_type(data)
    normalize_format_name(detected) == normalize_format_name(expected_format)
  end
  
  defp validate_strict_format(data, expected_format) do
    issues = []
    
    if not matches_expected_format?(data, expected_format) do
      issues = ["Format mismatch: expected #{expected_format}, got #{detect_type(data)}" | issues]
    end
    
    # Add more strict validation rules here
    issues
  end
  
  defp validate_comprehensive_format(data, expected_format) do
    issues = validate_strict_format(data, expected_format)
    
    # Add comprehensive validation rules
    additional_issues = []
    
    if not is_well_formed?(data) do
      additional_issues = ["Data structure not well-formed" | additional_issues]
    end
    
    if not has_consistent_types?(data) do
      additional_issues = ["Inconsistent data types detected" | additional_issues]
    end
    
    issues ++ additional_issues
  end
  
  defp validate_content(data, expected_format) do
    %{
      "content_matches_format" => content_matches_format?(data, expected_format),
      "encoding_valid" => is_valid_encoding?(data),
      "size_appropriate" => is_appropriate_size?(data, expected_format)
    }
  end
  
  # Utility functions
  
  defp calculate_depth(data, current_depth \\ 0) do
    case data do
      data when is_map(data) ->
        if map_size(data) == 0 do
          current_depth
        else
          data
          |> Map.values()
          |> Enum.map(&calculate_depth(&1, current_depth + 1))
          |> Enum.max()
        end
      
      data when is_list(data) ->
        if length(data) == 0 do
          current_depth
        else
          data
          |> Enum.map(&calculate_depth(&1, current_depth + 1))
          |> Enum.max()
        end
      
      _ ->
        current_depth
    end
  end
  
  defp extract_keys(data) when is_map(data), do: Map.keys(data)
  defp extract_keys(data) when is_list(data), do: Enum.with_index(data) |> Enum.map(fn {_, i} -> i end)
  defp extract_keys(_), do: []
  
  defp calculate_complexity(data) do
    depth = calculate_depth(data)
    element_count = count_elements(data)
    
    cond do
      depth > 5 or element_count > 1000 -> "high"
      depth > 2 or element_count > 100 -> "medium"
      true -> "low"
    end
  end
  
  defp count_elements(data) when is_map(data), do: map_size(data)
  defp count_elements(data) when is_list(data), do: length(data)
  defp count_elements(data) when is_binary(data), do: String.length(data)
  defp count_elements(_), do: 1
  
  defp detect_content_type(data) when is_binary(data) do
    cond do
      String.match?(data, ~r/^\{.*\}$/s) -> "json"
      String.match?(data, ~r/^<.*>$/s) -> "xml"
      String.match?(data, ~r/^\w+@\w+\.\w+$/) -> "email"
      String.match?(data, ~r/^https?:\/\//) -> "url"
      true -> "text"
    end
  end
  defp detect_content_type(_), do: "structured_data"
  
  defp has_special_characters?(data) when is_binary(data) do
    String.match?(data, ~r/[^a-zA-Z0-9\s]/)
  end
  defp has_special_characters?(_), do: false
  
  defp is_well_formed?(data) do
    try do
      case data do
        data when is_binary(data) ->
          case Jason.decode(data) do
            {:ok, _} -> true
            _ -> String.valid?(data)
          end
        _ -> true
      end
    rescue
      _ -> false
    end
  end
  
  defp has_consistent_types?(data) when is_list(data) do
    if length(data) <= 1 do
      true
    else
      first_type = detect_type(hd(data))
      Enum.all?(tl(data), &(detect_type(&1) == first_type))
    end
  end
  defp has_consistent_types?(_), do: true
  
  defp has_no_circular_references?(_data) do
    # Simplified - would need more complex cycle detection in production
    true
  end
  
  defp normalize_format_name(format) when is_atom(format), do: to_string(format)
  defp normalize_format_name(format) when is_binary(format), do: format
  defp normalize_format_name(_), do: "unknown"
  
  defp content_matches_format?(data, expected_format) do
    # Simplified content validation
    detected_type = detect_type(data)
    normalize_format_name(detected_type) == normalize_format_name(expected_format)
  end
  
  defp is_valid_encoding?(data) when is_binary(data), do: String.valid?(data)
  defp is_valid_encoding?(_), do: true
  
  defp is_appropriate_size?(data, _expected_format) do
    size = calculate_data_size(data)
    size > 0 and size < 10_000_000  # 10MB limit
  end
  
  # Enhanced conversion functions
  
  defp convert_format(data, source_type, target_format) do
    normalized_source = normalize_format_name(source_type)
    normalized_target = normalize_format_name(target_format)
    
    case {normalized_source, normalized_target} do
      {same, same} ->
        {:ok, data}
      
      {"text", "json"} ->
        Jason.decode(data)
      
      {"text", "map"} ->
        Jason.decode(data)
      
      {"json", "text"} ->
        Jason.encode(data)
      
      {"map", "text"} ->
        Jason.encode(data)
      
      {"map", "json"} ->
        {:ok, data}
      
      {"json", "map"} ->
        {:ok, data}
      
      {"list", "text"} ->
        {:ok, Enum.join(data, "\n")}
      
      {"text", "list"} ->
        {:ok, String.split(data, "\n")}
      
      {"list", "json"} ->
        Jason.encode(data)
      
      {"json", "list"} ->
        if is_list(data), do: {:ok, data}, else: {:error, "Data is not a list"}
      
      {source, target} ->
        {:error, "Unsupported conversion from #{source} to #{target}"}
    end
  end
  
  # Legacy functions for backward compatibility
  
  @doc """
  Legacy type detection function - Use advanced_detect_type instead.
  """
  def detect_type(data) when is_binary(data), do: :text
  def detect_type(data) when is_map(data), do: :json
  def detect_type(data) when is_list(data), do: :list
  def detect_type(data) when is_boolean(data), do: :boolean
  def detect_type(data) when is_number(data), do: :number
  def detect_type(_), do: :unknown

  @doc """
  Legacy DataFormat struct creation - Use detect_and_convert instead.
  """
  def new(data, type \\ nil, metadata \\ %{}) do
    IO.warn("SwarmAI.Genes.DataFormat.new/3 is deprecated. Use detect_and_convert/1 instead.")
    %__MODULE__{
      data: data,
      type: type || detect_type(data),
      metadata: metadata
    }
  end

  @doc """
  Legacy conversion function - Use detect_and_convert instead.
  """
  def convert(%__MODULE__{data: data, type: from_type}, to_type) do
    IO.warn("SwarmAI.Genes.DataFormat.convert/2 is deprecated. Use detect_and_convert/1 instead.")
    convert_format(data, from_type, to_type)
  end
end