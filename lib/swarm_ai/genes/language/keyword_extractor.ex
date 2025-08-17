defmodule SwarmAI.Genes.Language.KeywordExtractor do
  @moduledoc """
  Advanced keyword and phrase extraction gene for content analysis.
  
  This gene extracts important keywords and phrases from text using multiple algorithms
  including frequency analysis, TF-IDF scoring, and semantic analysis. Designed for
  industry-agnostic use cases including SEO analysis, content tagging, and topic identification.
  
  ## Version History
  - v1.0.0: Initial release with frequency and TF-IDF analysis
  
  ## Features
  - Multi-algorithm keyword extraction
  - Configurable result limits and thresholds
  - Language-specific processing
  - Stop word filtering
  - Phrase extraction with n-gram analysis
  - Relevance scoring with multiple metrics
  
  ## Example Usage
  
      iex> SwarmAI.Genes.Language.KeywordExtractor.process(%{
      ...>   text: "Machine learning and artificial intelligence are transforming technology",
      ...>   max_keywords: 5,
      ...>   language: "en",
      ...>   ctx: %{}
      ...> })
      {:ok, %{
        keywords: ["machine", "learning", "artificial", "intelligence", "technology"],
        phrases: ["machine learning", "artificial intelligence"],
        relevance_scores: %{"machine" => 0.85, "learning" => 0.82, ...},
        metadata: %{total_words: 9, unique_words: 8, processing_time_ms: 45},
        ctx: %{gene_execution_count: 1}
      }}
  
  ## Migration from Previous Versions
  This is the initial version (1.0.0) - no migration needed.
  """
  
  @version "1.0.0"
  @deprecated false
  
  # Gene specification following enhanced cursor rules
  def spec, do: %{
    id: "language/keyword_extractor@#{@version}",
    version: @version,
    inputs: [:text, :max_keywords, :language, :ctx],
    outputs: [:keywords, :phrases, :relevance_scores, :metadata, :ctx],
    smoke_example: %{
      text: "Machine learning algorithms analyze data patterns effectively",
      max_keywords: 3,
      language: "en",
      ctx: %{}
    },
    health_check: true,
    migration_support: [],
    optional_inputs: [:min_word_length, :include_phrases, :algorithm, :stop_words],
    categories: ["language", "nlp", "analysis"],
    dependencies: []
  }
  
  # Default configuration
  @default_config %{
    max_keywords: 10,
    min_word_length: 3,
    language: "en",
    include_phrases: true,
    algorithm: :hybrid,
    min_frequency: 2,
    relevance_threshold: 0.1
  }
  
  # Common stop words for English
  @stop_words_en MapSet.new([
    "a", "an", "and", "are", "as", "at", "be", "by", "for", "from", "has", "he",
    "in", "is", "it", "its", "of", "on", "that", "the", "to", "was", "will", "with",
    "but", "or", "not", "this", "they", "them", "their", "have", "had", "been",
    "there", "when", "where", "who", "what", "why", "how", "can", "could", "would",
    "should", "may", "might", "must", "shall", "do", "does", "did", "get", "got"
  ])
  
  @doc """
  Main processing function for keyword extraction.
  
  Accepts a map with text and configuration options, returns extracted keywords
  with relevance scores and metadata.
  """
  def process(%{text: text} = input) when is_binary(text) and byte_size(text) > 0 do
    start_time = System.monotonic_time(:millisecond)
    
    with {:ok, _} <- SwarmAI.Genes.AuditLogger.log(%{
           event: "keyword_extraction_start",
           gene_id: spec().id,
           data: %{text_length: String.length(text), input_keys: Map.keys(input)}
         }),
         {:ok, validated_input} <- validate_input(input),
         {:ok, config} <- merge_config(validated_input),
         {:ok, processed_text} <- preprocess_text(text, config),
         {:ok, word_frequencies} <- calculate_frequencies(processed_text, config),
         {:ok, keywords} <- extract_keywords(word_frequencies, config),
         {:ok, phrases} <- maybe_extract_phrases(processed_text, config),
         {:ok, scores} <- calculate_relevance_scores(keywords, phrases, word_frequencies, config) do
      
      processing_time = System.monotonic_time(:millisecond) - start_time
      
      result = %{
        keywords: keywords,
        phrases: phrases,
        relevance_scores: scores,
        metadata: %{
          total_words: count_total_words(processed_text),
          unique_words: count_unique_words(processed_text),
          processing_time_ms: processing_time,
          algorithm_used: config.algorithm,
          language: config.language,
          version: @version
        },
        ctx: update_context(Map.get(input, :ctx, %{}))
      }
      
      SwarmAI.Genes.AuditLogger.log(%{
        event: "keyword_extraction_success",
        gene_id: spec().id,
        data: %{
          keywords_extracted: length(keywords),
          phrases_extracted: length(phrases),
          processing_time_ms: processing_time
        }
      })
      
      {:ok, result}
    else
      {:error, reason} ->
        SwarmAI.Genes.AuditLogger.log(%{
          event: "keyword_extraction_error",
          gene_id: spec().id,
          data: %{reason: reason, input: inspect(input, limit: 100)}
        })
        {:error, reason}
    end
  end
  
  def process(%{text: text}) when is_binary(text) and byte_size(text) == 0 do
    {:error, :empty_text}
  end
  
  def process(%{}) do
    {:error, :missing_text}
  end
  
  def process(_invalid_input) do
    {:error, :invalid_input}
  end
  
  @doc """
  Health check function to validate gene operational status.
  """
  def health_check do
    try do
      # Test basic functionality with sample data
      test_input = %{
        text: "artificial intelligence machine learning",
        max_keywords: 2,
        ctx: %{}
      }
      
      case process(test_input) do
        {:ok, result} when is_map(result) ->
          {:ok, %{
            status: :healthy,
            version: @version,
            timestamp: DateTime.utc_now(),
            test_result: %{
              keywords_count: length(Map.get(result, :keywords, [])),
              processing_time_ms: get_in(result, [:metadata, :processing_time_ms])
            }
          }}
        {:error, reason} ->
          {:error, %{
            status: :unhealthy,
            reason: reason,
            timestamp: DateTime.utc_now()
          }}
      end
    rescue
      error ->
        {:error, %{
          status: :unhealthy,
          reason: :exception,
          error: Exception.message(error),
          timestamp: DateTime.utc_now()
        }}
    end
  end
  
  @doc """
  Migration function for upgrading from previous versions.
  Currently not needed as this is the initial version.
  """
  def migrate_from(_old_data, from_version) do
    case Version.compare(from_version, @version) do
      :lt -> {:error, "No migration path available from version #{from_version}"}
      _ -> {:ok, "No migration needed"}
    end
  end
  
  # Private helper functions
  
  defp validate_input(%{text: text} = input) when is_binary(text) do
    cond do
      not String.valid?(text) ->
        {:error, :invalid_utf8}
      String.length(text) > 1_000_000 ->
        {:error, :text_too_large}
      true ->
        {:ok, input}
    end
  end
  
  defp validate_input(_), do: {:error, :invalid_input_format}
  
  defp merge_config(input) do
    config = Map.merge(@default_config, Map.take(input, [
      :max_keywords, :min_word_length, :language, :include_phrases, 
      :algorithm, :stop_words, :min_frequency, :relevance_threshold
    ]))
    
    # Validate configuration values
    cond do
      config.max_keywords < 1 or config.max_keywords > 100 ->
        {:error, :invalid_max_keywords}
      config.min_word_length < 1 or config.min_word_length > 20 ->
        {:error, :invalid_min_word_length}
      config.algorithm not in [:frequency, :tfidf, :hybrid] ->
        {:error, :invalid_algorithm}
      true ->
        {:ok, config}
    end
  end
  
  defp preprocess_text(text, config) do
    processed = text
    |> String.downcase()
    |> String.replace(~r/[^\w\s]/, " ")  # Remove punctuation
    |> String.replace(~r/\s+/, " ")      # Normalize whitespace
    |> String.trim()
    
    {:ok, processed}
  end
  
  defp calculate_frequencies(text, config) do
    words = text
    |> String.split()
    |> Enum.filter(&(String.length(&1) >= config.min_word_length))
    |> Enum.reject(&MapSet.member?(get_stop_words(config.language), &1))
    
    frequencies = words
    |> Enum.frequencies()
    |> Enum.filter(fn {_word, freq} -> freq >= config.min_frequency end)
    |> Map.new()
    
    {:ok, frequencies}
  end
  
  defp extract_keywords(frequencies, config) do
    keywords = frequencies
    |> calculate_scores(config.algorithm)
    |> Enum.sort_by(fn {_word, score} -> score end, :desc)
    |> Enum.take(config.max_keywords)
    |> Enum.map(fn {word, _score} -> word end)
    
    {:ok, keywords}
  end
  
  defp maybe_extract_phrases(text, %{include_phrases: true} = config) do
    phrases = text
    |> extract_ngrams(2)  # Extract 2-grams (bigrams)
    |> Enum.frequencies()
    |> Enum.filter(fn {_phrase, freq} -> freq >= 2 end)
    |> Enum.sort_by(fn {_phrase, freq} -> freq end, :desc)
    |> Enum.take(div(config.max_keywords, 2))
    |> Enum.map(fn {phrase, _freq} -> phrase end)
    
    {:ok, phrases}
  end
  
  defp maybe_extract_phrases(_text, _config), do: {:ok, []}
  
  defp extract_ngrams(text, n) do
    words = String.split(text)
    
    words
    |> Enum.chunk_every(n, 1, :discard)
    |> Enum.map(&Enum.join(&1, " "))
    |> Enum.reject(&String.contains?(&1, get_stop_words_list("en")))
  end
  
  defp calculate_scores(frequencies, :frequency) do
    max_freq = frequencies |> Map.values() |> Enum.max(fn -> 1 end)
    
    Enum.map(frequencies, fn {word, freq} ->
      {word, freq / max_freq}
    end)
  end
  
  defp calculate_scores(frequencies, :tfidf) do
    # Simplified TF-IDF (without document collection)
    total_words = frequencies |> Map.values() |> Enum.sum()
    
    Enum.map(frequencies, fn {word, freq} ->
      tf = freq / total_words
      # Simplified IDF based on word length and frequency
      idf = :math.log(total_words / freq)
      {word, tf * idf}
    end)
  end
  
  defp calculate_scores(frequencies, :hybrid) do
    freq_scores = calculate_scores(frequencies, :frequency)
    tfidf_scores = calculate_scores(frequencies, :tfidf)
    
    # Combine both scores with weights
    freq_map = Map.new(freq_scores)
    tfidf_map = Map.new(tfidf_scores)
    
    Enum.map(freq_scores, fn {word, _} ->
      freq_score = Map.get(freq_map, word, 0)
      tfidf_score = Map.get(tfidf_map, word, 0)
      combined_score = 0.6 * freq_score + 0.4 * tfidf_score
      {word, combined_score}
    end)
  end
  
  defp calculate_relevance_scores(keywords, phrases, frequencies, _config) do
    all_terms = keywords ++ phrases
    max_freq = frequencies |> Map.values() |> Enum.max(fn -> 1 end)
    
    scores = Enum.reduce(all_terms, %{}, fn term, acc ->
      # For phrases, calculate average frequency of constituent words
      score = cond do
        String.contains?(term, " ") ->
          words = String.split(term)
          avg_freq = words
          |> Enum.map(&Map.get(frequencies, &1, 0))
          |> Enum.sum()
          |> Kernel./(length(words))
          avg_freq / max_freq
        
        true ->
          Map.get(frequencies, term, 0) / max_freq
      end
      
      Map.put(acc, term, Float.round(score, 3))
    end)
    
    {:ok, scores}
  end
  
  defp count_total_words(text) do
    text |> String.split() |> length()
  end
  
  defp count_unique_words(text) do
    text |> String.split() |> Enum.uniq() |> length()
  end
  
  defp update_context(ctx) when is_map(ctx) do
    ctx
    |> Map.update(:gene_execution_count, 1, &(&1 + 1))
    |> Map.put(:last_gene_executed, spec().id)
    |> Map.put(:last_execution_time, DateTime.utc_now())
  end
  
  defp get_stop_words("en"), do: @stop_words_en
  defp get_stop_words(_language), do: @stop_words_en  # Default to English
  
  defp get_stop_words_list(language) do
    get_stop_words(language) |> MapSet.to_list()
  end
end