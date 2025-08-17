defmodule SwarmAI.Genes.Core.CommunicationSender do
  @moduledoc """
  Atomic Communication Sender Gene for universal message delivery across all channels.
  Handles email, SMS, push notifications, webhooks, and other communication methods.
  
  This is a pure sending engine - no business logic, templates stored elsewhere.
  Used by notification agents, marketing agents, and alert systems across industries.
  
  ## Version History
  - v3.0.0: UGDI compliance, multi-channel support, delivery tracking
  
  ## Features
  - Multi-channel message sending (email, SMS, push, webhook, etc.)
  - Template-based message generation with variable substitution
  - Delivery status tracking and confirmation
  - Retry logic and failure handling
  - Rate limiting and throttling
  - Batch message processing
  - Message formatting and encoding
  - Recipient validation and formatting
  
  ## Example Usage
  
      # Send email message
      iex> SwarmAI.Genes.Core.CommunicationSender.send_message(%{
      ...>   channel: "email",
      ...>   recipient: "patient@example.com",
      ...>   message: %{
      ...>     subject: "Appointment Reminder",
      ...>     body: "Your appointment is tomorrow at 2:00 PM",
      ...>     from: "clinic@example.com"
      ...>   },
      ...>   delivery_options: %{priority: "normal", track_delivery: true},
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   message_id: "msg_12345",
      ...>   delivery_status: "sent",
      ...>   channel_used: "email",
      ...>   delivery_timestamp: ~U[2024-03-15 10:30:00Z],
      ...>   ctx: %{}
      ...> }}
      
      # Send batch SMS messages
      iex> SwarmAI.Genes.Core.CommunicationSender.send_batch(%{
      ...>   channel: "sms",
      ...>   recipients: ["+1-555-0123", "+1-555-0456"],
      ...>   message: %{body: "Class cancelled today due to weather"},
      ...>   batch_options: %{throttle_delay: 100},
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   batch_id: "batch_789",
      ...>   total_sent: 2,
      ...>   successful: 2,
      ...>   failed: 0,
      ...>   delivery_results: [...],
      ...>   ctx: %{}
      ...> }}
  """
  
  use SwarmAI.GeneInterface
  
  @impl true
  def spec do
    %{
      id: "core/communication_sender@3.0.0",
      version: "3.0.0", 
      name: "Communication Sender",
      description: "Atomic multi-channel message delivery for universal communication",
      inputs: [
        :operation,         # send_message, send_batch, validate_recipient, etc.
        :channel,          # email, sms, push, webhook, slack, teams, etc.
        :recipient,        # Single recipient (email, phone, user_id, etc.)
        :recipients,       # Multiple recipients for batch operations
        :message,          # Message content (subject, body, attachments, etc.)
        :template_data,    # Variables for template substitution
        :delivery_options, # Priority, tracking, retry settings
        :batch_options,    # Throttling, chunking for batch sends
        :ctx              # Execution context
      ],
      outputs: [
        :message_id,        # Unique identifier for sent message
        :batch_id,          # Unique identifier for batch operation
        :delivery_status,   # sent, delivered, failed, pending, etc.
        :delivery_timestamp, # When message was sent
        :delivery_results,  # Detailed results for batch operations
        :channel_used,      # Actual channel used for delivery
        :recipient_validation, # Recipient validation results
        :retry_info,        # Retry attempts and next retry time
        :error_details,     # Error information if delivery failed
        :ctx               # Updated context
      ],
      supported_channels: [
        :email,            # Standard email delivery
        :sms,             # SMS text messaging
        :push_notification, # Mobile push notifications
        :webhook,         # HTTP webhook calls
        :slack,           # Slack messages
        :teams,           # Microsoft Teams messages
        :discord,         # Discord messages
        :telegram,        # Telegram messages
        :whatsapp,        # WhatsApp messages (business API)
        :voice_call,      # Automated voice calls
        :fax,             # Fax transmission
        :postal_mail      # Physical mail (via postal services)
      ]
    }
  end
  
  @impl true
  def process(%{operation: operation, ctx: ctx} = params) when is_map(params) and is_map(ctx) do
    case UGDIValidator.validate_input(params, spec()) do
      {:ok, validated_params} ->
        execute_communication_operation(operation, validated_params)
      {:error, errors} ->
        {:error, %{errors: errors, ctx: ctx}}
    end
  end
  
  # Main communication operations
  
  defp execute_communication_operation("send_message", %{channel: channel, recipient: recipient, message: message, ctx: ctx} = params) do
    try do
      # Step 1: Validate recipient for the channel
      case validate_recipient_for_channel(recipient, channel) do
        {:ok, validated_recipient} ->
          # Step 2: Process message content and apply any templates
          processed_message = process_message_content(message, Map.get(params, :template_data, %{}))
          
          # Step 3: Format message for specific channel
          formatted_message = format_message_for_channel(processed_message, channel)
          
          # Step 4: Apply delivery options
          delivery_options = Map.get(params, :delivery_options, %{})
          
          # Step 5: Send message via channel
          delivery_result = send_via_channel(channel, validated_recipient, formatted_message, delivery_options)
          
          case delivery_result do
            {:ok, send_result} ->
              {:ok, %{
                message_id: send_result.message_id,
                delivery_status: send_result.status,
                channel_used: channel,
                recipient_used: validated_recipient,
                delivery_timestamp: DateTime.utc_now(),
                delivery_details: send_result.details,
                retry_info: Map.get(send_result, :retry_info),
                ctx: ctx
              }}
            
            {:error, send_error} ->
              {:error, %{
                error: "Message delivery failed",
                channel: channel,
                recipient: recipient,
                details: send_error,
                retry_scheduled: should_retry(send_error, delivery_options),
                ctx: ctx
              }}
          end
        
        {:error, validation_error} ->
          {:error, %{
            error: "Recipient validation failed",
            channel: channel,
            recipient: recipient,
            validation_details: validation_error,
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Communication operation failed",
          details: Exception.message(error),
          operation: "send_message",
          ctx: ctx
        }}
    end
  end
  
  defp execute_communication_operation("send_batch", %{channel: channel, recipients: recipients, message: message, ctx: ctx} = params) do
    try do
      batch_id = generate_batch_id()
      batch_options = Map.get(params, :batch_options, %{})
      
      # Process message once for all recipients
      processed_message = process_message_content(message, Map.get(params, :template_data, %{}))
      formatted_message = format_message_for_channel(processed_message, channel)
      
      # Validate all recipients first
      validation_results = Enum.map(recipients, fn recipient ->
        case validate_recipient_for_channel(recipient, channel) do
          {:ok, validated} -> {:ok, validated}
          {:error, error} -> {:error, recipient, error}
        end
      end)
      
      valid_recipients = validation_results
                        |> Enum.filter(&match?({:ok, _}, &1))
                        |> Enum.map(fn {:ok, recipient} -> recipient end)
      
      invalid_recipients = validation_results
                          |> Enum.filter(&match?({:error, _, _}, &1))
      
      # Send to valid recipients with throttling
      throttle_delay = Map.get(batch_options, :throttle_delay, 0)
      delivery_results = []
      
      send_results = Enum.with_index(valid_recipients)
                    |> Enum.map(fn {recipient, index} ->
                      # Apply throttling
                      if index > 0 and throttle_delay > 0 do
                        Process.sleep(throttle_delay)
                      end
                      
                      case send_via_channel(channel, recipient, formatted_message, %{batch_id: batch_id}) do
                        {:ok, result} -> 
                          {:success, recipient, result}
                        {:error, error} -> 
                          {:failed, recipient, error}
                      end
                    end)
      
      # Compile results
      successful_sends = Enum.filter(send_results, &match?({:success, _, _}, &1))
      failed_sends = Enum.filter(send_results, &match?({:failed, _, _}, &1))
      
      {:ok, %{
        batch_id: batch_id,
        channel_used: channel,
        total_recipients: length(recipients),
        valid_recipients: length(valid_recipients),
        invalid_recipients: length(invalid_recipients),
        successful: length(successful_sends),
        failed: length(failed_sends),
        delivery_results: compile_batch_results(send_results, invalid_recipients),
        batch_timestamp: DateTime.utc_now(),
        throttle_applied: throttle_delay > 0,
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Batch communication failed",
          details: Exception.message(error),
          operation: "send_batch",
          ctx: ctx
        }}
    end
  end
  
  defp execute_communication_operation("validate_recipient", %{channel: channel, recipient: recipient, ctx: ctx}) do
    try do
      case validate_recipient_for_channel(recipient, channel) do
        {:ok, validated_recipient} ->
          {:ok, %{
            recipient: recipient,
            channel: channel,
            valid: true,
            validated_format: validated_recipient,
            validation_details: get_validation_details(recipient, channel),
            ctx: ctx
          }}
        
        {:error, validation_error} ->
          {:ok, %{
            recipient: recipient,
            channel: channel,
            valid: false,
            validation_error: validation_error,
            suggestions: get_validation_suggestions(recipient, channel),
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Recipient validation failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_communication_operation("get_delivery_status", %{message_id: message_id, ctx: ctx}) do
    try do
      # Simulate status check (would integrate with actual delivery service)
      status_result = check_delivery_status(message_id)
      
      {:ok, %{
        message_id: message_id,
        current_status: status_result.status,
        delivery_attempts: status_result.attempts,
        last_attempt: status_result.last_attempt,
        next_retry: status_result.next_retry,
        final_status: status_result.final_status,
        delivery_timeline: status_result.timeline,
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Status check failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_communication_operation(operation, %{ctx: ctx}) do
    {:error, %{error: "Unknown communication operation", operation: operation, ctx: ctx}}
  end
  
  # Channel-specific validation functions
  
  defp validate_recipient_for_channel(recipient, "email") do
    email_regex = ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/
    
    if Regex.match?(email_regex, recipient) do
      {:ok, String.downcase(String.trim(recipient))}
    else
      {:error, %{reason: "invalid_email_format", provided: recipient}}
    end
  end
  
  defp validate_recipient_for_channel(recipient, "sms") do
    # Remove formatting and validate phone number
    clean_phone = String.replace(recipient, ~r/[^\d+]/, "")
    
    cond do
      String.length(clean_phone) >= 10 and String.length(clean_phone) <= 15 ->
        {:ok, format_phone_number(clean_phone)}
      true ->
        {:error, %{reason: "invalid_phone_format", provided: recipient}}
    end
  end
  
  defp validate_recipient_for_channel(recipient, "webhook") do
    uri = URI.parse(recipient)
    
    if uri.scheme in ["http", "https"] and uri.host do
      {:ok, recipient}
    else
      {:error, %{reason: "invalid_webhook_url", provided: recipient}}
    end
  end
  
  defp validate_recipient_for_channel(recipient, "slack") do
    # Validate Slack user ID or channel format
    cond do
      String.starts_with?(recipient, "@") -> {:ok, recipient}  # User mention
      String.starts_with?(recipient, "#") -> {:ok, recipient}  # Channel
      String.match?(recipient, ~r/^[UW][A-Z0-9]+$/) -> {:ok, recipient}  # User ID
      String.match?(recipient, ~r/^[C][A-Z0-9]+$/) -> {:ok, recipient}  # Channel ID
      true -> {:error, %{reason: "invalid_slack_recipient", provided: recipient}}
    end
  end
  
  defp validate_recipient_for_channel(recipient, channel) do
    # Generic validation for other channels
    if String.length(String.trim(recipient)) > 0 do
      {:ok, String.trim(recipient)}
    else
      {:error, %{reason: "empty_recipient", channel: channel}}
    end
  end
  
  # Message processing functions
  
  defp process_message_content(message, template_data) do
    processed_message = message
    
    # Apply template variable substitution if template_data provided
    if map_size(template_data) > 0 do
      processed_message = apply_template_substitution(message, template_data)
    end
    
    processed_message
  end
  
  defp apply_template_substitution(message, template_data) do
    # Simple template variable replacement {{variable}}
    Enum.reduce(template_data, message, fn {key, value}, acc_message ->
      variable_pattern = "{{#{key}}}"
      
      acc_message = case acc_message do
        %{subject: subject} = msg when is_binary(subject) ->
          %{msg | subject: String.replace(subject, variable_pattern, to_string(value))}
        msg -> msg
      end
      
      case acc_message do
        %{body: body} = msg when is_binary(body) ->
          %{msg | body: String.replace(body, variable_pattern, to_string(value))}
        msg -> msg
      end
    end)
  end
  
  defp format_message_for_channel(message, "email") do
    %{
      to: "", # Will be filled by recipient
      subject: Map.get(message, :subject, ""),
      body: Map.get(message, :body, ""),
      from: Map.get(message, :from, "noreply@system.com"),
      reply_to: Map.get(message, :reply_to),
      attachments: Map.get(message, :attachments, []),
      html: Map.get(message, :html, false)
    }
  end
  
  defp format_message_for_channel(message, "sms") do
    # SMS has length limitations
    body = Map.get(message, :body, "")
    truncated_body = if String.length(body) > 160 do
      String.slice(body, 0, 157) <> "..."
    else
      body
    end
    
    %{
      to: "", # Will be filled by recipient
      body: truncated_body,
      from: Map.get(message, :from)
    }
  end
  
  defp format_message_for_channel(message, "webhook") do
    %{
      url: "", # Will be filled by recipient
      method: Map.get(message, :method, "POST"),
      headers: Map.get(message, :headers, %{"Content-Type" => "application/json"}),
      body: Map.get(message, :body, %{}),
      timeout: Map.get(message, :timeout, 30)
    }
  end
  
  defp format_message_for_channel(message, "slack") do
    %{
      channel: "", # Will be filled by recipient
      text: Map.get(message, :body, ""),
      attachments: Map.get(message, :attachments, []),
      blocks: Map.get(message, :blocks, []),
      username: Map.get(message, :username),
      icon_emoji: Map.get(message, :icon_emoji)
    }
  end
  
  defp format_message_for_channel(message, _channel) do
    # Generic format for other channels
    %{
      recipient: "",
      content: Map.get(message, :body, ""),
      metadata: Map.drop(message, [:body])
    }
  end
  
  # Channel delivery simulation functions
  
  defp send_via_channel("email", recipient, formatted_message, delivery_options) do
    message_id = generate_message_id("email")
    
    # Simulate email sending
    success_rate = 0.95  # 95% success rate simulation
    
    if :rand.uniform() <= success_rate do
      {:ok, %{
        message_id: message_id,
        status: "sent",
        details: %{
          recipient: recipient,
          subject: formatted_message.subject,
          delivery_service: "email_provider",
          estimated_delivery: DateTime.add(DateTime.utc_now(), 30, :second)
        }
      }}
    else
      {:error, %{
        reason: "delivery_failed",
        error_code: "SMTP_ERROR",
        details: "Simulated delivery failure"
      }}
    end
  end
  
  defp send_via_channel("sms", recipient, formatted_message, delivery_options) do
    message_id = generate_message_id("sms")
    
    # Simulate SMS sending
    success_rate = 0.92  # 92% success rate simulation
    
    if :rand.uniform() <= success_rate do
      {:ok, %{
        message_id: message_id,
        status: "sent",
        details: %{
          recipient: recipient,
          message_length: String.length(formatted_message.body),
          delivery_service: "sms_provider",
          estimated_delivery: DateTime.add(DateTime.utc_now(), 10, :second)
        }
      }}
    else
      {:error, %{
        reason: "delivery_failed",
        error_code: "INVALID_NUMBER",
        details: "Simulated SMS delivery failure"
      }}
    end
  end
  
  defp send_via_channel("webhook", recipient, formatted_message, delivery_options) do
    message_id = generate_message_id("webhook")
    
    # Simulate webhook call
    success_rate = 0.90  # 90% success rate simulation
    
    if :rand.uniform() <= success_rate do
      {:ok, %{
        message_id: message_id,
        status: "delivered",
        details: %{
          url: recipient,
          method: formatted_message.method,
          response_code: 200,
          response_time_ms: :rand.uniform(500) + 50
        }
      }}
    else
      {:error, %{
        reason: "webhook_failed",
        error_code: "HTTP_ERROR",
        details: "Simulated webhook failure"
      }}
    end
  end
  
  defp send_via_channel(channel, recipient, formatted_message, delivery_options) do
    message_id = generate_message_id(channel)
    
    # Generic simulation for other channels
    success_rate = 0.88
    
    if :rand.uniform() <= success_rate do
      {:ok, %{
        message_id: message_id,
        status: "sent",
        details: %{
          channel: channel,
          recipient: recipient,
          delivery_service: "generic_provider"
        }
      }}
    else
      {:error, %{
        reason: "delivery_failed",
        error_code: "PROVIDER_ERROR",
        details: "Simulated delivery failure for #{channel}"
      }}
    end
  end
  
  # Helper functions
  
  defp generate_message_id(channel) do
    prefix = case channel do
      "email" -> "email"
      "sms" -> "sms"
      "webhook" -> "hook"
      "slack" -> "slack"
      _ -> "msg"
    end
    
    "#{prefix}_#{:crypto.strong_rand_bytes(8) |> Base.encode16(case: :lower)}"
  end
  
  defp generate_batch_id do
    "batch_#{:crypto.strong_rand_bytes(6) |> Base.encode16(case: :lower)}"
  end
  
  defp format_phone_number(clean_phone) do
    # Simple US phone number formatting
    if String.starts_with?(clean_phone, "1") and String.length(clean_phone) == 11 do
      "+#{clean_phone}"
    else
      "+1#{clean_phone}"
    end
  end
  
  defp should_retry(error, delivery_options) do
    retry_enabled = Map.get(delivery_options, :retry_on_failure, true)
    max_retries = Map.get(delivery_options, :max_retries, 3)
    
    retry_enabled and Map.get(error, :retryable, true)
  end
  
  defp compile_batch_results(send_results, invalid_recipients) do
    successful = Enum.filter(send_results, &match?({:success, _, _}, &1))
    failed = Enum.filter(send_results, &match?({:failed, _, _}, &1))
    
    success_results = Enum.map(successful, fn {:success, recipient, result} ->
      %{
        recipient: recipient,
        status: "sent",
        message_id: result.message_id,
        details: result.details
      }
    end)
    
    failed_results = Enum.map(failed, fn {:failed, recipient, error} ->
      %{
        recipient: recipient,
        status: "failed",
        error: error.reason,
        details: error.details
      }
    end)
    
    invalid_results = Enum.map(invalid_recipients, fn {:error, recipient, error} ->
      %{
        recipient: recipient,
        status: "invalid",
        error: error.reason,
        details: error
      }
    end)
    
    %{
      successful: success_results,
      failed: failed_results,
      invalid: invalid_results
    }
  end
  
  defp get_validation_details(recipient, channel) do
    %{
      format_checked: true,
      length_valid: String.length(recipient) > 0,
      channel_specific_rules: "Applied #{channel} validation rules"
    }
  end
  
  defp get_validation_suggestions(recipient, "email") do
    ["Check for missing @ symbol", "Verify domain has extension", "Remove extra spaces"]
  end
  
  defp get_validation_suggestions(recipient, "sms") do
    ["Include country code", "Remove special characters", "Verify number length"]
  end
  
  defp get_validation_suggestions(_recipient, _channel) do
    ["Check format requirements", "Verify recipient exists", "Remove invalid characters"]
  end
  
  defp check_delivery_status(message_id) do
    # Simulate delivery status check
    statuses = ["delivered", "pending", "failed", "bounced"]
    status = Enum.random(statuses)
    
    %{
      status: status,
      attempts: :rand.uniform(3),
      last_attempt: DateTime.add(DateTime.utc_now(), -:rand.uniform(3600), :second),
      next_retry: if(status == "pending", do: DateTime.add(DateTime.utc_now(), 300, :second)),
      final_status: status in ["delivered", "failed", "bounced"],
      timeline: [
        %{timestamp: DateTime.utc_now(), event: "status_checked"}
      ]
    }
  end
end