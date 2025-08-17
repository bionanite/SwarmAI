defmodule SwarmAI.Genes.ScoreCalculator do
  @moduledoc """
  Atomic Gene: Universal Scoring and Rating Algorithms
  
  Pure functional unit for calculating scores, ratings, and rankings across different criteria.
  Provides atomic scoring capabilities that agents can compose for business workflows.
  
  ## Gene Classification: ATOMIC ✓
  - Single responsibility: Score calculation and ranking algorithms
  - Cross-industry compatible: Universal scoring for any evaluation context
  - No business logic: Pure mathematical scoring functions
  - Stateless operations: No workflow orchestration
  
  ## Supported Operations:
  - `calculate_weighted_score`: Multi-criteria weighted scoring
  - `calculate_composite_score`: Composite scoring from multiple inputs
  - `calculate_percentile_score`: Percentile-based scoring
  - `calculate_z_score`: Statistical z-score calculation
  - `calculate_ranking`: Rank items based on scores
  - `calculate_rating_average`: Average ratings with optional weighting
  - `calculate_confidence_score`: Confidence intervals and reliability scores
  - `normalize_scores`: Normalize scores to specified ranges
  - `calculate_similarity_score`: Similarity/distance calculations
  - `calculate_performance_score`: Performance metrics and KPI scoring
  
  ## Scoring Methods:
  - Linear scoring
  - Exponential scoring
  - Logarithmic scoring
  - Threshold-based scoring
  - Curve-based scoring
  
  ## Example Usage:
  ```elixir
  # Weighted multi-criteria scoring
  SwarmAI.Genes.ScoreCalculator.execute(%{
    operation: "calculate_weighted_score",
    criteria: [
      %{name: "quality", value: 85, weight: 0.4},
      %{name: "price", value: 92, weight: 0.3},
      %{name: "service", value: 78, weight: 0.3}
    ],
    scale: %{min: 0, max: 100}
  })
  
  # Calculate rankings for a list of scored items
  SwarmAI.Genes.ScoreCalculator.execute(%{
    operation: "calculate_ranking",
    items: [
      %{id: "item1", score: 85.5},
      %{id: "item2", score: 92.1},
      %{id: "item3", score: 78.9}
    ],
    ranking_method: "descending"
  })
  ```
  """
  
  use SwarmAI.Genes.BaseBehaviour
  
  require Logger
  
  @doc """
  Execute scoring and calculation operations
  """
  def execute(%{operation: operation} = params) when is_binary(operation) do
    Logger.info("ScoreCalculator executing operation: #{operation}")
    
    try do
      result = case operation do
        "calculate_weighted_score" -> execute_scoring_operation(operation, params)
        "calculate_composite_score" -> execute_scoring_operation(operation, params)
        "calculate_percentile_score" -> execute_scoring_operation(operation, params)
        "calculate_z_score" -> execute_scoring_operation(operation, params)
        "calculate_ranking" -> execute_scoring_operation(operation, params)
        "calculate_rating_average" -> execute_scoring_operation(operation, params)
        "calculate_confidence_score" -> execute_scoring_operation(operation, params)
        "normalize_scores" -> execute_scoring_operation(operation, params)
        "calculate_similarity_score" -> execute_scoring_operation(operation, params)
        "calculate_performance_score" -> execute_scoring_operation(operation, params)
        _ -> {:error, "Unknown operation: #{operation}"}
      end
      
      Logger.info("ScoreCalculator operation #{operation} completed")
      result
    rescue
      e ->
        Logger.error("ScoreCalculator operation failed: #{inspect(e)}")
        {:error, "Scoring operation failed: #{Exception.message(e)}"}
    end
  end
  
  def execute(params) do
    Logger.error("ScoreCalculator requires 'operation' parameter: #{inspect(params)}")
    {:error, "Missing required parameter: operation"}
  end
  
  # Private scoring operation implementations
  
  defp execute_scoring_operation("calculate_weighted_score", %{criteria: criteria} = params) do
    with {:ok, validated_criteria} <- validate_criteria(criteria),
         {:ok, scale} <- get_param(params, :scale, %{min: 0, max: 100}) do
      
      # Calculate total weight to normalize if needed
      total_weight = Enum.reduce(validated_criteria, 0, fn criterion, acc ->
        acc + criterion.weight
      end)
      
      # Normalize weights if they don't sum to 1.0
      normalized_criteria = if abs(total_weight - 1.0) > 0.001 do
        Enum.map(validated_criteria, fn criterion ->
          Map.put(criterion, :normalized_weight, criterion.weight / total_weight)
        end)
      else
        Enum.map(validated_criteria, fn criterion ->
          Map.put(criterion, :normalized_weight, criterion.weight)
        end)
      end
      
      # Calculate weighted score
      weighted_score = Enum.reduce(normalized_criteria, 0, fn criterion, acc ->
        normalized_value = normalize_to_scale(criterion.value, scale)
        acc + (normalized_value * criterion.normalized_weight)
      end)
      
      # Calculate individual contributions
      contributions = Enum.map(normalized_criteria, fn criterion ->
        normalized_value = normalize_to_scale(criterion.value, scale)
        contribution = normalized_value * criterion.normalized_weight
        
        %{
          name: criterion.name,
          value: criterion.value,
          weight: criterion.weight,
          normalized_weight: criterion.normalized_weight,
          normalized_value: normalized_value,
          contribution: contribution,
          contribution_percentage: if(weighted_score > 0, do: contribution / weighted_score * 100, else: 0)
        }
      end)
      
      {:ok, %{
        weighted_score: weighted_score,
        scale: scale,
        total_weight: total_weight,
        criteria_contributions: contributions,
        score_breakdown: %{
          raw_score: weighted_score,
          percentage: if(scale.max > scale.min, do: (weighted_score - scale.min) / (scale.max - scale.min) * 100, else: 0),
          grade: calculate_letter_grade(weighted_score, scale)
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_composite_score", %{scores: scores} = params) do
    with {:ok, validated_scores} <- validate_scores(scores),
         {:ok, method} <- get_param(params, :method, "average"),
         {:ok, weights} <- get_param(params, :weights, []) do
      
      composite_score = case method do
        "average" -> calculate_average_score(validated_scores, weights)
        "geometric_mean" -> calculate_geometric_mean(validated_scores)
        "harmonic_mean" -> calculate_harmonic_mean(validated_scores)
        "median" -> calculate_median_score(validated_scores)
        "min" -> Enum.min(validated_scores)
        "max" -> Enum.max(validated_scores)
        _ -> {:error, "Unknown composite method: #{method}"}
      end
      
      case composite_score do
        {:error, reason} -> {:error, reason}
        score ->
          {:ok, %{
            composite_score: score,
            method: method,
            input_scores: validated_scores,
            weights: weights,
            statistics: %{
              count: length(validated_scores),
              min: Enum.min(validated_scores),
              max: Enum.max(validated_scores),
              average: Enum.sum(validated_scores) / length(validated_scores),
              standard_deviation: calculate_standard_deviation(validated_scores)
            }
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_percentile_score", %{value: value, dataset: dataset} = params) do
    with {:ok, validated_dataset} <- validate_dataset(dataset),
         {:ok, percentile_method} <- get_param(params, :method, "inclusive") do
      
      sorted_dataset = Enum.sort(validated_dataset)
      dataset_size = length(sorted_dataset)
      
      # Count values less than or equal to the target value
      values_below_or_equal = Enum.count(sorted_dataset, fn x -> x <= value end)
      values_below = Enum.count(sorted_dataset, fn x -> x < value end)
      
      percentile_score = case percentile_method do
        "inclusive" -> values_below_or_equal / dataset_size * 100
        "exclusive" -> values_below / dataset_size * 100
        "interpolated" -> 
          # Find exact position for interpolation
          position = find_interpolated_position(value, sorted_dataset)
          position / dataset_size * 100
      end
      
      {:ok, %{
        value: value,
        percentile_score: percentile_score,
        method: percentile_method,
        dataset_size: dataset_size,
        rank: values_below_or_equal,
        dataset_statistics: %{
          min: Enum.min(sorted_dataset),
          max: Enum.max(sorted_dataset),
          median: calculate_median_score(sorted_dataset),
          mean: Enum.sum(sorted_dataset) / dataset_size
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_z_score", %{value: value, dataset: dataset} = _params) do
    with {:ok, validated_dataset} <- validate_dataset(dataset) do
      
      mean = Enum.sum(validated_dataset) / length(validated_dataset)
      std_dev = calculate_standard_deviation(validated_dataset)
      
      z_score = if std_dev > 0 do
        (value - mean) / std_dev
      else
        0  # If standard deviation is 0, all values are the same
      end
      
      # Calculate percentile from z-score (approximate using standard normal distribution)
      percentile = calculate_z_score_percentile(z_score)
      
      {:ok, %{
        value: value,
        z_score: z_score,
        mean: mean,
        standard_deviation: std_dev,
        approximate_percentile: percentile,
        interpretation: interpret_z_score(z_score),
        dataset_size: length(validated_dataset)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_ranking", %{items: items} = params) do
    with {:ok, validated_items} <- validate_ranking_items(items),
         {:ok, ranking_method} <- get_param(params, :ranking_method, "descending"),
         {:ok, tie_breaking} <- get_param(params, :tie_breaking, "average") do
      
      # Sort items based on ranking method
      sorted_items = case ranking_method do
        "descending" -> Enum.sort_by(validated_items, & &1.score, :desc)
        "ascending" -> Enum.sort_by(validated_items, & &1.score, :asc)
      end
      
      # Assign ranks handling ties
      ranked_items = assign_ranks(sorted_items, tie_breaking)
      
      # Calculate ranking statistics
      scores = Enum.map(validated_items, & &1.score)
      
      {:ok, %{
        ranked_items: ranked_items,
        ranking_method: ranking_method,
        tie_breaking_method: tie_breaking,
        total_items: length(ranked_items),
        score_statistics: %{
          highest_score: Enum.max(scores),
          lowest_score: Enum.min(scores),
          average_score: Enum.sum(scores) / length(scores),
          score_range: Enum.max(scores) - Enum.min(scores)
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_rating_average", %{ratings: ratings} = params) do
    with {:ok, validated_ratings} <- validate_ratings(ratings),
         {:ok, weighting_method} <- get_param(params, :weighting_method, "equal"),
         {:ok, weights} <- get_param(params, :weights, []) do
      
      {weighted_sum, total_weight} = case weighting_method do
        "equal" ->
          sum = Enum.reduce(validated_ratings, 0, fn rating, acc -> acc + rating.value end)
          {sum, length(validated_ratings)}
        
        "custom" when length(weights) == length(validated_ratings) ->
          weighted_sum = Enum.zip(validated_ratings, weights)
                         |> Enum.reduce(0, fn {rating, weight}, acc -> acc + (rating.value * weight) end)
          total_weight = Enum.sum(weights)
          {weighted_sum, total_weight}
        
        "frequency" ->
          # Weight by frequency if provided in rating data
          weighted_sum = Enum.reduce(validated_ratings, 0, fn rating, acc ->
            frequency = Map.get(rating, :frequency, 1)
            acc + (rating.value * frequency)
          end)
          total_weight = Enum.reduce(validated_ratings, 0, fn rating, acc ->
            acc + Map.get(rating, :frequency, 1)
          end)
          {weighted_sum, total_weight}
      end
      
      average_rating = if total_weight > 0, do: weighted_sum / total_weight, else: 0
      
      # Calculate rating distribution
      rating_distribution = validated_ratings
                            |> Enum.group_by(& &1.value)
                            |> Enum.map(fn {rating_value, ratings_list} ->
                              count = length(ratings_list)
                              frequency = count / length(validated_ratings) * 100
                              %{rating: rating_value, count: count, percentage: frequency}
                            end)
                            |> Enum.sort_by(& &1.rating, :desc)
      
      {:ok, %{
        average_rating: average_rating,
        weighting_method: weighting_method,
        total_ratings: length(validated_ratings),
        rating_distribution: rating_distribution,
        statistics: %{
          highest_rating: Enum.max_by(validated_ratings, & &1.value).value,
          lowest_rating: Enum.min_by(validated_ratings, & &1.value).value,
          median_rating: calculate_median_score(Enum.map(validated_ratings, & &1.value)),
          standard_deviation: calculate_standard_deviation(Enum.map(validated_ratings, & &1.value))
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_confidence_score", %{sample_data: sample_data} = params) do
    with {:ok, validated_data} <- validate_dataset(sample_data),
         {:ok, confidence_level} <- get_param(params, :confidence_level, 0.95) do
      
      sample_size = length(validated_data)
      sample_mean = Enum.sum(validated_data) / sample_size
      sample_std = calculate_standard_deviation(validated_data)
      standard_error = sample_std / :math.sqrt(sample_size)
      
      # Calculate confidence interval (approximate using t-distribution)
      t_value = calculate_t_value(confidence_level, sample_size - 1)
      margin_of_error = t_value * standard_error
      
      confidence_interval = %{
        lower_bound: sample_mean - margin_of_error,
        upper_bound: sample_mean + margin_of_error
      }
      
      # Calculate confidence score as a measure of reliability
      confidence_score = case sample_size do
        n when n < 5 -> 0.2  # Very low confidence
        n when n < 10 -> 0.4  # Low confidence
        n when n < 30 -> 0.6  # Moderate confidence
        n when n < 100 -> 0.8  # Good confidence
        _ -> 0.95  # High confidence
      end
      
      {:ok, %{
        confidence_score: confidence_score,
        confidence_level: confidence_level,
        confidence_interval: confidence_interval,
        sample_statistics: %{
          sample_size: sample_size,
          sample_mean: sample_mean,
          sample_std: sample_std,
          standard_error: standard_error,
          margin_of_error: margin_of_error
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("normalize_scores", %{scores: scores, target_scale: target_scale} = params) do
    with {:ok, validated_scores} <- validate_scores(scores),
         {:ok, method} <- get_param(params, :method, "min_max") do
      
      current_min = Enum.min(validated_scores)
      current_max = Enum.max(validated_scores)
      current_range = current_max - current_min
      
      target_min = Map.get(target_scale, :min, 0)
      target_max = Map.get(target_scale, :max, 100)
      target_range = target_max - target_min
      
      normalized_scores = case method do
        "min_max" ->
          if current_range > 0 do
            Enum.map(validated_scores, fn score ->
              ((score - current_min) / current_range) * target_range + target_min
            end)
          else
            # All scores are the same, set to middle of target range
            middle_value = target_min + target_range / 2
            Enum.map(validated_scores, fn _ -> middle_value end)
          end
        
        "z_score" ->
          mean = Enum.sum(validated_scores) / length(validated_scores)
          std_dev = calculate_standard_deviation(validated_scores)
          
          if std_dev > 0 do
            Enum.map(validated_scores, fn score ->
              z_score = (score - mean) / std_dev
              # Convert z-score to target scale (assuming z-scores between -3 and 3)
              normalized_z = (z_score + 3) / 6  # Normalize to 0-1
              normalized_z * target_range + target_min
            end)
          else
            middle_value = target_min + target_range / 2
            Enum.map(validated_scores, fn _ -> middle_value end)
          end
      end
      
      {:ok, %{
        original_scores: validated_scores,
        normalized_scores: normalized_scores,
        method: method,
        original_scale: %{min: current_min, max: current_max, range: current_range},
        target_scale: %{min: target_min, max: target_max, range: target_range},
        transformation_ratio: if(current_range > 0, do: target_range / current_range, else: 1)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_similarity_score", %{item1: item1, item2: item2} = params) do
    with {:ok, method} <- get_param(params, :method, "cosine"),
         {:ok, features1} <- extract_features(item1),
         {:ok, features2} <- extract_features(item2) do
      
      similarity_score = case method do
        "cosine" -> calculate_cosine_similarity(features1, features2)
        "euclidean" -> calculate_euclidean_similarity(features1, features2)
        "jaccard" -> calculate_jaccard_similarity(features1, features2)
        "pearson" -> calculate_pearson_similarity(features1, features2)
        _ -> {:error, "Unknown similarity method: #{method}"}
      end
      
      case similarity_score do
        {:error, reason} -> {:error, reason}
        score ->
          {:ok, %{
            similarity_score: score,
            method: method,
            item1_features: features1,
            item2_features: features2,
            interpretation: interpret_similarity_score(score, method)
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_scoring_operation("calculate_performance_score", %{metrics: metrics} = params) do
    with {:ok, validated_metrics} <- validate_performance_metrics(metrics),
         {:ok, scoring_model} <- get_param(params, :scoring_model, "linear") do
      
      # Calculate individual metric scores
      metric_scores = Enum.map(validated_metrics, fn metric ->
        score = calculate_metric_score(metric, scoring_model)
        Map.put(metric, :calculated_score, score)
      end)
      
      # Calculate overall performance score
      total_weight = Enum.reduce(metric_scores, 0, fn metric, acc ->
        acc + Map.get(metric, :weight, 1.0)
      end)
      
      performance_score = Enum.reduce(metric_scores, 0, fn metric, acc ->
        weight = Map.get(metric, :weight, 1.0) / total_weight
        acc + (metric.calculated_score * weight)
      end)
      
      # Performance categorization
      performance_category = categorize_performance(performance_score)
      
      {:ok, %{
        performance_score: performance_score,
        performance_category: performance_category,
        scoring_model: scoring_model,
        metric_scores: metric_scores,
        summary: %{
          total_metrics: length(metric_scores),
          average_metric_score: Enum.sum(Enum.map(metric_scores, & &1.calculated_score)) / length(metric_scores),
          top_performing_metric: Enum.max_by(metric_scores, & &1.calculated_score),
          lowest_performing_metric: Enum.min_by(metric_scores, & &1.calculated_score)
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Validation helpers
  
  defp validate_criteria(criteria) when is_list(criteria) do
    validated = Enum.map(criteria, fn criterion ->
      %{
        name: Map.get(criterion, :name) || Map.get(criterion, "name") || "unnamed",
        value: Map.get(criterion, :value) || Map.get(criterion, "value") || 0,
        weight: Map.get(criterion, :weight) || Map.get(criterion, "weight") || 1.0
      }
    end)
    {:ok, validated}
  end
  
  defp validate_criteria(_), do: {:error, "Criteria must be a list"}
  
  defp validate_scores(scores) when is_list(scores) do
    if Enum.all?(scores, &is_number/1) do
      {:ok, scores}
    else
      {:error, "All scores must be numbers"}
    end
  end
  
  defp validate_scores(_), do: {:error, "Scores must be a list of numbers"}
  
  defp validate_dataset(dataset) when is_list(dataset) do
    if Enum.all?(dataset, &is_number/1) and length(dataset) > 0 do
      {:ok, dataset}
    else
      {:error, "Dataset must be a non-empty list of numbers"}
    end
  end
  
  defp validate_dataset(_), do: {:error, "Dataset must be a list"}
  
  defp validate_ranking_items(items) when is_list(items) do
    validated = Enum.map(items, fn item ->
      %{
        id: Map.get(item, :id) || Map.get(item, "id") || "unknown",
        score: Map.get(item, :score) || Map.get(item, "score") || 0,
        data: Map.drop(item, [:id, :score, "id", "score"])
      }
    end)
    {:ok, validated}
  end
  
  defp validate_ranking_items(_), do: {:error, "Items must be a list"}
  
  defp validate_ratings(ratings) when is_list(ratings) do
    validated = Enum.map(ratings, fn rating ->
      %{
        value: Map.get(rating, :value) || Map.get(rating, "value") || 0,
        frequency: Map.get(rating, :frequency) || Map.get(rating, "frequency") || 1
      }
    end)
    {:ok, validated}
  end
  
  defp validate_ratings(_), do: {:error, "Ratings must be a list"}
  
  defp validate_performance_metrics(metrics) when is_list(metrics) do
    validated = Enum.map(metrics, fn metric ->
      %{
        name: Map.get(metric, :name) || Map.get(metric, "name") || "unnamed",
        value: Map.get(metric, :value) || Map.get(metric, "value") || 0,
        target: Map.get(metric, :target) || Map.get(metric, "target"),
        weight: Map.get(metric, :weight) || Map.get(metric, "weight") || 1.0,
        direction: Map.get(metric, :direction) || Map.get(metric, "direction") || "higher_is_better"
      }
    end)
    {:ok, validated}
  end
  
  defp validate_performance_metrics(_), do: {:error, "Performance metrics must be a list"}
  
  defp get_param(params, key, default \\ nil) do
    value = Map.get(params, key) || Map.get(params, to_string(key)) || default
    {:ok, value}
  end
  
  # Calculation helpers
  
  defp normalize_to_scale(value, scale) do
    min_val = Map.get(scale, :min, 0)
    max_val = Map.get(scale, :max, 100)
    
    cond do
      value <= min_val -> min_val
      value >= max_val -> max_val
      true -> value
    end
  end
  
  defp calculate_letter_grade(score, scale) do
    percentage = (score - scale.min) / (scale.max - scale.min) * 100
    
    cond do
      percentage >= 90 -> "A"
      percentage >= 80 -> "B"
      percentage >= 70 -> "C"
      percentage >= 60 -> "D"
      true -> "F"
    end
  end
  
  defp calculate_average_score(scores, []) do
    Enum.sum(scores) / length(scores)
  end
  
  defp calculate_average_score(scores, weights) when length(scores) == length(weights) do
    weighted_sum = Enum.zip(scores, weights)
                   |> Enum.reduce(0, fn {score, weight}, acc -> acc + (score * weight) end)
    total_weight = Enum.sum(weights)
    
    if total_weight > 0, do: weighted_sum / total_weight, else: 0
  end
  
  defp calculate_average_score(scores, _), do: calculate_average_score(scores, [])
  
  defp calculate_geometric_mean(scores) do
    if Enum.all?(scores, fn score -> score > 0 end) do
      product = Enum.reduce(scores, 1, fn score, acc -> acc * score end)
      :math.pow(product, 1 / length(scores))
    else
      {:error, "All scores must be positive for geometric mean"}
    end
  end
  
  defp calculate_harmonic_mean(scores) do
    if Enum.all?(scores, fn score -> score > 0 end) do
      reciprocal_sum = Enum.reduce(scores, 0, fn score, acc -> acc + (1 / score) end)
      length(scores) / reciprocal_sum
    else
      {:error, "All scores must be positive for harmonic mean"}
    end
  end
  
  defp calculate_median_score(scores) do
    sorted = Enum.sort(scores)
    len = length(sorted)
    
    if rem(len, 2) == 0 do
      mid_idx = div(len, 2)
      (Enum.at(sorted, mid_idx - 1) + Enum.at(sorted, mid_idx)) / 2
    else
      Enum.at(sorted, div(len, 2))
    end
  end
  
  defp calculate_standard_deviation(values) do
    mean = Enum.sum(values) / length(values)
    variance = Enum.reduce(values, 0, fn value, acc ->
      diff = value - mean
      acc + (diff * diff)
    end) / length(values)
    
    :math.sqrt(variance)
  end
  
  defp find_interpolated_position(value, sorted_dataset) do
    # Simple linear interpolation for percentile calculation
    case Enum.find_index(sorted_dataset, fn x -> x >= value end) do
      nil -> length(sorted_dataset)  # Value is larger than all data points
      0 -> 0  # Value is smaller than all data points
      index ->
        prev_value = Enum.at(sorted_dataset, index - 1)
        curr_value = Enum.at(sorted_dataset, index)
        
        if curr_value == prev_value do
          index
        else
          # Linear interpolation
          ratio = (value - prev_value) / (curr_value - prev_value)
          (index - 1) + ratio
        end
    end
  end
  
  defp calculate_z_score_percentile(z_score) do
    # Approximate percentile calculation from z-score using standard normal distribution
    # This is a simplified approximation
    cond do
      z_score <= -3 -> 0.1
      z_score <= -2 -> 2.3
      z_score <= -1 -> 15.9
      z_score <= 0 -> 50.0
      z_score <= 1 -> 84.1
      z_score <= 2 -> 97.7
      z_score <= 3 -> 99.9
      true -> 99.9
    end
  end
  
  defp interpret_z_score(z_score) do
    cond do
      abs(z_score) <= 1 -> "Within normal range (1 standard deviation)"
      abs(z_score) <= 2 -> "Moderately unusual (2 standard deviations)"
      abs(z_score) <= 3 -> "Very unusual (3 standard deviations)"
      true -> "Extremely unusual (>3 standard deviations)"
    end
  end
  
  defp assign_ranks(sorted_items, tie_breaking) do
    {ranked_items, _} = Enum.reduce(sorted_items, {[], 1}, fn item, {acc, current_rank} ->
      # Check for ties with previous item
      adjusted_rank = case acc do
        [] -> current_rank
        [prev_item | _] ->
          if prev_item.score == item.score do
            case tie_breaking do
              "average" -> prev_item.rank  # Will be adjusted later
              "min" -> prev_item.rank
              "max" -> current_rank
              _ -> current_rank
            end
          else
            current_rank
          end
      end
      
      ranked_item = Map.put(item, :rank, adjusted_rank)
      {[ranked_item | acc], current_rank + 1}
    end)
    
    # Handle average tie breaking
    final_ranked_items = if tie_breaking == "average" do
      ranked_items
      |> Enum.reverse()
      |> adjust_average_ranks()
    else
      Enum.reverse(ranked_items)
    end
    
    final_ranked_items
  end
  
  defp adjust_average_ranks(ranked_items) do
    # Group by score and calculate average ranks for ties
    ranked_items
    |> Enum.group_by(& &1.score)
    |> Enum.flat_map(fn {_score, items_with_same_score} ->
      if length(items_with_same_score) > 1 do
        ranks = Enum.map(items_with_same_score, & &1.rank)
        average_rank = Enum.sum(ranks) / length(ranks)
        Enum.map(items_with_same_score, fn item -> Map.put(item, :rank, average_rank) end)
      else
        items_with_same_score
      end
    end)
    |> Enum.sort_by(& &1.rank)
  end
  
  defp calculate_t_value(confidence_level, degrees_of_freedom) do
    # Simplified t-value calculation (in practice, you'd use a t-table or library)
    case confidence_level do
      0.90 -> 1.645  # Approximate for large df
      0.95 -> 1.96   # Approximate for large df
      0.99 -> 2.576  # Approximate for large df
      _ -> 1.96      # Default to 95% confidence
    end
  end
  
  defp extract_features(item) when is_map(item) do
    # Extract numeric features from the item
    features = item
               |> Enum.filter(fn {_key, value} -> is_number(value) end)
               |> Enum.map(fn {_key, value} -> value end)
    
    if length(features) > 0 do
      {:ok, features}
    else
      {:error, "No numeric features found in item"}
    end
  end
  
  defp extract_features(item) when is_list(item) do
    if Enum.all?(item, &is_number/1) do
      {:ok, item}
    else
      {:error, "All feature values must be numbers"}
    end
  end
  
  defp extract_features(_), do: {:error, "Item must be a map or list of numbers"}
  
  defp calculate_cosine_similarity(features1, features2) do
    if length(features1) == length(features2) do
      dot_product = Enum.zip(features1, features2)
                    |> Enum.reduce(0, fn {a, b}, acc -> acc + (a * b) end)
      
      magnitude1 = :math.sqrt(Enum.reduce(features1, 0, fn x, acc -> acc + (x * x) end))
      magnitude2 = :math.sqrt(Enum.reduce(features2, 0, fn x, acc -> acc + (x * x) end))
      
      if magnitude1 > 0 and magnitude2 > 0 do
        dot_product / (magnitude1 * magnitude2)
      else
        0
      end
    else
      {:error, "Feature vectors must have the same dimension"}
    end
  end
  
  defp calculate_euclidean_similarity(features1, features2) do
    if length(features1) == length(features2) do
      distance = Enum.zip(features1, features2)
                 |> Enum.reduce(0, fn {a, b}, acc -> 
                   diff = a - b
                   acc + (diff * diff)
                 end)
                 |> :math.sqrt()
      
      # Convert distance to similarity (0 to 1 scale)
      1 / (1 + distance)
    else
      {:error, "Feature vectors must have the same dimension"}
    end
  end
  
  defp calculate_jaccard_similarity(features1, features2) do
    # Convert to sets for Jaccard similarity
    set1 = MapSet.new(features1)
    set2 = MapSet.new(features2)
    
    intersection_size = MapSet.intersection(set1, set2) |> MapSet.size()
    union_size = MapSet.union(set1, set2) |> MapSet.size()
    
    if union_size > 0 do
      intersection_size / union_size
    else
      0
    end
  end
  
  defp calculate_pearson_similarity(features1, features2) do
    if length(features1) == length(features2) and length(features1) > 1 do
      mean1 = Enum.sum(features1) / length(features1)
      mean2 = Enum.sum(features2) / length(features2)
      
      numerator = Enum.zip(features1, features2)
                  |> Enum.reduce(0, fn {x, y}, acc -> acc + ((x - mean1) * (y - mean2)) end)
      
      sum_sq1 = Enum.reduce(features1, 0, fn x, acc -> acc + ((x - mean1) * (x - mean1)) end)
      sum_sq2 = Enum.reduce(features2, 0, fn y, acc -> acc + ((y - mean2) * (y - mean2)) end)
      
      denominator = :math.sqrt(sum_sq1 * sum_sq2)
      
      if denominator > 0 do
        numerator / denominator
      else
        0
      end
    else
      {:error, "Feature vectors must have the same dimension and at least 2 elements"}
    end
  end
  
  defp interpret_similarity_score(score, method) do
    case method do
      "cosine" ->
        cond do
          score >= 0.9 -> "Very high similarity"
          score >= 0.7 -> "High similarity"
          score >= 0.5 -> "Moderate similarity"
          score >= 0.3 -> "Low similarity"
          true -> "Very low similarity"
        end
      
      "euclidean" ->
        cond do
          score >= 0.8 -> "Very similar"
          score >= 0.6 -> "Similar"
          score >= 0.4 -> "Moderately similar"
          score >= 0.2 -> "Somewhat similar"
          true -> "Not similar"
        end
      
      _ -> "Similarity score: #{score}"
    end
  end
  
  defp calculate_metric_score(metric, scoring_model) do
    value = metric.value
    target = metric.target
    direction = metric.direction
    
    score = case scoring_model do
      "linear" ->
        if target do
          case direction do
            "higher_is_better" -> min(1.0, value / target)
            "lower_is_better" -> if value > 0, do: min(1.0, target / value), else: 1.0
            "target_is_best" -> 1.0 - abs(value - target) / max(abs(target), 1)
          end
        else
          # No target, just normalize the value
          max(0, min(1.0, value / 100))
        end
      
      "exponential" ->
        if target do
          ratio = case direction do
            "higher_is_better" -> value / target
            "lower_is_better" -> if value > 0, do: target / value, else: 1.0
            "target_is_best" -> 1.0 - abs(value - target) / max(abs(target), 1)
          end
          :math.pow(ratio, 2)  # Exponential scaling
        else
          :math.pow(max(0, min(1.0, value / 100)), 2)
        end
    end
    
    max(0, min(1.0, score))  # Ensure score is between 0 and 1
  end
  
  defp categorize_performance(score) do
    cond do
      score >= 0.9 -> "Excellent"
      score >= 0.8 -> "Very Good"
      score >= 0.7 -> "Good"
      score >= 0.6 -> "Satisfactory"
      score >= 0.5 -> "Below Average"
      true -> "Poor"
    end
  end
end