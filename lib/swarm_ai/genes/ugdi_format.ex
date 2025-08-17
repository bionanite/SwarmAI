defmodule SwarmAI.Genes.UGDIFormat do
  @moduledoc """
  Universal Gene Data Interchange (UGDI) Format utilities.
  
  Provides standardized data format for seamless gene interoperability.
  All genes should use this format for input/output to ensure plug-and-play compatibility.
  
  ## Version History
  - v1.0.0: Initial UGDI format specification
  
  ## Usage Examples
  
      # Creating UGDI format data
      iex> UGDIFormat.success("processed text", %{word_count: 10}, gene_id, context)
      %{
        "status" => "success",
        "data" => %{"primary" => "processed text", "secondary" => %{word_count: 10}},
        # ... complete UGDI structure
      }
      
      # Extracting data for processing
      iex> UGDIFormat.extract_primary(ugdi_data)
      {:ok, "processed text"}
      
      # Converting legacy format
      iex> UGDIFormat.from_legacy_result({:ok, "result"}, gene_id, context)
      # Returns UGDI format
  """
  
  @version "1.0.0"
  @schema_version "1.0"
  
  # Standard data types
  @data_types ~w(text json binary list number boolean mixed)a
  @status_types ~w(success error)a
  @severity_levels ~w(error warning info)a
  
  @doc """
  Create a successful UGDI response.
  """
  def success(primary_data, secondary_data \\ %{}, gene_id, context \\ %{}, metadata_overrides \\ %{}) do
    base_metadata = generate_metadata(gene_id, primary_data, metadata_overrides)
    enhanced_context = enhance_context(context, gene_id)
    
    %{
      "status" => "success",
      "data" => %{
        "primary" => primary_data,
        "secondary" => ensure_map(secondary_data)
      },
      "metadata" => base_metadata,
      "context" => enhanced_context,
      "errors" => [],
      "links" => generate_links(primary_data, gene_id)
    }
  end
  
  @doc """
  Create an error UGDI response.
  """
  def error(error_code, error_message, gene_id, context \\ %{}, details \\ %{}, severity \\ "error") do
    error_entry = %{
      "code" => ensure_string(error_code),
      "message" => ensure_string(error_message),
      "details" => ensure_map(details),
      "severity" => ensure_string(severity),
      "timestamp" => DateTime.utc_now() |> DateTime.to_iso8601()
    }
    
    base_metadata = generate_metadata(gene_id, nil, %{})
    enhanced_context = enhance_context(context, gene_id)
    
    %{
      "status" => "error",
      "data" => %{
        "primary" => nil,
        "secondary" => %{}
      },
      "metadata" => base_metadata,
      "context" => enhanced_context,
      "errors" => [error_entry],
      "links" => %{}
    }
  end
  
  @doc """
  Extract primary data from UGDI format for processing.
  """
  def extract_primary(%{"status" => "success", "data" => %{"primary" => primary}}), do: {:ok, primary}
  def extract_primary(%{"status" => "error", "errors" => errors}), do: {:error, extract_first_error(errors)}
  def extract_primary(%{"status" => "error"}), do: {:error, :unknown_error}
  def extract_primary(_invalid), do: {:error, :invalid_ugdi_format}
  
  @doc """
  Extract secondary data from UGDI format.
  """
  def extract_secondary(%{"status" => "success", "data" => %{"secondary" => secondary}}), do: {:ok, secondary}
  def extract_secondary(_), do: {:ok, %{}}
  
  @doc """
  Extract context from UGDI format.
  """
  def extract_context(%{"context" => context}), do: {:ok, context}
  def extract_context(_), do: {:ok, %{}}
  
  @doc """
  Extract metadata from UGDI format.
  """
  def extract_metadata(%{"metadata" => metadata}), do: {:ok, metadata}
  def extract_metadata(_), do: {:ok, %{}}
  
  @doc """
  Check if data is in UGDI format.
  """
  def is_ugdi?(%{"status" => status, "data" => %{"primary" => _}, "metadata" => %{}, "context" => %{}}) 
    when status in ["success", "error"], do: true
  def is_ugdi?(_), do: false
  
  @doc """
  Convert legacy gene result to UGDI format.
  """
  def from_legacy_result({:ok, result}, gene_id, context \\ %{}) do
    # Detect data type and structure
    {primary, secondary} = case result do
      %{} = map when is_map(map) ->
        # If result is a map, try to split into primary and secondary
        primary_candidates = [:result, :data, :output, :content, :text, :value]
        primary_key = Enum.find(primary_candidates, &Map.has_key?(map, &1))
        
        if primary_key do
          primary = Map.get(map, primary_key)
          secondary = Map.delete(map, primary_key)
          {primary, secondary}
        else
          # Use entire map as primary if no clear primary key found
          {map, %{}}
        end
        
      _ ->
        # For non-map results, use as primary data
        {result, %{}}
    end
    
    success(primary, secondary, gene_id, context)
  end
  
  def from_legacy_result({:error, reason}, gene_id, context \\ %{}) do
    error_code = case reason do
      atom when is_atom(atom) -> Atom.to_string(atom) |> String.upcase()
      binary when is_binary(binary) -> "PROCESSING_ERROR"
      _ -> "UNKNOWN_ERROR"
    end
    
    error(error_code, inspect(reason), gene_id, context, %{original_error: reason})
  end
  
  def from_legacy_result(other, gene_id, context \\ %{}) do
    # Handle other return formats (bare values, different tuples, etc.)
    case other do
      value when not is_tuple(value) ->
        # Bare value - wrap as successful result
        success(value, %{}, gene_id, context)
        
      {status, _} = tuple when status not in [:ok, :error] ->
        # Unknown tuple format - treat as successful result
        success(tuple, %{}, gene_id, context)
        
      _ ->
        # Fallback error
        error("INVALID_RETURN_FORMAT", "Unsupported return format: #{inspect(other)}", 
              gene_id, context, %{original_return: other})
    end
  end
  
  @doc """
  Merge two UGDI format data structures (for gene chaining).
  """
  def merge(ugdi1, ugdi2, merge_strategy \\ :append) do
    case {ugdi1["status"], ugdi2["status"]} do
      {"success", "success"} ->
        merged_data = merge_data(ugdi1["data"], ugdi2["data"], merge_strategy)
        merged_metadata = merge_metadata(ugdi1["metadata"], ugdi2["metadata"])
        merged_context = merge_context(ugdi1["context"], ugdi2["context"])
        
        %{
          "status" => "success",
          "data" => merged_data,
          "metadata" => merged_metadata,
          "context" => merged_context,
          "errors" => ugdi1["errors"] ++ ugdi2["errors"],
          "links" => Map.merge(ugdi1["links"] || %{}, ugdi2["links"] || %{})
        }
        
      {_, "error"} ->
        # If second operation failed, return the error
        ugdi2
        
      {"error", _} ->
        # If first operation failed, return that error but add context from second
        enhanced_context = merge_context(ugdi1["context"], ugdi2["context"])
        Map.put(ugdi1, "context", enhanced_context)
    end
  end
  
  @doc """
  Validate UGDI format structure.
  """
  def validate(ugdi_data) do
    with :ok <- validate_status(ugdi_data),
         :ok <- validate_data(ugdi_data),
         :ok <- validate_metadata(ugdi_data),
         :ok <- validate_context(ugdi_data) do
      {:ok, :valid}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  @doc """
  Convert UGDI format to JSON string.
  """
  def to_json(ugdi_data) do
    Jason.encode(ugdi_data)
  end
  
  @doc """
  Parse JSON string to UGDI format.
  """
  def from_json(json_string) do
    case Jason.decode(json_string) do
      {:ok, data} -> 
        if is_ugdi?(data), do: {:ok, data}, else: {:error, :not_ugdi_format}
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Private helper functions
  
  defp generate_metadata(gene_id, data, overrides) do
    execution_id = generate_execution_id()
    
    base = %{
      "gene_info" => %{
        "id" => ensure_string(gene_id),
        "execution_id" => execution_id,
        "timestamp" => DateTime.utc_now() |> DateTime.to_iso8601(),
        "processing_time_ms" => 0  # Will be updated by caller if needed
      },
      "data_info" => %{
        "type" => detect_data_type(data),
        "format" => detect_data_format(data),
        "size" => calculate_data_size(data),
        "encoding" => "utf-8",
        "schema_version" => @schema_version
      },
      "quality" => %{
        "confidence" => 1.0,
        "completeness" => 1.0,
        "accuracy" => 1.0,
        "reliability" => "high"
      },
      "provenance" => %{
        "source_gene" => ensure_string(gene_id),
        "transformation_chain" => [ensure_string(gene_id)],
        "original_input_hash" => nil,
        "data_lineage" => ["direct_output"]
      }
    }
    
    deep_merge(base, ensure_map(overrides))
  end
  
  defp enhance_context(context, gene_id) do
    current_time = DateTime.utc_now()
    
    base_context = %{
      "execution" => %{
        "gene_execution_count" => 1,
        "total_processing_time_ms" => 0,
        "last_gene_executed" => ensure_string(gene_id),
        "execution_path" => [ensure_string(gene_id)]
      },
      "user" => %{},
      "system" => %{
        "budget" => %{},
        "policies" => %{},
        "resources" => %{}
      },
      "custom" => %{}
    }
    
    incoming_context = ensure_map(context)
    
    # Merge with intelligence - increment counters, append paths, etc.
    merged = deep_merge(base_context, incoming_context)
    
    # Update execution tracking
    execution = merged["execution"]
    updated_execution = execution
    |> Map.update("gene_execution_count", 1, &(&1 + 1))
    |> Map.put("last_gene_executed", ensure_string(gene_id))
    |> Map.update("execution_path", [ensure_string(gene_id)], &(&1 ++ [ensure_string(gene_id)]))
    
    Map.put(merged, "execution", updated_execution)
  end
  
  defp generate_links(data, gene_id) do
    # Generate suggested next genes and alternative outputs based on data type
    data_type = detect_data_type(data)
    
    suggestions = case data_type do
      "text" -> ["language/text_cleaner@1.0.0", "language/keyword_extractor@1.0.0", "language/sentiment_analyzer@1.0.0"]
      "json" -> ["core/json_processor@1.0.0", "core/data_validator@1.0.0"]
      "list" -> ["core/list_processor@1.0.0", "analytics/aggregator@1.0.0"]
      _ -> []
    end
    
    %{
      "next_suggested_genes" => suggestions,
      "alternative_outputs" => [data_type],
      "related_data" => %{}
    }
  end
  
  defp detect_data_type(data) do
    cond do
      is_binary(data) -> "text"
      is_map(data) -> "json"
      is_list(data) -> "list"
      is_number(data) -> "number"
      is_boolean(data) -> "boolean"
      is_nil(data) -> "null"
      true -> "mixed"
    end
  end
  
  defp detect_data_format(data) do
    case detect_data_type(data) do
      "text" -> "utf8"
      "json" -> "elixir_map"
      "list" -> "elixir_list"
      "number" -> "elixir_number"
      "boolean" -> "elixir_boolean"
      _ -> "unknown"
    end
  end
  
  defp calculate_data_size(data) do
    try do
      data |> :erlang.term_to_binary() |> byte_size()
    rescue
      _ -> 0
    end
  end
  
  defp generate_execution_id do
    :crypto.strong_rand_bytes(16) |> Base.encode16(case: :lower)
  end
  
  defp extract_first_error([error | _]), do: error
  defp extract_first_error([]), do: %{"code" => "UNKNOWN_ERROR", "message" => "Unknown error occurred"}
  
  defp merge_data(data1, data2, :append) do
    # Append data2's primary to data1's secondary, keep data1's primary
    secondary = Map.merge(data1["secondary"], %{"appended_data" => data2["primary"]})
    secondary = Map.merge(secondary, data2["secondary"])
    
    %{
      "primary" => data1["primary"],
      "secondary" => secondary
    }
  end
  
  defp merge_data(_data1, data2, :replace) do
    # Replace with data2
    data2
  end
  
  defp merge_metadata(meta1, meta2) do
    # Merge provenance and update transformation chain
    chain1 = get_in(meta1, ["provenance", "transformation_chain"]) || []
    chain2 = get_in(meta2, ["provenance", "transformation_chain"]) || []
    
    merged = deep_merge(meta1, meta2)
    put_in(merged, ["provenance", "transformation_chain"], chain1 ++ chain2)
  end
  
  defp merge_context(ctx1, ctx2) do
    deep_merge(ctx1, ctx2)
  end
  
  # Validation functions
  defp validate_status(%{"status" => status}) when status in ["success", "error"], do: :ok
  defp validate_status(_), do: {:error, :invalid_status}
  
  defp validate_data(%{"data" => %{"primary" => _}}), do: :ok
  defp validate_data(_), do: {:error, :invalid_data_structure}
  
  defp validate_metadata(%{"metadata" => %{"gene_info" => %{"id" => _}}}), do: :ok
  defp validate_metadata(_), do: {:error, :invalid_metadata}
  
  defp validate_context(%{"context" => context}) when is_map(context), do: :ok
  defp validate_context(_), do: {:error, :invalid_context}
  
  # Utility functions
  defp ensure_string(value) when is_binary(value), do: value
  defp ensure_string(value) when is_atom(value), do: Atom.to_string(value)
  defp ensure_string(value), do: inspect(value)
  
  defp ensure_map(value) when is_map(value), do: value
  defp ensure_map(_), do: %{}
  
  defp deep_merge(left, right) do
    Map.merge(left, right, fn
      _k, left_val, right_val when is_map(left_val) and is_map(right_val) ->
        deep_merge(left_val, right_val)
      _k, _left_val, right_val ->
        right_val
    end)
  end
end