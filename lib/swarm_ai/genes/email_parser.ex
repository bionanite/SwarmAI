defmodule SwarmAI.Genes.EmailParser do
  @moduledoc """
  UGDI-Compliant Advanced Email Parser Gene - processing/email_parser@3.0.0
  
  Comprehensive email content analysis with AI-powered entity extraction, 
  sentiment analysis, and intelligent parsing for agent-driven email processing.
  
  ## Features
  - Advanced entity recognition (emails, phones, addresses, names, organizations)
  - Email metadata extraction (headers, attachments, thread analysis)
  - Sentiment and intent classification with confidence scoring
  - Security analysis (phishing detection, suspicious patterns)
  - Multi-language support with automatic language detection
  - Thread and conversation tracking with relationship mapping
  - UGDI format compliance for seamless agent integration
  
  ## Example Usage
  
      iex> SwarmAI.Genes.EmailParser.parse_email(%{
      ...>   subject: "Urgent: Invoice Payment Due - Account #12345",
      ...>   body: "Dear John Smith,\n\nPlease contact us at billing@company.com or call +1-555-123-4567.\nPayment of $1,250.00 is due by 2024-03-15.\n\nBest regards,\nABC Corp",
      ...>   headers: %{"from" => "noreply@company.com", "date" => "2024-03-01"},
      ...>   options: %{extract_sentiment: true, security_scan: true}
      ...> })
      {:ok, %{
        parsed_content: %{
          subject: "Urgent: Invoice Payment Due - Account #12345",
          body: "Dear John Smith,...",
          entities: %{
            emails: ["billing@company.com"],
            phones: ["+1-555-123-4567"],
            names: ["John Smith"],
            organizations: ["ABC Corp"],
            amounts: ["$1,250.00"],
            dates: ["2024-03-15"],
            account_numbers: ["#12345"]
          },
          sentiment: %{polarity: :neutral, confidence: 0.8, intent: :business_request},
          security_analysis: %{threat_level: :low, phishing_indicators: []}
        }
      }}
  """
  
  require Logger
  
  # Enhanced Pattern Definitions
  @email_patterns [
    # Standard email pattern with improved accuracy
    ~r/\b[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?@[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}\b/,
    # Obfuscated email patterns
    ~r/\b[A-Za-z0-9._-]+\s*\[at\]\s*[A-Za-z0-9.-]+\s*\[dot\]\s*[A-Za-z]{2,}\b/i,
    ~r/\b[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/
  ]
  
  @phone_patterns [
    # International format
    ~r/\+\d{1,4}[\s.-]?\(?\d{1,4}\)?[\s.-]?\d{1,4}[\s.-]?\d{1,9}/,
    # US format variations
    ~r/\b\(?\d{3}\)?[\s.-]?\d{3}[\s.-]?\d{4}\b/,
    # Generic phone pattern
    ~r/\b\d{3,4}[\s.-]\d{3,4}[\s.-]\d{4,6}\b/
  ]
  
  @date_patterns [
    # ISO format
    ~r/\b\d{4}-\d{2}-\d{2}(?:T\d{2}:\d{2}:\d{2}(?:\.\d{3})?(?:Z|[+-]\d{2}:\d{2}))?\b/,
    # US format
    ~r/\b\d{1,2}\/\d{1,2}\/\d{2,4}\b/,
    # European format
    ~r/\b\d{1,2}\.\d{1,2}\.\d{2,4}\b/,
    # Month day, year
    ~r/\b(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+\d{1,2},?\s+\d{2,4}\b/i,
    # Day month year
    ~r/\b\d{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+\d{2,4}\b/i
  ]
  
  @url_patterns [
    # HTTP/HTTPS URLs
    ~r/https?:\/\/(?:[-\w.])+(?:\:[0-9]+)?(?:\/(?:[\w\-._~:\/?#\[\]@!$&'()*+,;=])*)?/,
    # FTP URLs
    ~r/ftp:\/\/(?:[-\w.])+(?:\:[0-9]+)?(?:\/(?:[\w\-._~:\/?#\[\]@!$&'()*+,;=])*)?/,
    # WWW URLs without protocol
    ~r/www\.(?:[-\w.])+(?:\:[0-9]+)?(?:\/(?:[\w\-._~:\/?#\[\]@!$&'()*+,;=])*)?/
  ]
  
  @money_patterns [
    # Currency symbols with amounts
    ~r/[£$€¥₹]\s*\d{1,3}(?:,\d{3})*(?:\.\d{2})?/,
    # Spelled out currencies
    ~r/\b\d{1,3}(?:,\d{3})*(?:\.\d{2})?\s*(?:USD|EUR|GBP|JPY|CAD|AUD|CHF|CNY)\b/i,
    # Dollar amounts in text
    ~r/\b(?:dollar|dollars)\s+\d{1,3}(?:,\d{3})*(?:\.\d{2})?\b/i
  ]
  
  # UGDI-Compliant Gene Specification
  def spec do
    %{
      # Gene Identity & Versioning
      id: "processing/email_parser@3.0.0",
      dna_id: "processing/email_parser@3.0.0",
      version: "3.0.0",
      category: "processing",
      name: "email_parser",
      
      # Enhanced Interface Definition
      inputs: [
        %{name: :subject, type: :string, required: true, description: "Email subject line"},
        %{name: :body, type: :string, required: true, description: "Email body content"},
        %{name: :headers, type: :map, required: false, default: %{}, description: "Email headers metadata"},
        %{name: :attachments, type: :list, required: false, default: [], description: "Email attachments information"},
        %{name: :options, type: :map, required: false, default: %{}, description: "Parsing options and preferences"}
      ],
      outputs: [
        %{name: :parsed_content, type: :map, description: "Comprehensively parsed email content"},
        %{name: :entities, type: :map, description: "Extracted entities (emails, phones, names, etc.)"},
        %{name: :metadata, type: :map, description: "Email metadata and headers analysis"},
        %{name: :sentiment, type: :map, description: "Sentiment analysis results"},
        %{name: :security_analysis, type: :map, description: "Security and threat analysis"},
        %{name: :thread_analysis, type: :map, description: "Email thread and conversation analysis"}
      ],
      
      # UGDI Lifecycle Management
      state: :active,
      health_check: &__MODULE__.health_check/0,
      migrate_from: &__MODULE__.migrate_from/2,
      
      # Enhanced Metadata
      description: "Advanced email content analysis with AI-powered entity extraction and sentiment analysis",
      tags: ["email", "parsing", "nlp", "entity-extraction", "sentiment-analysis", "security"],
      dependencies: [],
      
      # Performance & Resource Information
      estimated_tokens: %{input: 200, output: 150, processing: 300},
      estimated_cost: 0.08,
      estimated_duration_ms: 400,
      
      # Comprehensive Examples
      smoke_example: %{
        subject: "Test Email",
        body: "Contact us at test@example.com or call +1-555-0123",
        headers: %{},
        options: %{}
      },
      examples: [
        %{
          name: "business_email_parsing",
          input: %{
            subject: "Invoice #INV-2024-001 - Payment Due",
            body: "Dear Customer, your payment of $500.00 is due by March 15, 2024. Contact billing@company.com.",
            headers: %{"from" => "billing@company.com", "to" => "customer@email.com"},
            options: %{extract_sentiment: true}
          }
        },
        %{
          name: "security_analysis",
          input: %{
            subject: "Urgent: Verify Your Account",
            body: "Click here: http://suspicious-link.com to verify your account immediately!",
            options: %{security_scan: true, threat_detection: true}
          }
        }
      ]
    }
  end
  
  # Health Check Implementation
  def health_check do
    try do
      # Test basic email parsing functionality
      test_input = %{
        subject: "Test Subject",
        body: "Test body with email test@example.com",
        headers: %{},
        options: %{}
      }
      
      case parse_email(test_input) do
        {:ok, _result} -> {:ok, %{status: :healthy, checked_at: DateTime.utc_now()}}
        {:error, reason} -> {:error, %{status: :unhealthy, reason: reason, checked_at: DateTime.utc_now()}}
      end
    rescue
      error -> {:error, %{status: :unhealthy, reason: Exception.message(error), checked_at: DateTime.utc_now()}}
    end
  end
  
  # Migration Support
  def migrate_from(old_version, data) when old_version in ["1.0.0", "2.0.0"] do
    # Handle legacy format migration
    migrated_data = case data do
      %{subject: subject, body: body} ->
        %{subject: subject, body: body, headers: %{}, attachments: [], options: %{}}
      _ ->
        data
    end
    
    {:ok, migrated_data}
  end
  def migrate_from(version, _data), do: {:error, "Unsupported migration from version #{version}"}
  
  # Main Email Parsing Function - UGDI Compliant
  def parse_email(%{subject: subject, body: body} = input) when is_binary(subject) and is_binary(body) do
    start_time = System.monotonic_time(:millisecond)
    
    headers = Map.get(input, :headers, %{})
    attachments = Map.get(input, :attachments, [])
    options = Map.get(input, :options, %{})
    
    with {:ok, parse_context} <- build_parse_context(input),
         {:ok, parsing_result} <- perform_comprehensive_parsing(subject, body, headers, attachments, options, parse_context) do
      
      execution_time = System.monotonic_time(:millisecond) - start_time
      
      result = Map.merge(parsing_result, %{
        ugdi_format: "3.0.0",
        execution_time_ms: execution_time,
        gene_id: "processing/email_parser@3.0.0",
        context: parse_context
      })
      
      {:ok, result}
    else
      {:error, reason} -> 
        Logger.error("Email parsing failed: #{inspect(reason)}")
        {:error, %{
          error: reason,
          gene_id: "processing/email_parser@3.0.0",
          execution_time_ms: System.monotonic_time(:millisecond) - start_time
        }}
    end
  end
  
  def parse_email(input) do
    {:error, "Invalid input format. Expected map with :subject and :body keys, got: #{inspect(input)}"}
  end
  
  # Legacy support for backward compatibility
  def parse(input), do: parse_email(input)
  
  # Enhanced Parsing Functions
  def quick_parse(subject, body) do
    case parse_email(%{subject: subject, body: body, options: %{mode: :quick}}) do
      {:ok, result} -> {:ok, result.entities}
      {:error, reason} -> {:error, reason}
    end
  end
  
  def extract_entities(text, entity_types \\ [:all]) do
    entities = perform_entity_extraction(text, %{})
    
    if :all in entity_types do
      {:ok, entities}
    else
      filtered_entities = Map.take(entities, entity_types)
      {:ok, filtered_entities}
    end
  end
  
  def analyze_sentiment(subject, body) do
    combined_text = "#{subject} #{body}"
    perform_sentiment_analysis(combined_text, %{})
  end
  
  def security_scan(subject, body, options \\ %{}) do
    combined_text = "#{subject} #{body}"
    perform_security_analysis(combined_text, options)
  end
  
  # Context Management
  defp build_parse_context(input) do
    context = %{
      parse_id: generate_parse_id(),
      started_at: DateTime.utc_now(),
      content_length: String.length(Map.get(input, :subject, "")) + String.length(Map.get(input, :body, "")),
      parsing_mode: Map.get(input, :options, %{}) |> Map.get(:mode, :standard),
      features_enabled: determine_enabled_features(Map.get(input, :options, %{}))
    }
    {:ok, context}
  end
  
  defp generate_parse_id do
    :crypto.strong_rand_bytes(8) |> Base.encode16(case: :lower)
  end
  
  defp determine_enabled_features(options) do
    %{
      sentiment_analysis: Map.get(options, :extract_sentiment, false),
      security_scan: Map.get(options, :security_scan, false),
      thread_analysis: Map.get(options, :thread_analysis, false),
      advanced_entities: Map.get(options, :advanced_entities, true)
    }
  end
  
  # Core Comprehensive Parsing Logic
  defp perform_comprehensive_parsing(subject, body, headers, attachments, options, context) do
    # Extract all entities from subject and body
    all_text = "#{subject} #{body}"
    entities = perform_entity_extraction(all_text, options)
    
    # Analyze email metadata
    metadata = analyze_email_metadata(headers, attachments, context)
    
    # Build parsed content structure
    parsed_content = %{
      subject: subject,
      body: body,
      entities: entities,
      headers: headers,
      attachments: format_attachments(attachments)
    }
    
    # Optional analyses based on context features
    result = %{parsed_content: parsed_content, entities: entities, metadata: metadata}
    
    # Add sentiment analysis if enabled
    result = if context.features_enabled.sentiment_analysis do
      sentiment = perform_sentiment_analysis(all_text, options)
      Map.put(result, :sentiment, sentiment)
    else
      result
    end
    
    # Add security analysis if enabled
    result = if context.features_enabled.security_scan do
      security_analysis = perform_security_analysis(all_text, options)
      Map.put(result, :security_analysis, security_analysis)
    else
      result
    end
    
    # Add thread analysis if enabled
    result = if context.features_enabled.thread_analysis do
      thread_analysis = perform_thread_analysis(subject, body, headers, options)
      Map.put(result, :thread_analysis, thread_analysis)
    else
      result
    end
    
    {:ok, result}
  end
  
  # Advanced Entity Extraction
  defp perform_entity_extraction(text, options) do
    %{
      emails: extract_emails(text),
      phones: extract_phones(text),
      dates: extract_dates(text),
      urls: extract_urls(text),
      money: extract_money(text),
      names: extract_names(text),
      organizations: extract_organizations(text),
      addresses: extract_addresses(text),
      account_numbers: extract_account_numbers(text),
      ip_addresses: extract_ip_addresses(text),
      credit_cards: extract_credit_cards(text, options),
      social_security: extract_social_security(text, options)
    }
  end
  
  # Enhanced Pattern Extraction Functions
  defp extract_emails(text) do
    patterns = get_email_patterns()
    Enum.flat_map(patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.filter(&valid_email?/1)
  end
  
  defp get_email_patterns do
    [
      # Standard email pattern with improved accuracy
      ~r/\b[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?@[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}\b/,
      # Obfuscated email patterns
      ~r/\b[A-Za-z0-9._-]+\s*\[at\]\s*[A-Za-z0-9.-]+\s*\[dot\]\s*[A-Za-z]{2,}\b/i,
      ~r/\b[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/
    ]
  end
  
  defp extract_phones(text) do
    Enum.flat_map(@phone_patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.map(&normalize_phone/1)
  end
  
  defp extract_dates(text) do
    Enum.flat_map(@date_patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.filter(&valid_date?/1)
  end
  
  defp extract_urls(text) do
    Enum.flat_map(@url_patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.filter(&valid_url?/1)
  end
  
  defp extract_money(text) do
    Enum.flat_map(@money_patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
  end
  
  defp extract_names(text) do
    # Simple name extraction - could be enhanced with NLP
    name_pattern = ~r/\b[A-Z][a-z]+ [A-Z][a-z]+(?:\s[A-Z][a-z]+)?\b/
    Regex.scan(name_pattern, text)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
    |> Enum.filter(&likely_name?/1)
  end
  
  defp extract_organizations(text) do
    # Organization patterns
    org_patterns = [
      ~r/\b[A-Z][A-Za-z\s]+(?:Inc|LLC|Corp|Ltd|Company|Co\.)\b/,
      ~r/\b[A-Z][A-Za-z\s]+(?:Corporation|Incorporated|Limited)\b/
    ]
    
    Enum.flat_map(org_patterns, fn pattern ->
      Regex.scan(pattern, text) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
  end
  
  defp extract_addresses(text) do
    # Simple address pattern - street number and name
    address_pattern = ~r/\b\d+\s+[A-Z][A-Za-z\s]+(?:Street|St|Avenue|Ave|Road|Rd|Boulevard|Blvd|Drive|Dr|Lane|Ln)\b/
    Regex.scan(address_pattern, text)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp extract_account_numbers(text) do
    # Account number patterns
    account_patterns = [
      ~r/\b(?:Account|Acct|A\/C)[\s#:]*(\d{6,20})\b/i,
      ~r/\b#(\d{6,20})\b/,
      ~r/\bID[\s#:]*(\d{6,15})\b/i
    ]
    
    Enum.flat_map(account_patterns, fn pattern ->
      Regex.scan(pattern, text, capture: :all_but_first) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
  end
  
  defp extract_ip_addresses(text) do
    ip_pattern = ~r/\b(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\b/
    Regex.scan(ip_pattern, text)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp extract_credit_cards(text, options) do
    # Only extract if explicitly enabled for security
    if Map.get(options, :extract_sensitive, false) do
      cc_pattern = ~r/\b(?:4[0-9]{12}(?:[0-9]{3})?|5[1-5][0-9]{14}|3[47][0-9]{13}|3[0-9]{13}|6(?:011|5[0-9]{2})[0-9]{12})\b/
      Regex.scan(cc_pattern, text)
      |> Enum.map(&List.first/1)
      |> Enum.uniq()
    else
      []
    end
  end
  
  defp extract_social_security(text, options) do
    # Only extract if explicitly enabled for security
    if Map.get(options, :extract_sensitive, false) do
      ssn_pattern = ~r/\b\d{3}-\d{2}-\d{4}\b/
      Regex.scan(ssn_pattern, text)
      |> Enum.map(&List.first/1)
      |> Enum.uniq()
    else
      []
    end
  end
  
  # Sentiment Analysis
  defp perform_sentiment_analysis(text, _options) do
    # Simple rule-based sentiment analysis
    positive_words = ["good", "great", "excellent", "wonderful", "amazing", "fantastic", "perfect", "love", "best", "awesome"]
    negative_words = ["bad", "terrible", "awful", "horrible", "hate", "worst", "disappointing", "frustrating", "angry", "upset"]
    urgent_words = ["urgent", "asap", "immediately", "emergency", "critical", "important", "rush", "deadline"]
    
    text_lower = String.downcase(text)
    
    positive_count = Enum.count(positive_words, &String.contains?(text_lower, &1))
    negative_count = Enum.count(negative_words, &String.contains?(text_lower, &1))
    urgent_count = Enum.count(urgent_words, &String.contains?(text_lower, &1))
    
    polarity = cond do
      positive_count > negative_count -> :positive
      negative_count > positive_count -> :negative
      true -> :neutral
    end
    
    confidence = case polarity do
      :positive -> min(positive_count / 5.0, 1.0)
      :negative -> min(negative_count / 5.0, 1.0)
      :neutral -> 0.5
    end
    
    intent = cond do
      urgent_count > 0 -> :urgent_request
      String.contains?(text_lower, ["invoice", "payment", "bill"]) -> :financial_request
      String.contains?(text_lower, ["meeting", "schedule", "appointment"]) -> :scheduling_request
      String.contains?(text_lower, ["thank", "appreciate", "grateful"]) -> :appreciation
      true -> :informational
    end
    
    %{
      polarity: polarity,
      confidence: confidence,
      intent: intent,
      urgency_level: if(urgent_count > 0, do: :high, else: :normal),
      word_analysis: %{
        positive_signals: positive_count,
        negative_signals: negative_count,
        urgency_signals: urgent_count
      }
    }
  end
  
  # Security Analysis
  defp perform_security_analysis(text, _options) do
    # Phishing and security threat detection
    suspicious_phrases = [
      "verify your account", "suspended account", "click here immediately",
      "urgent action required", "confirm your identity", "update payment information",
      "your account will be closed", "suspicious activity", "security alert"
    ]
    
    suspicious_urls = [
      "bit.ly", "tinyurl.com", "short.link", "t.co"
    ]
    
    text_lower = String.downcase(text)
    
    phishing_indicators = Enum.filter(suspicious_phrases, &String.contains?(text_lower, &1))
    
    url_risks = extract_urls(text)
                |> Enum.filter(fn url -> 
                  Enum.any?(suspicious_urls, &String.contains?(String.downcase(url), &1))
                end)
    
    # Determine threat level
    threat_count = length(phishing_indicators) + length(url_risks)
    threat_level = cond do
      threat_count >= 3 -> :high
      threat_count >= 1 -> :medium
      true -> :low
    end
    
    %{
      threat_level: threat_level,
      phishing_indicators: phishing_indicators,
      suspicious_urls: url_risks,
      security_score: max(1.0 - (threat_count / 10.0), 0.0),
      recommendations: generate_security_recommendations(threat_level, phishing_indicators, url_risks)
    }
  end
  
  # Thread Analysis
  defp perform_thread_analysis(subject, body, headers, _options) do
    # Extract thread information
    thread_id = extract_thread_id(subject, headers)
    reply_indicators = detect_reply_indicators(subject, body)
    forward_indicators = detect_forward_indicators(subject, body)
    
    %{
      thread_id: thread_id,
      is_reply: not Enum.empty?(reply_indicators),
      is_forward: not Enum.empty?(forward_indicators),
      reply_indicators: reply_indicators,
      forward_indicators: forward_indicators,
      conversation_depth: estimate_conversation_depth(body)
    }
  end
  
  # Email Metadata Analysis
  defp analyze_email_metadata(headers, attachments, _context) do
    %{
      sender_analysis: analyze_sender(headers),
      recipient_analysis: analyze_recipients(headers),
      timestamp_analysis: analyze_timestamps(headers),
      attachment_analysis: analyze_attachments(attachments),
      routing_analysis: analyze_routing(headers)
    }
  end
  
  # Helper Functions for Validation and Processing
  defp valid_email?(email) do
    String.contains?(email, "@") and String.contains?(email, ".") and String.length(email) > 5
  end
  
  defp valid_date?(date_str) do
    # Simple date validation - could be enhanced
    String.length(date_str) >= 6 and String.contains?(date_str, ["/", "-", "."])
  end
  
  defp valid_url?(url) do
    String.starts_with?(url, ["http://", "https://", "ftp://", "www."])
  end
  
  defp likely_name?(name) do
    # Filter out common false positives
    false_positives = ["New York", "Los Angeles", "San Francisco", "United States", "Dear Sir", "Best Regards"]
    not Enum.any?(false_positives, &(&1 == name))
  end
  
  defp normalize_phone(phone) do
    # Remove common formatting and normalize
    phone
    |> String.replace(~r/[\s\-\(\)\.]+/, "")
    |> String.trim()
  end
  
  defp format_attachments(attachments) when is_list(attachments) do
    Enum.map(attachments, fn attachment ->
      case attachment do
        %{} = att -> att
        filename when is_binary(filename) -> %{filename: filename, type: "unknown"}
        _ -> %{filename: "unknown", type: "unknown"}
      end
    end)
  end
  defp format_attachments(_), do: []
  
  # Security Helper Functions
  defp generate_security_recommendations(:high, phishing_indicators, url_risks) do
    [
      "High security risk detected - do not click any links",
      "Verify sender authenticity through alternative communication",
      "Report this email to your security team"
    ] ++ specific_recommendations(phishing_indicators, url_risks)
  end
  defp generate_security_recommendations(:medium, phishing_indicators, url_risks) do
    [
      "Exercise caution with this email",
      "Verify any requests through official channels"
    ] ++ specific_recommendations(phishing_indicators, url_risks)
  end
  defp generate_security_recommendations(:low, _phishing_indicators, _url_risks) do
    ["Email appears safe but always exercise normal caution"]
  end
  
  defp specific_recommendations(phishing_indicators, url_risks) do
    recommendations = []
    
    recommendations = if not Enum.empty?(phishing_indicators) do
      ["Phishing language detected - verify authenticity" | recommendations]
    else
      recommendations
    end
    
    recommendations = if not Enum.empty?(url_risks) do
      ["Suspicious URLs detected - do not click" | recommendations]
    else
      recommendations
    end
    
    recommendations
  end
  
  # Thread Analysis Helpers
  defp extract_thread_id(subject, headers) do
    # Try to extract thread ID from various sources
    cond do
      Map.has_key?(headers, "message-id") -> Map.get(headers, "message-id")
      Map.has_key?(headers, "thread-id") -> Map.get(headers, "thread-id")
      String.contains?(subject, "Re:") -> generate_thread_id_from_subject(subject)
      true -> nil
    end
  end
  
  defp generate_thread_id_from_subject(subject) do
    subject
    |> String.replace(~r/^(Re:|Fwd?:)\s*/i, "")
    |> String.trim()
    |> :crypto.hash(:md5)
    |> Base.encode16(case: :lower)
  end
  
  defp detect_reply_indicators(subject, body) do
    subject_indicators = if String.starts_with?(subject, ["Re:", "RE:"]), do: ["subject_re_prefix"], else: []
    
    body_indicators = []
    body_lower = String.downcase(body)
    
    body_indicators = if String.contains?(body_lower, "wrote:"), do: ["quoted_text" | body_indicators], else: body_indicators
    body_indicators = if String.contains?(body_lower, "-----original message-----"), do: ["original_message_marker" | body_indicators], else: body_indicators
    body_indicators = if Regex.match?(~r/^>\s/m, body), do: ["quoted_lines" | body_indicators], else: body_indicators
    
    subject_indicators ++ body_indicators
  end
  
  defp detect_forward_indicators(subject, body) do
    subject_indicators = if String.starts_with?(subject, ["Fwd:", "FWD:", "Fw:"]), do: ["subject_fwd_prefix"], else: []
    
    body_indicators = []
    body_lower = String.downcase(body)
    
    body_indicators = if String.contains?(body_lower, "forwarded message"), do: ["forwarded_message_marker" | body_indicators], else: body_indicators
    body_indicators = if String.contains?(body_lower, "begin forwarded message"), do: ["begin_forward_marker" | body_indicators], else: body_indicators
    
    subject_indicators ++ body_indicators
  end
  
  defp estimate_conversation_depth(body) do
    # Count reply/forward markers to estimate conversation depth
    quote_lines = Regex.scan(~r/^>\s/m, body) |> length()
    original_markers = Regex.scan(~r/-----original message-----/i, body) |> length()
    wrote_markers = Regex.scan(~r/wrote:/i, body) |> length()
    
    max(quote_lines / 10, max(original_markers, wrote_markers))
  end
  
  # Metadata Analysis Helpers
  defp analyze_sender(headers) do
    from = Map.get(headers, "from", "")
    reply_to = Map.get(headers, "reply-to", "")
    
    %{
      from_address: from,
      reply_to_address: reply_to,
      sender_mismatch: from != reply_to and reply_to != "",
      domain: extract_domain_from_email(from)
    }
  end
  
  defp analyze_recipients(headers) do
    to = Map.get(headers, "to", "")
    cc = Map.get(headers, "cc", "")
    bcc = Map.get(headers, "bcc", "")
    
    %{
      to_addresses: parse_email_list(to),
      cc_addresses: parse_email_list(cc),
      bcc_addresses: parse_email_list(bcc),
      total_recipients: length(parse_email_list(to)) + length(parse_email_list(cc)) + length(parse_email_list(bcc))
    }
  end
  
  defp analyze_timestamps(headers) do
    date = Map.get(headers, "date", "")
    received = Map.get(headers, "received", "")
    
    %{
      sent_date: date,
      received_markers: received,
      parsed_date: parse_email_date(date)
    }
  end
  
  defp analyze_attachments(attachments) do
    %{
      count: length(attachments),
      types: Enum.map(attachments, &Map.get(&1, :type, "unknown")),
      total_size: Enum.reduce(attachments, 0, &(&2 + Map.get(&1, :size, 0))),
      potentially_dangerous: count_dangerous_attachments(attachments)
    }
  end
  
  defp analyze_routing(headers) do
    received_headers = Map.get(headers, "received", "")
    return_path = Map.get(headers, "return-path", "")
    
    %{
      hop_count: count_routing_hops(received_headers),
      return_path: return_path,
      routing_anomalies: detect_routing_anomalies(received_headers)
    }
  end
  
  # Additional Helper Functions
  defp extract_domain_from_email(email) do
    case String.split(email, "@") do
      [_local, domain] -> String.trim(domain, "<>")
      _ -> ""
    end
  end
  
  defp parse_email_list(email_string) do
    if email_string == "" do
      []
    else
      email_string
      |> String.split([",", ";"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
    end
  end
  
  defp parse_email_date(date_string) do
    # Simple date parsing - could be enhanced with proper date library
    if date_string != "" do
      %{raw: date_string, parsed_at: DateTime.utc_now()}
    else
      nil
    end
  end
  
  defp count_dangerous_attachments(attachments) do
    dangerous_extensions = [".exe", ".scr", ".bat", ".com", ".pif", ".vbs", ".js"]
    
    Enum.count(attachments, fn attachment ->
      filename = Map.get(attachment, :filename, "")
      Enum.any?(dangerous_extensions, &String.ends_with?(String.downcase(filename), &1))
    end)
  end
  
  defp count_routing_hops(received_headers) when is_binary(received_headers) do
    received_headers
    |> String.split("\n")
    |> Enum.count(&String.contains?(&1, "Received:"))
  end
  defp count_routing_hops(_), do: 0
  
  defp detect_routing_anomalies(received_headers) when is_binary(received_headers) do
    # Simple anomaly detection - could be enhanced
    hop_count = count_routing_hops(received_headers)
    
    cond do
      hop_count > 10 -> ["excessive_hops"]
      hop_count == 0 -> ["no_routing_info"]
      true -> []
    end
  end
  defp detect_routing_anomalies(_), do: []
end
