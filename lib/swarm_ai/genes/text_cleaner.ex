defmodule SwarmAI.Genes.TextCleaner do
  @moduledoc """
  TextCleaner gene for cleaning and normalizing text data.
  
  Capabilities:
  - Remove HTML tags and entities
  - Fix encoding issues
  - Normalize whitespace
  - Remove unwanted characters
  - Standardize line endings
  """

  @behaviour SwarmAI.Genes.GeneInterface
  
  alias SwarmAI.Genes.{DataFormat, GeneInterface}

  @impl true
  def process(%DataFormat{data: text, type: :text}, options) when is_binary(text) do
    case clean(text, options) do
      {:ok, cleaned_text} -> 
        GeneInterface.success(cleaned_text, :text, %{
          original_length: String.length(text),
          cleaned_length: String.length(cleaned_text),
          operations: get_applied_operations(options)
        })
      {:error, reason} -> 
        GeneInterface.error(reason, :processing_error)
    end
  end

  def process(%DataFormat{type: type}, _options) do
    GeneInterface.error("TextCleaner requires text input, got: #{type}", :invalid_input_type)
  end

  def process(raw_text, options) when is_binary(raw_text) do
    text_envelope = DataFormat.wrap(raw_text, :text)
    process(text_envelope, options)
  end

  @impl true
  def info do
    %{
      name: "TextCleaner",
      description: "Clean and normalize text data by removing HTML, normalizing whitespace, and standardizing formats",
      input_types: [:text],
      output_types: [:text],
      options: %{
        remove_html: :boolean,
        decode_entities: :boolean,
        normalize_whitespace: :boolean,
        remove_unwanted_chars: :boolean,
        normalize_line_endings: :boolean,
        trim: :boolean
      }
    }
  end

  @impl true
  def validate_input(%DataFormat{data: text, type: :text}) when is_binary(text) do
    if String.valid?(text) do
      {:ok, DataFormat.wrap(text, :text)}
    else
      {:error, "Invalid UTF-8 text"}
    end
  end

  def validate_input(%DataFormat{type: type}) do
    {:error, "Expected text input, got: #{type}"}
  end

  @doc """
  Clean and normalize text based on provided options.
  
  ## Examples
  
      iex> TextCleaner.clean("<p>Hello   world!</p>", %{remove_html: true, normalize_whitespace: true})
      {:ok, "Hello world!"}
      
      iex> TextCleaner.clean("Text\\r\\n\\twith\\tmixed\\r\\nwhitespace", %{normalize_whitespace: true})
      {:ok, "Text with mixed whitespace"}
  """
  def clean(text, options \\ %{}) when is_binary(text) do
    try do
      cleaned = text
      |> maybe_remove_html(options)
      |> maybe_decode_entities(options)
      |> maybe_normalize_whitespace(options)
      |> maybe_remove_unwanted_chars(options)
      |> maybe_normalize_line_endings(options)
      |> maybe_trim(options)
      
      {:ok, cleaned}
    rescue
      e -> {:error, "Text cleaning failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Remove HTML tags from text.
  """
  def remove_html(text) when is_binary(text) do
    text
    |> String.replace(~r/<[^>]*>/, "")
    |> String.replace(~r/&\w+;/, " ")
  end

  @doc """
  Normalize whitespace (multiple spaces, tabs, newlines to single space).
  """
  def normalize_whitespace(text) when is_binary(text) do
    text
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  @doc """
  Remove unwanted characters (control chars, non-printable).
  """
  def remove_unwanted_chars(text) when is_binary(text) do
    text
    |> String.replace(~r/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/, "")
  end

  @doc """
  Normalize line endings to Unix style (\\n).
  """
  def normalize_line_endings(text) when is_binary(text) do
    text
    |> String.replace(~r/\r\n/, "\n")
    |> String.replace(~r/\r/, "\n")
  end

  # Private helper functions

  defp maybe_remove_html(text, %{remove_html: true}), do: remove_html(text)
  defp maybe_remove_html(text, _), do: text

  defp maybe_decode_entities(text, %{decode_entities: true}) do
    text
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&nbsp;", " ")
  end
  defp maybe_decode_entities(text, _), do: text

  defp maybe_normalize_whitespace(text, %{normalize_whitespace: true}), do: normalize_whitespace(text)
  defp maybe_normalize_whitespace(text, _), do: text

  defp maybe_remove_unwanted_chars(text, %{remove_unwanted_chars: true}), do: remove_unwanted_chars(text)
  defp maybe_remove_unwanted_chars(text, _), do: text

  defp maybe_normalize_line_endings(text, %{normalize_line_endings: true}), do: normalize_line_endings(text)
  defp maybe_normalize_line_endings(text, _), do: text

  defp maybe_trim(text, %{trim: false}), do: text
  defp maybe_trim(text, _), do: String.trim(text)

  defp get_applied_operations(options) do
    operations = []
    operations = if Map.get(options, :remove_html), do: ["remove_html" | operations], else: operations
    operations = if Map.get(options, :decode_entities), do: ["decode_entities" | operations], else: operations
    operations = if Map.get(options, :normalize_whitespace), do: ["normalize_whitespace" | operations], else: operations
    operations = if Map.get(options, :remove_unwanted_chars), do: ["remove_unwanted_chars" | operations], else: operations
    operations = if Map.get(options, :normalize_line_endings), do: ["normalize_line_endings" | operations], else: operations
    operations = if Map.get(options, :trim, true), do: ["trim" | operations], else: operations
    Enum.reverse(operations)
  end
end
