defmodule SwarmAI.Genes.TextCleaner do
  @moduledoc """
  Enhanced Text Cleaner Gene for SwarmAI - Core infrastructure gene providing comprehensive
  text cleaning, normalization, and preprocessing capabilities with UGDI format support.
  
  This gene serves as the primary text preprocessing engine, providing:
  - Advanced HTML and markup removal with intelligent preservation
  - Multi-language text normalization and encoding fixes
  - Intelligent whitespace and formatting standardization
  - Content-aware character filtering and sanitization
  - Performance monitoring and text analysis metrics
  - UGDI format integration with legacy support
  
  ## Example Usage
  ```elixir
  # Comprehensive text cleaning with analysis
  result = SwarmAI.Genes.TextCleaner.clean_text(%{
    "text" => "<p>Hello   world!\\r\\n\\tWith   mixed   formatting</p>",
    "cleaning_options" => %{
      "remove_html" => true,
      "normalize_whitespace" => true,
      "analyze_content" => true
    },
    "context" => %{"user_id" => "user123", "budget" => 500}
  })
  
  # Advanced text normalization with custom rules
  normalized = SwarmAI.Genes.TextCleaner.normalize_text(%{
    "text" => "Mixed    CASE   text   with   Inconsistent   formatting!",
    "normalization_rules" => %{
      "case_conversion" => "lowercase",
      "remove_extra_spaces" => true,
      "preserve_sentence_structure" => true
    },
    "context" => %{}
  })
  ```
  """
  
  alias SwarmAI.Genes.{UGDIFormat, UGDIValidator, DataFormat}
  
  @behaviour SwarmAI.Genes.GeneBehaviour
  
  @doc """
  Enhanced gene specification with comprehensive text cleaning capabilities.
  """
  def spec do
    %{
      dna_id: "core/text_cleaner@3.0.0",
      name: "Text Cleaner",
      description: "Core infrastructure gene providing comprehensive text cleaning, normalization, and preprocessing capabilities",
      category: :core,
      tags: [:text_processing, :cleaning, :normalization, :html_removal, :encoding, :preprocessing],
      version: "3.0.0",
      inputs: [
        %{name: "operation", type: "string", description: "Text cleaning operation to perform", required: true},
        %{name: "text", type: "string", description: "Text content to clean and process", required: false},
        %{name: "cleaning_options", type: "map", description: "Text cleaning configuration options", required: false},
        %{name: "normalization_rules", type: "map", description: "Text normalization rules and settings", required: false},
        %{name: "preserve_formatting", type: "boolean", description: "Whether to preserve certain formatting elements", required: false},
        %{name: "analyze_content", type: "boolean", description: "Whether to perform content analysis during cleaning", required: false},
        %{name: "encoding_fix", type: "boolean", description: "Whether to attempt encoding issue fixes", required: false},
        %{name: "custom_filters", type: "list", description: "Custom text filtering rules", required: false},
        %{name: "context", type: "map", description: "Execution context with user state, budget, and tracking info", required: false}
      ],
      outputs: [
        %{name: "cleaned_text", type: "string", description: "Cleaned and processed text content"},
        %{name: "cleaning_summary", type: "map", description: "Summary of cleaning operations performed"},
        %{name: "content_analysis", type: "map", description: "Analysis of text content and characteristics"},
        %{name: "quality_metrics", type: "map", description: "Text quality and processing metrics"},
        %{name: "encoding_issues", type: "list", description: "Detected and fixed encoding issues"},
        %{name: "performance_metrics", type: "map", description: "Processing performance and timing data"},
        %{name: "context", type: "map", description: "Updated execution context"}
      ],
      functions: [
        %{name: "clean_text", description: "Comprehensive text cleaning with configurable options"},
        %{name: "normalize_text", description: "Advanced text normalization with intelligent rules"},
        %{name: "remove_markup", description: "Remove HTML/XML markup with content preservation options"},
        %{name: "fix_encoding", description: "Detect and fix text encoding issues"},
        %{name: "analyze_and_clean", description: "Combined analysis and cleaning with detailed reporting"}
      ],
      dependencies: [
        "SwarmAI.Genes.UGDIFormat",
        "SwarmAI.Genes.UGDIValidator"
      ],
      health_check: true,
      migration_support: true,
      smoke_test: %{
        inputs: %{
          "operation" => "clean_text",
          "text" => "<p>Test   text</p>",
          "cleaning_options" => %{"remove_html" => true},
          "context" => %{"user_id" => "test_user"}
        },
        expected_output_type: "map"
      }
    }
  end
  
  @doc """
  Comprehensive text cleaning with configurable options and detailed analysis.
  """
  def clean_text(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, text} <- extract_text(validated_input),
         {:ok, cleaning_options} <- extract_cleaning_options(validated_input),
         {:ok, analyze_content} <- extract_analyze_content(validated_input) do
      
      # Perform comprehensive text cleaning
      cleaning_result = perform_comprehensive_cleaning(text, cleaning_options)
      
      # Optional content analysis
      content_analysis = if analyze_content do
        analyze_text_content(text, cleaning_result)
      else
        %{"analyzed" => false}
      end
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case cleaning_result do
        {:ok, cleaned_text, cleaning_summary} ->
          UGDIFormat.success(
            %{
              "cleaned_text" => cleaned_text,
              "cleaning_summary" => cleaning_summary,
              "content_analysis" => content_analysis
            },
            "text_cleaned",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "cleaned_length" => String.length(cleaned_text),
              "reduction_ratio" => calculate_reduction_ratio(text, cleaned_text),
              "operations_applied" => Map.keys(cleaning_options) |> length(),
              "cleaning_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "text_cleaning_failed",
            "Failed to clean text: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_clean_input",
          "Invalid input for text cleaning: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Advanced text normalization with intelligent rules and preservation options.
  """
  def normalize_text(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, text} <- extract_text(validated_input),
         {:ok, normalization_rules} <- extract_normalization_rules(validated_input),
         {:ok, preserve_formatting} <- extract_preserve_formatting(validated_input) do
      
      # Perform advanced text normalization
      normalization_result = perform_advanced_normalization(text, normalization_rules, preserve_formatting)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case normalization_result do
        {:ok, normalized_text, normalization_summary} ->
          UGDIFormat.success(
            %{
              "normalized_text" => normalized_text,
              "normalization_summary" => normalization_summary
            },
            "text_normalized",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "normalized_length" => String.length(normalized_text),
              "rules_applied" => Map.keys(normalization_rules) |> length(),
              "formatting_preserved" => preserve_formatting,
              "normalization_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "text_normalization_failed",
            "Failed to normalize text: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_normalize_input",
          "Invalid input for text normalization: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Remove HTML/XML markup with intelligent content preservation options.
  """
  def remove_markup(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, text} <- extract_text(validated_input),
         {:ok, preserve_formatting} <- extract_preserve_formatting(validated_input) do
      
      # Perform intelligent markup removal
      removal_result = perform_intelligent_markup_removal(text, preserve_formatting)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case removal_result do
        {:ok, cleaned_text, removed_elements} ->
          UGDIFormat.success(
            %{
              "cleaned_text" => cleaned_text,
              "removed_elements" => removed_elements
            },
            "markup_removed",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "cleaned_length" => String.length(cleaned_text),
              "elements_removed" => length(removed_elements),
              "formatting_preserved" => preserve_formatting,
              "removal_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "markup_removal_failed",
            "Failed to remove markup: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_markup_input",
          "Invalid input for markup removal: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Detect and fix text encoding issues with detailed reporting.
  """
  def fix_encoding(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, text} <- extract_text(validated_input) do
      
      # Perform encoding detection and fixing
      encoding_result = detect_and_fix_encoding(text)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case encoding_result do
        {:ok, fixed_text, encoding_issues} ->
          UGDIFormat.success(
            %{
              "fixed_text" => fixed_text,
              "encoding_issues" => encoding_issues
            },
            "encoding_fixed",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "fixed_length" => String.length(fixed_text),
              "issues_found" => length(encoding_issues),
              "encoding_valid" => String.valid?(fixed_text),
              "fixing_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "encoding_fix_failed",
            "Failed to fix encoding: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_encoding_input",
          "Invalid input for encoding fix: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Combined analysis and cleaning with comprehensive reporting and quality metrics.
  """
  def analyze_and_clean(input) when is_map(input) do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, validated_input} <- UGDIValidator.validate_input(input, spec()),
         {:ok, context} <- extract_context(validated_input),
         {:ok, text} <- extract_text(validated_input),
         {:ok, cleaning_options} <- extract_cleaning_options(validated_input) do
      
      # Perform comprehensive analysis and cleaning
      analysis_result = perform_comprehensive_analysis_and_cleaning(text, cleaning_options)
      
      # Calculate performance metrics
      end_time = System.monotonic_time(:millisecond)
      processing_time = end_time - start_time
      
      case analysis_result do
        {:ok, cleaned_text, comprehensive_report} ->
          UGDIFormat.success(
            %{
              "cleaned_text" => cleaned_text,
              "comprehensive_report" => comprehensive_report
            },
            "text_analyzed_and_cleaned",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "cleaned_length" => String.length(cleaned_text),
              "analysis_depth" => "comprehensive",
              "quality_score" => Map.get(comprehensive_report, "quality_score", 0.0),
              "processing_successful" => true
            },
            context
          )
        
        {:error, reason} ->
          UGDIFormat.error(
            "analysis_cleaning_failed",
            "Failed to analyze and clean text: #{inspect(reason)}",
            %{
              "processing_time_ms" => processing_time,
              "original_length" => String.length(text),
              "failure_reason" => reason
            },
            context
          )
      end
    else
      {:error, reason} ->
        UGDIFormat.error(
          "invalid_analysis_input",
          "Invalid input for analysis and cleaning: #{inspect(reason)}",
          %{"validation_error" => reason},
          %{}
        )
    end
  end
  
  @doc """
  Health check function to validate text cleaner functionality.
  """
  def health_check do
    try do
      # Test basic text cleaning
      test_input = %{
        "operation" => "clean_text",
        "text" => "<p>Test   text</p>",
        "cleaning_options" => %{"remove_html" => true, "normalize_whitespace" => true},
        "context" => %{"user_id" => "health_check"}
      }
      
      case clean_text(test_input) do
        %{"status" => "success"} ->
          %{
            status: :healthy,
            latency_ms: 0,
            details: %{
              text_cleaning: :operational,
              html_removal: :operational,
              whitespace_normalization: :operational,
              ugdi_integration: :operational
            }
          }
        
        _ ->
          %{
            status: :degraded,
            latency_ms: 0,
            details: %{
              text_operations: :error,
              issue: "Text cleaning operations failing"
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
        # Migrate from legacy DataFormat and GeneInterface to UGDI
        case data do
          {:ok, %{data: cleaned_text, type: :text, metadata: metadata}} ->
            UGDIFormat.success(
              cleaned_text,
              "text",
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
            UGDIFormat.success(data, "migrated_text", %{"migrated_from" => "2.0.0"}, %{})
        end
      
      "1.0.0" ->
        # Legacy format migration
        UGDIFormat.success(data, "legacy_migrated", %{"migrated_from" => "1.0.0"}, %{})
      
      _ ->
        {:error, "Unsupported migration from version #{old_version}"}
    end
  end

  
  # Private helper functions for input extraction
  
  defp extract_context(input) do
    context = Map.get(input, "context", %{})
    {:ok, Map.merge(%{"user_id" => "anonymous", "budget" => 1000}, context)}
  end
  
  defp extract_text(input) do
    case Map.get(input, "text") do
      text when is_binary(text) -> {:ok, text}
      nil -> {:error, "Missing required 'text' field"}
      _ -> {:error, "Invalid text - must be a string"}
    end
  end
  
  defp extract_cleaning_options(input) do
    {:ok, Map.get(input, "cleaning_options", %{})}
  end
  
  defp extract_normalization_rules(input) do
    {:ok, Map.get(input, "normalization_rules", %{})}
  end
  
  defp extract_preserve_formatting(input) do
    {:ok, Map.get(input, "preserve_formatting", false)}
  end
  
  defp extract_analyze_content(input) do
    {:ok, Map.get(input, "analyze_content", false)}
  end
  
  # Enhanced text processing functions
  
  defp perform_comprehensive_cleaning(text, options) do
    try do
      cleaned_text = text
      |> apply_cleaning_operation("remove_html", options)
      |> apply_cleaning_operation("decode_entities", options)
      |> apply_cleaning_operation("normalize_whitespace", options)
      |> apply_cleaning_operation("remove_unwanted_chars", options)
      |> apply_cleaning_operation("normalize_line_endings", options)
      |> apply_cleaning_operation("trim", options)
      |> apply_cleaning_operation("fix_encoding", options)
      
      cleaning_summary = generate_cleaning_summary(text, cleaned_text, options)
      
      {:ok, cleaned_text, cleaning_summary}
    rescue
      e -> {:error, "Text cleaning failed: #{Exception.message(e)}"}
    end
  end
  
  defp perform_advanced_normalization(text, rules, preserve_formatting) do
    try do
      normalized_text = text
      |> apply_normalization_rule("case_conversion", rules)
      |> apply_normalization_rule("remove_extra_spaces", rules)
      |> apply_normalization_rule("standardize_punctuation", rules)
      |> apply_normalization_rule("normalize_unicode", rules)
      |> apply_normalization_rule("preserve_sentence_structure", rules, preserve_formatting)
      
      normalization_summary = generate_normalization_summary(text, normalized_text, rules)
      
      {:ok, normalized_text, normalization_summary}
    rescue
      e -> {:error, "Text normalization failed: #{Exception.message(e)}"}
    end
  end
  
  defp perform_intelligent_markup_removal(text, preserve_formatting) do
    try do
      removed_elements = []
      
      # Extract markup elements before removal for reporting
      markup_elements = extract_markup_elements(text)
      
      cleaned_text = if preserve_formatting do
        remove_markup_preserve_formatting(text)
      else
        remove_all_markup(text)
      end
      
      {:ok, cleaned_text, markup_elements}
    rescue
      e -> {:error, "Markup removal failed: #{Exception.message(e)}"}
    end
  end
  
  defp detect_and_fix_encoding(text) do
    try do
      encoding_issues = []
      
      # Check for common encoding issues
      issues = detect_encoding_issues(text)
      
      # Fix detected issues
      fixed_text = fix_detected_encoding_issues(text, issues)
      
      {:ok, fixed_text, issues}
    rescue
      e -> {:error, "Encoding fix failed: #{Exception.message(e)}"}
    end
  end
  
  defp perform_comprehensive_analysis_and_cleaning(text, options) do
    try do
      # Initial analysis
      initial_analysis = analyze_text_structure(text)
      
      # Perform cleaning
      {:ok, cleaned_text, cleaning_summary} = perform_comprehensive_cleaning(text, options)
      
      # Post-cleaning analysis
      final_analysis = analyze_text_structure(cleaned_text)
      
      # Generate comprehensive report
      comprehensive_report = %{
        "initial_analysis" => initial_analysis,
        "cleaning_summary" => cleaning_summary,
        "final_analysis" => final_analysis,
        "quality_score" => calculate_text_quality_score(cleaned_text),
        "improvements" => calculate_improvements(initial_analysis, final_analysis)
      }
      
      {:ok, cleaned_text, comprehensive_report}
    rescue
      e -> {:error, "Comprehensive analysis and cleaning failed: #{Exception.message(e)}"}
    end
  end
  
  # Core text processing operations
  
  defp apply_cleaning_operation(text, "remove_html", options) do
    if Map.get(options, "remove_html", false) do
      enhanced_remove_html(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "decode_entities", options) do
    if Map.get(options, "decode_entities", false) do
      enhanced_decode_entities(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "normalize_whitespace", options) do
    if Map.get(options, "normalize_whitespace", false) do
      enhanced_normalize_whitespace(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "remove_unwanted_chars", options) do
    if Map.get(options, "remove_unwanted_chars", false) do
      enhanced_remove_unwanted_chars(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "normalize_line_endings", options) do
    if Map.get(options, "normalize_line_endings", false) do
      enhanced_normalize_line_endings(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "trim", options) do
    if Map.get(options, "trim", true) do
      String.trim(text)
    else
      text
    end
  end
  
  defp apply_cleaning_operation(text, "fix_encoding", options) do
    if Map.get(options, "fix_encoding", false) do
      {:ok, fixed_text, _issues} = detect_and_fix_encoding(text)
      fixed_text
    else
      text
    end
  end
  
  defp apply_normalization_rule(text, "case_conversion", rules) do
    case Map.get(rules, "case_conversion") do
      "lowercase" -> String.downcase(text)
      "uppercase" -> String.upcase(text)
      "title_case" -> title_case(text)
      "sentence_case" -> sentence_case(text)
      _ -> text
    end
  end
  
  defp apply_normalization_rule(text, "remove_extra_spaces", rules) do
    if Map.get(rules, "remove_extra_spaces", false) do
      String.replace(text, ~r/\s+/, " ")
    else
      text
    end
  end
  
  defp apply_normalization_rule(text, "standardize_punctuation", rules) do
    if Map.get(rules, "standardize_punctuation", false) do
      text
      |> String.replace(~r/["""]/, "\"")
      |> String.replace(~r/[''']/, "'")
      |> String.replace(~r/[–—]/, "-")
      |> String.replace(~r/…/, "...")
    else
      text
    end
  end
  
  defp apply_normalization_rule(text, "normalize_unicode", rules) do
    if Map.get(rules, "normalize_unicode", false) do
      # Basic unicode normalization
      :unicode.characters_to_nfc_binary(text)
    else
      text
    end
  end
  
  defp apply_normalization_rule(text, "preserve_sentence_structure", rules, preserve_formatting) do
    if Map.get(rules, "preserve_sentence_structure", false) and preserve_formatting do
      preserve_sentence_boundaries(text)
    else
      text
    end
  end
  
  # Enhanced text processing functions
  
  defp enhanced_remove_html(text) do
    text
    |> String.replace(~r/<script[^>]*>.*?<\/script>/is, "")  # Remove script tags and content
    |> String.replace(~r/<style[^>]*>.*?<\/style>/is, "")   # Remove style tags and content
    |> String.replace(~r/<!--.*?-->/s, "")                  # Remove comments
    |> String.replace(~r/<[^>]*>/, " ")                     # Remove remaining tags
    |> String.replace(~r/\s+/, " ")                         # Normalize whitespace
    |> String.trim()
  end
  
  defp enhanced_decode_entities(text) do
    text
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&apos;", "'")
    |> String.replace("&nbsp;", " ")
    |> String.replace("&mdash;", "—")
    |> String.replace("&ndash;", "–")
    |> String.replace("&hellip;", "...")
    |> String.replace("&lsquo;", "'")
    |> String.replace("&rsquo;", "'")
    |> String.replace("&ldquo;", "\"")
    |> String.replace("&rdquo;", "\"")
    |> decode_numeric_entities()
  end
  
  defp enhanced_normalize_whitespace(text) do
    text
    |> String.replace(~r/[\r\n\t]+/, " ")      # Convert line breaks and tabs to spaces
    |> String.replace(~r/\s+/, " ")            # Normalize multiple spaces
    |> String.replace(~r/\s*\n\s*/, "\n")      # Clean up line breaks
    |> String.trim()
  end
  
  defp enhanced_remove_unwanted_chars(text) do
    text
    |> String.replace(~r/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/, "")  # Remove control characters
    |> String.replace(~r/[\uFEFF\u200B-\u200D\u2060]/, "")       # Remove zero-width characters
    |> String.replace(~r/[^\x20-\x7E\u00A0-\uFFFF]/, "")         # Keep printable ASCII and Unicode
  end
  
  defp enhanced_normalize_line_endings(text) do
    text
    |> String.replace(~r/\r\n/, "\n")          # Windows to Unix
    |> String.replace(~r/\r/, "\n")            # Mac to Unix
    |> String.replace(~r/\n{3,}/, "\n\n")      # Limit consecutive line breaks
  end
  
  # Text analysis functions
  
  defp analyze_text_content(original_text, cleaned_text) do
    %{
      "word_count" => count_words(cleaned_text),
      "sentence_count" => count_sentences(cleaned_text),
      "paragraph_count" => count_paragraphs(cleaned_text),
      "character_distribution" => analyze_character_distribution(cleaned_text),
      "readability_score" => calculate_readability_score(cleaned_text),
      "language_detection" => detect_language(cleaned_text),
      "content_type" => classify_content_type(cleaned_text)
    }
  end
  
  defp analyze_text_structure(text) do
    %{
      "length" => String.length(text),
      "word_count" => count_words(text),
      "line_count" => count_lines(text),
      "has_html" => contains_html?(text),
      "encoding_valid" => String.valid?(text),
      "whitespace_ratio" => calculate_whitespace_ratio(text),
      "special_chars_count" => count_special_characters(text)
    }
  end
  
  defp generate_cleaning_summary(original_text, cleaned_text, options) do
    %{
      "operations_applied" => get_applied_operations(options),
      "length_change" => String.length(cleaned_text) - String.length(original_text),
      "reduction_percentage" => calculate_reduction_percentage(original_text, cleaned_text),
      "quality_improvement" => calculate_quality_improvement(original_text, cleaned_text)
    }
  end
  
  defp generate_normalization_summary(original_text, normalized_text, rules) do
    %{
      "rules_applied" => Map.keys(rules),
      "length_change" => String.length(normalized_text) - String.length(original_text),
      "case_changes" => count_case_changes(original_text, normalized_text),
      "punctuation_changes" => count_punctuation_changes(original_text, normalized_text)
    }
  end
  
  # Utility functions
  
  defp calculate_reduction_ratio(original_text, cleaned_text) do
    original_length = String.length(original_text)
    cleaned_length = String.length(cleaned_text)
    
    if original_length > 0 do
      Float.round((original_length - cleaned_length) / original_length, 3)
    else
      0.0
    end
  end
  
  defp count_words(text) do
    text
    |> String.split(~r/\s+/)
    |> Enum.reject(&(&1 == ""))
    |> length()
  end
  
  defp count_sentences(text) do
    text
    |> String.split(~r/[.!?]+/)
    |> Enum.reject(&(String.trim(&1) == ""))
    |> length()
  end
  
  defp count_paragraphs(text) do
    text
    |> String.split(~r/\n\s*\n/)
    |> Enum.reject(&(String.trim(&1) == ""))
    |> length()
  end
  
  defp count_lines(text) do
    text
    |> String.split("\n")
    |> length()
  end
  
  defp contains_html?(text) do
    String.match?(text, ~r/<[^>]+>/)
  end
  
  defp calculate_whitespace_ratio(text) do
    if String.length(text) == 0 do
      0.0
    else
      whitespace_count = text
      |> String.graphemes()
      |> Enum.count(&String.match?(&1, ~r/\s/))
      
      Float.round(whitespace_count / String.length(text), 3)
    end
  end
  
  defp count_special_characters(text) do
    text
    |> String.graphemes()
    |> Enum.count(&String.match?(&1, ~r/[^\w\s]/))
  end
  
  defp analyze_character_distribution(text) do
    chars = String.graphemes(text)
    total = length(chars)
    
    if total == 0 do
      %{"letters" => 0, "digits" => 0, "spaces" => 0, "punctuation" => 0, "other" => 0}
    else
      %{
        "letters" => Enum.count(chars, &String.match?(&1, ~r/\p{L}/u)) / total,
        "digits" => Enum.count(chars, &String.match?(&1, ~r/\d/)) / total,
        "spaces" => Enum.count(chars, &String.match?(&1, ~r/\s/)) / total,
        "punctuation" => Enum.count(chars, &String.match?(&1, ~r/\p{P}/u)) / total,
        "other" => Enum.count(chars, &(not String.match?(&1, ~r/[\p{L}\d\s\p{P}]/u))) / total
      }
    end
  end
  
  defp calculate_readability_score(text) do
    # Simplified readability score based on sentence and word length
    words = count_words(text)
    sentences = count_sentences(text)
    
    if sentences > 0 and words > 0 do
      avg_words_per_sentence = words / sentences
      avg_chars_per_word = String.length(text) / words
      
      # Simple readability formula (lower is better)
      score = (avg_words_per_sentence * 1.5) + (avg_chars_per_word * 0.5)
      Float.round(score, 2)
    else
      0.0
    end
  end
  
  defp detect_language(text) do
    # Simplified language detection based on character patterns
    cond do
      String.match?(text, ~r/[а-яё]/i) -> "russian"
      String.match?(text, ~r/[中文]/) -> "chinese"
      String.match?(text, ~r/[ひらがなカタカナ]/) -> "japanese"
      String.match?(text, ~r/[αβγδε]/) -> "greek"
      String.match?(text, ~r/[àáâãäåæçèéêë]/) -> "romance_language"
      true -> "english_or_unknown"
    end
  end
  
  defp classify_content_type(text) do
    cond do
      String.match?(text, ~r/<[^>]+>/) -> "html_content"
      String.match?(text, ~r/^#+\s/) -> "markdown_content"
      String.match?(text, ~r/\w+@\w+\.\w+/) -> "contains_email"
      String.match?(text, ~r/https?:\/\//) -> "contains_urls"
      String.match?(text, ~r/^\d+\./) -> "numbered_list"
      String.match?(text, ~r/^[*-]\s/) -> "bulleted_list"
      true -> "plain_text"
    end
  end
  
  defp calculate_text_quality_score(text) do
    # Composite quality score based on multiple factors
    readability = min(calculate_readability_score(text) / 20.0, 1.0)  # Normalize to 0-1
    encoding_quality = if String.valid?(text), do: 1.0, else: 0.0
    structure_quality = calculate_structure_quality(text)
    content_quality = calculate_content_quality(text)
    
    weights = %{
      readability: 0.3,
      encoding: 0.2,
      structure: 0.25,
      content: 0.25
    }
    
    score = (readability * weights.readability) +
            (encoding_quality * weights.encoding) +
            (structure_quality * weights.structure) +
            (content_quality * weights.content)
    
    Float.round(score, 3)
  end
  
  defp calculate_structure_quality(text) do
    # Quality based on text structure (paragraphs, sentences, etc.)
    words = count_words(text)
    sentences = count_sentences(text)
    paragraphs = count_paragraphs(text)
    
    cond do
      words == 0 -> 0.0
      sentences == 0 -> 0.2
      paragraphs == 0 -> 0.5
      true -> min(1.0, (sentences / words) * 10 + (paragraphs / sentences) * 2)
    end
  end
  
  defp calculate_content_quality(text) do
    # Quality based on content characteristics
    char_dist = analyze_character_distribution(text)
    
    # Prefer balanced character distribution
    letter_ratio = Map.get(char_dist, "letters", 0)
    space_ratio = Map.get(char_dist, "spaces", 0)
    
    if letter_ratio > 0.6 and space_ratio > 0.1 and space_ratio < 0.3 do
      1.0
    else
      0.5
    end
  end
  
  defp calculate_improvements(initial_analysis, final_analysis) do
    %{
      "length_improvement" => compare_metric(initial_analysis, final_analysis, "length"),
      "encoding_improvement" => compare_boolean_metric(initial_analysis, final_analysis, "encoding_valid"),
      "html_removal" => initial_analysis["has_html"] && !final_analysis["has_html"],
      "whitespace_optimization" => compare_ratio_improvement(initial_analysis, final_analysis, "whitespace_ratio")
    }
  end
  
  defp compare_metric(initial, final, key) do
    initial_val = Map.get(initial, key, 0)
    final_val = Map.get(final, key, 0)
    final_val - initial_val
  end
  
  defp compare_boolean_metric(initial, final, key) do
    initial_val = Map.get(initial, key, false)
    final_val = Map.get(final, key, false)
    final_val and not initial_val
  end
  
  defp compare_ratio_improvement(initial, final, key) do
    initial_val = Map.get(initial, key, 0.0)
    final_val = Map.get(final, key, 0.0)
    
    # For whitespace ratio, lower is usually better
    if initial_val > final_val do
      "improved"
    else
      "no_change"
    end
  end
  
  # Additional helper functions
  
  defp extract_markup_elements(text) do
    # Extract all HTML/XML elements for reporting
    Regex.scan(~r/<[^>]+>/, text)
    |> Enum.map(&hd/1)
    |> Enum.uniq()
  end
  
  defp remove_markup_preserve_formatting(text) do
    # Remove markup but preserve basic formatting like line breaks
    text
    |> String.replace(~r/<br\s*\/?>/, "\n")
    |> String.replace(~r/<\/p>/, "\n\n")
    |> String.replace(~r/<[^>]*>/, "")
    |> String.replace(~r/\n{3,}/, "\n\n")
  end
  
  defp remove_all_markup(text) do
    String.replace(text, ~r/<[^>]*>/, " ")
  end
  
  defp detect_encoding_issues(text) do
    issues = []
    
    # Check for invalid UTF-8
    issues = if not String.valid?(text) do
      ["invalid_utf8" | issues]
    else
      issues
    end
    
    # Check for common encoding artifacts
    issues = if String.contains?(text, "Ã") do
      ["latin1_artifacts" | issues]
    else
      issues
    end
    
    # Check for replacement characters
    issues = if String.contains?(text, "�") do
      ["replacement_characters" | issues]
    else
      issues
    end
    
    issues
  end
  
  defp fix_detected_encoding_issues(text, issues) do
    Enum.reduce(issues, text, fn issue, acc ->
      case issue do
        "replacement_characters" ->
          String.replace(acc, "�", "")
        
        "latin1_artifacts" ->
          # Basic Latin-1 to UTF-8 fixes
          acc
          |> String.replace("Ã¡", "á")
          |> String.replace("Ã©", "é")
          |> String.replace("Ã­", "í")
          |> String.replace("Ã³", "ó")
          |> String.replace("Ãº", "ú")
        
        _ -> acc
      end
    end)
  end
  
  defp decode_numeric_entities(text) do
    # Decode numeric HTML entities like &#39; &#8217; etc.
    Regex.replace(~r/&#(\d+);/, text, fn _, num ->
      case Integer.parse(num) do
        {code, ""} when code >= 32 and code <= 126 -> <<code>>
        {code, ""} when code > 126 -> :unicode.characters_to_binary([code])
        _ -> ""
      end
    end)
  end
  
  defp title_case(text) do
    text
    |> String.split()
    |> Enum.map(&String.capitalize/1)
    |> Enum.join(" ")
  end
  
  defp sentence_case(text) do
    # Capitalize first letter of each sentence
    Regex.replace(~r/([.!?]\s*)([a-z])/, String.downcase(text), fn _, punct, letter ->
      punct <> String.upcase(letter)
    end)
    |> String.capitalize()  # Capitalize very first letter
  end
  
  defp preserve_sentence_boundaries(text) do
    # Ensure proper spacing around sentence boundaries
    text
    |> String.replace(~r/([.!?])([A-Z])/, "\\1 \\2")
    |> String.replace(~r/\s*([.!?])\s*/, "\\1 ")
  end
  
  defp get_applied_operations(options) do
    operations = []
    operations = if Map.get(options, "remove_html"), do: ["remove_html" | operations], else: operations
    operations = if Map.get(options, "decode_entities"), do: ["decode_entities" | operations], else: operations
    operations = if Map.get(options, "normalize_whitespace"), do: ["normalize_whitespace" | operations], else: operations
    operations = if Map.get(options, "remove_unwanted_chars"), do: ["remove_unwanted_chars" | operations], else: operations
    operations = if Map.get(options, "normalize_line_endings"), do: ["normalize_line_endings" | operations], else: operations
    operations = if Map.get(options, "trim", true), do: ["trim" | operations], else: operations
    operations = if Map.get(options, "fix_encoding"), do: ["fix_encoding" | operations], else: operations
    Enum.reverse(operations)
  end
  
  defp calculate_reduction_percentage(original_text, cleaned_text) do
    original_length = String.length(original_text)
    cleaned_length = String.length(cleaned_text)
    
    if original_length > 0 do
      Float.round(((original_length - cleaned_length) / original_length) * 100, 2)
    else
      0.0
    end
  end
  
  defp calculate_quality_improvement(original_text, cleaned_text) do
    original_quality = calculate_text_quality_score(original_text)
    cleaned_quality = calculate_text_quality_score(cleaned_text)
    
    Float.round(cleaned_quality - original_quality, 3)
  end
  
  defp count_case_changes(original_text, normalized_text) do
    # Count how many characters changed case
    orig_chars = String.graphemes(original_text)
    norm_chars = String.graphemes(normalized_text)
    
    Enum.zip(orig_chars, norm_chars)
    |> Enum.count(fn {orig, norm} -> orig != norm and String.downcase(orig) == String.downcase(norm) end)
  end
  
  defp count_punctuation_changes(original_text, normalized_text) do
    # Count punctuation standardization changes
    orig_punct = Regex.scan(~r/\p{P}/u, original_text) |> length()
    norm_punct = Regex.scan(~r/\p{P}/u, normalized_text) |> length()
    
    abs(orig_punct - norm_punct)
  end
  
  # Legacy functions for backward compatibility
  
  @doc """
  Legacy clean function - Use clean_text instead.
  """
  def clean(text, options \\ %{}) when is_binary(text) do
    IO.warn("SwarmAI.Genes.TextCleaner.clean/2 is deprecated. Use clean_text/1 instead.")
    
    # Convert legacy options format to new format
    cleaning_options = %{
      "remove_html" => Map.get(options, :remove_html, false),
      "decode_entities" => Map.get(options, :decode_entities, false),
      "normalize_whitespace" => Map.get(options, :normalize_whitespace, false),
      "remove_unwanted_chars" => Map.get(options, :remove_unwanted_chars, false),
      "normalize_line_endings" => Map.get(options, :normalize_line_endings, false),
      "trim" => Map.get(options, :trim, true)
    }
    
    case perform_comprehensive_cleaning(text, cleaning_options) do
      {:ok, cleaned_text, _summary} -> {:ok, cleaned_text}
      error -> error
    end
  end

  @doc """
  Legacy remove_html function - Use remove_markup instead.
  """
  def remove_html(text) when is_binary(text) do
    IO.warn("SwarmAI.Genes.TextCleaner.remove_html/1 is deprecated. Use remove_markup/1 instead.")
    enhanced_remove_html(text)
  end

  @doc """
  Legacy normalize_whitespace function - Use normalize_text instead.
  """
  def normalize_whitespace(text) when is_binary(text) do
    IO.warn("SwarmAI.Genes.TextCleaner.normalize_whitespace/1 is deprecated. Use normalize_text/1 instead.")
    enhanced_normalize_whitespace(text)
  end

  @doc """
  Legacy remove_unwanted_chars function - Use clean_text instead.
  """
  def remove_unwanted_chars(text) when is_binary(text) do
    IO.warn("SwarmAI.Genes.TextCleaner.remove_unwanted_chars/1 is deprecated. Use clean_text/1 instead.")
    enhanced_remove_unwanted_chars(text)
  end

  @doc """
  Legacy normalize_line_endings function - Use normalize_text instead.
  """
  def normalize_line_endings(text) when is_binary(text) do
    IO.warn("SwarmAI.Genes.TextCleaner.normalize_line_endings/1 is deprecated. Use normalize_text/1 instead.")
    enhanced_normalize_line_endings(text)
  end
end
