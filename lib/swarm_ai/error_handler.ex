defmodule SwarmAI.ErrorHandler do
  @moduledoc """
  Centralized error handling and logging for SwarmAI.
  Provides consistent error formatting and recovery strategies.
  """
  
  require Logger
  
  @doc """
  Handle and format errors consistently across the application.
  """
  def handle_error(error, context \\ %{})
  
  def handle_error(%{__exception__: true} = error, context) do
    error_info = %{
      type: :exception,
      message: Exception.message(error),
      module: error.__struct__,
      context: context,
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error({:error, reason}, context) do
    error_info = %{
      type: :error_tuple,
      message: inspect(reason),
      reason: reason,
      context: context,
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error(error, context) when is_binary(error) do
    error_info = %{
      type: :string_error,
      message: error,
      context: context,
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    format_error_response(error_info)
  end
  
  def handle_error(error, context) do
    error_info = %{
      type: :unknown,
      message: "Unknown error: #{inspect(error)}",
      raw_error: error,
      context: context,
      timestamp: DateTime.utc_now()
    }
    
    log_error(error_info)
    format_error_response(error_info)
  end
  
  @doc """
  Wrap a function call with error handling and recovery.
  """
  def with_error_handling(func, recovery_func \\ nil, context \\ %{}) do
    try do
      case func.() do
        {:ok, result} -> {:ok, result}
        {:error, reason} = error -> 
          handled = handle_error(error, context)
          if recovery_func, do: recovery_func.(handled), else: handled
        result -> {:ok, result}
      end
    rescue
      error ->
        handled = handle_error(error, context)
        if recovery_func, do: recovery_func.(handled), else: handled
    catch
      kind, reason ->
        error = {kind, reason}
        handled = handle_error(error, context)
        if recovery_func, do: recovery_func.(handled), else: handled
    end
  end
  
  @doc """
  Log error with appropriate level based on severity.
  """
  def log_error(%{type: type, message: message, context: context} = error_info) do
    log_level = determine_log_level(type, context)
    
    case log_level do
      :error -> Logger.error(format_log_message(error_info))
      :warning -> Logger.warning(format_log_message(error_info))
      :info -> Logger.info(format_log_message(error_info))
      :debug -> Logger.debug(format_log_message(error_info))
    end
  end
  
  defp determine_log_level(:exception, %{critical: true}), do: :error
  defp determine_log_level(:exception, _), do: :warning
  defp determine_log_level(:error_tuple, %{expected: true}), do: :info
  defp determine_log_level(:error_tuple, _), do: :warning
  defp determine_log_level(:string_error, _), do: :info
  defp determine_log_level(_, _), do: :debug
  
  defp format_log_message(%{message: message, context: context}) do
    context_str = if map_size(context) > 0, do: " | Context: #{inspect(context)}", else: ""
    "SwarmAI Error: #{message}#{context_str}"
  end
  
  defp format_error_response(%{type: type, message: message, timestamp: timestamp}) do
    {:error, %{
      error: message,
      type: type,
      timestamp: timestamp
    }}
  end
end