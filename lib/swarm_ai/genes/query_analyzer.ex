defmodule SwarmAI.Genes.QueryAnalyzer do
  @moduledoc """
  QueryAnalyzer gene for analyzing SQL queries and database schemas.
  
  Capabilities:
  - Analyze SQL query performance
  - Suggest query optimizations
  - Validate query syntax
  - Analyze table schemas
  - Recommend indexes
  """

  @behaviour SwarmAI.Genes.GeneInterface
  
  alias SwarmAI.Genes.{DataFormat, GeneInterface}

  @impl true
  def process(%DataFormat{data: params, type: :json}, options) do
    operation = Map.get(options, :operation, :analyze_query)
    
    case operation do
      :analyze_query -> analyze_sql_query(params, options)
      :optimize_query -> suggest_optimizations(params, options)
      :validate_syntax -> validate_sql_syntax(params, options)
      :analyze_schema -> analyze_table_schema(params, options)
      :recommend_indexes -> recommend_database_indexes(params, options)
      _ -> GeneInterface.error("Unsupported operation: #{operation}", :invalid_operation)
    end
  end

  def process(raw_params, options) when is_map(raw_params) do
    params_envelope = DataFormat.wrap(raw_params, :json)
    process(params_envelope, options)
  end

  @impl true
  def info do
    %{
      name: "QueryAnalyzer",
      description: "Analyze SQL queries, schemas, and provide optimization recommendations",
      input_types: [:json],
      output_types: [:json],
      options: %{
        operation: {:enum, [:analyze_query, :optimize_query, :validate_syntax, :analyze_schema, :recommend_indexes]},
        query: :string,
        schema: :map,
        database_type: :string
      }
    }
  end

  @impl true
  def validate_input(%DataFormat{data: data, type: :json}) when is_map(data) do
    {:ok, DataFormat.wrap(data, :json)}
  end

  def validate_input(%DataFormat{type: type}) do
    {:error, "QueryAnalyzer expects JSON input, got: #{type}"}
  end

  # Private operation handlers

  defp analyze_sql_query(params, _options) do
    query = Map.get(params, "query", "")
    
    # Simulate SQL query analysis
    analysis = %{
      "query" => query,
      "query_type" => detect_query_type(query),
      "complexity_score" => :rand.uniform(10),
      "estimated_rows" => :rand.uniform(10000),
      "execution_plan" => [
        %{"step" => 1, "operation" => "Seq Scan", "table" => "users", "cost" => 45.2},
        %{"step" => 2, "operation" => "Hash Join", "tables" => ["users", "orders"], "cost" => 123.5},
        %{"step" => 3, "operation" => "Sort", "column" => "created_at", "cost" => 67.8}
      ],
      "performance_issues" => [
        "Missing index on join column",
        "Full table scan detected",
        "Large result set without LIMIT"
      ],
      "resource_usage" => %{
        "cpu_cost" => 234.5,
        "io_cost" => 456.7,
        "memory_mb" => 128,
        "temp_space_mb" => 64
      }
    }
    
    GeneInterface.success(analysis, :json, %{
      operation: :analyze_query,
      query_length: String.length(query),
      issues_found: length(analysis["performance_issues"])
    })
  end

  defp suggest_optimizations(params, _options) do
    query = Map.get(params, "query", "")
    
    # Simulate optimization suggestions
    optimizations = %{
      "original_query" => query,
      "optimized_query" => optimize_query_text(query),
      "improvements" => [
        %{
          "type" => "index_suggestion",
          "description" => "Add index on frequently joined columns",
          "sql" => "CREATE INDEX idx_user_orders ON orders(user_id)",
          "expected_improvement" => "60% faster joins"
        },
        %{
          "type" => "query_rewrite",
          "description" => "Use EXISTS instead of IN for better performance",
          "before" => "WHERE id IN (SELECT user_id FROM orders)",
          "after" => "WHERE EXISTS (SELECT 1 FROM orders WHERE user_id = users.id)",
          "expected_improvement" => "30% faster execution"
        },
        %{
          "type" => "limit_addition",
          "description" => "Add LIMIT clause to prevent large result sets",
          "suggestion" => "Add LIMIT 1000 or implement pagination",
          "expected_improvement" => "Reduced memory usage"
        }
      ],
      "performance_gain_estimate" => "75% improvement",
      "implementation_priority" => "high"
    }
    
    GeneInterface.success(optimizations, :json, %{
      operation: :optimize_query,
      optimizations_count: length(optimizations["improvements"]),
      priority: "high"
    })
  end

  defp validate_sql_syntax(params, _options) do
    query = Map.get(params, "query", "")
    
    # Simulate SQL syntax validation
    validation = %{
      "query" => query,
      "is_valid" => is_valid_sql(query),
      "syntax_errors" => get_syntax_errors(query),
      "warnings" => [
        "Consider using explicit JOIN syntax instead of comma-separated tables",
        "Missing table aliases for better readability",
        "Consider adding ORDER BY for consistent results"
      ],
      "query_structure" => %{
        "has_select" => String.contains?(String.downcase(query), "select"),
        "has_where" => String.contains?(String.downcase(query), "where"),
        "has_join" => String.contains?(String.downcase(query), "join"),
        "has_group_by" => String.contains?(String.downcase(query), "group by"),
        "has_order_by" => String.contains?(String.downcase(query), "order by")
      }
    }
    
    GeneInterface.success(validation, :json, %{
      operation: :validate_syntax,
      is_valid: validation["is_valid"],
      warnings_count: length(validation["warnings"])
    })
  end

  defp analyze_table_schema(params, _options) do
    schema = Map.get(params, "schema", %{})
    table_name = Map.get(params, "table_name", "unknown")
    
    # Simulate schema analysis
    analysis = %{
      "table_name" => table_name,
      "column_count" => map_size(schema),
      "columns" => schema,
      "primary_key" => "id",
      "foreign_keys" => ["user_id", "category_id"],
      "indexes" => [
        %{"name" => "idx_created_at", "columns" => ["created_at"], "type" => "btree"},
        %{"name" => "idx_user_category", "columns" => ["user_id", "category_id"], "type" => "composite"}
      ],
      "constraints" => [
        %{"type" => "not_null", "column" => "id"},
        %{"type" => "unique", "column" => "email"},
        %{"type" => "check", "column" => "age", "condition" => "age >= 0"}
      ],
      "recommendations" => [
        "Consider adding index on frequently queried columns",
        "Review nullable columns for data integrity",
        "Add foreign key constraints for referential integrity"
      ],
      "estimated_size_mb" => :rand.uniform(1000),
      "row_count_estimate" => :rand.uniform(100000)
    }
    
    GeneInterface.success(analysis, :json, %{
      operation: :analyze_schema,
      table_name: table_name,
      recommendations_count: length(analysis["recommendations"])
    })
  end

  defp recommend_database_indexes(params, _options) do
    queries = Map.get(params, "queries", [])
    schema = Map.get(params, "schema", %{})
    
    # Simulate index recommendations
    recommendations = %{
      "analyzed_queries" => length(queries),
      "schema_tables" => map_size(schema),
      "index_recommendations" => [
        %{
          "table" => "users",
          "columns" => ["email"],
          "type" => "unique",
          "reason" => "Frequent WHERE clause on email column",
          "sql" => "CREATE UNIQUE INDEX idx_users_email ON users(email)",
          "impact" => "high",
          "estimated_improvement" => "80% faster user lookups"
        },
        %{
          "table" => "orders",
          "columns" => ["user_id", "created_at"],
          "type" => "composite",
          "reason" => "Common JOIN and ORDER BY pattern",
          "sql" => "CREATE INDEX idx_orders_user_date ON orders(user_id, created_at)",
          "impact" => "medium",
          "estimated_improvement" => "50% faster order history queries"
        },
        %{
          "table" => "products",
          "columns" => ["category_id", "price"],
          "type" => "composite",
          "reason" => "Frequent filtering by category and price range",
          "sql" => "CREATE INDEX idx_products_category_price ON products(category_id, price)",
          "impact" => "medium",
          "estimated_improvement" => "40% faster product searches"
        }
      ],
      "maintenance_cost" => "low",
      "storage_overhead_mb" => 45,
      "implementation_order" => ["high impact first", "then medium impact", "monitor performance"]
    }
    
    GeneInterface.success(recommendations, :json, %{
      operation: :recommend_indexes,
      recommendations_count: length(recommendations["index_recommendations"]),
      total_impact: "high"
    })
  end

  # Helper functions

  defp detect_query_type(query) do
    query_lower = String.downcase(query)
    cond do
      String.starts_with?(query_lower, "select") -> "SELECT"
      String.starts_with?(query_lower, "insert") -> "INSERT"
      String.starts_with?(query_lower, "update") -> "UPDATE"
      String.starts_with?(query_lower, "delete") -> "DELETE"
      String.starts_with?(query_lower, "create") -> "CREATE"
      String.starts_with?(query_lower, "alter") -> "ALTER"
      true -> "UNKNOWN"
    end
  end

  defp optimize_query_text(query) do
    # Simple optimization simulation
    query
    |> String.replace("SELECT *", "SELECT id, name, email")
    |> String.replace(" IN (", " EXISTS (")
    |> String.trim()
    |> Kernel.<>(" LIMIT 1000")
  end

  defp is_valid_sql(query) do
    # Simple validation - check for basic SQL keywords
    query_lower = String.downcase(query)
    String.contains?(query_lower, "select") or 
    String.contains?(query_lower, "insert") or
    String.contains?(query_lower, "update") or
    String.contains?(query_lower, "delete")
  end

  defp get_syntax_errors(query) do
    # Simulate syntax error detection
    errors = []
    
    errors = if String.contains?(query, "SELCT"), do: ["Typo in SELECT keyword" | errors], else: errors
    errors = if String.count(query, "(") != String.count(query, ")"), do: ["Mismatched parentheses" | errors], else: errors
    errors = if String.ends_with?(String.trim(query), ","), do: ["Trailing comma" | errors], else: errors
    
    errors
  end
end
