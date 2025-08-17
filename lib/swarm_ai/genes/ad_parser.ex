
defmodule SwarmAI.Genes.AdParser do
  @moduledoc """
  UGDI-Compliant Advanced Advertisement Content Parser Gene - processing/ad_parser@3.0.0
  
  Comprehensive advertisement and marketing content analysis with AI-powered 
  claim extraction, sentiment analysis, and compliance verification for agent-driven
  marketing intelligence and content optimization.
  
  ## Features
  - Multi-category claim extraction (health, performance, quality, safety)
  - Advanced social proof and credibility analysis with authenticity scoring
  - Persuasion technique identification and effectiveness metrics
  - Marketing compliance checking (FTC, FDA, industry-specific guidelines)
  - Emotional appeal and sentiment analysis with target audience insights
  - Competitive positioning and differentiation analysis
  - UGDI format compliance for seamless agent integration
  
  ## Example Usage
  
      iex> SwarmAI.Genes.AdParser.parse_advertisement(%{
      ...>   content: "NEW! Revolutionary SPF 50+ sunscreen. Dermatologist tested & approved. #1 Doctor Recommended. Over 10,000+ 5-star reviews! Protects against UVA/UVB rays. Fragrance-free formula for sensitive skin. 30-day money-back guarantee!",
      ...>   context: %{category: "skincare", target_audience: "health_conscious"},
      ...>   options: %{include_compliance: true, analyze_persuasion: true}
      ...> })
      {:ok, %{
        claims: %{
          product_claims: ["SPF 50+", "Dermatologist tested & approved", "UVA/UVB protection"],
          quality_claims: ["Revolutionary", "Fragrance-free"],
          safety_claims: ["Sensitive skin formula"]
        },
        social_proof: %{
          reviews: ["10,000+ 5-star reviews"],
          endorsements: ["#1 Doctor Recommended"],
          credibility_score: 0.85
        },
        persuasion_techniques: ["urgency", "social_proof", "authority", "guarantee"],
        compliance_analysis: %{status: :compliant, flags: [], recommendations: []},
        marketing_effectiveness: %{appeal_score: 0.9, clarity_score: 0.8}
      }}
  """
  
  require Logger
  
  # Enhanced Pattern Definitions for Multi-Category Analysis
  @claim_patterns %{
    # Health & Medical Claims
    health: [
      ~r/\b(?:SPF|sun protection factor)\s*\d+\+?\b/i,
      ~r/\b(?:dermatolog(?:ist|ically)\s*(?:tested|approved|recommended))\b/i,
      ~r/\b(?:clinical(?:ly)?\s*(?:tested|proven|studied))\b/i,
      ~r/\b(?:FDA\s*(?:approved|cleared|registered))\b/i,
      ~r/\b(?:doctor\s*(?:recommended|approved|endorsed))\b/i,
      ~r/\b(?:hypoallergenic|non-comedogenic|paraben-free)\b/i,
      ~r/\b(?:antibacterial|antimicrobial|antiseptic)\b/i
    ],
    
    # Performance Claims
    performance: [
      ~r/\b(?:up to|over|more than)\s*\d+%\s*(?:better|faster|stronger|more effective)\b/i,
      ~r/\b(?:instant|immediate|fast-acting|quick)\s*(?:results|relief|action)\b/i,
      ~r/\b(?:long-lasting|24-hour|all-day|extended)\s*(?:protection|coverage|wear)\b/i,
      ~r/\b(?:waterproof|water-resistant|sweat-proof)\b/i,
      ~r/\b(?:maximum|superior|advanced|professional)\s*(?:strength|formula|protection)\b/i
    ],
    
    # Quality & Superiority Claims
    quality: [
      ~r/\b(?:#1|number one|top-rated|best-selling|award-winning)\b/i,
      ~r/\b(?:premium|luxury|professional|salon|clinical)\s*(?:grade|quality|formula)\b/i,
      ~r/\b(?:revolutionary|breakthrough|innovative|cutting-edge|advanced)\b/i,
      ~r/\b(?:patented|proprietary|exclusive|unique|original)\b/i,
      ~r/\b(?:scientifically|laboratory|research)\s*(?:proven|tested|backed)\b/i
    ],
    
    # Safety & Gentleness Claims
    safety: [
      ~r/\b(?:gentle|mild|safe)\s*(?:for|on)\s*(?:sensitive|all|delicate)\s*skin\b/i,
      ~r/\b(?:fragrance-free|scent-free|unscented)\b/i,
      ~r/\b(?:natural|organic|plant-based|botanical)\b/i,
      ~r/\b(?:cruelty-free|not tested on animals|vegan)\b/i,
      ~r/\b(?:eco-friendly|environmentally safe|biodegradable|sustainable)\b/i
    ]
  }
  
  @social_proof_patterns [
    # Review-based social proof
    ~r/\b(?:over|more than|\+)?\s*(\d{1,3}(?:,\d{3})*|\d+k|\d+m)\s*(?:\+)?\s*(?:5-star\s*)?(?:reviews?|ratings?|customers?)\b/i,
    
    # Rating patterns
    ~r/\b(?:rating[s]?:?\s*)?([4-5](?:\.\d+)?)\s*(?:\/|\sout\sof\s)5\s*(?:stars?)?\b/i,
    
    # Testimonial indicators
    ~r/\b(?:testimonials?|success stories|customer feedback|user reviews)\b/i,
    
    # Authority endorsements
    ~r/\b(?:#1|number\s*one|top)\s*(?:doctor|dermatologist|expert|professional)\s*(?:recommended|choice|approved)\b/i,
    
    # Award and recognition
    ~r/\b(?:award[- ]winning|winner of|voted best|top pick|editor'?s choice)\b/i,
    
    # Usage statistics
    ~r/\b(?:trusted by|used by|chosen by)\s*(?:over|more than)?\s*(\d+(?:,\d{3})*|\d+k|\d+m)\s*(?:people|customers|professionals)\b/i
  ]
  
  @persuasion_indicators %{
    urgency: ["limited time", "act now", "while supplies last", "today only", "expires soon", "hurry", "don't wait"],
    scarcity: ["only", "exclusive", "limited edition", "few left", "running out", "rare", "hard to find"],
    authority: ["expert", "professional", "doctor", "scientist", "specialist", "proven", "research"],
    social_proof: ["popular", "bestseller", "trending", "everyone", "millions", "customers love", "join"],
    reciprocity: ["free", "bonus", "gift", "complimentary", "no obligation", "risk-free", "guarantee"],
    commitment: ["promise", "guarantee", "money-back", "satisfaction", "warranty", "assurance", "pledge"]
  }
  
  # UGDI-Compliant Gene Specification
  def spec do
    %{
      # Gene Identity & Versioning
      id: "processing/ad_parser@3.0.0",
      dna_id: "processing/ad_parser@3.0.0",
      version: "3.0.0",
      category: "processing",
      name: "ad_parser",
      
      # Enhanced Interface Definition
      inputs: [
        %{name: :content, type: :string, required: true, description: "Advertisement or marketing content to analyze"},
        %{name: :context, type: :map, required: false, default: %{}, description: "Content context (category, audience, channel)"},
        %{name: :options, type: :map, required: false, default: %{}, description: "Analysis options and preferences"}
      ],
      outputs: [
        %{name: :claims, type: :map, description: "Categorized product and marketing claims"},
        %{name: :social_proof, type: :map, description: "Social proof elements and credibility analysis"},
        %{name: :persuasion_techniques, type: :list, description: "Identified persuasion techniques"},
        %{name: :benefits, type: :list, description: "Extracted product benefits and value propositions"},
        %{name: :compliance_analysis, type: :map, description: "Marketing compliance and regulatory analysis"},
        %{name: :sentiment_analysis, type: :map, description: "Emotional appeal and sentiment scoring"},
        %{name: :marketing_effectiveness, type: :map, description: "Content effectiveness and optimization insights"}
      ],
      
      # UGDI Lifecycle Management
      state: :active,
      health_check: &__MODULE__.health_check/0,
      migrate_from: &__MODULE__.migrate_from/2,
      
      # Enhanced Metadata
      description: "Advanced advertisement content analysis with AI-powered claim extraction and marketing intelligence",
      tags: ["advertising", "marketing", "content-analysis", "claims", "compliance", "persuasion"],
      dependencies: [],
      
      # Performance & Resource Information
      estimated_tokens: %{input: 150, output: 200, processing: 250},
      estimated_cost: 0.06,
      estimated_duration_ms: 350,
      
      # Comprehensive Examples
      smoke_example: %{
        content: "SPF 30 dermatologist tested sunscreen with 500+ reviews",
        context: %{category: "skincare"},
        options: %{}
      },
      examples: [
        %{
          name: "skincare_product_analysis",
          input: %{
            content: "Revolutionary anti-aging cream with clinical results. 95% saw visible improvement in 30 days. Dermatologist recommended. Over 5,000 5-star reviews!",
            context: %{category: "skincare", audience: "mature_women"},
            options: %{include_compliance: true}
          }
        },
        %{
          name: "tech_product_marketing",
          input: %{
            content: "World's fastest smartphone processor. 50% faster than competition. Award-winning design. Loved by millions worldwide. Limited time offer!",
            context: %{category: "technology", channel: "digital"},
            options: %{analyze_persuasion: true, competitive_analysis: true}
          }
        }
      ]
    }
  end
  
  # Health Check Implementation
  def health_check do
    try do
      # Test basic advertisement parsing functionality
      test_input = %{
        content: "Test product with great reviews and proven results",
        context: %{category: "test"},
        options: %{}
      }
      
      case parse_advertisement(test_input) do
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
      %{text: text} ->
        %{content: text, context: %{}, options: %{}}
      _ ->
        data
    end
    
    {:ok, migrated_data}
  end
  def migrate_from(version, _data), do: {:error, "Unsupported migration from version #{version}"}
  
  # Main Advertisement Parsing Function - UGDI Compliant
  def parse_advertisement(%{content: content} = input) when is_binary(content) do
    start_time = System.monotonic_time(:millisecond)
    
    context = Map.get(input, :context, %{})
    options = Map.get(input, :options, %{})
    
    with {:ok, parse_context} <- build_parse_context(input),
         {:ok, analysis_result} <- perform_comprehensive_analysis(content, context, options, parse_context) do
      
      execution_time = System.monotonic_time(:millisecond) - start_time
      
      result = Map.merge(analysis_result, %{
        ugdi_format: "3.0.0",
        execution_time_ms: execution_time,
        gene_id: "processing/ad_parser@3.0.0",
        context: parse_context
      })
      
      {:ok, result}
    else
      {:error, reason} -> 
        Logger.error("Advertisement parsing failed: #{inspect(reason)}")
        {:error, %{
          error: reason,
          gene_id: "processing/ad_parser@3.0.0",
          execution_time_ms: System.monotonic_time(:millisecond) - start_time
        }}
    end
  end
  
  def parse_advertisement(input) do
    {:error, "Invalid input format. Expected map with :content key, got: #{inspect(input)}"}
  end
  
  # Legacy support for backward compatibility
  def extract(input), do: parse_advertisement(input)
  
  # Enhanced Analysis Functions
  def quick_claims_extraction(content) do
    case parse_advertisement(%{content: content, options: %{mode: :quick}}) do
      {:ok, result} -> {:ok, result.claims}
      {:error, reason} -> {:error, reason}
    end
  end
  
  def analyze_persuasion_techniques(content, context \\ %{}) do
    case parse_advertisement(%{content: content, context: context, options: %{focus: :persuasion}}) do
      {:ok, result} -> {:ok, result.persuasion_techniques}
      {:error, reason} -> {:error, reason}
    end
  end
  
  def compliance_check(content, industry \\ "general") do
    options = %{include_compliance: true, industry_focus: industry}
    case parse_advertisement(%{content: content, options: options}) do
      {:ok, result} -> {:ok, result.compliance_analysis}
      {:error, reason} -> {:error, reason}
    end
  end
  
  def effectiveness_score(content, context \\ %{}) do
    options = %{analyze_effectiveness: true}
    case parse_advertisement(%{content: content, context: context, options: options}) do
      {:ok, result} -> {:ok, result.marketing_effectiveness}
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Context Management
  defp build_parse_context(input) do
    context = %{
      parse_id: generate_parse_id(),
      started_at: DateTime.utc_now(),
      content_length: String.length(Map.get(input, :content, "")),
      analysis_features: determine_analysis_features(Map.get(input, :options, %{})),
      content_category: Map.get(input, :context, %{}) |> Map.get(:category, "general")
    }
    {:ok, context}
  end
  
  defp generate_parse_id do
    :crypto.strong_rand_bytes(8) |> Base.encode16(case: :lower)
  end
  
  defp determine_analysis_features(options) do
    %{
      compliance_check: Map.get(options, :include_compliance, false),
      persuasion_analysis: Map.get(options, :analyze_persuasion, true),
      effectiveness_analysis: Map.get(options, :analyze_effectiveness, true),
      competitive_analysis: Map.get(options, :competitive_analysis, false),
      sentiment_analysis: Map.get(options, :sentiment_analysis, true)
    }
  end
  
  # Core Comprehensive Analysis Logic
  defp perform_comprehensive_analysis(content, context, options, parse_context) do
    # Extract claims by category
    claims = extract_categorized_claims(content, context)
    
    # Analyze social proof elements
    social_proof = analyze_social_proof(content, context)
    
    # Identify persuasion techniques
    persuasion_techniques = identify_persuasion_techniques(content)
    
    # Extract benefits and value propositions
    benefits = extract_benefits(content, context)
    
    # Build base result
    result = %{
      claims: claims,
      social_proof: social_proof,
      persuasion_techniques: persuasion_techniques,
      benefits: benefits
    }
    
    # Add optional analyses based on features enabled
    result = if parse_context.analysis_features.compliance_check do
      compliance_analysis = perform_compliance_analysis(content, context, options)
      Map.put(result, :compliance_analysis, compliance_analysis)
    else
      result
    end
    
    result = if parse_context.analysis_features.sentiment_analysis do
      sentiment_analysis = perform_sentiment_analysis(content, context)
      Map.put(result, :sentiment_analysis, sentiment_analysis)
    else
      result
    end
    
    result = if parse_context.analysis_features.effectiveness_analysis do
      marketing_effectiveness = analyze_marketing_effectiveness(content, context, claims, persuasion_techniques)
      Map.put(result, :marketing_effectiveness, marketing_effectiveness)
    else
      result
    end
    
    {:ok, result}
  end
  
  # Claims Extraction Functions
  defp extract_categorized_claims(content, context) do
    category = Map.get(context, :category, "general")
    
    # Extract claims by category
    health_claims = extract_claims_by_category(content, :health)
    performance_claims = extract_claims_by_category(content, :performance)
    quality_claims = extract_claims_by_category(content, :quality)
    safety_claims = extract_claims_by_category(content, :safety)
    
    # Category-specific claim extraction
    category_specific_claims = extract_category_specific_claims(content, category)
    
    %{
      health_claims: health_claims,
      performance_claims: performance_claims,
      quality_claims: quality_claims,
      safety_claims: safety_claims,
      category_specific: category_specific_claims,
      total_claims: length(health_claims) + length(performance_claims) + length(quality_claims) + length(safety_claims)
    }
  end
  
  defp extract_claims_by_category(content, category) do
    patterns = get_claim_patterns(category)
    
    Enum.flat_map(patterns, fn pattern ->
      Regex.scan(pattern, content, capture: :first)
      |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.map(&String.trim/1)
    |> Enum.filter(&(&1 != ""))
  end
  
  defp get_claim_patterns("health"), do: [
    ~r/\b(?:clinically|scientifically|medically)\s+(?:proven|tested|verified|approved)\b/i,
    ~r/\b\d+%\s*(?:improvement|reduction|increase|decrease|better|faster|more effective)\b/i,
    ~r/\b(?:doctor|physician|healthcare provider|medical professional)\s*(?:recommended|approved|endorsed)\b/i,
    ~r/\b(?:FDA|CE|ISO|WHO)\s*(?:approved|certified|registered|compliant)\b/i,
    ~r/\b(?:reduces?|prevents?|treats?|cures?|alleviates?|improves?|enhances?)\s+(?:symptoms?|conditions?|health)\b/i
  ]
  
  defp get_claim_patterns("performance"), do: [
    ~r/\b(?:up to|over|more than)?\s*\d+x\s*(?:faster|stronger|better|more powerful)\b/i,
    ~r/\b(?:increases?|boosts?|enhances?|improves?)\s*(?:performance|speed|efficiency|productivity)\b/i,
    ~r/\b(?:breakthrough|revolutionary|innovative|cutting-edge|state-of-the-art|advanced)\s*(?:technology|formula|design)\b/i,
    ~r/\b(?:maximum|optimal|peak|superior|ultimate)\s*(?:performance|results|efficiency)\b/i
  ]
  
  defp get_claim_patterns("quality"), do: [
    ~r/\b(?:premium|luxury|high-quality|professional-grade|commercial-grade)\b/i,
    ~r/\b(?:guaranteed|warranty|money-back|satisfaction)\s*(?:guarantee|assured|promise)\b/i,
    ~r/\b(?:certified|accredited|licensed|authorized|genuine|authentic)\b/i,
    ~r/\b(?:award-winning|top-rated|best-selling|#1|number one)\b/i
  ]
  
  defp get_claim_patterns("safety"), do: [
    ~r/\b(?:safe|non-toxic|hypoallergenic|gentle|mild)\b/i,
    ~r/\b(?:no|free from|without)\s*(?:side effects|harmful|dangerous|toxic)\b/i,
    ~r/\b(?:tested|approved|certified)\s*(?:for safety|safe to use)\b/i,
    ~r/\b(?:natural|organic|plant-based|botanical)\b/i,
    ~r/\b(?:cruelty-free|not tested on animals|vegan)\b/i,
    ~r/\b(?:eco-friendly|environmentally safe|biodegradable|sustainable)\b/i
  ]
  
  defp get_claim_patterns(_), do: []
  
  defp extract_category_specific_claims(content, category) do
    case category do
      "skincare" -> extract_skincare_claims(content)
      "technology" -> extract_technology_claims(content)
      "health" -> extract_health_supplement_claims(content)
      "automotive" -> extract_automotive_claims(content)
      "finance" -> extract_financial_claims(content)
      _ -> []
    end
  end
  
  defp extract_skincare_claims(content) do
    patterns = [
      ~r/\b(?:reduces?|diminishes?|minimizes?)\s*(?:wrinkles?|fine lines?|age spots?)\b/i,
      ~r/\b(?:firming|tightening|lifting|anti-aging|rejuvenating)\b/i,
      ~r/\b(?:moisturizing|hydrating|nourishing|revitalizing)\b/i,
      ~r/\b(?:collagen|retinol|vitamin [ce]|hyaluronic acid|peptides?)\b/i
    ]
    
    extract_with_patterns(content, patterns)
  end
  
  defp extract_technology_claims(content) do
    patterns = [
      ~r/\b(?:\d+x|times)\s*(?:faster|quicker|more powerful)\b/i,
      ~r/\b(?:ai-powered|smart|intelligent|automated)\b/i,
      ~r/\b(?:wireless|bluetooth|5g|wi-fi|connectivity)\b/i,
      ~r/\b(?:battery life|long-lasting|quick charge|fast charging)\b/i
    ]
    
    extract_with_patterns(content, patterns)
  end
  
  defp extract_health_supplement_claims(content) do
    patterns = [
      ~r/\b(?:boosts?|supports?|improves?|enhances?)\s*(?:immunity|energy|metabolism|performance)\b/i,
      ~r/\b(?:natural|organic|non-gmo|gluten-free|vegan)\b/i,
      ~r/\b(?:clinically studied|research-backed|scientifically proven)\b/i,
      ~r/\b(?:vitamins?|minerals?|antioxidants?|probiotics?)\b/i
    ]
    
    extract_with_patterns(content, patterns)
  end
  
  defp extract_automotive_claims(content) do
    patterns = [
      ~r/\b(?:fuel efficiency|mpg|miles per gallon|eco-friendly)\b/i,
      ~r/\b(?:horsepower|torque|acceleration|top speed)\b/i,
      ~r/\b(?:safety rating|crash test|airbags|security features)\b/i,
      ~r/\b(?:warranty|guarantee|coverage|protection plan)\b/i
    ]
    
    extract_with_patterns(content, patterns)
  end
  
  defp extract_financial_claims(content) do
    patterns = [
      ~r/\b(?:low|competitive|best)\s*(?:rates?|apr|interest)\b/i,
      ~r/\b(?:no fees?|fee-free|commission-free)\b/i,
      ~r/\b(?:guaranteed|secure|protected|insured)\b/i,
      ~r/\b(?:instant|immediate|fast)\s*(?:approval|processing)\b/i
    ]
    
    extract_with_patterns(content, patterns)
  end
  
  defp extract_with_patterns(content, patterns) do
    Enum.flat_map(patterns, fn pattern ->
      Regex.scan(pattern, content, capture: :first)
      |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
    |> Enum.map(&String.trim/1)
    |> Enum.filter(&(&1 != ""))
  end
  
  # Social Proof Analysis
  defp analyze_social_proof(content, _context) do
    reviews = extract_review_mentions(content)
    ratings = extract_rating_mentions(content)
    testimonials = extract_testimonial_indicators(content)
    endorsements = extract_endorsement_claims(content)
    usage_stats = extract_usage_statistics(content)
    
    # Calculate credibility score
    credibility_score = calculate_credibility_score(reviews, ratings, endorsements, usage_stats)
    
    %{
      reviews: reviews,
      ratings: ratings,
      testimonials: testimonials,
      endorsements: endorsements,
      usage_statistics: usage_stats,
      credibility_score: credibility_score,
      authenticity_indicators: assess_authenticity(reviews, ratings, endorsements)
    }
  end
  
  defp extract_review_mentions(content) do
    review_pattern = ~r/\b(?:over|more than|\+)?\s*(\d{1,3}(?:,\d{3})*|\d+k|\d+m)\s*(?:\+)?\s*(?:5-star\s*)?(?:reviews?|ratings?|customers?)\b/i
    
    Regex.scan(review_pattern, content)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp extract_rating_mentions(content) do
    rating_pattern = ~r/\b(?:rating[s]?:?\s*)?([4-5](?:\.\d+)?)\s*(?:\/|\sout\sof\s)5\s*(?:stars?)?\b/i
    
    Regex.scan(rating_pattern, content)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp extract_testimonial_indicators(content) do
    testimonial_keywords = ["testimonials", "success stories", "customer feedback", "user reviews", "real results"]
    content_lower = String.downcase(content)
    
    Enum.filter(testimonial_keywords, &String.contains?(content_lower, &1))
  end
  
  defp extract_endorsement_claims(content) do
    endorsement_pattern = ~r/\b(?:#1|number\s*one|top)\s*(?:doctor|dermatologist|expert|professional)\s*(?:recommended|choice|approved)\b/i
    
    Regex.scan(endorsement_pattern, content)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp extract_usage_statistics(content) do
    usage_pattern = ~r/\b(?:trusted by|used by|chosen by)\s*(?:over|more than)?\s*(\d+(?:,\d{3})*|\d+k|\d+m)\s*(?:people|customers|professionals)\b/i
    
    Regex.scan(usage_pattern, content)
    |> Enum.map(&List.first/1)
    |> Enum.uniq()
  end
  
  defp calculate_credibility_score(reviews, ratings, endorsements, usage_stats) do
    # Simple credibility scoring algorithm
    score = 0.0
    
    # Reviews contribute to credibility
    score = score + min(length(reviews) * 0.2, 0.4)
    
    # High ratings contribute
    score = score + min(length(ratings) * 0.15, 0.3)
    
    # Professional endorsements are valuable
    score = score + min(length(endorsements) * 0.2, 0.4)
    
    # Usage statistics add credibility
    score = score + min(length(usage_stats) * 0.1, 0.2)
    
    min(score, 1.0)
  end
  
  defp assess_authenticity(reviews, ratings, endorsements) do
    indicators = []
    
    # Check for suspiciously perfect metrics
    indicators = if Enum.any?(ratings, &(&1 == "5.0")) and length(reviews) > 0 do
      ["perfect_rating_with_reviews" | indicators]
    else
      indicators
    end
    
    # Check for excessive claims
    indicators = if length(endorsements) > 3 do
      ["excessive_endorsements" | indicators]
    else
      indicators
    end
    
    # Check for round numbers (potentially fabricated)
    round_numbers = Enum.filter(reviews, &String.contains?(&1, ["000", "k", "m"]))
    indicators = if length(round_numbers) > 1 do
      ["round_number_reviews" | indicators]
    else
      indicators
    end
    
    indicators
  end
  
  # Persuasion Techniques Identification
  defp identify_persuasion_techniques(content) do
    content_lower = String.downcase(content)
    
    Enum.reduce(@persuasion_indicators, [], fn {technique, keywords}, acc ->
      if Enum.any?(keywords, &String.contains?(content_lower, &1)) do
        [technique | acc]
      else
        acc
      end
    end)
    |> Enum.reverse()
  end
  
  # Benefits Extraction
  defp extract_benefits(content, context) do
    # Extract sentences that likely contain benefits
    sentences = String.split(content, ~r/[.!?]/)
    |> Enum.map(&String.trim/1)
    |> Enum.filter(&(String.length(&1) > 10))
    
    # Filter for benefit-oriented sentences
    benefit_keywords = ["helps", "improves", "reduces", "increases", "provides", "delivers", "ensures", "guarantees"]
    
    benefits = Enum.filter(sentences, fn sentence ->
      sentence_lower = String.downcase(sentence)
      Enum.any?(benefit_keywords, &String.contains?(sentence_lower, &1))
    end)
    |> Enum.take(5)  # Limit to top 5 benefits
    
    # Categorize benefits if context category is provided
    categorized_benefits = categorize_benefits(benefits, Map.get(context, :category, "general"))
    
    %{
      raw_benefits: benefits,
      categorized: categorized_benefits,
      value_propositions: extract_value_propositions(content)
    }
  end
  
  defp categorize_benefits(benefits, category) do
    case category do
      "skincare" -> categorize_skincare_benefits(benefits)
      "technology" -> categorize_technology_benefits(benefits)
      "health" -> categorize_health_benefits(benefits)
      _ -> %{general: benefits}
    end
  end
  
  defp categorize_skincare_benefits(benefits) do
    %{
      anti_aging: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["age", "wrinkle", "young"])),
      hydration: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["hydrat", "moistur", "dry"])),
      protection: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["protect", "defend", "shield"])),
      appearance: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["glow", "radiant", "smooth"]))
    }
  end
  
  defp categorize_technology_benefits(benefits) do
    %{
      performance: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["fast", "speed", "performance"])),
      convenience: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["easy", "simple", "convenient"])),
      connectivity: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["connect", "wireless", "sync"])),
      efficiency: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["efficient", "save", "optimize"]))
    }
  end
  
  defp categorize_health_benefits(benefits) do
    %{
      wellness: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["health", "wellness", "vitality"])),
      energy: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["energy", "stamina", "endurance"])),
      immunity: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["immune", "defense", "resist"])),
      recovery: Enum.filter(benefits, &String.contains?(String.downcase(&1), ["recover", "heal", "repair"]))
    }
  end
  
  defp extract_value_propositions(content) do
    # Look for compelling value statements
    value_patterns = [
      ~r/\b(?:save|savings?)\s*(?:up to|over)?\s*\$?\d+/i,
      ~r/\b(?:free|complimentary|no cost|at no charge)\b/i,
      ~r/\b(?:guarantee|guaranteed|warranty|risk-free)\b/i,
      ~r/\b(?:exclusive|limited|special|unique)\s*(?:offer|deal|price)\b/i
    ]
    
    Enum.flat_map(value_patterns, fn pattern ->
      Regex.scan(pattern, content) |> Enum.map(&List.first/1)
    end)
    |> Enum.uniq()
  end
  
  # Compliance Analysis
  defp perform_compliance_analysis(content, context, options) do
    industry = Map.get(options, :industry_focus, Map.get(context, :category, "general"))
    
    # Check for potential compliance issues
    health_claims_issues = check_health_claims_compliance(content)
    financial_claims_issues = check_financial_claims_compliance(content)
    general_advertising_issues = check_general_advertising_compliance(content)
    industry_specific_issues = check_industry_specific_compliance(content, industry)
    
    all_issues = health_claims_issues ++ financial_claims_issues ++ general_advertising_issues ++ industry_specific_issues
    
    compliance_status = if Enum.empty?(all_issues), do: :compliant, else: :needs_review
    
    %{
      status: compliance_status,
      flags: all_issues,
      recommendations: generate_compliance_recommendations(all_issues),
      industry_focus: industry,
      risk_level: determine_compliance_risk_level(all_issues)
    }
  end
  
  defp check_health_claims_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for unsubstantiated health claims
    issues = if String.contains?(content_lower, ["cure", "treat", "diagnose", "prevent disease"]) do
      [%{type: :health_claim, severity: :high, description: "Potential medical claims requiring FDA approval"} | issues]
    else
      issues
    end
    
    # Check for drug-like claims
    issues = if String.contains?(content_lower, ["clinical trial", "prescription", "medicine", "therapeutic"]) do
      [%{type: :drug_claim, severity: :medium, description: "Drug-like claims may require regulatory compliance"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp check_financial_claims_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for investment claims
    issues = if String.contains?(content_lower, ["guaranteed return", "risk-free investment", "get rich quick"]) do
      [%{type: :investment_claim, severity: :high, description: "Investment claims may violate SEC regulations"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp check_general_advertising_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for superlative claims without substantiation
    unsubstantiated_superlatives = ["best", "greatest", "ultimate", "perfect", "miraculous"]
    issues = if Enum.any?(unsubstantiated_superlatives, &String.contains?(content_lower, &1)) do
      [%{type: :superlative_claim, severity: :low, description: "Superlative claims should be substantiated"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp check_industry_specific_compliance(content, industry) do
    case industry do
      "skincare" -> check_cosmetic_compliance(content)
      "health" -> check_supplement_compliance(content)
      "finance" -> check_financial_service_compliance(content)
      _ -> []
    end
  end
  
  defp check_cosmetic_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for structure/function claims
    issues = if String.contains?(content_lower, ["anti-aging", "wrinkle reduction", "skin repair"]) do
      [%{type: :cosmetic_claim, severity: :medium, description: "Anti-aging claims should be substantiated for cosmetics"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp check_supplement_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for structure/function claims
    issues = if String.contains?(content_lower, ["boosts immunity", "improves health", "enhances performance"]) do
      [%{type: :supplement_claim, severity: :medium, description: "Health claims may require FDA notification and substantiation"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp check_financial_service_compliance(content) do
    issues = []
    content_lower = String.downcase(content)
    
    # Check for missing disclosures
    issues = if String.contains?(content_lower, ["guaranteed", "risk-free", "high return"]) and not String.contains?(content_lower, ["*", "terms apply", "disclaimer"]) do
      [%{type: :missing_disclosure, severity: :high, description: "Financial claims may require risk disclosures"} | issues]
    else
      issues
    end
    
    issues
  end
  
  defp generate_compliance_recommendations(issues) do
    Enum.map(issues, fn issue ->
      case issue.type do
        :health_claim -> "Consider removing medical claims or seek FDA approval"
        :drug_claim -> "Verify compliance with drug advertising regulations"
        :investment_claim -> "Add appropriate risk disclosures and SEC compliance review"
        :superlative_claim -> "Provide substantiation for superlative claims"
        :cosmetic_claim -> "Ensure anti-aging claims are supported by appropriate testing"
        :supplement_claim -> "Consider structure/function claim notification to FDA"
        :missing_disclosure -> "Add required risk disclosures and terms"
        _ -> "Review claim for regulatory compliance"
      end
    end)
    |> Enum.uniq()
  end
  
  defp determine_compliance_risk_level(issues) do
    high_severity_count = Enum.count(issues, &(&1.severity == :high))
    medium_severity_count = Enum.count(issues, &(&1.severity == :medium))
    
    cond do
      high_severity_count > 0 -> :high
      medium_severity_count > 2 -> :medium
      length(issues) > 0 -> :low
      true -> :minimal
    end
  end
  
  # Sentiment Analysis
  defp perform_sentiment_analysis(content, _context) do
    content_lower = String.downcase(content)
    
    # Emotional appeal analysis
    excitement_words = ["amazing", "incredible", "fantastic", "revolutionary", "breakthrough", "exciting"]
    trust_words = ["trusted", "reliable", "proven", "guaranteed", "secure", "professional"]
    urgency_words = ["now", "today", "limited", "hurry", "urgent", "immediate"]
    
    excitement_score = count_word_matches(content_lower, excitement_words) / 10.0
    trust_score = count_word_matches(content_lower, trust_words) / 10.0
    urgency_score = count_word_matches(content_lower, urgency_words) / 10.0
    
    overall_sentiment = cond do
      excitement_score > 0.3 -> :highly_positive
      excitement_score > 0.1 -> :positive
      urgency_score > 0.2 -> :urgent
      trust_score > 0.2 -> :trustworthy
      true -> :neutral
    end
    
    %{
      overall_sentiment: overall_sentiment,
      emotional_appeal: %{
        excitement: min(excitement_score, 1.0),
        trust: min(trust_score, 1.0),
        urgency: min(urgency_score, 1.0)
      },
      tone_analysis: analyze_tone(content_lower)
    }
  end
  
  defp count_word_matches(content, words) do
    Enum.count(words, &String.contains?(content, &1))
  end
  
  defp analyze_tone(content) do
    cond do
      String.contains?(content, ["professional", "clinical", "research"]) -> :professional
      String.contains?(content, ["fun", "enjoy", "love", "happy"]) -> :casual_friendly
      String.contains?(content, ["luxury", "premium", "exclusive"]) -> :luxury
      String.contains?(content, ["urgent", "now", "act"]) -> :urgent
      true -> :neutral
    end
  end
  
  # Marketing Effectiveness Analysis
  defp analyze_marketing_effectiveness(content, context, claims, persuasion_techniques) do
    # Calculate various effectiveness metrics
    appeal_score = calculate_appeal_score(persuasion_techniques, claims)
    clarity_score = calculate_clarity_score(content)
    engagement_score = calculate_engagement_score(content, context)
    conversion_potential = assess_conversion_potential(persuasion_techniques, claims)
    
    %{
      appeal_score: appeal_score,
      clarity_score: clarity_score,
      engagement_score: engagement_score,
      conversion_potential: conversion_potential,
      optimization_suggestions: generate_optimization_suggestions(appeal_score, clarity_score, engagement_score)
    }
  end
  
  defp calculate_appeal_score(persuasion_techniques, claims) do
    # More persuasion techniques and claims generally increase appeal
    technique_score = min(length(persuasion_techniques) / 6.0, 0.6)
    claims_score = min(claims.total_claims / 10.0, 0.4)
    
    technique_score + claims_score
  end
  
  defp calculate_clarity_score(content) do
    # Simple readability assessment
    words = String.split(content) |> length()
    sentences = String.split(content, ~r/[.!?]/) |> length()
    
    avg_words_per_sentence = if sentences > 0, do: words / sentences, else: 0
    
    # Optimal range is 15-20 words per sentence for advertising
    clarity = cond do
      avg_words_per_sentence < 10 -> 0.6  # Too choppy
      avg_words_per_sentence <= 20 -> 1.0  # Good clarity
      avg_words_per_sentence <= 30 -> 0.7  # Acceptable
      true -> 0.4  # Too complex
    end
    
    clarity
  end
  
  defp calculate_engagement_score(content, context) do
    content_lower = String.downcase(content)
    
    # Engagement elements
    questions = Regex.scan(~r/\?/, content) |> length()
    exclamations = Regex.scan(~r/!/, content) |> length()
    personal_pronouns = count_word_matches(content_lower, ["you", "your", "yourself"])
    
    # Category-specific engagement factors
    category_bonus = case Map.get(context, :category) do
      "technology" -> if String.contains?(content_lower, ["innovative", "smart", "advanced"]), do: 0.1, else: 0
      "skincare" -> if String.contains?(content_lower, ["beautiful", "radiant", "youthful"]), do: 0.1, else: 0
      "health" -> if String.contains?(content_lower, ["healthy", "strong", "vital"]), do: 0.1, else: 0
      _ -> 0
    end
    
    base_score = min((questions + exclamations + personal_pronouns) / 10.0, 0.8)
    base_score + category_bonus
  end
  
  defp assess_conversion_potential(persuasion_techniques, claims) do
    # High-conversion techniques
    high_conversion_techniques = [:urgency, :scarcity, :social_proof, :reciprocity]
    high_conversion_count = Enum.count(persuasion_techniques, &(&1 in high_conversion_techniques))
    
    # Claims that drive conversion
    conversion_driving_claims = claims.performance_claims ++ claims.quality_claims
    claims_score = min(length(conversion_driving_claims) / 5.0, 0.5)
    
    technique_score = min(high_conversion_count / 4.0, 0.5)
    
    total_score = technique_score + claims_score
    
    cond do
      total_score >= 0.8 -> :high
      total_score >= 0.5 -> :medium
      total_score >= 0.3 -> :low
      true -> :minimal
    end
  end
  
  defp generate_optimization_suggestions(appeal_score, clarity_score, engagement_score) do
    suggestions = []
    
    suggestions = if appeal_score < 0.6 do
      ["Add more persuasion techniques (urgency, social proof, guarantees)" | suggestions]
    else
      suggestions
    end
    
    suggestions = if clarity_score < 0.7 do
      ["Improve readability by shortening sentences and using simpler language" | suggestions]
    else
      suggestions
    end
    
    suggestions = if engagement_score < 0.5 do
      ["Increase engagement with questions, exclamation points, and direct address (you/your)" | suggestions]
    else
      suggestions
    end
    
    if Enum.empty?(suggestions) do
      ["Content is well-optimized. Consider A/B testing different approaches."]
    else
      suggestions
    end
  end
end
