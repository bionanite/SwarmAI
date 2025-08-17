defmodule SwarmAI.Genes.TimeTracker do
  @moduledoc """
  Atomic Gene: Universal Time Tracking Operations
  
  Pure functional unit for tracking, calculating, and managing time-based operations.
  Provides atomic time tracking capabilities that agents can compose for business workflows.
  
  ## Gene Classification: ATOMIC ✓
  - Single responsibility: Time tracking and calculations
  - Cross-industry compatible: Universal time operations
  - No business logic: Pure time functionality
  - Stateless operations: No workflow orchestration
  
  ## Supported Operations:
  - `start_timer`: Begin tracking time for an activity
  - `stop_timer`: End tracking and calculate duration
  - `pause_timer`: Temporarily pause tracking
  - `resume_timer`: Resume paused tracking
  - `calculate_duration`: Calculate time between timestamps
  - `calculate_business_duration`: Calculate duration within business hours
  - `calculate_overtime`: Determine overtime hours based on rules
  - `aggregate_time_entries`: Sum and group time entries
  - `validate_time_entry`: Validate time entry data
  - `convert_time_units`: Convert between time units
  
  ## Time Format Support:
  - Unix timestamps
  - ISO 8601 datetime strings
  - Elixir DateTime/NaiveDateTime
  - Custom time formats
  
  ## Example Usage:
  ```elixir
  # Start a timer
  SwarmAI.Genes.TimeTracker.execute(%{
    operation: "start_timer",
    activity_id: "task_123",
    user_id: "user_456",
    start_time: DateTime.utc_now(),
    context: %{project: "project_abc", category: "development"}
  })
  
  # Calculate business duration
  SwarmAI.Genes.TimeTracker.execute(%{
    operation: "calculate_business_duration",
    start_time: "2024-01-15T09:00:00Z",
    end_time: "2024-01-15T17:30:00Z",
    business_hours: %{
      start: "09:00",
      end: "17:00",
      timezone: "UTC",
      exclude_weekends: true
    }
  })
  ```
  """
  
  use SwarmAI.Genes.BaseBehaviour
  
  require Logger
  
  @doc """
  Execute time tracking operations
  """
  def execute(%{operation: operation} = params) when is_binary(operation) do
    Logger.info("TimeTracker executing operation: #{operation}")
    
    try do
      result = case operation do
        "start_timer" -> execute_time_operation(operation, params)
        "stop_timer" -> execute_time_operation(operation, params)
        "pause_timer" -> execute_time_operation(operation, params)
        "resume_timer" -> execute_time_operation(operation, params)
        "calculate_duration" -> execute_time_operation(operation, params)
        "calculate_business_duration" -> execute_time_operation(operation, params)
        "calculate_overtime" -> execute_time_operation(operation, params)
        "aggregate_time_entries" -> execute_time_operation(operation, params)
        "validate_time_entry" -> execute_time_operation(operation, params)
        "convert_time_units" -> execute_time_operation(operation, params)
        _ -> {:error, "Unknown operation: #{operation}"}
      end
      
      Logger.info("TimeTracker operation #{operation} completed")
      result
    rescue
      e ->
        Logger.error("TimeTracker operation failed: #{inspect(e)}")
        {:error, "Time tracking operation failed: #{Exception.message(e)}"}
    end
  end
  
  def execute(params) do
    Logger.error("TimeTracker requires 'operation' parameter: #{inspect(params)}")
    {:error, "Missing required parameter: operation"}
  end
  
  # Private time operation implementations
  
  defp execute_time_operation("start_timer", %{activity_id: activity_id} = params) do
    with {:ok, start_time} <- parse_datetime(params[:start_time] || DateTime.utc_now()),
         {:ok, user_id} <- get_param(params, :user_id),
         {:ok, context} <- get_param(params, :context, %{}) do
      
      timer_entry = %{
        activity_id: activity_id,
        user_id: user_id,
        start_time: start_time,
        end_time: nil,
        status: "running",
        context: context,
        paused_duration: 0,
        pause_periods: [],
        created_at: DateTime.utc_now()
      }
      
      {:ok, %{
        timer_entry: timer_entry,
        message: "Timer started for activity #{activity_id}"
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("stop_timer", %{activity_id: activity_id} = params) do
    with {:ok, timer_entry} <- get_param(params, :timer_entry),
         {:ok, end_time} <- parse_datetime(params[:end_time] || DateTime.utc_now()) do
      
      # Calculate total duration
      start_time = timer_entry.start_time
      gross_duration = DateTime.diff(end_time, start_time, :second)
      net_duration = gross_duration - (timer_entry.paused_duration || 0)
      
      updated_entry = timer_entry
                      |> Map.put(:end_time, end_time)
                      |> Map.put(:status, "completed")
                      |> Map.put(:gross_duration_seconds, gross_duration)
                      |> Map.put(:net_duration_seconds, net_duration)
                      |> Map.put(:updated_at, DateTime.utc_now())
      
      {:ok, %{
        timer_entry: updated_entry,
        duration: %{
          gross_seconds: gross_duration,
          net_seconds: net_duration,
          paused_seconds: timer_entry.paused_duration || 0,
          gross_formatted: format_duration_seconds(gross_duration),
          net_formatted: format_duration_seconds(net_duration)
        },
        message: "Timer stopped for activity #{activity_id}"
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("pause_timer", %{activity_id: activity_id} = params) do
    with {:ok, timer_entry} <- get_param(params, :timer_entry),
         {:ok, pause_time} <- parse_datetime(params[:pause_time] || DateTime.utc_now()) do
      
      case timer_entry.status do
        "running" ->
          updated_entry = timer_entry
                          |> Map.put(:status, "paused")
                          |> Map.put(:pause_start, pause_time)
                          |> Map.put(:updated_at, DateTime.utc_now())
          
          {:ok, %{
            timer_entry: updated_entry,
            message: "Timer paused for activity #{activity_id}"
          }}
        
        status ->
          {:error, "Cannot pause timer in status: #{status}"}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("resume_timer", %{activity_id: activity_id} = params) do
    with {:ok, timer_entry} <- get_param(params, :timer_entry),
         {:ok, resume_time} <- parse_datetime(params[:resume_time] || DateTime.utc_now()) do
      
      case timer_entry.status do
        "paused" ->
          pause_duration = DateTime.diff(resume_time, timer_entry.pause_start, :second)
          total_paused = (timer_entry.paused_duration || 0) + pause_duration
          
          pause_period = %{
            start: timer_entry.pause_start,
            end: resume_time,
            duration_seconds: pause_duration
          }
          
          updated_entry = timer_entry
                          |> Map.put(:status, "running")
                          |> Map.put(:paused_duration, total_paused)
                          |> Map.put(:pause_periods, [pause_period | (timer_entry.pause_periods || [])])
                          |> Map.delete(:pause_start)
                          |> Map.put(:updated_at, DateTime.utc_now())
          
          {:ok, %{
            timer_entry: updated_entry,
            pause_duration_seconds: pause_duration,
            total_paused_seconds: total_paused,
            message: "Timer resumed for activity #{activity_id}"
          }}
        
        status ->
          {:error, "Cannot resume timer in status: #{status}"}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("calculate_duration", %{start_time: start_time, end_time: end_time} = _params) do
    with {:ok, start_dt} <- parse_datetime(start_time),
         {:ok, end_dt} <- parse_datetime(end_time) do
      
      duration_seconds = DateTime.diff(end_dt, start_dt, :second)
      
      {:ok, %{
        start_time: start_dt,
        end_time: end_dt,
        duration_seconds: duration_seconds,
        duration_formatted: format_duration_seconds(duration_seconds),
        duration_breakdown: break_down_duration(duration_seconds)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("calculate_business_duration", %{start_time: start_time, end_time: end_time, business_hours: business_hours} = _params) do
    with {:ok, start_dt} <- parse_datetime(start_time),
         {:ok, end_dt} <- parse_datetime(end_time),
         {:ok, bh} <- validate_business_hours(business_hours) do
      
      business_seconds = calculate_business_time_seconds(start_dt, end_dt, bh)
      total_seconds = DateTime.diff(end_dt, start_dt, :second)
      non_business_seconds = total_seconds - business_seconds
      
      {:ok, %{
        start_time: start_dt,
        end_time: end_dt,
        total_duration_seconds: total_seconds,
        business_duration_seconds: business_seconds,
        non_business_duration_seconds: non_business_seconds,
        business_hours_config: bh,
        business_duration_formatted: format_duration_seconds(business_seconds),
        efficiency_percentage: if(total_seconds > 0, do: Float.round(business_seconds / total_seconds * 100, 2), else: 0)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("calculate_overtime", %{time_entries: time_entries, overtime_rules: rules} = _params) do
    with {:ok, entries} <- validate_time_entries(time_entries),
         {:ok, validated_rules} <- validate_overtime_rules(rules) do
      
      # Group entries by day for daily overtime calculation
      daily_totals = entries
                     |> Enum.group_by(fn entry ->
                       entry.start_time |> DateTime.to_date()
                     end)
                     |> Enum.map(fn {date, day_entries} ->
                       daily_seconds = Enum.reduce(day_entries, 0, fn entry, acc ->
                         acc + (entry.net_duration_seconds || 0)
                       end)
                       
                       {date, daily_seconds}
                     end)
                     |> Map.new()
      
      # Calculate overtime for each day
      overtime_results = Enum.map(daily_totals, fn {date, daily_seconds} ->
        regular_limit = validated_rules.daily_hours_limit * 3600  # Convert to seconds
        overtime_seconds = max(0, daily_seconds - regular_limit)
        regular_seconds = min(daily_seconds, regular_limit)
        
        %{
          date: date,
          total_seconds: daily_seconds,
          regular_seconds: regular_seconds,
          overtime_seconds: overtime_seconds,
          overtime_rate: validated_rules.overtime_rate,
          total_formatted: format_duration_seconds(daily_seconds),
          regular_formatted: format_duration_seconds(regular_seconds),
          overtime_formatted: format_duration_seconds(overtime_seconds)
        }
      end)
      
      # Calculate totals
      total_regular = Enum.sum(Enum.map(overtime_results, & &1.regular_seconds))
      total_overtime = Enum.sum(Enum.map(overtime_results, & &1.overtime_seconds))
      
      {:ok, %{
        daily_breakdown: overtime_results,
        summary: %{
          total_regular_seconds: total_regular,
          total_overtime_seconds: total_overtime,
          total_regular_formatted: format_duration_seconds(total_regular),
          total_overtime_formatted: format_duration_seconds(total_overtime),
          overtime_rate: validated_rules.overtime_rate
        },
        overtime_rules: validated_rules
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("aggregate_time_entries", %{time_entries: time_entries} = params) do
    with {:ok, entries} <- validate_time_entries(time_entries),
         {:ok, group_by} <- get_param(params, :group_by, []) do
      
      # Group entries based on specified fields
      grouped_entries = case group_by do
        [] -> %{"all" => entries}
        fields -> group_entries_by_fields(entries, fields)
      end
      
      # Calculate aggregations for each group
      aggregated_results = Enum.map(grouped_entries, fn {group_key, group_entries} ->
        total_seconds = Enum.reduce(group_entries, 0, fn entry, acc ->
          acc + (entry.net_duration_seconds || 0)
        end)
        
        entry_count = length(group_entries)
        average_seconds = if entry_count > 0, do: div(total_seconds, entry_count), else: 0
        
        %{
          group: group_key,
          entry_count: entry_count,
          total_seconds: total_seconds,
          average_seconds: average_seconds,
          total_formatted: format_duration_seconds(total_seconds),
          average_formatted: format_duration_seconds(average_seconds),
          entries: group_entries
        }
      end)
      
      # Calculate grand totals
      grand_total_seconds = Enum.sum(Enum.map(aggregated_results, & &1.total_seconds))
      grand_entry_count = Enum.sum(Enum.map(aggregated_results, & &1.entry_count))
      
      {:ok, %{
        groups: aggregated_results,
        summary: %{
          total_groups: length(aggregated_results),
          total_entries: grand_entry_count,
          grand_total_seconds: grand_total_seconds,
          grand_total_formatted: format_duration_seconds(grand_total_seconds),
          group_by_fields: group_by
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_time_operation("validate_time_entry", %{time_entry: time_entry} = _params) do
    validation_results = []
    
    # Check required fields
    validation_results = check_required_field(validation_results, time_entry, :activity_id, "Activity ID is required")
    validation_results = check_required_field(validation_results, time_entry, :start_time, "Start time is required")
    
    # Validate time fields
    validation_results = case parse_datetime(time_entry[:start_time]) do
      {:ok, _} -> validation_results
      {:error, _} -> [%{field: :start_time, error: "Invalid start time format"} | validation_results]
    end
    
    validation_results = if time_entry[:end_time] do
      case parse_datetime(time_entry[:end_time]) do
        {:ok, end_dt} ->
          case parse_datetime(time_entry[:start_time]) do
            {:ok, start_dt} ->
              if DateTime.compare(end_dt, start_dt) == :gt do
                validation_results
              else
                [%{field: :end_time, error: "End time must be after start time"} | validation_results]
              end
            _ -> validation_results
          end
        {:error, _} -> [%{field: :end_time, error: "Invalid end time format"} | validation_results]
      end
    else
      validation_results
    end
    
    # Check duration consistency
    validation_results = if time_entry[:net_duration_seconds] && is_number(time_entry[:net_duration_seconds]) do
      if time_entry[:net_duration_seconds] >= 0 do
        validation_results
      else
        [%{field: :net_duration_seconds, error: "Duration cannot be negative"} | validation_results]
      end
    else
      validation_results
    end
    
    is_valid = length(validation_results) == 0
    
    {:ok, %{
      is_valid: is_valid,
      errors: validation_results,
      time_entry: time_entry
    }}
  end
  
  defp execute_time_operation("convert_time_units", %{value: value, from_unit: from_unit, to_unit: to_unit} = _params) do
    with {:ok, from_seconds} <- convert_to_seconds(value, from_unit),
         {:ok, result_value} <- convert_from_seconds(from_seconds, to_unit) do
      
      {:ok, %{
        original_value: value,
        from_unit: from_unit,
        to_unit: to_unit,
        converted_value: result_value,
        intermediate_seconds: from_seconds
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Validation and parsing helpers
  
  defp parse_datetime(%DateTime{} = dt), do: {:ok, dt}
  defp parse_datetime(%NaiveDateTime{} = ndt) do
    {:ok, DateTime.from_naive!(ndt, "Etc/UTC")}
  end
  defp parse_datetime(timestamp) when is_integer(timestamp) do
    {:ok, DateTime.from_unix!(timestamp)}
  end
  defp parse_datetime(datetime_string) when is_binary(datetime_string) do
    case DateTime.from_iso8601(datetime_string) do
      {:ok, dt, _} -> {:ok, dt}
      {:error, _} ->
        case NaiveDateTime.from_iso8601(datetime_string) do
          {:ok, ndt} -> {:ok, DateTime.from_naive!(ndt, "Etc/UTC")}
          {:error, reason} -> {:error, "Invalid datetime format: #{inspect(reason)}"}
        end
    end
  end
  defp parse_datetime(_), do: {:error, "Unsupported datetime format"}
  
  defp validate_business_hours(business_hours) when is_map(business_hours) do
    required_fields = [:start, :end]
    
    case Enum.find(required_fields, fn field -> not Map.has_key?(business_hours, field) end) do
      nil ->
        validated = business_hours
                    |> Map.put_new(:timezone, "UTC")
                    |> Map.put_new(:exclude_weekends, true)
                    |> Map.put_new(:exclude_holidays, [])
        
        {:ok, validated}
      missing_field ->
        {:error, "Missing required business hours field: #{missing_field}"}
    end
  end
  
  defp validate_business_hours(_), do: {:error, "Business hours must be a map"}
  
  defp validate_time_entries(entries) when is_list(entries) do
    validated_entries = Enum.map(entries, fn entry ->
      entry
      |> Map.put_new(:net_duration_seconds, 0)
      |> Map.put_new(:context, %{})
    end)
    
    {:ok, validated_entries}
  end
  
  defp validate_time_entries(_), do: {:error, "Time entries must be a list"}
  
  defp validate_overtime_rules(rules) when is_map(rules) do
    validated = rules
                |> Map.put_new(:daily_hours_limit, 8)
                |> Map.put_new(:overtime_rate, 1.5)
                |> Map.put_new(:weekly_hours_limit, 40)
    
    {:ok, validated}
  end
  
  defp validate_overtime_rules(_), do: {:error, "Overtime rules must be a map"}
  
  defp get_param(params, key, default \\ nil) do
    value = Map.get(params, key) || Map.get(params, to_string(key)) || default
    if value == nil and default == nil do
      {:error, "Missing required parameter: #{key}"}
    else
      {:ok, value}
    end
  end
  
  defp check_required_field(validation_results, entry, field, error_message) do
    if Map.has_key?(entry, field) and entry[field] != nil do
      validation_results
    else
      [%{field: field, error: error_message} | validation_results]
    end
  end
  
  # Time calculation helpers
  
  defp calculate_business_time_seconds(start_dt, end_dt, business_hours) do
    # This is a simplified implementation
    # In a real system, you'd need more complex logic for holidays, timezones, etc.
    
    start_time_of_day = Time.new!(start_dt.hour, start_dt.minute, start_dt.second)
    end_time_of_day = Time.new!(end_dt.hour, end_dt.minute, end_dt.second)
    
    business_start = Time.from_iso8601!(business_hours.start <> ":00")
    business_end = Time.from_iso8601!(business_hours.end <> ":00")
    
    # Simple same-day calculation (would need multi-day logic for real use)
    cond do
      Date.compare(DateTime.to_date(start_dt), DateTime.to_date(end_dt)) != :eq ->
        # Multi-day calculation - simplified to just return total seconds for now
        DateTime.diff(end_dt, start_dt, :second)
      
      business_hours.exclude_weekends and Date.day_of_week(DateTime.to_date(start_dt)) in [6, 7] ->
        0  # Weekend, no business time
      
      true ->
        # Same day calculation
        effective_start = max_time(start_time_of_day, business_start)
        effective_end = min_time(end_time_of_day, business_end)
        
        if Time.compare(effective_start, effective_end) == :lt do
          Time.diff(effective_end, effective_start, :second)
        else
          0
        end
    end
  end
  
  defp max_time(time1, time2) do
    if Time.compare(time1, time2) == :gt, do: time1, else: time2
  end
  
  defp min_time(time1, time2) do
    if Time.compare(time1, time2) == :lt, do: time1, else: time2
  end
  
  defp group_entries_by_fields(entries, fields) do
    Enum.group_by(entries, fn entry ->
      group_values = Enum.map(fields, fn field ->
        get_nested_value(entry, field)
      end)
      
      Enum.join(group_values, "|")
    end)
  end
  
  defp get_nested_value(map, field) when is_map(map) do
    case String.contains?(to_string(field), ".") do
      true ->
        fields = String.split(to_string(field), ".")
        get_nested_field_value(map, fields)
      false ->
        Map.get(map, field) || Map.get(map, to_string(field)) || 
        Map.get(map, String.to_atom(to_string(field)))
    end
  end
  
  defp get_nested_value(_, _), do: nil
  
  defp get_nested_field_value(map, [field]) do
    get_nested_value(map, field)
  end
  
  defp get_nested_field_value(map, [field | rest]) when is_map(map) do
    case get_nested_value(map, field) do
      nil -> nil
      nested_map -> get_nested_field_value(nested_map, rest)
    end
  end
  
  defp get_nested_field_value(_, _), do: nil
  
  # Time formatting and conversion helpers
  
  defp format_duration_seconds(seconds) when is_integer(seconds) and seconds >= 0 do
    hours = div(seconds, 3600)
    minutes = div(rem(seconds, 3600), 60)
    remaining_seconds = rem(seconds, 60)
    
    cond do
      hours > 0 -> "#{hours}h #{minutes}m #{remaining_seconds}s"
      minutes > 0 -> "#{minutes}m #{remaining_seconds}s"
      true -> "#{remaining_seconds}s"
    end
  end
  
  defp format_duration_seconds(_), do: "0s"
  
  defp break_down_duration(seconds) when is_integer(seconds) and seconds >= 0 do
    days = div(seconds, 86400)
    hours = div(rem(seconds, 86400), 3600)
    minutes = div(rem(seconds, 3600), 60)
    remaining_seconds = rem(seconds, 60)
    
    %{
      days: days,
      hours: hours,
      minutes: minutes,
      seconds: remaining_seconds,
      total_seconds: seconds
    }
  end
  
  defp break_down_duration(_), do: %{days: 0, hours: 0, minutes: 0, seconds: 0, total_seconds: 0}
  
  # Time unit conversion helpers
  
  defp convert_to_seconds(value, "seconds"), do: {:ok, value}
  defp convert_to_seconds(value, "minutes"), do: {:ok, value * 60}
  defp convert_to_seconds(value, "hours"), do: {:ok, value * 3600}
  defp convert_to_seconds(value, "days"), do: {:ok, value * 86400}
  defp convert_to_seconds(value, "weeks"), do: {:ok, value * 604800}
  defp convert_to_seconds(_, unit), do: {:error, "Unsupported time unit: #{unit}"}
  
  defp convert_from_seconds(seconds, "seconds"), do: {:ok, seconds}
  defp convert_from_seconds(seconds, "minutes"), do: {:ok, seconds / 60}
  defp convert_from_seconds(seconds, "hours"), do: {:ok, seconds / 3600}
  defp convert_from_seconds(seconds, "days"), do: {:ok, seconds / 86400}
  defp convert_from_seconds(seconds, "weeks"), do: {:ok, seconds / 604800}
  defp convert_from_seconds(_, unit), do: {:error, "Unsupported time unit: #{unit}"}
end