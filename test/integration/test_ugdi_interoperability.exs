#!/usr/bin/env elixir

# Comprehensive test for Universal Gene Data Interchange (UGDI) format
# Demonstrates seamless gene interoperability and data format standardization

defmodule UGDIInteroperabilityTest do
  alias SwarmAI.Genes.{UGDIFormat, UGDIValidator}
  
  def run_all_tests do
    IO.puts("🧬 Universal Gene Data Interchange (UGDI) Interoperability Test")
    IO.puts("=" |> String.duplicate(65))
    
    tests = [
      {"Basic UGDI Format Creation", &test_basic_ugdi_creation/0},
      {"Legacy Format Conversion", &test_legacy_conversion/0},
      {"Gene Input/Output Validation", &test_gene_validation/0},
      {"Context Propagation", &test_context_propagation/0},
      {"Gene Chaining", &test_gene_chaining/0},
      {"Data Type Consistency", &test_data_type_consistency/0},
      {"Error Handling", &test_error_handling/0},
      {"Performance Metrics", &test_performance_metrics/0},
      {"Comprehensive Validation", &test_comprehensive_validation/0}
    ]
    
    results = Enum.map(tests, fn {name, test_fn} ->
      IO.puts("\n🧪 Testing: #{name}")
      
      try do
        case test_fn.() do
          :ok -> 
            IO.puts("   ✅ PASSED")
            {name, :passed}
          {:error, reason} ->
            IO.puts("   ❌ FAILED: #{inspect(reason)}")
            {name, {:failed, reason}}
        end
      rescue
        error ->
          IO.puts("   💥 ERROR: #{Exception.message(error)}")
          {name, {:error, Exception.message(error)}}
      end
    end)
    
    # Summary
    IO.puts("\n📊 Test Summary")
    IO.puts("=" |> String.duplicate(20))
    
    passed = Enum.count(results, fn {_, result} -> result == :passed end)
    total = length(results)
    
    IO.puts("Tests Passed: #{passed}/#{total}")
    
    if passed == total do
      IO.puts("🎉 All tests passed! UGDI format is working perfectly.")
    else
      IO.puts("⚠️  Some tests failed. Check implementation details.")
      
      failed_tests = Enum.filter(results, fn {_, result} -> result != :passed end)
      Enum.each(failed_tests, fn {name, result} ->
        IO.puts("   ❌ #{name}: #{inspect(result)}")
      end)
    end
    
    results
  end
  
  # Test 1: Basic UGDI format creation
  defp test_basic_ugdi_creation do
    gene_id = "test/basic_gene@1.0.0"
    primary_data = "test data"
    secondary_data = %{"metadata" => "test metadata"}
    context = %{"user_id" => "test_user"}
    
    # Create success result
    success_result = UGDIFormat.success(primary_data, secondary_data, gene_id, context)
    
    # Validate structure
    unless success_result["status"] == "success", do: throw({:error, :invalid_status})
    unless success_result["data"]["primary"] == primary_data, do: throw({:error, :invalid_primary})
    unless is_map(success_result["metadata"]), do: throw({:error, :missing_metadata})
    unless is_map(success_result["context"]), do: throw({:error, :missing_context})
    
    # Create error result
    error_result = UGDIFormat.error("TEST_ERROR", "Test error message", gene_id, context)
    
    unless error_result["status"] == "error", do: throw({:error, :invalid_error_status})
    unless is_list(error_result["errors"]), do: throw({:error, :missing_errors})
    
    :ok
  end
  
  # Test 2: Legacy format conversion
  defp test_legacy_conversion do
    gene_id = "test/legacy_gene@1.0.0"
    
    # Test various legacy formats
    legacy_formats = [
      {:ok, "simple string result"},
      {:ok, %{result: "map result", count: 5}},
      {:ok, ["item1", "item2", "item3"]},
      {:error, "something went wrong"},
      {:error, :atom_error}
    ]
    
    Enum.each(legacy_formats, fn legacy_result ->
      ugdi_result = UGDIFormat.from_legacy_result(legacy_result, gene_id)
      
      # Validate conversion
      unless is_map(ugdi_result), do: throw({:error, :conversion_not_map})
      unless ugdi_result["status"] in ["success", "error"], do: throw({:error, :invalid_converted_status})
      
      case UGDIValidator.validate_basic(ugdi_result) do
        {:ok, :valid} -> :ok
        {:error, reason} -> throw({:error, {:validation_failed, reason}})
      end
    end)
    
    :ok
  end
  
  # Test 3: Gene input/output validation
  defp test_gene_validation do
    gene_id = "test/validation_gene@1.0.0"
    
    # Test valid UGDI input
    valid_ugdi = UGDIFormat.success("test data", %{}, gene_id, %{})
    
    case UGDIValidator.validate_gene_input(valid_ugdi) do
      {:ok, :valid} -> :ok
      {:error, reason} -> throw({:error, {:valid_input_failed, reason}})
    end
    
    # Test legacy input (should be acceptable)
    legacy_input = %{text: "test text", ctx: %{}}
    
    case UGDIValidator.validate_gene_input(legacy_input) do
      {:ok, :convertible_legacy_format} -> :ok
      {:error, reason} -> throw({:error, {:legacy_input_failed, reason}})
    end
    
    # Test invalid input
    case UGDIValidator.validate_gene_input("not a map") do
      {:error, :input_must_be_map} -> :ok
      _ -> throw({:error, :should_reject_invalid_input})
    end
    
    :ok
  end
  
  # Test 4: Context propagation
  defp test_context_propagation do
    gene_id = "test/context_gene@1.0.0"
    
    initial_context = %{
      "user" => %{"user_id" => "test123"},
      "system" => %{"budget" => %{"remaining" => 100}},
      "execution" => %{"gene_execution_count" => 3}
    }
    
    result = UGDIFormat.success("output", %{}, gene_id, initial_context)
    
    # Check context enhancement
    final_context = result["context"]
    
    # User context should be preserved
    unless final_context["user"]["user_id"] == "test123", do: throw({:error, :user_context_lost})
    
    # System context should be preserved
    unless final_context["system"]["budget"]["remaining"] == 100, do: throw({:error, :system_context_lost})
    
    # Execution context should be updated
    unless final_context["execution"]["gene_execution_count"] == 4, do: throw({:error, :execution_count_not_updated})
    unless final_context["execution"]["last_gene_executed"] == gene_id, do: throw({:error, :last_gene_not_updated})
    
    :ok
  end
  
  # Test 5: Gene chaining
  defp test_gene_chaining do
    # Simulate gene chain: TextProcessor -> KeywordExtractor -> Analyzer
    
    # Gene 1: Text processing
    gene1_result = UGDIFormat.success(
      "PROCESSED TEXT DATA",
      %{"processing_method" => "uppercase"},
      "language/text_processor@2.0.0",
      %{"user_id" => "chain_test"}
    )
    
    # Gene 2: Keyword extraction (chained from Gene 1)
    case UGDIFormat.extract_primary(gene1_result) do
      {:ok, processed_text} ->
        keywords = processed_text |> String.split() |> Enum.take(3)
        
        gene2_context = gene1_result["context"]
        gene2_result = UGDIFormat.success(
          %{"keywords" => keywords},
          %{"extraction_method" => "simple_split"},
          "language/keyword_extractor@2.0.0",
          gene2_context
        )
        
        # Gene 3: Analysis (chained from Gene 2)
        case UGDIFormat.extract_primary(gene2_result) do
          {:ok, keyword_data} ->
            analysis = %{
              "keyword_count" => length(keyword_data["keywords"]),
              "analysis_type" => "comprehensive"
            }
            
            gene3_context = gene2_result["context"]
            gene3_result = UGDIFormat.success(
              analysis,
              %{"confidence" => 0.95},
              "analytics/text_analyzer@1.0.0",
              gene3_context
            )
            
            # Check final execution path
            execution_path = gene3_result["context"]["execution"]["execution_path"]
            expected_path = [
              "language/text_processor@2.0.0",
              "language/keyword_extractor@2.0.0", 
              "analytics/text_analyzer@1.0.0"
            ]
            
            unless execution_path == expected_path, do: throw({:error, {:invalid_execution_path, execution_path}})
            
            # Check execution count
            final_count = gene3_result["context"]["execution"]["gene_execution_count"]
            unless final_count == 3, do: throw({:error, {:invalid_execution_count, final_count}})
            
            :ok
            
          {:error, reason} -> throw({:error, {:gene2_extract_failed, reason}})
        end
        
      {:error, reason} -> throw({:error, {:gene1_extract_failed, reason}})
    end
  end
  
  # Test 6: Data type consistency
  defp test_data_type_consistency do
    test_cases = [
      {"text", "hello world"},
      {"json", %{"key" => "value"}},
      {"list", [1, 2, 3]},
      {"number", 42},
      {"boolean", true}
    ]
    
    Enum.each(test_cases, fn {expected_type, data} ->
      gene_id = "test/type_consistency@1.0.0"
      result = UGDIFormat.success(data, %{}, gene_id, %{})
      
      case UGDIValidator.validate_data_type_consistency(result) do
        {:ok, :consistent} -> :ok
        {:error, reason} -> throw({:error, {:type_consistency_failed, expected_type, reason}})
      end
    end)
    
    :ok
  end
  
  # Test 7: Error handling
  defp test_error_handling do
    gene_id = "test/error_gene@1.0.0"
    
    # Test error creation
    error_result = UGDIFormat.error(
      "TEST_ERROR",
      "This is a test error",
      gene_id,
      %{"user_id" => "error_test"},
      %{"additional_info" => "debug data"},
      "error"
    )
    
    # Validate error structure
    unless error_result["status"] == "error", do: throw({:error, :invalid_error_status})
    unless length(error_result["errors"]) == 1, do: throw({:error, :missing_error_entry})
    
    error_entry = List.first(error_result["errors"])
    unless error_entry["code"] == "TEST_ERROR", do: throw({:error, :invalid_error_code})
    unless error_entry["severity"] == "error", do: throw({:error, :invalid_error_severity})
    
    # Test error validation
    case UGDIValidator.validate_full(error_result) do
      {:ok, :valid} -> :ok
      {:error, reason} -> throw({:error, {:error_validation_failed, reason}})
    end
    
    :ok
  end
  
  # Test 8: Performance metrics
  defp test_performance_metrics do
    gene_id = "test/performance_gene@1.0.0"
    
    start_time = System.monotonic_time(:millisecond)
    :timer.sleep(10)  # Simulate processing time
    processing_time = System.monotonic_time(:millisecond) - start_time
    
    result = UGDIFormat.success(
      "performance test result",
      %{"processing_time_ms" => processing_time},
      gene_id,
      %{}
    )
    
    # Check that timing information is captured
    unless processing_time > 0, do: throw({:error, :invalid_processing_time})
    
    # Check metadata includes performance info
    gene_info = result["metadata"]["gene_info"]
    unless is_binary(gene_info["timestamp"]), do: throw({:error, :missing_timestamp})
    unless is_binary(gene_info["execution_id"]), do: throw({:error, :missing_execution_id})
    
    :ok
  end
  
  # Test 9: Comprehensive validation
  defp test_comprehensive_validation do
    gene_id = "test/comprehensive_gene@1.0.0"
    
    # Create a comprehensive UGDI result
    result = UGDIFormat.success(
      %{"main_result" => "comprehensive test"},
      %{
        "processing_info" => "test processing",
        "metadata" => %{"version" => "1.0.0"},
        "metrics" => %{"duration" => 100}
      },
      gene_id,
      %{
        "user" => %{"id" => "comp_test"},
        "system" => %{"version" => "2.0.0"}
      }
    )
    
    # Run full validation
    case UGDIValidator.validate_full(result) do
      {:ok, :valid} -> :ok
      {:error, reason} -> throw({:error, {:comprehensive_validation_failed, reason}})
    end
    
    # Generate validation report
    report = UGDIValidator.generate_validation_report(result)
    
    unless report.overall_status == :passed, do: throw({:error, {:validation_report_failed, report}})
    unless report.failed_checks == 0, do: throw({:error, {:validation_has_failures, report.failed}})
    
    :ok
  end
end

# Run the comprehensive test suite
UGDIInteroperabilityTest.run_all_tests()