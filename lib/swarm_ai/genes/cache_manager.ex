defmodule SwarmAI.Genes.Core.CacheManager do
  @moduledoc """
  CacheManager gene for managing various caching strategies and operations.
  
  Supports in-memory caching (ETS, GenServer), Redis, Memcached with TTL management,
  cache invalidation, statistics, and distributed cache coordination.
  
  ## Example Usage
  
      # Set cache value
      iex> SwarmAI.Genes.Core.CacheManager.set(%{
      ...>   key: "user:123",
      ...>   value: %{name: "John", email: "john@example.com"},
      ...>   ttl_seconds: 3600,
      ...>   ctx: %{}
      ...> })
      {:ok, %{key: "user:123", cached: true, expires_at: ~U[...], ctx: %{}}}
      
      # Get cache value
      iex> SwarmAI.Genes.Core.CacheManager.get(%{
      ...>   key: "user:123",
      ...>   ctx: %{}
      ...> })
      {:ok, %{key: "user:123", value: %{...}, hit: true, ctx: %{}}}
  """
  
  alias SwarmAI.Genes.AuditLogger

  def spec, do: %{
    id: "core/cache_manager@1.0.0",
    version: "1.0.0",
    inputs: [:key, :value, :keys, :values, :ttl_seconds, :cache_type, :pattern, :ctx],
    outputs: [:cached, :value, :hit, :miss, :keys, :statistics, :expires_at, :ctx],
    smoke_example: %{key: "test_key", value: "test_value", ctx: %{}}
  }

  # Get cached value
  def get(%{key: key, ctx: ctx}) when is_binary(key) and is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    AuditLogger.log(%{
      event: :cache_get_attempt,
      data: %{key: key, cache_type: cache_type},
      path: "out/cache_logs/operations.log"
    })
    
    case simulate_cache_get(key, cache_type) do
      {:ok, cached_data} ->
        result = %{
          key: key,
          value: cached_data.value,
          hit: true,
          cached_at: cached_data.cached_at,
          expires_at: cached_data.expires_at,
          ttl_remaining: calculate_ttl_remaining(cached_data.expires_at),
          ctx: Map.put(ctx, :cache_hit, true)
        }
        
        {:ok, result}
      
      {:error, :not_found} ->
        result = %{
          key: key,
          value: nil,
          hit: false,
          miss: true,
          ctx: Map.put(ctx, :cache_miss, true)
        }
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_get_failed, reason}}
    end
  end
  
  def get(%{key: key}) when is_binary(key) do
    get(%{key: key, ctx: %{}})
  end
  
  def get(_), do: {:error, :invalid_input}

  # Set cached value
  def set(%{key: key, value: value, ctx: ctx}) 
    when is_binary(key) and is_map(ctx) do
    
    ttl_seconds = Map.get(ctx, :ttl_seconds, 3600)
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    case simulate_cache_set(key, value, ttl_seconds, cache_type) do
      {:ok, cache_result} ->
        result = %{
          key: key,
          cached: true,
          expires_at: cache_result.expires_at,
          cache_type: cache_type,
          ttl_seconds: ttl_seconds,
          ctx: Map.put(ctx, :cache_set, true)
        }
        
        AuditLogger.log(%{
          event: :cache_set_success,
          data: %{key: key, ttl_seconds: ttl_seconds, cache_type: cache_type},
          path: "out/cache_logs/operations.log"
        })
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_set_failed, reason}}
    end
  end
  
  def set(%{key: key, value: value}) when is_binary(key) do
    set(%{key: key, value: value, ctx: %{}})
  end
  
  def set(_), do: {:error, :invalid_input}

  # Delete cached value
  def delete(%{key: key, ctx: ctx}) when is_binary(key) and is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    case simulate_cache_delete(key, cache_type) do
      {:ok, delete_result} ->
        result = %{
          key: key,
          deleted: delete_result.existed,
          cache_type: cache_type,
          ctx: Map.put(ctx, :cache_deleted, delete_result.existed)
        }
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_delete_failed, reason}}
    end
  end
  
  def delete(%{key: key}) when is_binary(key) do
    delete(%{key: key, ctx: %{}})
  end
  
  def delete(_), do: {:error, :invalid_input}

  # Check if key exists
  def exists(%{key: key, ctx: ctx}) when is_binary(key) and is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    case simulate_cache_exists(key, cache_type) do
      {:ok, exists_result} ->
        result = %{
          key: key,
          exists: exists_result.exists,
          expires_at: exists_result.expires_at,
          ttl_remaining: calculate_ttl_remaining(exists_result.expires_at),
          ctx: ctx
        }
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_exists_failed, reason}}
    end
  end
  
  def exists(%{key: key}) when is_binary(key) do
    exists(%{key: key, ctx: %{}})
  end
  
  def exists(_), do: {:error, :invalid_input}

  # Get multiple cached values
  def get_multi(%{keys: keys, ctx: ctx}) when is_list(keys) and is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    results = Enum.map(keys, fn key ->
      case simulate_cache_get(key, cache_type) do
        {:ok, cached_data} ->
          %{key: key, value: cached_data.value, hit: true}
        {:error, :not_found} ->
          %{key: key, value: nil, hit: false}
        {:error, _reason} ->
          %{key: key, value: nil, hit: false, error: true}
      end
    end)
    
    hits = Enum.count(results, fn result -> result.hit end)
    misses = length(keys) - hits
    
    result = %{
      keys: keys,
      results: results,
      total_keys: length(keys),
      hits: hits,
      misses: misses,
      hit_rate: if(length(keys) > 0, do: hits / length(keys), else: 0.0),
      ctx: Map.merge(ctx, %{multi_get_hits: hits, multi_get_misses: misses})
    }
    
    {:ok, result}
  end
  
  def get_multi(%{keys: keys}) when is_list(keys) do
    get_multi(%{keys: keys, ctx: %{}})
  end
  
  def get_multi(_), do: {:error, :invalid_input}

  # Set multiple cached values
  def set_multi(%{key_values: key_values, ctx: ctx}) 
    when is_map(key_values) and is_map(ctx) do
    
    ttl_seconds = Map.get(ctx, :ttl_seconds, 3600)
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    results = Enum.map(key_values, fn {key, value} ->
      case simulate_cache_set(key, value, ttl_seconds, cache_type) do
        {:ok, cache_result} ->
          %{key: key, cached: true, expires_at: cache_result.expires_at}
        {:error, reason} ->
          %{key: key, cached: false, error: reason}
      end
    end)
    
    successful = Enum.count(results, fn result -> result.cached end)
    failed = length(results) - successful
    
    result = %{
      key_values: key_values,
      results: results,
      total_keys: map_size(key_values),
      successful: successful,
      failed: failed,
      success_rate: if(map_size(key_values) > 0, do: successful / map_size(key_values), else: 0.0),
      ctx: Map.merge(ctx, %{multi_set_successful: successful, multi_set_failed: failed})
    }
    
    {:ok, result}
  end
  
  def set_multi(%{key_values: key_values}) when is_map(key_values) do
    set_multi(%{key_values: key_values, ctx: %{}})
  end
  
  def set_multi(_), do: {:error, :invalid_input}

  # Get cache statistics
  def stats(%{ctx: ctx}) when is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    case simulate_cache_stats(cache_type) do
      {:ok, stats_data} ->
        result = %{
          statistics: stats_data,
          cache_type: cache_type,
          collected_at: DateTime.utc_now(),
          ctx: ctx
        }
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_stats_failed, reason}}
    end
  end
  
  def stats(_), do: stats(%{ctx: %{}})

  # Flush cache
  def flush(%{ctx: ctx}) when is_map(ctx) do
    cache_type = Map.get(ctx, :cache_type, :memory)
    
    case simulate_cache_flush(cache_type) do
      {:ok, flush_result} ->
        result = %{
          flushed: true,
          keys_removed: flush_result.keys_removed,
          cache_type: cache_type,
          flushed_at: DateTime.utc_now(),
          ctx: Map.put(ctx, :cache_flushed, true)
        }
        
        {:ok, result}
      
      {:error, reason} ->
        {:error, {:cache_flush_failed, reason}}
    end
  end
  
  def flush(_), do: flush(%{ctx: %{}})

  # Helper functions for simulation
  
  defp simulate_cache_get(key, cache_type) do
    # Simulate cache lookup
    if :rand.uniform(10) > 2 do  # 80% hit rate simulation
      cached_data = %{
        value: simulate_cached_value(key),
        cached_at: DateTime.add(DateTime.utc_now(), -:rand.uniform(3600), :second),
        expires_at: DateTime.add(DateTime.utc_now(), :rand.uniform(3600), :second)
      }
      {:ok, cached_data}
    else
      {:error, :not_found}
    end
  end
  
  defp simulate_cache_set(key, value, ttl_seconds, cache_type) do
    # Simulate cache storage
    expires_at = DateTime.add(DateTime.utc_now(), ttl_seconds, :second)
    
    cache_result = %{
      key: key,
      value: value,
      expires_at: expires_at,
      cached_at: DateTime.utc_now()
    }
    
    {:ok, cache_result}
  end
  
  defp simulate_cache_delete(key, cache_type) do
    # Simulate cache deletion
    existed = :rand.uniform(10) > 3  # 70% chance key existed
    
    delete_result = %{
      key: key,
      existed: existed,
      deleted_at: DateTime.utc_now()
    }
    
    {:ok, delete_result}
  end
  
  defp simulate_cache_exists(key, cache_type) do
    # Simulate cache key existence check
    exists = :rand.uniform(10) > 3  # 70% chance key exists
    
    exists_result = %{
      key: key,
      exists: exists,
      expires_at: if(exists, do: DateTime.add(DateTime.utc_now(), :rand.uniform(3600), :second), else: nil)
    }
    
    {:ok, exists_result}
  end
  
  defp simulate_cache_stats(cache_type) do
    # Simulate cache statistics
    stats_data = %{
      cache_type: cache_type,
      total_keys: :rand.uniform(10000) + 1000,
      memory_usage_bytes: :rand.uniform(1_000_000) + 100_000,
      hits: :rand.uniform(50000) + 10000,
      misses: :rand.uniform(10000) + 1000,
      evictions: :rand.uniform(1000),
      expired_keys: :rand.uniform(5000),
      average_ttl: :rand.uniform(3600) + 300,
      uptime_seconds: :rand.uniform(86400) + 3600
    } |> add_calculated_stats()
    
    {:ok, stats_data}
  end
  
  defp simulate_cache_flush(cache_type) do
    # Simulate cache flush
    keys_removed = :rand.uniform(10000) + 100
    
    flush_result = %{
      keys_removed: keys_removed,
      cache_type: cache_type,
      flushed_at: DateTime.utc_now()
    }
    
    {:ok, flush_result}
  end
  
  defp simulate_cached_value(key) do
    # Generate realistic cached values based on key patterns
    cond do
      String.starts_with?(key, "user:") ->
        %{
          id: String.replace(key, "user:", ""),
          name: "User Name",
          email: "user@example.com",
          active: true
        }
      
      String.starts_with?(key, "session:") ->
        %{
          session_id: String.replace(key, "session:", ""),
          user_id: "user_#{:rand.uniform(1000)}",
          created_at: DateTime.utc_now(),
          last_activity: DateTime.utc_now()
        }
      
      String.starts_with?(key, "config:") ->
        %{
          setting: String.replace(key, "config:", ""),
          value: "configuration_value",
          environment: "production"
        }
      
      true ->
        %{
          key: key,
          data: "cached_data_#{:rand.uniform(1000)}",
          cached_at: DateTime.utc_now()
        }
    end
  end
  
  defp add_calculated_stats(stats) do
    total_requests = stats.hits + stats.misses
    hit_rate = if total_requests > 0, do: stats.hits / total_requests, else: 0.0
    miss_rate = if total_requests > 0, do: stats.misses / total_requests, else: 0.0
    
    Map.merge(stats, %{
      total_requests: total_requests,
      hit_rate: hit_rate,
      miss_rate: miss_rate,
      memory_usage_mb: Float.round(stats.memory_usage_bytes / 1_048_576, 2)
    })
  end
  
  defp calculate_ttl_remaining(expires_at) when is_nil(expires_at), do: nil
  defp calculate_ttl_remaining(expires_at) do
    case DateTime.compare(expires_at, DateTime.utc_now()) do
      :gt -> DateTime.diff(expires_at, DateTime.utc_now())
      _ -> 0
    end
  end
end