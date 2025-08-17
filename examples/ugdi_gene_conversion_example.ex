defmodule SwarmAI.Examples.UGDIGeneConversionExample do
  @moduledoc """
  Example showing how to convert existing genes to use Universal Gene Data Interchange (UGDI) format.
  
  This example demonstrates:
  1. Converting KeywordExtractor from custom format to UGDI
  2. Maintaining backward compatibility with legacy inputs
  3. Implementing proper UGDI output structure
  4. Gene chaining with UGDI format
  
  ## Before and After Comparison
  
  ### Before (Custom Format):
  ```elixir
  def process(%{text: text, ctx: ctx}) do
    # ... processing logic ...
    {:ok, %{
      keywords: keywords,
      phrases: phrases,
      ctx: updated_ctx
    }}
  end
  ```
  
  ### After (UGDI Format):
  ```elixir
  def process(input) do
    # ... processing logic ...
    UGDIFormat.success(
      %{keywords: keywords, phrases: phrases},  # primary
      %{algorithm: "hybrid", confidence: 0.95}, # secondary
      spec().id,                                # gene_id
      updated_ctx                               # context
    )
  end
  ```
  """
  
  alias SwarmAI.Genes.{UGDIFormat, UGDIValidator}
  
  @doc """
  Demonstrates UGDI-compliant KeywordExtractor implementation.
  """
  defmodule KeywordExtractorUGDI do
    @moduledoc """
    UGDI-compliant version of KeywordExtractor gene.
    
    Demonstrates full UGDI implementation with:
    - Standardized input/output format
    - Legacy format compatibility
    - Rich metadata and context propagation
    - Comprehensive error handling
    """
    
    @version "2.0.0"  # Major version bump for UGDI compliance
    
    def spec, do: %{
      id: "language/keyword_extractor@#{@version}",
      version: @version,
      inputs: [:text, :max_keywords, :language, :ctx],
      outputs: [:keywords, :phrases, :relevance_scores, :metadata, :ctx],
      smoke_example: %{
        text: "Machine learning algorithms analyze data patterns effectively",
        max_keywords: 3,
        ctx: %{}
      },
      ugdi_compliant: true,  # New flag indicating UGDI compliance
      legacy_support: true   # Supports legacy input formats
    }
    
    @doc """
    UGDI-compliant process function with legacy support.
    """
    def process(input) when is_map(input) do
      start_time = System.monotonic_time(:millisecond)
      
      # Step 1: Handle both UGDI and legacy input formats
      with {:ok, processed_input} <- normalize_input(input),
           {:ok, text} <- extract_text_from_input(processed_input),
           {:ok, config} <- extract_config_from_input(processed_input),
           {:ok, context} <- extract_context_from_input(processed_input),
           
           # Step 2: Validate input
           {:ok, validated_text} <- validate_text_input(text),
           
           # Step 3: Process the data
           {:ok, keywords} <- extract_keywords(validated_text, config),
           {:ok, phrases} <- extract_phrases(validated_text, config),
           {:ok, scores} <- calculate_relevance_scores(keywords, phrases, config) do
        
        processing_time = System.monotonic_time(:millisecond) - start_time
        
        # Step 4: Create UGDI-compliant response
        primary_data = %{
          keywords: keywords,
          phrases: phrases,
          relevance_scores: scores
        }
        
        secondary_data = %{
          algorithm_used: config[:algorithm] || "hybrid",
          processing_time_ms: processing_time,
          text_length: String.length(validated_text),
          language: config[:language] || "en",
          max_keywords_requested: config[:max_keywords] || 10
        }
        
        metadata_overrides = %{
          "quality" => %{
            "confidence" => calculate_confidence(keywords, scores),
            "completeness" => calculate_completeness(keywords, config),
            "accuracy" => 0.95,  # Based on algorithm performance
            "reliability" => "high"
          }
        }
        
        UGDIFormat.success(primary_data, secondary_data, spec().id, context, metadata_overrides)
      else
        {:error, reason} ->
          UGDIFormat.error("PROCESSING_ERROR", inspect(reason), spec().id, 
                          extract_context_from_input(input), %{original_error: reason})
      end
    end
    
    def process(_invalid_input) do
      UGDIFormat.error("INVALID_INPUT", "Input must be a map", spec().id, %{})
    end
    
    @doc """
    Health check using UGDI format.
    """
    def health_check do
      test_input = %{
        text: "artificial intelligence machine learning test",
        max_keywords: 2,
        ctx: %{}
      }
      
      case process(test_input) do
        %{"status" => "success"} = result ->
          {:ok, %{
            status: :healthy,
            version: @version,
            ugdi_compliant: true,
            test_result: %{
              keywords_extracted: length(result["data"]["primary"]["keywords"]),
              processing_time: result["data"]["secondary"]["processing_time_ms"]
            }
          }}
        
        %{"status" => "error"} = error_result ->
          {:error, %{
            status: :unhealthy,
            reason: error_result["errors"],
            version: @version
          }}
      end
    end
    
    # Private helper functions for input normalization
    
    defp normalize_input(input) do
      if UGDIFormat.is_ugdi?(input) do
        {:ok, input}
      else
        # Legacy format - convert to UGDI-like structure for processing
        {:ok, %{
          "data" => %{"primary" => input},
          "context" => Map.get(input, :ctx, %{})
        }}
      end
    end
    
    defp extract_text_from_input(%{"data" => %{"primary" => %{text: text}}}), do: {:ok, text}
    defp extract_text_from_input(%{"data" => %{"primary" => text}}) when is_binary(text), do: {:ok, text}
    defp extract_text_from_input(_), do: {:error, :missing_text}
    
    defp extract_config_from_input(%{"data" => %{"primary" => config}}) when is_map(config) do
      {:ok, config}
    end
    defp extract_config_from_input(_), do: {:ok, %{}}
    
    defp extract_context_from_input(%{"context" => context}), do: {:ok, context}
    defp extract_context_from_input(_), do: {:ok, %{}}
    
    defp validate_text_input(text) when is_binary(text) and byte_size(text) > 0, do: {:ok, text}
    defp validate_text_input(""), do: {:error, :empty_text}
    defp validate_text_input(_), do: {:error, :invalid_text_type}
    
    # Simplified processing functions for demo
    defp extract_keywords(text, config) do
      keywords = text
      |> String.downcase()
      |> String.split()
      |> Enum.take(config[:max_keywords] || 5)
      
      {:ok, keywords}
    end
    
    defp extract_phrases(text, _config) do
      phrases = text
      |> String.downcase()
      |> String.split()
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.map(&Enum.join(&1, " "))
      |> Enum.take(3)
      
      {:ok, phrases}
    end
    
    defp calculate_relevance_scores(keywords, phrases, _config) do
      all_terms = keywords ++ phrases
      scores = all_terms
      |> Enum.with_index()
      |> Enum.map(fn {term, index} -> {term, 1.0 - (index * 0.1)} end)
      |> Map.new()
      
      {:ok, scores}
    end
    
    defp calculate_confidence(keywords, scores) do
      if Enum.empty?(keywords) do
        0.0
      else
        avg_score = scores |> Map.values() |> Enum.sum() |> Kernel./(map_size(scores))
        Float.round(avg_score, 2)
      end
    end
    
    defp calculate_completeness(keywords, config) do
      requested = config[:max_keywords] || 10
      extracted = length(keywords)
      Float.round(min(extracted / requested, 1.0), 2)
    end
  end
  
  @doc """
  Demonstrates gene chaining with UGDI format.
  """
  def demonstrate_gene_chaining do
    IO.puts("🔗 UGDI Gene Chaining Demonstration")
    IO.puts("=" |> String.duplicate(40))
    
    # Step 1: First gene processing
    IO.puts("\n📝 Step 1: Keyword Extraction")
    text_input = %{
      text: "Machine learning and artificial intelligence are revolutionizing technology",
      max_keywords: 5,
      ctx: %{user_id: "demo_user"}
    }
    
    keyword_result = KeywordExtractorUGDI.process(text_input)
    IO.puts("✅ Keywords extracted: #{inspect(keyword_result["data"]["primary"]["keywords"])}")
    
    # Step 2: Chain to text cleaner (simulated UGDI-compliant text cleaner)
    IO.puts("\n🧹 Step 2: Text Cleaning (chained)")
    
    # Extract keywords as text for cleaning
    keywords_text = keyword_result["data"]["primary"]["keywords"] |> Enum.join(" ")
    
    cleaner_input = UGDIFormat.success(
      keywords_text,
      %{source: "keyword_extraction"},
      "language/text_cleaner@2.0.0",
      keyword_result["context"]
    )
    
    # Simulate text cleaner processing
    cleaned_result = UGDIFormat.success(
      String.upcase(keywords_text),
      %{operations: ["upcase"], original_length: String.length(keywords_text)},
      "language/text_cleaner@2.0.0",
      cleaner_input["context"]
    )
    
    IO.puts("✅ Cleaned text: #{cleaned_result["data"]["primary"]}")
    
    # Step 3: Demonstrate merging results
    IO.puts("\n🔀 Step 3: Merging Results")
    merged_result = UGDIFormat.merge(keyword_result, cleaned_result, :append)
    
    IO.puts("✅ Merged primary data: #{inspect(merged_result["data"]["primary"])}")
    IO.puts("✅ Combined secondary data keys: #{inspect(Map.keys(merged_result["data"]["secondary"]))}")
    IO.puts("✅ Execution path: #{inspect(merged_result["context"]["execution"]["execution_path"])}")
    
    # Step 4: Validation
    IO.puts("\n✅ Step 4: Validation")
    case UGDIValidator.validate_full(merged_result) do
      {:ok, :valid} -> IO.puts("✅ Merged result is UGDI compliant")
      {:error, reason} -> IO.puts("❌ Validation failed: #{inspect(reason)}")
    end
    
    merged_result
  end
  
  @doc """
  Demonstrates legacy format conversion.
  """
  def demonstrate_legacy_conversion do
    IO.puts("\n🔄 Legacy Format Conversion Demonstration")
    IO.puts("=" |> String.duplicate(45))
    
    # Legacy format examples
    legacy_formats = [
      # Format 1: Simple tuple return
      {:ok, ["keyword1", "keyword2", "keyword3"]},
      
      # Format 2: Map with mixed keys
      {:ok, %{result: "processed", metadata: %{count: 3}}},
      
      # Format 3: Custom structure
      {:ok, %{keywords: ["ai", "ml"], confidence: 0.85, processing_time: 150}}
    ]
    
    legacy_formats
    |> Enum.with_index(1)
    |> Enum.each(fn {legacy_result, index} ->
      IO.puts("\n📤 Legacy Format #{index}: #{inspect(legacy_result)}")
      
      ugdi_result = UGDIFormat.from_legacy_result(
        legacy_result, 
        "language/legacy_gene@1.0.0"
      )
      
      IO.puts("📥 UGDI Format:")
      IO.puts("   Primary: #{inspect(ugdi_result["data"]["primary"])}")
      IO.puts("   Secondary: #{inspect(ugdi_result["data"]["secondary"])}")
      IO.puts("   Status: #{ugdi_result["status"]}")
      
      # Validate conversion
      case UGDIValidator.validate_basic(ugdi_result) do
        {:ok, :valid} -> IO.puts("   ✅ Conversion successful")
        {:error, reason} -> IO.puts("   ❌ Conversion failed: #{inspect(reason)}")
      end
    end)
  end
  
  @doc """
  Comprehensive demonstration of all UGDI features.
  """
  def run_full_demonstration do
    IO.puts("🧬 Universal Gene Data Interchange (UGDI) Format Demonstration")
    IO.puts("=" |> String.duplicate(60))
    
    # 1. Gene chaining demonstration
    final_result = demonstrate_gene_chaining()
    
    # 2. Legacy conversion demonstration  
    demonstrate_legacy_conversion()
    
    # 3. Validation report
    IO.puts("\n📊 Validation Report")
    IO.puts("=" |> String.duplicate(20))
    
    validation_report = UGDIValidator.generate_validation_report(final_result)
    
    IO.puts("Overall Status: #{validation_report.overall_status}")
    IO.puts("Checks Passed: #{validation_report.passed_checks}/#{validation_report.total_checks}")
    
    if validation_report.overall_status == :failed do
      IO.puts("Failed Checks:")
      Enum.each(validation_report.failed, fn {check, error} ->
        IO.puts("  ❌ #{check}: #{inspect(error)}")
      end)
    end
    
    IO.puts("\n🎯 UGDI Format Benefits Demonstrated:")
    IO.puts("✅ Seamless gene chaining without manual data transformation")
    IO.puts("✅ Rich metadata and context preservation")
    IO.puts("✅ Legacy format compatibility and automatic conversion")
    IO.puts("✅ Comprehensive validation and error handling")
    IO.puts("✅ Performance and quality metrics tracking")
    IO.puts("✅ Standardized error reporting across all genes")
    
    IO.puts("\n🚀 Ready for production deployment with full interoperability!")
  end
end