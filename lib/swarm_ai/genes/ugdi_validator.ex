defmodule SwarmAI.Genes.UGDIValidator do
  @moduledoc """
  Comprehensive validation utilities for Universal Gene Data Interchange (UGDI) format.
  
  Provides strict validation, format checking, and schema compliance verification
  to ensure data integrity across gene chains.
  
  ## Features
  - JSON Schema validation
  - Data type verification
  - Context structure validation
  - Performance and quality metrics validation
  - Custom validation rules
  
  ## Usage
  
      iex> UGDIValidator.validate_full(ugdi_data)
      {:ok, :valid}
      
      iex> UGDIValidator.validate_gene_compliance(gene_module)
      {:ok, %{input_validation: :passed, output_validation: :passed}}
      
      iex> UGDIValidator.validate_chain([gene1_output, gene2_input])
      {:ok, :compatible}
  """
  
  @version "1.0.0"
  
  # Standard validation rules
  @required_fields ~w(status data metadata context)
  @valid_statuses ~w(success error)
  @valid_data_types ~w(text json binary list number boolean mixed null)
  @valid_severities ~w(error warning info)
  
  @doc """
  Perform comprehensive UGDI format validation.
  """
  def validate_full(ugdi_data) when is_map(ugdi_data) do
    with :ok <- validate_structure(ugdi_data),
         :ok <- validate_status(ugdi_data),
         :ok <- validate_data_section(ugdi_data),
         :ok <- validate_metadata_section(ugdi_data),
         :ok <- validate_context_section(ugdi_data),
         :ok <- validate_errors_section(ugdi_data),
         :ok <- validate_links_section(ugdi_data),
         :ok <- validate_consistency(ugdi_data) do
      {:ok, :valid}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  def validate_full(_), do: {:error, :not_a_map}
  
  @doc """
  Quick validation for basic UGDI compliance.
  """
  def validate_basic(ugdi_data) do
    with :ok <- validate_structure(ugdi_data),
         :ok <- validate_status(ugdi_data),
         :ok <- validate_data_section(ugdi_data) do
      {:ok, :valid}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  @doc """
  Validate that a gene's output complies with UGDI format.
  """
  def validate_gene_output(gene_result, gene_id) do
    case gene_result do
      %{} = ugdi_data when is_map(ugdi_data) ->
        with {:ok, :valid} <- validate_full(ugdi_data),
             :ok <- validate_gene_id_consistency(ugdi_data, gene_id) do
          {:ok, :compliant}
        else
          {:error, reason} -> {:error, {:output_validation_failed, reason}}
        end
        
      _ ->
        {:error, {:not_ugdi_format, :output_must_be_ugdi_map}}
    end
  end
  
  @doc """
  Validate that gene inputs are UGDI compatible.
  """
  def validate_gene_input(input_data) do
    cond do
      is_map(input_data) and map_size(input_data) == 0 ->
        {:error, :empty_input}
        
      is_map(input_data) ->
        # Input can be either UGDI format or legacy format
        if SwarmAI.Genes.UGDIFormat.is_ugdi?(input_data) do
          validate_basic(input_data)
        else
          # Legacy format - check if convertible
          validate_legacy_input(input_data)
        end
        
      true ->
        {:error, :input_must_be_map}
    end
  end
  
  @doc """
  Validate gene chain compatibility.
  """
  def validate_chain_compatibility(gene_outputs) when is_list(gene_outputs) do
    gene_outputs
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, :compatible}, fn {output, index}, acc ->
      case validate_basic(output) do
        {:ok, :valid} ->
          {:cont, acc}
        {:error, reason} ->
          {:halt, {:error, {:chain_validation_failed, index, reason}}}
      end
    end)
  end
  
  def validate_chain_compatibility(_), do: {:error, :chain_must_be_list}
  
  @doc """
  Validate gene module compliance with UGDI standards.
  """
  def validate_gene_module(gene_module) when is_atom(gene_module) do
    validations = %{
      spec_function: validate_spec_function(gene_module),
      process_function: validate_process_function(gene_module),
      health_check: validate_health_check_function(gene_module),
      output_format: validate_output_format_compliance(gene_module)
    }
    
    failed_validations = validations
    |> Enum.filter(fn {_key, result} -> match?({:error, _}, result) end)
    
    if Enum.empty?(failed_validations) do
      {:ok, validations}
    else
      {:error, {:gene_module_validation_failed, failed_validations}}
    end
  end
  
  def validate_gene_module(_), do: {:error, :module_must_be_atom}
  
  @doc """
  Validate data type consistency.
  """
  def validate_data_type_consistency(ugdi_data) do
    with {:ok, primary} <- SwarmAI.Genes.UGDIFormat.extract_primary(ugdi_data),
         {:ok, metadata} <- SwarmAI.Genes.UGDIFormat.extract_metadata(ugdi_data) do
      
      declared_type = get_in(metadata, ["data_info", "type"])
      actual_type = detect_actual_type(primary)
      
      if declared_type == actual_type do
        {:ok, :consistent}
      else
        {:error, {:type_mismatch, declared_type, actual_type}}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  @doc """
  Validate context propagation correctness.
  """
  def validate_context_propagation(input_context, output_context) do
    with :ok <- validate_context_preservation(input_context, output_context),
         :ok <- validate_context_enhancements(output_context) do
      {:ok, :valid_propagation}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  @doc """
  Generate validation report for debugging.
  """
  def generate_validation_report(ugdi_data) do
    checks = [
      {"Structure", validate_structure(ugdi_data)},
      {"Status", validate_status(ugdi_data)},
      {"Data Section", validate_data_section(ugdi_data)},
      {"Metadata Section", validate_metadata_section(ugdi_data)},
      {"Context Section", validate_context_section(ugdi_data)},
      {"Errors Section", validate_errors_section(ugdi_data)},
      {"Links Section", validate_links_section(ugdi_data)},
      {"Consistency", validate_consistency(ugdi_data)},
      {"Data Type Consistency", validate_data_type_consistency(ugdi_data)}
    ]
    
    {passed, failed} = Enum.split_with(checks, fn {_name, result} -> result == :ok end)
    
    %{
      overall_status: if(Enum.empty?(failed), do: :passed, else: :failed),
      total_checks: length(checks),
      passed_checks: length(passed),
      failed_checks: length(failed),
      passed: Enum.map(passed, fn {name, _} -> name end),
      failed: Enum.map(failed, fn {name, error} -> {name, error} end),
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end
  
  # Private validation functions
  
  defp validate_structure(ugdi_data) do
    missing_fields = @required_fields
    |> Enum.reject(&Map.has_key?(ugdi_data, &1))
    
    if Enum.empty?(missing_fields) do
      :ok
    else
      {:error, {:missing_required_fields, missing_fields}}
    end
  end
  
  defp validate_status(%{"status" => status}) when status in @valid_statuses, do: :ok
  defp validate_status(%{"status" => invalid_status}), do: {:error, {:invalid_status, invalid_status}}
  defp validate_status(_), do: {:error, :missing_status}
  
  defp validate_data_section(%{"data" => %{"primary" => _} = data_section}) do
    # Validate that secondary is a map if present
    case Map.get(data_section, "secondary") do
      nil -> :ok
      secondary when is_map(secondary) -> :ok
      _ -> {:error, :secondary_must_be_map}
    end
  end
  defp validate_data_section(_), do: {:error, :invalid_data_section}
  
  defp validate_metadata_section(%{"metadata" => metadata}) when is_map(metadata) do
    required_metadata_sections = ~w(gene_info data_info)
    
    missing_sections = required_metadata_sections
    |> Enum.reject(&Map.has_key?(metadata, &1))
    
    if Enum.empty?(missing_sections) do
      with :ok <- validate_gene_info(metadata["gene_info"]),
           :ok <- validate_data_info(metadata["data_info"]) do
        :ok
      else
        {:error, reason} -> {:error, {:metadata_validation_failed, reason}}
      end
    else
      {:error, {:missing_metadata_sections, missing_sections}}
    end
  end
  defp validate_metadata_section(_), do: {:error, :invalid_metadata_section}
  
  defp validate_gene_info(%{"id" => id, "execution_id" => exec_id, "timestamp" => timestamp}) do
    with :ok <- validate_gene_id_format(id),
         :ok <- validate_execution_id_format(exec_id),
         :ok <- validate_timestamp_format(timestamp) do
      :ok
    else
      {:error, reason} -> {:error, {:gene_info_invalid, reason}}
    end
  end
  defp validate_gene_info(_), do: {:error, :invalid_gene_info}
  
  defp validate_data_info(%{"type" => type, "format" => format}) do
    if type in @valid_data_types do
      :ok
    else
      {:error, {:invalid_data_type, type}}
    end
  end
  defp validate_data_info(_), do: {:error, :invalid_data_info}
  
  defp validate_context_section(%{"context" => context}) when is_map(context), do: :ok
  defp validate_context_section(_), do: {:error, :invalid_context_section}
  
  defp validate_errors_section(%{"errors" => errors}) when is_list(errors) do
    errors
    |> Enum.with_index()
    |> Enum.reduce_while(:ok, fn {error, index}, _acc ->
      case validate_error_entry(error) do
        :ok -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, {:error_entry_invalid, index, reason}}}
      end
    end)
  end
  defp validate_errors_section(_), do: {:error, :invalid_errors_section}
  
  defp validate_error_entry(%{"code" => code, "message" => message, "severity" => severity}) 
    when is_binary(code) and is_binary(message) and severity in @valid_severities do
    :ok
  end
  defp validate_error_entry(_), do: {:error, :invalid_error_entry}
  
  defp validate_links_section(%{"links" => links}) when is_map(links), do: :ok
  defp validate_links_section(_), do: {:error, :invalid_links_section}
  
  defp validate_consistency(ugdi_data) do
    # Check consistency between status and errors
    status = ugdi_data["status"]
    errors = ugdi_data["errors"] || []
    
    case {status, Enum.empty?(errors)} do
      {"success", false} ->
        # Success status but has errors - check if they're warnings/info only
        error_severities = Enum.map(errors, & &1["severity"])
        if Enum.all?(error_severities, &(&1 in ["warning", "info"])) do
          :ok
        else
          {:error, :success_status_with_errors}
        end
      {"error", true} ->
        {:error, :error_status_without_errors}
      _ ->
        :ok
    end
  end
  
  defp validate_gene_id_consistency(ugdi_data, expected_gene_id) do
    actual_gene_id = get_in(ugdi_data, ["metadata", "gene_info", "id"])
    
    if actual_gene_id == expected_gene_id do
      :ok
    else
      {:error, {:gene_id_mismatch, expected_gene_id, actual_gene_id}}
    end
  end
  
  defp validate_legacy_input(input_data) do
    # Check if legacy input has the minimum required structure for conversion
    required_legacy_keys = [:text, :data, :input, :content]
    
    has_valid_key = required_legacy_keys
    |> Enum.any?(&Map.has_key?(input_data, &1))
    
    if has_valid_key do
      {:ok, :convertible_legacy_format}
    else
      {:error, {:invalid_legacy_format, "No recognizable data keys found"}}
    end
  end
  
  defp validate_spec_function(gene_module) do
    if function_exported?(gene_module, :spec, 0) do
      try do
        spec = gene_module.spec()
        validate_spec_structure(spec)
      rescue
        error -> {:error, {:spec_function_error, Exception.message(error)}}
      end
    else
      {:error, :spec_function_missing}
    end
  end
  
  defp validate_spec_structure(spec) when is_map(spec) do
    required_spec_keys = [:id, :version, :inputs, :outputs]
    missing_keys = required_spec_keys
    |> Enum.reject(&Map.has_key?(spec, &1))
    
    if Enum.empty?(missing_keys) do
      :ok
    else
      {:error, {:missing_spec_keys, missing_keys}}
    end
  end
  defp validate_spec_structure(_), do: {:error, :spec_must_be_map}
  
  defp validate_process_function(gene_module) do
    if function_exported?(gene_module, :process, 1) do
      :ok
    else
      {:error, :process_function_missing}
    end
  end
  
  defp validate_health_check_function(gene_module) do
    if function_exported?(gene_module, :health_check, 0) do
      :ok
    else
      {:warning, :health_check_function_missing}
    end
  end
  
  defp validate_output_format_compliance(gene_module) do
    # This would require running the gene with test data
    # For now, just check if the module exists and is compilable
    if Code.ensure_loaded?(gene_module) do
      :ok
    else
      {:error, :module_not_loadable}
    end
  end
  
  defp validate_gene_id_format(gene_id) do
    # Pattern: category/gene_name@version
    if Regex.match?(~r/^[a-z_]+\/[a-z_]+@\d+\.\d+\.\d+$/, gene_id) do
      :ok
    else
      {:error, {:invalid_gene_id_format, gene_id}}
    end
  end
  
  defp validate_execution_id_format(exec_id) when is_binary(exec_id) and byte_size(exec_id) > 0, do: :ok
  defp validate_execution_id_format(exec_id), do: {:error, {:invalid_execution_id, exec_id}}
  
  defp validate_timestamp_format(timestamp) do
    case DateTime.from_iso8601(timestamp) do
      {:ok, _dt, _offset} -> :ok
      {:error, reason} -> {:error, {:invalid_timestamp, reason}}
    end
  end
  
  defp validate_context_preservation(input_ctx, output_ctx) do
    # Check that important context keys are preserved
    important_keys = ["user", "system"]
    
    important_keys
    |> Enum.reduce_while(:ok, fn key, _acc ->
      input_val = input_ctx[key]
      output_val = output_ctx[key]
      
      if input_val != nil and output_val == nil do
        {:halt, {:error, {:context_key_lost, key}}}
      else
        {:cont, :ok}
      end
    end)
  end
  
  defp validate_context_enhancements(output_ctx) do
    # Check that execution context is properly enhanced
    execution = output_ctx["execution"] || %{}
    
    required_execution_keys = ["gene_execution_count", "last_gene_executed"]
    missing_keys = required_execution_keys
    |> Enum.reject(&Map.has_key?(execution, &1))
    
    if Enum.empty?(missing_keys) do
      :ok
    else
      {:error, {:missing_execution_context, missing_keys}}
    end
  end
  
  defp detect_actual_type(data) do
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
end