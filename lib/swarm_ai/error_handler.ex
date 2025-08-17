defmodule SwarmAI.ErrorHandler do
  @moduledoc """
  Comprehensive error handling and logging for SwarmAI.
  Provides consistent error formatting, recovery strategies, and monitoring integration.
  """
  
  require Logger
  alias SwarmAI.Security
  
  @type error_info :: %{
    type: atom(),
    message: String.t(),
    code: String.t(),
    status: integer(),
    context: map(),
    timestamp: DateTime.t()
  }
  
  # Error code and status mapping
  @error_mapping %{
    not_found: %{code: "RESOURCE_NOT_FOUND", status: 404},
    unauthorized: %{code: "UNAUTHORIZED", status: 401},
    forbidden: %{code: "FORBIDDEN", status: 403},
    bad_request: %{code: "BAD_REQUEST", status: 400},
    validation_failed: %{code: "VALIDATION_FAILED", status: 422},
    rate_limited: %{code: "RATE_LIMITED", status: 429},
    internal_error: %{code: "INTERNAL_ERROR", status: 500},
    database_error: %{code: "DATABASE_ERROR", status: 500},
    external_service_error: %{code: "EXTERNAL_SERVICE_ERROR", status: 503},
    timeout: %{code: "TIMEOUT", status: 408},
    conflict: %{code: "CONFLICT", status: 409},
    unprocessable_entity: %{code: "UNPROCESSABLE_ENTITY", status: 422},
    llm_error: %{code: "LLM_SERVICE_ERROR", status: 503},
    budget_exceeded: %{code: "BUDGET_EXCEEDED", status: 402},
    gene_execution_failed: %{code: "GENE_EXECUTION_FAILED", status: 500}
  }
  
  @doc """
  Handle and format errors consistently across the application.
  Enhanced with status codes, error codes, and monitoring.
  """
  def handle_error(error, context \\ %{})
  
  def handle_error(%{__exception__: true} = error, context) do
    error_info = %{
      type: :exception,
      message: Exception.message(error),
      code: "EXCEPTION",
      status: 500,
      module: error.__struct__,
      context: enrich_context(context),
      timestamp: DateTime.utc_now(),
      stacktrace: get_stacktrace()
    }
    
    log_error(error_info)
    track_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error({:error, reason}, context) when is_atom(reason) do
    mapping = Map.get(@error_mapping, reason, %{code: "UNKNOWN_ERROR", status: 500})
    
    error_info = %{
      type: :error_tuple,
      message: humanize_error_reason(reason),
      code: mapping.code,
      status: mapping.status,
      reason: reason,
      context: enrich_context(context),
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    track_error(error_info)
    audit_if_security_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error({:error, reason, details}, context) do
    mapping = Map.get(@error_mapping, reason, %{code: "UNKNOWN_ERROR", status: 500})
    
    error_info = %{
      type: :error_tuple_with_details,
      message: humanize_error_reason(reason),
      code: mapping.code,
      status: mapping.status,
      reason: reason,
      details: sanitize_details(details),
      context: enrich_context(context),
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    track_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error(error, context) when is_binary(error) do
    error_info = %{
      type: :string_error,
      message: error,
      code: "STRING_ERROR",
      status: 400,
      context: enrich_context(context),
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    track_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error(error, context) do
    error_info = %{
      type: :unknown,
      message: "Unknown error occurred",
      code: "UNKNOWN_ERROR",
      status: 500,
      raw_error: inspect(error),
      context: enrich_context(context),
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    track_error(error_info)
    format_error_response(error_info)
  end
  
  @doc """
  Wrap a function call with comprehensive error handling and recovery.
  """
  def with_error_handling(func, recovery_func \\ nil, context \\ %{}) do
    start_time = System.monotonic_time(:millisecond)
    
    try do
      result = func.()
      elapsed = System.monotonic_time(:millisecond) - start_time
      
      # Track successful execution metrics
      track_success(elapsed, context)
      
      case result do
        {:ok, _} = success -> success
        {:error, _} = error -> 
          handled = handle_error(error, context)
          if recovery_func, do: recovery_func.(handled), else: handled
        result -> {:ok, result}
      end
    rescue
      error ->
        elapsed = System.monotonic_time(:millisecond) - start_time
        context = Map.put(context, :execution_time_ms, elapsed)
        handled = handle_error(error, context)
        if recovery_func, do: recovery_func.(handled), else: handled
    catch
      kind, reason ->
        elapsed = System.monotonic_time(:millisecond) - start_time
        context = Map.put(context, :execution_time_ms, elapsed)
        error = {kind, reason}
        handled = handle_error(error, context)
        if recovery_func, do: recovery_func.(handled), else: handled
    end
  end
  
  @doc """
  Handle Ecto changeset errors.
  """
  def handle_changeset_errors(%Ecto.Changeset{} = changeset) do
    errors = Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
    
    handle_error({:error, :validation_failed, errors})
  end
  
  @doc """
  Log error with appropriate level based on severity.
  """
  def log_error(%{type: type, message: message, context: context} = error_info) do
    log_level = determine_log_level(error_info)
    
    log_message = format_log_message(error_info)
    metadata = extract_log_metadata(error_info)
    
    case log_level do
      :error -> Logger.error(log_message, metadata)
      :warning -> Logger.warning(log_message, metadata)
      :info -> Logger.info(log_message, metadata)
      :debug -> Logger.debug(log_message, metadata)
    end
  end
  
  # Private functions
  
  defp determine_log_level(%{status: status}) when status >= 500, do: :error
  defp determine_log_level(%{status: status}) when status >= 400, do: :warning
  defp determine_log_level(%{type: :exception}), do: :error
  defp determine_log_level(%{context: %{critical: true}}), do: :error
  defp determine_log_level(%{context: %{expected: true}}), do: :info
  defp determine_log_level(_), do: :warning
  
  defp format_log_message(error_info) do
    base_message = "SwarmAI Error: [#{error_info.code}] #{error_info.message}"
    
    details = 
      case Map.get(error_info, :details) do
        nil -> ""
        details -> " | Details: #{inspect(details)}"
      end
    
    context = 
      case Map.get(error_info, :context) do
        ctx when map_size(ctx) > 0 -> " | Context: #{inspect(ctx)}"
        _ -> ""
      end
    
    base_message <> details <> context
  end
  
  defp extract_log_metadata(error_info) do
    [
      error_code: error_info.code,
      error_type: error_info.type,
      status: Map.get(error_info, :status),
      request_id: get_in(error_info, [:context, :request_id]),
      user_id: get_in(error_info, [:context, :user_id]),
      module: Map.get(error_info, :module)
    ]
    |> Enum.filter(fn {_, v} -> v != nil end)
  end
  
  defp format_error_response(%{code: code, message: message, status: status, timestamp: timestamp} = error_info) do
    response = %{
      error: true,
      code: code,
      message: sanitize_message(message, status),
      status: status,
      timestamp: timestamp
    }
    
    # Add request_id if available
    response = 
      case get_in(error_info, [:context, :request_id]) do
        nil -> response
        id -> Map.put(response, :request_id, id)
      end
    
    # Add details in non-production or for client errors
    response = 
      if should_include_details?(status) and Map.has_key?(error_info, :details) do
        Map.put(response, :details, error_info.details)
      else
        response
      end
    
    {:error, response}
  end
  
  defp humanize_error_reason(reason) when is_atom(reason) do
    reason
    |> Atom.to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
  end
  defp humanize_error_reason(reason), do: inspect(reason)
  
  defp enrich_context(context) do
    Map.merge(context, %{
      node: node(),
      environment: Application.get_env(:swarm_ai, :env, :dev)
    })
  end
  
  defp sanitize_details(details) when is_map(details) do
    details
    |> Map.drop(["password", "token", "secret", "api_key", "authorization"])
    |> Enum.map(fn {k, v} -> {k, sanitize_value(v)} end)
    |> Enum.into(%{})
  end
  defp sanitize_details(details), do: details
  
  defp sanitize_value(value) when is_binary(value) do
    value
    |> String.replace(~r/Bearer [A-Za-z0-9\-._~+\/]+=*/, "Bearer [REDACTED]")
    |> String.replace(~r/[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/, "[EMAIL]")
    |> String.replace(~r/\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b/, "[CARD_NUMBER]")
  end
  defp sanitize_value(value), do: value
  
  defp sanitize_message(message, status) do
    if status >= 500 and Application.get_env(:swarm_ai, :env) == :prod do
      "An internal error occurred. Please try again later."
    else
      message
    end
  end
  
  defp should_include_details?(status) do
    status < 500 or Application.get_env(:swarm_ai, :env) != :prod
  end
  
  defp get_stacktrace do
    case Process.info(self(), :current_stacktrace) do
      {:current_stacktrace, stacktrace} -> inspect(stacktrace)
      _ -> nil
    end
  end
  
  defp track_error(error_info) do
    :telemetry.execute(
      [:swarm_ai, :error],
      %{count: 1},
      %{
        code: error_info.code,
        status: Map.get(error_info, :status),
        type: error_info.type
      }
    )
  end
  
  defp track_success(elapsed_ms, context) do
    :telemetry.execute(
      [:swarm_ai, :request, :success],
      %{duration: elapsed_ms},
      context
    )
  end
  
  defp audit_if_security_error(%{reason: reason, context: context}) 
       when reason in [:unauthorized, :forbidden, :rate_limited] do
    Security.audit_log("security_error", %{
      error_type: reason,
      user_id: Map.get(context, :user_id),
      ip: Map.get(context, :ip),
      path: Map.get(context, :path)
    })
  end
  defp audit_if_security_error(_), do: :ok
end