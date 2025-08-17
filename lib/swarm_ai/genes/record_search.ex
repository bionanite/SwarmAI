defmodule SwarmAI.Genes.RecordSearch do
  @moduledoc """
  Atomic Gene: Universal Record Search Operations
  
  Pure functional unit for searching across different data sources and record types.
  Provides atomic search capabilities that agents can compose for business workflows.
  
  ## Gene Classification: ATOMIC ✓
  - Single responsibility: Record search operations
  - Cross-industry compatible: Works with any data structure
  - No business logic: Pure search functionality
  - Stateless operations: No workflow orchestration
  
  ## Supported Operations:
  - `search_records`: Search with filters, sorting, pagination
  - `fuzzy_search`: Approximate string matching
  - `faceted_search`: Multi-dimensional filtering
  - `full_text_search`: Text content searching
  - `range_search`: Numeric/date range filtering
  - `geospatial_search`: Location-based searching
  
  ## Data Source Support:
  - In-memory collections
  - Database result sets
  - JSON/Map structures
  - File-based data
  - External API responses
  
  ## Example Usage:
  ```elixir
  # Basic search with filters
  SwarmAI.Genes.RecordSearch.execute(%{
    operation: "search_records",
    data_source: customers,
    filters: [
      %{field: "status", operator: "eq", value: "active"},
      %{field: "created_at", operator: "gte", value: "2024-01-01"}
    ],
    sort_by: [%{field: "name", direction: "asc"}],
    limit: 25,
    offset: 0
  })
  
  # Fuzzy search for approximate matches
  SwarmAI.Genes.RecordSearch.execute(%{
    operation: "fuzzy_search",
    data_source: products,
    search_term: "bluetoth speaker",
    search_fields: ["name", "description"],
    threshold: 0.8
  })
  ```
  """
  
  use SwarmAI.Genes.BaseBehaviour
  
  require Logger
  
  @doc """
  Execute record search operations
  """
  def execute(%{operation: operation} = params) when is_binary(operation) do
    Logger.info("RecordSearch executing operation: #{operation}")
    
    try do
      result = case operation do
        "search_records" -> execute_search_operation(operation, params)
        "fuzzy_search" -> execute_search_operation(operation, params)
        "faceted_search" -> execute_search_operation(operation, params)
        "full_text_search" -> execute_search_operation(operation, params)
        "range_search" -> execute_search_operation(operation, params)
        "geospatial_search" -> execute_search_operation(operation, params)
        _ -> {:error, "Unknown operation: #{operation}"}
      end
      
      Logger.info("RecordSearch operation #{operation} completed")
      result
    rescue
      e ->
        Logger.error("RecordSearch operation failed: #{inspect(e)}")
        {:error, "Search operation failed: #{Exception.message(e)}"}
    end
  end
  
  def execute(params) do
    Logger.error("RecordSearch requires 'operation' parameter: #{inspect(params)}")
    {:error, "Missing required parameter: operation"}
  end
  
  # Private search operation implementations
  
  defp execute_search_operation("search_records", %{data_source: data_source} = params) do
    with {:ok, records} <- validate_data_source(data_source),
         {:ok, filters} <- parse_filters(params),
         {:ok, sort_options} <- parse_sort_options(params),
         {:ok, pagination} <- parse_pagination(params) do
      
      results = records
                |> apply_filters(filters)
                |> apply_sorting(sort_options)
                |> apply_pagination(pagination)
      
      total_count = records |> apply_filters(filters) |> length()
      
      {:ok, %{
        records: results,
        total_count: total_count,
        page: pagination.page,
        per_page: pagination.per_page,
        total_pages: ceil(total_count / pagination.per_page)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_search_operation("fuzzy_search", %{data_source: data_source, search_term: search_term} = params) do
    with {:ok, records} <- validate_data_source(data_source),
         {:ok, search_fields} <- parse_search_fields(params),
         {:ok, threshold} <- parse_threshold(params) do
      
      results = records
                |> Enum.map(fn record ->
                  score = calculate_fuzzy_score(record, search_term, search_fields)
                  {record, score}
                end)
                |> Enum.filter(fn {_record, score} -> score >= threshold end)
                |> Enum.sort_by(fn {_record, score} -> score end, :desc)
                |> Enum.map(fn {record, score} -> Map.put(record, :search_score, score) end)
      
      {:ok, %{
        records: results,
        search_term: search_term,
        threshold: threshold,
        total_matches: length(results)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_search_operation("faceted_search", %{data_source: data_source, facets: facets} = params) do
    with {:ok, records} <- validate_data_source(data_source),
         {:ok, filters} <- parse_filters(params) do
      
      # Apply filters first
      filtered_records = apply_filters(records, filters)
      
      # Calculate facet counts
      facet_results = Enum.map(facets, fn facet_field ->
        counts = filtered_records
                 |> Enum.group_by(fn record -> get_field_value(record, facet_field) end)
                 |> Enum.map(fn {value, records} -> {value, length(records)} end)
                 |> Enum.sort_by(fn {_value, count} -> count end, :desc)
        
        %{field: facet_field, counts: counts}
      end)
      
      {:ok, %{
        records: filtered_records,
        facets: facet_results,
        total_count: length(filtered_records)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_search_operation("full_text_search", %{data_source: data_source, search_query: search_query} = params) do
    with {:ok, records} <- validate_data_source(data_source),
         {:ok, search_fields} <- parse_search_fields(params) do
      
      # Tokenize search query
      query_tokens = search_query
                     |> String.downcase()
                     |> String.split(~r/\W+/, trim: true)
      
      results = records
                |> Enum.map(fn record ->
                  score = calculate_text_search_score(record, query_tokens, search_fields)
                  {record, score}
                end)
                |> Enum.filter(fn {_record, score} -> score > 0 end)
                |> Enum.sort_by(fn {_record, score} -> score end, :desc)
                |> Enum.map(fn {record, score} -> Map.put(record, :search_score, score) end)
      
      {:ok, %{
        records: results,
        search_query: search_query,
        total_matches: length(results)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_search_operation("range_search", %{data_source: data_source, field: field, min_value: min_val, max_value: max_val} = params) do
    with {:ok, records} <- validate_data_source(data_source) do
      
      results = records
                |> Enum.filter(fn record ->
                  value = get_field_value(record, field)
                  case {parse_comparable_value(value), parse_comparable_value(min_val), parse_comparable_value(max_val)} do
                    {val, min_v, max_v} when not is_nil(val) and not is_nil(min_v) and not is_nil(max_v) ->
                      val >= min_v and val <= max_v
                    _ -> false
                  end
                end)
      
      {:ok, %{
        records: results,
        field: field,
        range: %{min: min_val, max: max_val},
        total_matches: length(results)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_search_operation("geospatial_search", %{data_source: data_source, center_lat: lat, center_lng: lng, radius_km: radius} = params) do
    with {:ok, records} <- validate_data_source(data_source),
         {:ok, lat_field} <- get_param(params, :latitude_field, "latitude"),
         {:ok, lng_field} <- get_param(params, :longitude_field, "longitude") do
      
      results = records
                |> Enum.map(fn record ->
                  record_lat = get_field_value(record, lat_field)
                  record_lng = get_field_value(record, lng_field)
                  
                  case {record_lat, record_lng} do
                    {lat_val, lng_val} when is_number(lat_val) and is_number(lng_val) ->
                      distance = calculate_haversine_distance(lat, lng, lat_val, lng_val)
                      {record, distance}
                    _ ->
                      {record, nil}
                  end
                end)
                |> Enum.filter(fn {_record, distance} -> 
                  distance != nil and distance <= radius
                end)
                |> Enum.sort_by(fn {_record, distance} -> distance end)
                |> Enum.map(fn {record, distance} -> Map.put(record, :distance_km, distance) end)
      
      {:ok, %{
        records: results,
        center: %{latitude: lat, longitude: lng},
        radius_km: radius,
        total_matches: length(results)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Validation helpers
  
  defp validate_data_source(data_source) when is_list(data_source) do
    {:ok, data_source}
  end
  
  defp validate_data_source(_) do
    {:error, "data_source must be a list of records"}
  end
  
  defp parse_filters(%{filters: filters}) when is_list(filters) do
    validated_filters = Enum.map(filters, fn filter ->
      %{
        field: Map.get(filter, "field") || Map.get(filter, :field),
        operator: Map.get(filter, "operator") || Map.get(filter, :operator) || "eq",
        value: Map.get(filter, "value") || Map.get(filter, :value)
      }
    end)
    {:ok, validated_filters}
  end
  
  defp parse_filters(_), do: {:ok, []}
  
  defp parse_sort_options(%{sort_by: sort_by}) when is_list(sort_by) do
    validated_sorts = Enum.map(sort_by, fn sort ->
      %{
        field: Map.get(sort, "field") || Map.get(sort, :field),
        direction: Map.get(sort, "direction") || Map.get(sort, :direction) || "asc"
      }
    end)
    {:ok, validated_sorts}
  end
  
  defp parse_sort_options(_), do: {:ok, []}
  
  defp parse_pagination(params) do
    limit = Map.get(params, :limit) || Map.get(params, "limit") || 25
    offset = Map.get(params, :offset) || Map.get(params, "offset") || 0
    page = div(offset, limit) + 1
    
    {:ok, %{
      limit: limit,
      offset: offset,
      page: page,
      per_page: limit
    }}
  end
  
  defp parse_search_fields(%{search_fields: fields}) when is_list(fields) do
    {:ok, fields}
  end
  
  defp parse_search_fields(_) do
    {:ok, ["name", "title", "description"]}  # Default search fields
  end
  
  defp parse_threshold(%{threshold: threshold}) when is_number(threshold) do
    {:ok, threshold}
  end
  
  defp parse_threshold(_), do: {:ok, 0.6}  # Default threshold
  
  defp get_param(params, key, default) do
    value = Map.get(params, key) || Map.get(params, to_string(key)) || default
    {:ok, value}
  end
  
  # Search operation helpers
  
  defp apply_filters(records, []), do: records
  
  defp apply_filters(records, filters) do
    Enum.filter(records, fn record ->
      Enum.all?(filters, fn filter ->
        field_value = get_field_value(record, filter.field)
        apply_filter_condition(field_value, filter.operator, filter.value)
      end)
    end)
  end
  
  defp apply_filter_condition(field_value, "eq", filter_value) do
    normalize_value(field_value) == normalize_value(filter_value)
  end
  
  defp apply_filter_condition(field_value, "ne", filter_value) do
    normalize_value(field_value) != normalize_value(filter_value)
  end
  
  defp apply_filter_condition(field_value, "gt", filter_value) when is_number(field_value) and is_number(filter_value) do
    field_value > filter_value
  end
  
  defp apply_filter_condition(field_value, "gte", filter_value) when is_number(field_value) and is_number(filter_value) do
    field_value >= filter_value
  end
  
  defp apply_filter_condition(field_value, "lt", filter_value) when is_number(field_value) and is_number(filter_value) do
    field_value < filter_value
  end
  
  defp apply_filter_condition(field_value, "lte", filter_value) when is_number(field_value) and is_number(filter_value) do
    field_value <= filter_value
  end
  
  defp apply_filter_condition(field_value, "contains", filter_value) when is_binary(field_value) and is_binary(filter_value) do
    String.contains?(String.downcase(field_value), String.downcase(filter_value))
  end
  
  defp apply_filter_condition(field_value, "starts_with", filter_value) when is_binary(field_value) and is_binary(filter_value) do
    String.starts_with?(String.downcase(field_value), String.downcase(filter_value))
  end
  
  defp apply_filter_condition(field_value, "ends_with", filter_value) when is_binary(field_value) and is_binary(filter_value) do
    String.ends_with?(String.downcase(field_value), String.downcase(filter_value))
  end
  
  defp apply_filter_condition(field_value, "in", filter_values) when is_list(filter_values) do
    normalized_field = normalize_value(field_value)
    normalized_values = Enum.map(filter_values, &normalize_value/1)
    normalized_field in normalized_values
  end
  
  defp apply_filter_condition(field_value, "between", [min_val, max_val]) do
    case {parse_comparable_value(field_value), parse_comparable_value(min_val), parse_comparable_value(max_val)} do
      {val, min_v, max_v} when not is_nil(val) and not is_nil(min_v) and not is_nil(max_v) ->
        val >= min_v and val <= max_v
      _ -> false
    end
  end
  
  defp apply_filter_condition(_, _, _), do: false
  
  defp apply_sorting(records, []), do: records
  
  defp apply_sorting(records, sort_options) do
    Enum.sort(records, fn record_a, record_b ->
      Enum.reduce_while(sort_options, :eq, fn sort, _acc ->
        value_a = get_field_value(record_a, sort.field)
        value_b = get_field_value(record_b, sort.field)
        
        case compare_values(value_a, value_b, sort.direction) do
          :eq -> {:cont, :eq}
          result -> {:halt, result}
        end
      end) != :gt
    end)
  end
  
  defp apply_pagination(records, %{limit: limit, offset: offset}) do
    records
    |> Enum.drop(offset)
    |> Enum.take(limit)
  end
  
  defp calculate_fuzzy_score(record, search_term, search_fields) do
    search_term_lower = String.downcase(search_term)
    
    Enum.reduce(search_fields, 0, fn field, acc_score ->
      field_value = get_field_value(record, field)
      
      case field_value do
        nil -> acc_score
        value when is_binary(value) ->
          field_score = calculate_string_similarity(String.downcase(value), search_term_lower)
          max(acc_score, field_score)
        _ -> acc_score
      end
    end)
  end
  
  defp calculate_text_search_score(record, query_tokens, search_fields) do
    Enum.reduce(search_fields, 0, fn field, acc_score ->
      field_value = get_field_value(record, field)
      
      case field_value do
        nil -> acc_score
        value when is_binary(value) ->
          field_tokens = value
                         |> String.downcase()
                         |> String.split(~r/\W+/, trim: true)
          
          # Calculate token matches
          matches = Enum.count(query_tokens, fn token ->
            Enum.any?(field_tokens, fn field_token ->
              String.contains?(field_token, token) or String.jaro_distance(field_token, token) > 0.8
            end)
          end)
          
          field_score = matches / length(query_tokens)
          max(acc_score, field_score)
        _ -> acc_score
      end
    end)
  end
  
  defp calculate_string_similarity(str1, str2) do
    # Use Jaro-Winkler distance for fuzzy matching
    String.jaro_distance(str1, str2)
  end
  
  defp calculate_haversine_distance(lat1, lon1, lat2, lon2) do
    # Haversine formula for calculating distance between two points on Earth
    r = 6371 # Earth's radius in kilometers
    
    dlat = :math.pi() * (lat2 - lat1) / 180
    dlon = :math.pi() * (lon2 - lon1) / 180
    
    a = :math.sin(dlat / 2) * :math.sin(dlat / 2) +
        :math.cos(:math.pi() * lat1 / 180) * :math.cos(:math.pi() * lat2 / 180) *
        :math.sin(dlon / 2) * :math.sin(dlon / 2)
    
    c = 2 * :math.atan2(:math.sqrt(a), :math.sqrt(1 - a))
    
    r * c
  end
  
  # Utility helpers
  
  defp get_field_value(record, field) when is_map(record) do
    # Support both string and atom keys, and nested field access
    case String.contains?(to_string(field), ".") do
      true ->
        # Handle nested field access like "user.profile.name"
        fields = String.split(to_string(field), ".")
        get_nested_field_value(record, fields)
      false ->
        # Simple field access
        Map.get(record, field) || Map.get(record, to_string(field)) || 
        Map.get(record, String.to_atom(to_string(field)))
    end
  end
  
  defp get_field_value(_, _), do: nil
  
  defp get_nested_field_value(record, [field]) do
    get_field_value(record, field)
  end
  
  defp get_nested_field_value(record, [field | rest]) when is_map(record) do
    case get_field_value(record, field) do
      nil -> nil
      nested_record -> get_nested_field_value(nested_record, rest)
    end
  end
  
  defp get_nested_field_value(_, _), do: nil
  
  defp normalize_value(value) when is_binary(value), do: String.downcase(value)
  defp normalize_value(value), do: value
  
  defp parse_comparable_value(value) when is_number(value), do: value
  defp parse_comparable_value(value) when is_binary(value) do
    case Float.parse(value) do
      {num, _} -> num
      :error ->
        case Date.from_iso8601(value) do
          {:ok, date} -> Date.to_erl(date)
          {:error, _} ->
            case DateTime.from_iso8601(value) do
              {:ok, datetime, _} -> DateTime.to_unix(datetime)
              {:error, _} -> value
            end
        end
    end
  end
  defp parse_comparable_value(%Date{} = date), do: Date.to_erl(date)
  defp parse_comparable_value(%DateTime{} = datetime), do: DateTime.to_unix(datetime)
  defp parse_comparable_value(%NaiveDateTime{} = datetime), do: NaiveDateTime.to_erl(datetime)
  defp parse_comparable_value(value), do: value
  
  defp compare_values(a, b, "desc"), do: compare_values(b, a, "asc")
  defp compare_values(a, b, "asc") do
    cond do
      a == b -> :eq
      a > b -> :gt
      true -> :lt
    end
  end
end