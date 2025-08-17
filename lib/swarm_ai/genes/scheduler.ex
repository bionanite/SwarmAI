defmodule SwarmAI.Genes.Scheduler do
  @moduledoc """
  Scheduler gene for task scheduling and time-based operations.
  
  Capabilities:
  - Schedule one-time tasks
  - Schedule recurring tasks
  - Cron-like scheduling
  - Task cancellation
  - Task status monitoring
  """

  @doc """
  Schedule a one-time task to run after a delay.
  
  ## Examples
  
      iex> Scheduler.schedule_once("send_reminder", 5000, %{user_id: 123})
      {:ok, "task_abc123"}
      
      iex> Scheduler.schedule_once("cleanup", {:minutes, 30}, %{})
      {:ok, "task_def456"}
  """
  def schedule_once(task_name, delay, params \\ %{}) when is_binary(task_name) and is_map(params) do
    try do
      delay_ms = normalize_delay(delay)
      task_id = generate_task_id()
      
      # Schedule the task using Process.send_after
      timer_ref = Process.send_after(self(), {:execute_task, task_id, task_name, params}, delay_ms)
      
      # Store task info
      task_info = %{
        id: task_id,
        name: task_name,
        type: :once,
        delay: delay_ms,
        params: params,
        timer_ref: timer_ref,
        status: :scheduled,
        created_at: NaiveDateTime.utc_now()
      }
      
      store_task(task_id, task_info)
      {:ok, task_id}
    rescue
      e -> {:error, "Failed to schedule task: #{Exception.message(e)}"}
    end
  end

  @doc """
  Schedule a recurring task.
  
  ## Examples
  
      iex> Scheduler.schedule_recurring("health_check", {:minutes, 5}, %{endpoint: "/health"})
      {:ok, "task_recurring_123"}
      
      iex> Scheduler.schedule_recurring("backup", {:hours, 24}, %{type: "full"})
      {:ok, "task_recurring_456"}
  """
  def schedule_recurring(task_name, interval, params \\ %{}) when is_binary(task_name) and is_map(params) do
    try do
      interval_ms = normalize_delay(interval)
      task_id = generate_task_id("recurring")
      
      # Start the recurring task
      pid = spawn_link(fn -> recurring_task_loop(task_id, task_name, interval_ms, params) end)
      
      # Store task info
      task_info = %{
        id: task_id,
        name: task_name,
        type: :recurring,
        interval: interval_ms,
        params: params,
        pid: pid,
        status: :running,
        created_at: NaiveDateTime.utc_now(),
        last_run: nil,
        run_count: 0
      }
      
      store_task(task_id, task_info)
      {:ok, task_id}
    rescue
      e -> {:error, "Failed to schedule recurring task: #{Exception.message(e)}"}
    end
  end

  @doc """
  Schedule a task using cron-like syntax (simplified).
  
  ## Examples
  
      iex> Scheduler.schedule_cron("daily_report", "0 9 * * *", %{report_type: "daily"})
      {:ok, "task_cron_123"}
  """
  def schedule_cron(task_name, cron_expression, params \\ %{}) when is_binary(task_name) and is_binary(cron_expression) and is_map(params) do
    try do
      case parse_cron_expression(cron_expression) do
        {:ok, schedule} ->
          task_id = generate_task_id("cron")
          
          # Calculate next run time
          next_run = calculate_next_run(schedule)
          delay_ms = NaiveDateTime.diff(next_run, NaiveDateTime.utc_now(), :millisecond)
          
          if delay_ms > 0 do
            # Schedule the first run
            timer_ref = Process.send_after(self(), {:execute_cron_task, task_id, task_name, params, schedule}, delay_ms)
            
            task_info = %{
              id: task_id,
              name: task_name,
              type: :cron,
              cron_expression: cron_expression,
              schedule: schedule,
              params: params,
              timer_ref: timer_ref,
              status: :scheduled,
              created_at: NaiveDateTime.utc_now(),
              next_run: next_run
            }
            
            store_task(task_id, task_info)
            {:ok, task_id}
          else
            {:error, "Invalid cron schedule - next run time is in the past"}
          end
        
        {:error, reason} -> {:error, reason}
      end
    rescue
      e -> {:error, "Failed to schedule cron task: #{Exception.message(e)}"}
    end
  end

  @doc """
  Cancel a scheduled task.
  
  ## Examples
  
      iex> Scheduler.cancel_task("task_abc123")
      {:ok, "Task cancelled"}
  """
  def cancel_task(task_id) when is_binary(task_id) do
    try do
      case get_task(task_id) do
        {:ok, task_info} ->
          case task_info.type do
            :once ->
              Process.cancel_timer(task_info.timer_ref)
            :recurring ->
              Process.exit(task_info.pid, :cancelled)
            :cron ->
              Process.cancel_timer(task_info.timer_ref)
          end
          
          update_task_status(task_id, :cancelled)
          {:ok, "Task cancelled"}
        
        {:error, _} -> {:error, "Task not found"}
      end
    rescue
      e -> {:error, "Failed to cancel task: #{Exception.message(e)}"}
    end
  end

  @doc """
  Get information about a scheduled task.
  
  ## Examples
  
      iex> Scheduler.get_task_info("task_abc123")
      {:ok, %{id: "task_abc123", name: "send_reminder", status: :scheduled, ...}}
  """
  def get_task_info(task_id) when is_binary(task_id) do
    get_task(task_id)
  end

  @doc """
  List all scheduled tasks.
  
  ## Examples
  
      iex> Scheduler.list_tasks()
      {:ok, [%{id: "task_1", name: "backup", status: :running}, ...]}
      
      iex> Scheduler.list_tasks(%{status: :scheduled})
      {:ok, [%{id: "task_2", name: "reminder", status: :scheduled}]}
  """
  def list_tasks(filter \\ %{}) do
    try do
      tasks = get_all_tasks()
      |> filter_tasks(filter)
      
      {:ok, tasks}
    rescue
      e -> {:error, "Failed to list tasks: #{Exception.message(e)}"}
    end
  end

  # Private helper functions

  defp normalize_delay(delay) when is_integer(delay), do: delay
  defp normalize_delay({:seconds, n}), do: n * 1000
  defp normalize_delay({:minutes, n}), do: n * 60 * 1000
  defp normalize_delay({:hours, n}), do: n * 60 * 60 * 1000
  defp normalize_delay({:days, n}), do: n * 24 * 60 * 60 * 1000
  defp normalize_delay(_), do: {:error, "Invalid delay format"}

  defp generate_task_id(prefix \\ "task") do
    "#{prefix}_#{:crypto.strong_rand_bytes(8) |> Base.encode16(case: :lower)}"
  end

  defp store_task(task_id, task_info) do
    ensure_task_table_exists()
    :ets.insert(:scheduler_tasks, {task_id, task_info})
  end

  defp get_task(task_id) do
    ensure_task_table_exists()
    case :ets.lookup(:scheduler_tasks, task_id) do
      [{^task_id, task_info}] -> {:ok, task_info}
      [] -> {:error, "Task not found"}
    end
  end

  defp update_task_status(task_id, status) do
    case get_task(task_id) do
      {:ok, task_info} ->
        updated_task = Map.put(task_info, :status, status)
        store_task(task_id, updated_task)
      _ -> :ok
    end
  end

  defp get_all_tasks do
    ensure_task_table_exists()
    :ets.tab2list(:scheduler_tasks)
    |> Enum.map(fn {_id, task_info} -> task_info end)
  end

  defp filter_tasks(tasks, %{status: status}) do
    Enum.filter(tasks, fn task -> task.status == status end)
  end
  defp filter_tasks(tasks, %{type: type}) do
    Enum.filter(tasks, fn task -> task.type == type end)
  end
  defp filter_tasks(tasks, _), do: tasks

  defp ensure_task_table_exists do
    case :ets.whereis(:scheduler_tasks) do
      :undefined -> :ets.new(:scheduler_tasks, [:set, :public, :named_table])
      _ -> :ok
    end
  end

  defp recurring_task_loop(task_id, task_name, interval_ms, params) do
    # Execute the task
    execute_task_function(task_name, params)
    
    # Update task info
    case get_task(task_id) do
      {:ok, task_info} ->
        updated_task = task_info
        |> Map.put(:last_run, NaiveDateTime.utc_now())
        |> Map.put(:run_count, task_info.run_count + 1)
        store_task(task_id, updated_task)
      _ -> :ok
    end
    
    # Wait for next interval
    :timer.sleep(interval_ms)
    
    # Continue loop
    recurring_task_loop(task_id, task_name, interval_ms, params)
  end

  defp parse_cron_expression(cron) do
    # Simplified cron parser - supports basic patterns
    # Format: "minute hour day month weekday"
    case String.split(cron, " ") do
      [minute, hour, day, month, weekday] ->
        {:ok, %{
          minute: parse_cron_field(minute, 0, 59),
          hour: parse_cron_field(hour, 0, 23),
          day: parse_cron_field(day, 1, 31),
          month: parse_cron_field(month, 1, 12),
          weekday: parse_cron_field(weekday, 0, 6)
        }}
      _ -> {:error, "Invalid cron expression format"}
    end
  end

  defp parse_cron_field("*", _min, _max), do: :any
  defp parse_cron_field(value, min, max) do
    case Integer.parse(value) do
      {num, ""} when num >= min and num <= max -> num
      _ -> :invalid
    end
  end

  defp calculate_next_run(schedule) do
    # Simplified - just add 1 day for now
    # In a real implementation, this would calculate based on cron schedule
    NaiveDateTime.utc_now() |> NaiveDateTime.add(24 * 60 * 60, :second)
  end

  defp execute_task_function(task_name, params) do
    # In a real implementation, this would dispatch to actual task functions
    require Logger
    Logger.info("Executing scheduled task: #{task_name} with params: #{inspect(params)}")
  end
end
