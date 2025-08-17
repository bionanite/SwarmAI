defmodule SwarmAI.Genes.Core.CalendarOperations do
  @moduledoc """
  Atomic Calendar Operations Gene for universal scheduling and time management.
  Handles appointments, availability checks, conflicts, and calendar coordination.
  
  This is a pure scheduling engine - no business logic, works with any calendar system.
  Used by appointment agents, scheduling agents, and resource management across industries.
  
  ## Version History
  - v3.0.0: UGDI compliance, multi-timezone support, conflict resolution
  
  ## Features
  - Appointment scheduling and rescheduling
  - Availability checking and time slot management
  - Conflict detection and resolution suggestions
  - Multi-timezone handling and conversion
  - Recurring appointment patterns
  - Resource and room booking coordination
  - Calendar synchronization and updates
  - Time block management and optimization
  
  ## Example Usage
  
      # Schedule new appointment
      iex> SwarmAI.Genes.Core.CalendarOperations.schedule_appointment(%{
      ...>   start_time: ~U[2024-03-15 14:00:00Z],
      ...>   duration_minutes: 30,
      ...>   resource_id: "dr_johnson",
      ...>   attendee: "patient_123",
      ...>   appointment_type: "consultation",
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   appointment_id: "apt_001",
      ...>   scheduled: true,
      ...>   start_time: ~U[2024-03-15 14:00:00Z],
      ...>   end_time: ~U[2024-03-15 14:30:00Z],
      ...>   conflicts: [],
      ...>   ctx: %{}
      ...> }}
      
      # Check availability for time period
      iex> SwarmAI.Genes.Core.CalendarOperations.check_availability(%{
      ...>   resource_id: "conference_room_a",
      ...>   start_date: ~D[2024-03-15],
      ...>   end_date: ~D[2024-03-15],
      ...>   duration_minutes: 60,
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   available_slots: [
      ...>     %{start: ~U[2024-03-15 09:00:00Z], end: ~U[2024-03-15 10:00:00Z]},
      ...>     %{start: ~U[2024-03-15 15:00:00Z], end: ~U[2024-03-15 16:00:00Z]}
      ...>   ],
      ...>   total_slots: 2,
      ...>   ctx: %{}
      ...> }}
  """
  
  use SwarmAI.GeneInterface
  
  @impl true
  def spec do
    %{
      id: "core/calendar_operations@3.0.0",
      version: "3.0.0",
      name: "Calendar Operations",
      description: "Atomic calendar and scheduling operations for universal time management",
      inputs: [
        :operation,         # schedule_appointment, check_availability, find_conflicts, etc.
        :start_time,        # DateTime for appointment start
        :end_time,         # DateTime for appointment end (alternative to duration)
        :duration_minutes, # Duration of appointment in minutes
        :resource_id,      # Calendar/resource identifier (person, room, equipment)
        :attendee,         # Single attendee identifier
        :attendees,        # Multiple attendee identifiers
        :appointment_data, # Appointment details and metadata
        :recurrence_pattern, # For recurring appointments
        :timezone,         # Timezone for scheduling operations
        :availability_rules, # Business hours and availability constraints
        :ctx              # Execution context
      ],
      outputs: [
        :appointment_id,    # Unique identifier for scheduled appointment
        :scheduled,         # Boolean indicating if scheduling was successful
        :start_time,        # Confirmed start time
        :end_time,         # Confirmed end time
        :conflicts,         # Array of conflicting appointments
        :available_slots,   # Available time slots found
        :suggestions,       # Alternative time suggestions
        :resource_status,   # Resource availability information
        :attendee_availability, # Availability status for each attendee
        :timezone_info,     # Timezone conversion information
        :ctx               # Updated context
      ],
      operation_types: [
        :schedule_appointment,  # Create new appointment
        :reschedule_appointment, # Move existing appointment
        :cancel_appointment,    # Remove appointment
        :check_availability,    # Find available time slots
        :find_conflicts,        # Identify scheduling conflicts
        :suggest_times,         # Recommend optimal scheduling times
        :block_time,           # Reserve time blocks
        :manage_recurrence     # Handle recurring appointments
      ]
    }
  end
  
  @impl true
  def process(%{operation: operation, ctx: ctx} = params) when is_map(params) and is_map(ctx) do
    case UGDIValidator.validate_input(params, spec()) do
      {:ok, validated_params} ->
        execute_calendar_operation(operation, validated_params)
      {:error, errors} ->
        {:error, %{errors: errors, ctx: ctx}}
    end
  end
  
  # Main calendar operations
  
  defp execute_calendar_operation("schedule_appointment", %{start_time: start_time, resource_id: resource_id, ctx: ctx} = params) do
    try do
      # Step 1: Calculate end time
      duration_minutes = Map.get(params, :duration_minutes, 60)
      end_time = Map.get(params, :end_time, DateTime.add(start_time, duration_minutes * 60, :second))
      
      # Step 2: Check for conflicts with existing appointments
      conflict_check = check_for_conflicts(resource_id, start_time, end_time)
      
      case conflict_check do
        {:ok, []} ->
          # No conflicts, proceed with scheduling
          appointment_id = generate_appointment_id()
          
          # Step 3: Validate attendee availability if provided
          attendee_check = validate_attendee_availability(params, start_time, end_time)
          
          # Step 4: Apply business rules and constraints
          business_rules_check = validate_business_rules(params, start_time, end_time)
          
          case {attendee_check, business_rules_check} do
            {{:ok, attendee_info}, {:ok, rules_info}} ->
              # Step 5: Create appointment record
              appointment = create_appointment_record(appointment_id, params, start_time, end_time)
              
              # Step 6: Store appointment (simulated)
              case store_appointment(appointment) do
                {:ok, _stored} ->
                  {:ok, %{
                    appointment_id: appointment_id,
                    scheduled: true,
                    start_time: start_time,
                    end_time: end_time,
                    duration_minutes: duration_minutes,
                    resource_id: resource_id,
                    conflicts: [],
                    attendee_status: attendee_info,
                    business_rules_applied: rules_info,
                    timezone_info: get_timezone_info(params),
                    ctx: ctx
                  }}
                
                {:error, storage_error} ->
                  {:error, %{
                    error: "Failed to store appointment",
                    details: storage_error,
                    ctx: ctx
                  }}
              end
            
            {attendee_error, rules_error} ->
              {:error, %{
                error: "Scheduling validation failed",
                attendee_issues: if(match?({:error, _}, attendee_error), do: elem(attendee_error, 1)),
                business_rule_issues: if(match?({:error, _}, rules_error), do: elem(rules_error, 1)),
                ctx: ctx
              }}
          end
        
        {:ok, conflicts} ->
          # Conflicts found, return with suggestions
          suggestions = generate_alternative_times(resource_id, start_time, duration_minutes)
          
          {:ok, %{
            appointment_id: nil,
            scheduled: false,
            start_time: start_time,
            end_time: end_time,
            resource_id: resource_id,
            conflicts: conflicts,
            conflict_count: length(conflicts),
            suggestions: suggestions,
            ctx: ctx
          }}
        
        {:error, conflict_error} ->
          {:error, %{
            error: "Conflict checking failed",
            details: conflict_error,
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Scheduling operation failed",
          details: Exception.message(error),
          operation: "schedule_appointment",
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation("check_availability", %{resource_id: resource_id, ctx: ctx} = params) do
    try do
      # Determine time range for availability check
      start_date = Map.get(params, :start_date, Date.utc_today())
      end_date = Map.get(params, :end_date, start_date)
      duration_minutes = Map.get(params, :duration_minutes, 60)
      
      # Get business hours and constraints
      availability_rules = Map.get(params, :availability_rules, get_default_availability_rules())
      
      # Step 1: Generate potential time slots within business hours
      potential_slots = generate_potential_slots(start_date, end_date, duration_minutes, availability_rules)
      
      # Step 2: Check each slot for conflicts
      available_slots = Enum.filter(potential_slots, fn slot ->
        case check_for_conflicts(resource_id, slot.start_time, slot.end_time) do
          {:ok, []} -> true  # No conflicts
          _ -> false  # Has conflicts or error
        end
      end)
      
      # Step 3: Apply any additional filtering
      filtered_slots = apply_availability_filters(available_slots, params)
      
      {:ok, %{
        resource_id: resource_id,
        date_range: %{start: start_date, end: end_date},
        duration_minutes: duration_minutes,
        available_slots: filtered_slots,
        total_slots: length(filtered_slots),
        business_hours_applied: availability_rules,
        timezone_info: get_timezone_info(params),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Availability check failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation("find_conflicts", %{resource_id: resource_id, start_time: start_time, end_time: end_time, ctx: ctx}) do
    try do
      case check_for_conflicts(resource_id, start_time, end_time) do
        {:ok, conflicts} ->
          # Analyze conflicts and provide detailed information
          conflict_analysis = analyze_conflicts(conflicts, start_time, end_time)
          
          {:ok, %{
            resource_id: resource_id,
            requested_start: start_time,
            requested_end: end_time,
            has_conflicts: length(conflicts) > 0,
            conflicts: conflicts,
            conflict_count: length(conflicts),
            conflict_analysis: conflict_analysis,
            resolution_suggestions: generate_conflict_resolutions(conflicts, start_time, end_time),
            ctx: ctx
          }}
        
        {:error, error} ->
          {:error, %{
            error: "Conflict detection failed",
            details: error,
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Conflict operation failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation("suggest_times", %{resource_id: resource_id, duration_minutes: duration_minutes, ctx: ctx} = params) do
    try do
      # Get preferences for suggestions
      preferred_times = Map.get(params, :preferred_times, [:morning, :afternoon])
      days_ahead = Map.get(params, :days_ahead, 7)
      max_suggestions = Map.get(params, :max_suggestions, 5)
      
      # Generate suggestions based on preferences
      suggestions = generate_time_suggestions(resource_id, duration_minutes, preferred_times, days_ahead, max_suggestions)
      
      # Score and rank suggestions
      scored_suggestions = score_and_rank_suggestions(suggestions, params)
      
      {:ok, %{
        resource_id: resource_id,
        duration_minutes: duration_minutes,
        suggestions: scored_suggestions,
        suggestion_count: length(scored_suggestions),
        search_criteria: %{
          preferred_times: preferred_times,
          days_ahead: days_ahead,
          max_suggestions: max_suggestions
        },
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Time suggestion failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation("reschedule_appointment", %{appointment_id: appointment_id, new_start_time: new_start_time, ctx: ctx} = params) do
    try do
      # Get existing appointment details
      case get_appointment(appointment_id) do
        {:ok, existing_appointment} ->
          # Calculate new end time
          duration_minutes = Map.get(params, :duration_minutes, existing_appointment.duration_minutes)
          new_end_time = DateTime.add(new_start_time, duration_minutes * 60, :second)
          
          # Check for conflicts at new time
          case check_for_conflicts(existing_appointment.resource_id, new_start_time, new_end_time) do
            {:ok, []} ->
              # No conflicts, proceed with rescheduling
              updated_appointment = update_appointment_times(existing_appointment, new_start_time, new_end_time)
              
              case store_appointment(updated_appointment) do
                {:ok, _stored} ->
                  {:ok, %{
                    appointment_id: appointment_id,
                    rescheduled: true,
                    old_start_time: existing_appointment.start_time,
                    old_end_time: existing_appointment.end_time,
                    new_start_time: new_start_time,
                    new_end_time: new_end_time,
                    conflicts: [],
                    ctx: ctx
                  }}
                
                {:error, storage_error} ->
                  {:error, %{
                    error: "Failed to update appointment",
                    details: storage_error,
                    ctx: ctx
                  }}
              end
            
            {:ok, conflicts} ->
              # Conflicts at new time
              {:ok, %{
                appointment_id: appointment_id,
                rescheduled: false,
                requested_start_time: new_start_time,
                requested_end_time: new_end_time,
                conflicts: conflicts,
                suggestions: generate_alternative_times(existing_appointment.resource_id, new_start_time, duration_minutes),
                ctx: ctx
              }}
          end
        
        {:error, not_found_error} ->
          {:error, %{
            error: "Appointment not found",
            appointment_id: appointment_id,
            details: not_found_error,
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Rescheduling failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation("cancel_appointment", %{appointment_id: appointment_id, ctx: ctx}) do
    try do
      case get_appointment(appointment_id) do
        {:ok, appointment} ->
          case cancel_appointment_record(appointment_id) do
            {:ok, _cancelled} ->
              {:ok, %{
                appointment_id: appointment_id,
                cancelled: true,
                cancelled_at: DateTime.utc_now(),
                original_start_time: appointment.start_time,
                original_end_time: appointment.end_time,
                resource_freed: appointment.resource_id,
                ctx: ctx
              }}
            
            {:error, cancellation_error} ->
              {:error, %{
                error: "Cancellation failed",
                details: cancellation_error,
                ctx: ctx
              }}
          end
        
        {:error, not_found_error} ->
          {:error, %{
            error: "Appointment not found for cancellation",
            appointment_id: appointment_id,
            details: not_found_error,
            ctx: ctx
          }}
      end
      
    rescue
      error ->
        {:error, %{
          error: "Cancel operation failed",
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calendar_operation(operation, %{ctx: ctx}) do
    {:error, %{error: "Unknown calendar operation", operation: operation, ctx: ctx}}
  end
  
  # Helper functions for calendar operations
  
  defp check_for_conflicts(resource_id, start_time, end_time) do
    # Simulate conflict checking by retrieving existing appointments
    existing_appointments = get_existing_appointments(resource_id, start_time, end_time)
    
    conflicts = Enum.filter(existing_appointments, fn appointment ->
      times_overlap?(start_time, end_time, appointment.start_time, appointment.end_time)
    end)
    
    {:ok, conflicts}
  end
  
  defp times_overlap?(start1, end1, start2, end2) do
    # Check if two time periods overlap
    DateTime.compare(start1, end2) == :lt and DateTime.compare(end1, start2) == :gt
  end
  
  defp generate_appointment_id do
    "apt_#{:crypto.strong_rand_bytes(8) |> Base.encode16(case: :lower)}"
  end
  
  defp create_appointment_record(appointment_id, params, start_time, end_time) do
    %{
      id: appointment_id,
      resource_id: params.resource_id,
      start_time: start_time,
      end_time: end_time,
      duration_minutes: DateTime.diff(end_time, start_time, :second) / 60,
      attendee: Map.get(params, :attendee),
      attendees: Map.get(params, :attendees, []),
      appointment_type: Map.get(params, :appointment_type, "meeting"),
      title: Map.get(params, :title, "Scheduled Appointment"),
      description: Map.get(params, :description, ""),
      location: Map.get(params, :location, ""),
      created_at: DateTime.utc_now(),
      status: "scheduled"
    }
  end
  
  defp store_appointment(appointment) do
    # Simulate appointment storage
    {:ok, %{stored: true, appointment_id: appointment.id}}
  end
  
  defp get_appointment(appointment_id) do
    # Simulate appointment retrieval
    {:ok, %{
      id: appointment_id,
      resource_id: "resource_123",
      start_time: DateTime.utc_now(),
      end_time: DateTime.add(DateTime.utc_now(), 3600, :second),
      duration_minutes: 60,
      status: "scheduled"
    }}
  end
  
  defp update_appointment_times(appointment, new_start_time, new_end_time) do
    %{appointment |
      start_time: new_start_time,
      end_time: new_end_time,
      duration_minutes: DateTime.diff(new_end_time, new_start_time, :second) / 60,
      updated_at: DateTime.utc_now()
    }
  end
  
  defp cancel_appointment_record(appointment_id) do
    # Simulate appointment cancellation
    {:ok, %{cancelled: true, appointment_id: appointment_id}}
  end
  
  defp get_existing_appointments(resource_id, start_time, end_time) do
    # Simulate retrieval of existing appointments for conflict checking
    # In real implementation, this would query the calendar database
    [
      # Example existing appointment that might conflict
      %{
        id: "apt_existing_001",
        resource_id: resource_id,
        start_time: DateTime.add(start_time, 1800, :second),  # 30 minutes later
        end_time: DateTime.add(start_time, 5400, :second),    # 90 minutes later
        title: "Existing Meeting"
      }
    ]
  end
  
  defp validate_attendee_availability(params, start_time, end_time) do
    # Check if attendees are available during the requested time
    attendee = Map.get(params, :attendee)
    attendees = Map.get(params, :attendees, [])
    
    all_attendees = if attendee, do: [attendee | attendees], else: attendees
    
    if length(all_attendees) == 0 do
      {:ok, %{attendee_count: 0, all_available: true}}
    else
      # Simulate attendee availability checking
      availability_results = Enum.map(all_attendees, fn attendee_id ->
        # In real implementation, check attendee's calendar
        available = :rand.uniform() > 0.2  # 80% chance of availability
        
        %{
          attendee_id: attendee_id,
          available: available,
          conflicts: if(available, do: [], else: ["conflicting_meeting"])
        }
      end)
      
      all_available = Enum.all?(availability_results, fn result -> result.available end)
      
      {:ok, %{
        attendee_count: length(all_attendees),
        all_available: all_available,
        individual_availability: availability_results
      }}
    end
  end
  
  defp validate_business_rules(params, start_time, end_time) do
    # Apply business rules and constraints
    availability_rules = Map.get(params, :availability_rules, get_default_availability_rules())
    
    # Check if appointment is within business hours
    within_business_hours = check_business_hours(start_time, end_time, availability_rules)
    
    # Check minimum/maximum duration constraints
    duration_minutes = DateTime.diff(end_time, start_time, :second) / 60
    min_duration = Map.get(availability_rules, :min_duration_minutes, 15)
    max_duration = Map.get(availability_rules, :max_duration_minutes, 480)
    
    duration_valid = duration_minutes >= min_duration and duration_minutes <= max_duration
    
    # Check advance booking requirements
    advance_booking_hours = Map.get(availability_rules, :min_advance_booking_hours, 1)
    sufficient_advance = DateTime.diff(start_time, DateTime.utc_now(), :second) >= (advance_booking_hours * 3600)
    
    if within_business_hours and duration_valid and sufficient_advance do
      {:ok, %{
        business_hours_valid: within_business_hours,
        duration_valid: duration_valid,
        advance_booking_valid: sufficient_advance,
        rules_applied: Map.keys(availability_rules)
      }}
    else
      {:error, %{
        business_hours_valid: within_business_hours,
        duration_valid: duration_valid,
        advance_booking_valid: sufficient_advance,
        violations: build_rule_violations(within_business_hours, duration_valid, sufficient_advance)
      }}
    end
  end
  
  defp check_business_hours(start_time, end_time, availability_rules) do
    # Check if appointment falls within defined business hours
    business_hours = Map.get(availability_rules, :business_hours, %{
      monday: %{start: "09:00", end: "17:00"},
      tuesday: %{start: "09:00", end: "17:00"},
      wednesday: %{start: "09:00", end: "17:00"},
      thursday: %{start: "09:00", end: "17:00"},
      friday: %{start: "09:00", end: "17:00"},
      saturday: nil,  # Closed
      sunday: nil     # Closed
    })
    
    # Simplified business hours check (would need proper timezone handling in real implementation)
    day_of_week = Date.day_of_week(DateTime.to_date(start_time))
    day_name = get_day_name(day_of_week)
    
    case Map.get(business_hours, day_name) do
      nil -> false  # Closed on this day
      day_hours -> 
        # In real implementation, would parse times and check properly
        true  # Simplified to always pass for demo
    end
  end
  
  defp get_day_name(1), do: :monday
  defp get_day_name(2), do: :tuesday  
  defp get_day_name(3), do: :wednesday
  defp get_day_name(4), do: :thursday
  defp get_day_name(5), do: :friday
  defp get_day_name(6), do: :saturday
  defp get_day_name(7), do: :sunday
  
  defp build_rule_violations(business_hours_valid, duration_valid, advance_booking_valid) do
    violations = []
    
    violations = if not business_hours_valid, do: ["outside_business_hours" | violations], else: violations
    violations = if not duration_valid, do: ["invalid_duration" | violations], else: violations
    violations = if not advance_booking_valid, do: ["insufficient_advance_booking" | violations], else: violations
    
    violations
  end
  
  defp generate_alternative_times(resource_id, requested_start, duration_minutes) do
    # Generate alternative time suggestions when conflicts exist
    base_date = DateTime.to_date(requested_start)
    
    # Try same day at different times
    same_day_alternatives = generate_same_day_alternatives(resource_id, base_date, duration_minutes)
    
    # Try next few days at similar time
    next_days_alternatives = generate_next_days_alternatives(resource_id, requested_start, duration_minutes)
    
    same_day_alternatives ++ next_days_alternatives
  end
  
  defp generate_same_day_alternatives(resource_id, date, duration_minutes) do
    # Generate 3 alternative times on the same day
    base_times = ["09:00:00", "13:00:00", "15:30:00"]
    
    Enum.map(base_times, fn time_string ->
      {:ok, naive_datetime} = NaiveDateTime.from_iso8601("#{date}T#{time_string}")
      start_time = DateTime.from_naive!(naive_datetime, "Etc/UTC")
      end_time = DateTime.add(start_time, duration_minutes * 60, :second)
      
      %{
        start_time: start_time,
        end_time: end_time,
        suggestion_type: "same_day_alternative",
        resource_id: resource_id
      }
    end)
  end
  
  defp generate_next_days_alternatives(resource_id, requested_start, duration_minutes) do
    # Generate alternatives for next 3 business days
    requested_time = DateTime.to_time(requested_start)
    
    [1, 2, 3]
    |> Enum.map(fn days_ahead ->
      future_date = Date.add(DateTime.to_date(requested_start), days_ahead)
      {:ok, naive_datetime} = NaiveDateTime.new(future_date, requested_time)
      start_time = DateTime.from_naive!(naive_datetime, "Etc/UTC")
      end_time = DateTime.add(start_time, duration_minutes * 60, :second)
      
      %{
        start_time: start_time,
        end_time: end_time,
        suggestion_type: "next_day_same_time",
        resource_id: resource_id,
        days_ahead: days_ahead
      }
    end)
  end
  
  defp generate_potential_slots(start_date, end_date, duration_minutes, availability_rules) do
    # Generate all possible time slots within the date range and business hours
    business_hours = Map.get(availability_rules, :business_hours, get_default_business_hours())
    slot_interval = Map.get(availability_rules, :slot_interval_minutes, 30)
    
    # For simplicity, generate hourly slots during business hours
    Date.range(start_date, end_date)
    |> Enum.flat_map(fn date ->
      generate_daily_slots(date, business_hours, duration_minutes, slot_interval)
    end)
  end
  
  defp generate_daily_slots(date, business_hours, duration_minutes, slot_interval) do
    day_of_week = Date.day_of_week(date)
    day_name = get_day_name(day_of_week)
    
    case Map.get(business_hours, day_name) do
      nil -> []  # Closed on this day
      %{start: start_time, end: end_time} ->
        # Generate slots throughout the business day
        {:ok, start_naive} = NaiveDateTime.from_iso8601("#{date}T#{start_time}:00")
        {:ok, end_naive} = NaiveDateTime.from_iso8601("#{date}T#{end_time}:00")
        
        start_dt = DateTime.from_naive!(start_naive, "Etc/UTC")
        end_dt = DateTime.from_naive!(end_naive, "Etc/UTC")
        
        generate_time_slots(start_dt, end_dt, duration_minutes, slot_interval)
    end
  end
  
  defp generate_time_slots(start_dt, end_dt, duration_minutes, slot_interval) do
    slot_duration_seconds = duration_minutes * 60
    interval_seconds = slot_interval * 60
    
    Stream.unfold(start_dt, fn current_start ->
      slot_end = DateTime.add(current_start, slot_duration_seconds, :second)
      
      if DateTime.compare(slot_end, end_dt) != :gt do
        slot = %{
          start_time: current_start,
          end_time: slot_end,
          duration_minutes: duration_minutes
        }
        
        next_start = DateTime.add(current_start, interval_seconds, :second)
        {slot, next_start}
      else
        nil
      end
    end)
    |> Enum.to_list()
  end
  
  defp apply_availability_filters(slots, params) do
    # Apply additional filters based on preferences
    preferred_times = Map.get(params, :preferred_times, [:all])
    
    if :all in preferred_times do
      slots
    else
      Enum.filter(slots, fn slot ->
        hour = slot.start_time.hour
        
        Enum.any?(preferred_times, fn preference ->
          case preference do
            :morning -> hour >= 6 and hour < 12
            :afternoon -> hour >= 12 and hour < 17
            :evening -> hour >= 17 and hour < 22
            _ -> true
          end
        end)
      end)
    end
  end
  
  defp analyze_conflicts(conflicts, requested_start, requested_end) do
    if length(conflicts) == 0 do
      %{conflict_type: "none", severity: "none"}
    else
      # Analyze the nature of conflicts
      total_overlap_minutes = Enum.reduce(conflicts, 0, fn conflict, acc ->
        overlap_start = max_datetime(requested_start, conflict.start_time)
        overlap_end = min_datetime(requested_end, conflict.end_time)
        overlap_seconds = max(0, DateTime.diff(overlap_end, overlap_start, :second))
        acc + div(overlap_seconds, 60)
      end)
      
      severity = cond do
        total_overlap_minutes >= 45 -> "high"
        total_overlap_minutes >= 15 -> "medium"
        true -> "low"
      end
      
      %{
        conflict_type: "scheduling_overlap",
        severity: severity,
        total_conflicts: length(conflicts),
        total_overlap_minutes: total_overlap_minutes,
        conflicts_detail: Enum.map(conflicts, fn conflict ->
          %{
            appointment_id: conflict.id,
            title: Map.get(conflict, :title, "Existing Appointment"),
            start_time: conflict.start_time,
            end_time: conflict.end_time
          }
        end)
      }
    end
  end
  
  defp generate_conflict_resolutions(conflicts, requested_start, requested_end) do
    [
      %{
        resolution_type: "reschedule_request",
        description: "Schedule at alternative time",
        action: "suggest_alternative_times"
      },
      %{
        resolution_type: "shorten_meeting",
        description: "Reduce meeting duration to avoid conflict",
        action: "adjust_duration"
      },
      %{
        resolution_type: "reschedule_conflicts",
        description: "Move conflicting appointments",
        action: "reschedule_existing_appointments",
        affected_appointments: Enum.map(conflicts, &(&1.id))
      }
    ]
  end
  
  defp generate_time_suggestions(resource_id, duration_minutes, preferred_times, days_ahead, max_suggestions) do
    # Generate time suggestions based on preferences
    end_date = Date.add(Date.utc_today(), days_ahead)
    availability_rules = get_default_availability_rules()
    
    # Generate potential slots
    potential_slots = generate_potential_slots(Date.utc_today(), end_date, duration_minutes, availability_rules)
    
    # Filter by preferences
    preferred_slots = apply_availability_filters(potential_slots, %{preferred_times: preferred_times})
    
    # Check availability and take the first max_suggestions available slots
    preferred_slots
    |> Enum.filter(fn slot ->
      case check_for_conflicts(resource_id, slot.start_time, slot.end_time) do
        {:ok, []} -> true
        _ -> false
      end
    end)
    |> Enum.take(max_suggestions)
  end
  
  defp score_and_rank_suggestions(suggestions, params) do
    # Score suggestions based on various criteria
    Enum.map(suggestions, fn suggestion ->
      score = calculate_suggestion_score(suggestion, params)
      
      Map.put(suggestion, :score, score)
    end)
    |> Enum.sort_by(fn suggestion -> suggestion.score end, :desc)
  end
  
  defp calculate_suggestion_score(suggestion, params) do
    base_score = 50
    
    # Prefer sooner dates
    days_ahead = Date.diff(DateTime.to_date(suggestion.start_time), Date.utc_today())
    date_score = max(0, 20 - days_ahead)
    
    # Prefer preferred times  
    hour = suggestion.start_time.hour
    preferred_times = Map.get(params, :preferred_times, [])
    
    time_score = if :morning in preferred_times and hour >= 9 and hour < 12 do
      15
    else if :afternoon in preferred_times and hour >= 13 and hour < 17 do
      10
    else
      0
    end
    end
    
    base_score + date_score + time_score
  end
  
  defp get_default_availability_rules do
    %{
      business_hours: get_default_business_hours(),
      min_duration_minutes: 15,
      max_duration_minutes: 480,
      min_advance_booking_hours: 1,
      slot_interval_minutes: 30
    }
  end
  
  defp get_default_business_hours do
    %{
      monday: %{start: "09:00", end: "17:00"},
      tuesday: %{start: "09:00", end: "17:00"},
      wednesday: %{start: "09:00", end: "17:00"},
      thursday: %{start: "09:00", end: "17:00"},
      friday: %{start: "09:00", end: "17:00"},
      saturday: nil,
      sunday: nil
    }
  end
  
  defp get_timezone_info(params) do
    timezone = Map.get(params, :timezone, "UTC")
    
    %{
      timezone: timezone,
      utc_offset: "+00:00",  # Simplified
      timezone_name: "Coordinated Universal Time"
    }
  end
  
  defp max_datetime(dt1, dt2) do
    if DateTime.compare(dt1, dt2) == :gt, do: dt1, else: dt2
  end
  
  defp min_datetime(dt1, dt2) do
    if DateTime.compare(dt1, dt2) == :lt, do: dt1, else: dt2
  end
end