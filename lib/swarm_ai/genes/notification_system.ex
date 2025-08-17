defmodule SwarmAI.Genes.NotificationSystem do
  @moduledoc """
  NotificationSystem gene for sending alerts, messages, and notifications.
  
  Capabilities:
  - Send email notifications
  - Log-based notifications
  - Webhook notifications
  - In-memory notification queue
  - Notification templates and formatting
  """

  @doc """
  Send a notification using the specified channel.
  
  ## Examples
  
      iex> NotificationSystem.send_notification(:email, %{
      ...>   to: "user@example.com",
      ...>   subject: "Alert",
      ...>   message: "System alert occurred"
      ...> })
      {:ok, "Notification sent via email"}
      
      iex> NotificationSystem.send_notification(:log, %{
      ...>   level: :warning,
      ...>   message: "Process completed with warnings"
      ...> })
      {:ok, "Notification logged"}
  """
  def send_notification(channel, params) when is_atom(channel) and is_map(params) do
    try do
      case channel do
        :email -> send_email_notification(params)
        :log -> send_log_notification(params)
        :webhook -> send_webhook_notification(params)
        :console -> send_console_notification(params)
        :queue -> add_to_notification_queue(params)
        _ -> {:error, "Unsupported notification channel: #{channel}"}
      end
    rescue
      e -> {:error, "Notification failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Send multiple notifications to different channels.
  
  ## Examples
  
      iex> NotificationSystem.broadcast_notification([
      ...>   {:log, %{level: :info, message: "Task completed"}},
      ...>   {:console, %{message: "Task completed successfully"}}
      ...> ])
      {:ok, ["Notification logged", "Console notification sent"]}
  """
  def broadcast_notification(channels_and_params) when is_list(channels_and_params) do
    try do
      results = Enum.map(channels_and_params, fn {channel, params} ->
        case send_notification(channel, params) do
          {:ok, result} -> result
          {:error, error} -> "Failed: #{error}"
        end
      end)
      
      {:ok, results}
    rescue
      e -> {:error, "Broadcast notification failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Create a formatted notification message from template.
  
  ## Examples
  
      iex> NotificationSystem.format_message(:alert, %{
      ...>   system: "SwarmAI",
      ...>   error: "Database connection failed",
      ...>   timestamp: "2023-01-01 12:00:00"
      ...> })
      {:ok, "🚨 ALERT: SwarmAI system error at 2023-01-01 12:00:00\\nError: Database connection failed"}
  """
  def format_message(template, variables) when is_atom(template) and is_map(variables) do
    try do
      message = case template do
        :alert -> format_alert_message(variables)
        :success -> format_success_message(variables)
        :warning -> format_warning_message(variables)
        :info -> format_info_message(variables)
        :error -> format_error_message(variables)
        _ -> format_generic_message(variables)
      end
      
      {:ok, message}
    rescue
      e -> {:error, "Message formatting failed: #{Exception.message(e)}"}
    end
  end

  @doc """
  Get notifications from the in-memory queue.
  
  ## Examples
  
      iex> NotificationSystem.get_notifications(%{limit: 10, level: :warning})
      {:ok, [%{message: "Warning message", timestamp: ~N[2023-01-01 12:00:00]}]}
  """
  def get_notifications(options \\ %{}) do
    try do
      notifications = get_notification_queue()
      |> filter_notifications(options)
      |> limit_notifications(options)
      
      {:ok, notifications}
    rescue
      e -> {:error, "Failed to get notifications: #{Exception.message(e)}"}
    end
  end

  @doc """
  Clear notifications from the queue.
  
  ## Examples
  
      iex> NotificationSystem.clear_notifications()
      {:ok, "Notifications cleared"}
      
      iex> NotificationSystem.clear_notifications(%{level: :info})
      {:ok, "Info notifications cleared"}
  """
  def clear_notifications(filter \\ %{}) do
    try do
      case filter do
        %{} when map_size(filter) == 0 ->
          clear_notification_queue()
          {:ok, "All notifications cleared"}
        _ ->
          remove_filtered_notifications(filter)
          {:ok, "Filtered notifications cleared"}
      end
    rescue
      e -> {:error, "Failed to clear notifications: #{Exception.message(e)}"}
    end
  end

  # Private helper functions

  defp send_email_notification(%{to: to, subject: subject, message: message}) do
    # In a real implementation, this would integrate with an email service
    # For now, we'll log the email notification
    require Logger
    Logger.info("EMAIL NOTIFICATION - To: #{to}, Subject: #{subject}, Message: #{message}")
    {:ok, "Email notification sent (logged)"}
  end
  defp send_email_notification(_), do: {:error, "Email notification requires to, subject, and message"}

  defp send_log_notification(%{level: level, message: message}) do
    require Logger
    case level do
      :debug -> Logger.debug(message)
      :info -> Logger.info(message)
      :warning -> Logger.warning(message)
      :error -> Logger.error(message)
      _ -> Logger.info(message)
    end
    {:ok, "Notification logged"}
  end
  defp send_log_notification(%{message: message}) do
    require Logger
    Logger.info(message)
    {:ok, "Notification logged"}
  end
  defp send_log_notification(_), do: {:error, "Log notification requires message"}

  defp send_webhook_notification(%{url: url, payload: payload}) do
    # In a real implementation, this would make an HTTP POST request
    require Logger
    Logger.info("WEBHOOK NOTIFICATION - URL: #{url}, Payload: #{inspect(payload)}")
    {:ok, "Webhook notification sent (logged)"}
  end
  defp send_webhook_notification(_), do: {:error, "Webhook notification requires url and payload"}

  defp send_console_notification(%{message: message}) do
    IO.puts("🔔 NOTIFICATION: #{message}")
    {:ok, "Console notification sent"}
  end
  defp send_console_notification(_), do: {:error, "Console notification requires message"}

  defp add_to_notification_queue(params) do
    notification = Map.merge(params, %{
      timestamp: NaiveDateTime.utc_now(),
      id: :crypto.strong_rand_bytes(8) |> Base.encode16()
    })
    
    # Store in ETS table (in-memory queue)
    :ets.insert(:notification_queue, {notification.id, notification})
    {:ok, "Notification added to queue"}
  end

  defp format_alert_message(%{system: system, error: error, timestamp: timestamp}) do
    "🚨 ALERT: #{system} system error at #{timestamp}\nError: #{error}"
  end
  defp format_alert_message(%{message: message}), do: "🚨 ALERT: #{message}"

  defp format_success_message(%{message: message}), do: "✅ SUCCESS: #{message}"
  defp format_warning_message(%{message: message}), do: "⚠️  WARNING: #{message}"
  defp format_info_message(%{message: message}), do: "ℹ️  INFO: #{message}"
  defp format_error_message(%{message: message}), do: "❌ ERROR: #{message}"
  defp format_generic_message(%{message: message}), do: message

  defp get_notification_queue do
    case :ets.whereis(:notification_queue) do
      :undefined ->
        :ets.new(:notification_queue, [:set, :public, :named_table])
        []
      _ ->
        :ets.tab2list(:notification_queue)
        |> Enum.map(fn {_id, notification} -> notification end)
        |> Enum.sort_by(& &1.timestamp, {:desc, NaiveDateTime})
    end
  end

  defp clear_notification_queue do
    case :ets.whereis(:notification_queue) do
      :undefined -> :ok
      _ -> :ets.delete_all_objects(:notification_queue)
    end
  end

  defp filter_notifications(notifications, %{level: level}) do
    Enum.filter(notifications, fn notification ->
      Map.get(notification, :level) == level
    end)
  end
  defp filter_notifications(notifications, _), do: notifications

  defp limit_notifications(notifications, %{limit: limit}) when is_integer(limit) do
    Enum.take(notifications, limit)
  end
  defp limit_notifications(notifications, _), do: notifications

  defp remove_filtered_notifications(filter) do
    notifications = get_notification_queue()
    to_remove = filter_notifications(notifications, filter)
    
    Enum.each(to_remove, fn notification ->
      :ets.delete(:notification_queue, notification.id)
    end)
  end
end
