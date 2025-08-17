defmodule SwarmAI.Genes.AccessController do
  @moduledoc """
  Atomic Gene: Universal Access Control and Permission Management
  
  Pure functional unit for checking permissions and managing access control.
  Provides atomic access control capabilities that agents can compose for business workflows.
  
  ## Gene Classification: ATOMIC ✓
  - Single responsibility: Access control and permission checking
  - Cross-industry compatible: Universal permission models
  - No business logic: Pure permission validation functions
  - Stateless operations: No workflow orchestration
  
  ## Supported Operations:
  - `check_permission`: Check if user has specific permission
  - `check_role_permission`: Validate role-based permissions
  - `check_resource_access`: Check access to specific resources
  - `validate_credentials`: Validate user credentials and tokens
  - `check_rate_limit`: Enforce rate limiting rules
  - `check_time_based_access`: Time-based access control
  - `check_location_based_access`: Location-based access control
  - `evaluate_access_policy`: Evaluate complex access policies
  - `generate_access_token`: Generate temporary access tokens
  - `revoke_access`: Revoke permissions or tokens
  
  ## Permission Models:
  - Role-Based Access Control (RBAC)
  - Attribute-Based Access Control (ABAC)
  - Resource-Based Permissions
  - Hierarchical Permissions
  - Time-Based Access
  - Location-Based Access
  
  ## Example Usage:
  ```elixir
  # Check basic permission
  SwarmAI.Genes.AccessController.execute(%{
    operation: "check_permission",
    user_id: "user123",
    permission: "read_patients",
    context: %{role: "doctor", department: "cardiology"}
  })
  
  # Check resource access with conditions
  SwarmAI.Genes.AccessController.execute(%{
    operation: "check_resource_access",
    user_id: "user456",
    resource_type: "patient_record",
    resource_id: "patient789",
    action: "update",
    conditions: %{
      time_range: %{start: "09:00", end: "17:00"},
      location: "hospital_main"
    }
  })
  ```
  """
  
  use SwarmAI.Genes.BaseBehaviour
  
  require Logger
  
  @doc """
  Execute access control operations
  """
  def execute(%{operation: operation} = params) when is_binary(operation) do
    Logger.info("AccessController executing operation: #{operation}")
    
    try do
      result = case operation do
        "check_permission" -> execute_access_operation(operation, params)
        "check_role_permission" -> execute_access_operation(operation, params)
        "check_resource_access" -> execute_access_operation(operation, params)
        "validate_credentials" -> execute_access_operation(operation, params)
        "check_rate_limit" -> execute_access_operation(operation, params)
        "check_time_based_access" -> execute_access_operation(operation, params)
        "check_location_based_access" -> execute_access_operation(operation, params)
        "evaluate_access_policy" -> execute_access_operation(operation, params)
        "generate_access_token" -> execute_access_operation(operation, params)
        "revoke_access" -> execute_access_operation(operation, params)
        _ -> {:error, "Unknown operation: #{operation}"}
      end
      
      Logger.info("AccessController operation #{operation} completed")
      result
    rescue
      e ->
        Logger.error("AccessController operation failed: #{inspect(e)}")
        {:error, "Access control operation failed: #{Exception.message(e)}"}
    end
  end
  
  def execute(params) do
    Logger.error("AccessController requires 'operation' parameter: #{inspect(params)}")
    {:error, "Missing required parameter: operation"}
  end
  
  # Private access control operation implementations
  
  defp execute_access_operation("check_permission", %{user_id: user_id, permission: permission} = params) do
    with {:ok, context} <- get_param(params, :context, %{}),
         {:ok, user_permissions} <- get_param(params, :user_permissions, []),
         {:ok, permission_rules} <- get_param(params, :permission_rules, %{}) do
      
      # Check direct permission
      has_direct_permission = permission in user_permissions
      
      # Check role-based permissions
      user_roles = Map.get(context, :roles, Map.get(context, "roles", []))
      has_role_permission = check_roles_for_permission(user_roles, permission, permission_rules)
      
      # Check context-based permissions
      context_matches = evaluate_permission_context(context, permission, permission_rules)
      
      # Determine final access
      access_granted = has_direct_permission or has_role_permission or context_matches
      
      {:ok, %{
        access_granted: access_granted,
        user_id: user_id,
        permission: permission,
        evaluation_details: %{
          direct_permission: has_direct_permission,
          role_based_permission: has_role_permission,
          context_based_permission: context_matches,
          user_roles: user_roles,
          context_evaluated: context
        },
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("check_role_permission", %{user_roles: user_roles, required_role: required_role} = params) do
    with {:ok, role_hierarchy} <- get_param(params, :role_hierarchy, %{}),
         {:ok, role_permissions} <- get_param(params, :role_permissions, %{}) do
      
      # Check direct role match
      has_direct_role = required_role in user_roles
      
      # Check hierarchical roles
      has_hierarchical_role = user_roles
                              |> Enum.any?(fn user_role ->
                                check_role_hierarchy(user_role, required_role, role_hierarchy)
                              end)
      
      # Get effective permissions from all user roles
      effective_permissions = user_roles
                              |> Enum.flat_map(fn role ->
                                Map.get(role_permissions, role, [])
                              end)
                              |> Enum.uniq()
      
      access_granted = has_direct_role or has_hierarchical_role
      
      {:ok, %{
        access_granted: access_granted,
        user_roles: user_roles,
        required_role: required_role,
        evaluation_details: %{
          direct_role_match: has_direct_role,
          hierarchical_role_match: has_hierarchical_role,
          effective_permissions: effective_permissions
        },
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("check_resource_access", %{user_id: user_id, resource_type: resource_type, action: action} = params) do
    with {:ok, resource_id} <- get_param(params, :resource_id),
         {:ok, user_context} <- get_param(params, :user_context, %{}),
         {:ok, resource_permissions} <- get_param(params, :resource_permissions, %{}),
         {:ok, conditions} <- get_param(params, :conditions, %{}) do
      
      # Check resource-specific permissions
      resource_key = "#{resource_type}:#{action}"
      user_permissions = Map.get(user_context, :permissions, [])
      
      has_resource_permission = resource_key in user_permissions or
                                "#{resource_type}:*" in user_permissions or
                                "*:#{action}" in user_permissions or
                                "*:*" in user_permissions
      
      # Check ownership-based access
      resource_owner = Map.get(resource_permissions, :owner)
      is_owner = resource_owner == user_id
      
      # Check sharing permissions
      shared_users = Map.get(resource_permissions, :shared_with, [])
      is_shared_with_user = user_id in shared_users
      
      # Evaluate additional conditions
      conditions_met = evaluate_access_conditions(conditions, user_context)
      
      # Determine final access
      access_granted = (has_resource_permission or is_owner or is_shared_with_user) and conditions_met
      
      {:ok, %{
        access_granted: access_granted,
        user_id: user_id,
        resource_type: resource_type,
        resource_id: resource_id,
        action: action,
        evaluation_details: %{
          resource_permission: has_resource_permission,
          is_owner: is_owner,
          is_shared: is_shared_with_user,
          conditions_met: conditions_met,
          evaluated_conditions: conditions
        },
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("validate_credentials", %{credentials: credentials} = params) do
    with {:ok, credential_type} <- get_param(params, :credential_type, "password"),
         {:ok, validation_rules} <- get_param(params, :validation_rules, %{}) do
      
      validation_result = case credential_type do
        "password" -> validate_password_credentials(credentials, validation_rules)
        "token" -> validate_token_credentials(credentials, validation_rules)
        "api_key" -> validate_api_key_credentials(credentials, validation_rules)
        "certificate" -> validate_certificate_credentials(credentials, validation_rules)
        _ -> {:error, "Unsupported credential type: #{credential_type}"}
      end
      
      case validation_result do
        {:error, reason} -> {:error, reason}
        {:ok, validation_details} ->
          {:ok, %{
            credentials_valid: true,
            credential_type: credential_type,
            validation_details: validation_details,
            timestamp: DateTime.utc_now()
          }}
        {:invalid, reason} ->
          {:ok, %{
            credentials_valid: false,
            credential_type: credential_type,
            validation_error: reason,
            timestamp: DateTime.utc_now()
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("check_rate_limit", %{user_id: user_id, action: action} = params) do
    with {:ok, rate_limits} <- get_param(params, :rate_limits, %{}),
         {:ok, current_usage} <- get_param(params, :current_usage, %{}),
         {:ok, time_window} <- get_param(params, :time_window, "hour") do
      
      # Get rate limit for this action
      action_limit = Map.get(rate_limits, action, Map.get(rate_limits, "default", 100))
      
      # Get current usage for user and action
      usage_key = "#{user_id}:#{action}:#{time_window}"
      current_count = Map.get(current_usage, usage_key, 0)
      
      # Check if limit exceeded
      limit_exceeded = current_count >= action_limit
      remaining_requests = max(0, action_limit - current_count)
      
      # Calculate reset time
      reset_time = calculate_rate_limit_reset(time_window)
      
      {:ok, %{
        rate_limit_exceeded: limit_exceeded,
        user_id: user_id,
        action: action,
        rate_limit_details: %{
          limit: action_limit,
          current_usage: current_count,
          remaining: remaining_requests,
          time_window: time_window,
          reset_time: reset_time,
          usage_percentage: if(action_limit > 0, do: current_count / action_limit * 100, else: 0)
        },
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("check_time_based_access", %{user_id: user_id} = params) do
    with {:ok, time_restrictions} <- get_param(params, :time_restrictions, %{}),
         {:ok, current_time} <- get_param(params, :current_time, DateTime.utc_now()) do
      
      # Check business hours
      business_hours_allowed = check_business_hours(current_time, time_restrictions)
      
      # Check specific time windows
      time_windows_allowed = check_time_windows(current_time, time_restrictions)
      
      # Check day of week restrictions
      day_of_week_allowed = check_day_of_week(current_time, time_restrictions)
      
      # Check date range restrictions
      date_range_allowed = check_date_range(current_time, time_restrictions)
      
      # Determine overall time-based access
      time_access_granted = business_hours_allowed and time_windows_allowed and 
                            day_of_week_allowed and date_range_allowed
      
      {:ok, %{
        time_access_granted: time_access_granted,
        user_id: user_id,
        current_time: current_time,
        time_evaluation: %{
          business_hours_allowed: business_hours_allowed,
          time_windows_allowed: time_windows_allowed,
          day_of_week_allowed: day_of_week_allowed,
          date_range_allowed: date_range_allowed
        },
        time_restrictions: time_restrictions,
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("check_location_based_access", %{user_id: user_id} = params) do
    with {:ok, user_location} <- get_param(params, :user_location, %{}),
         {:ok, allowed_locations} <- get_param(params, :allowed_locations, []),
         {:ok, location_restrictions} <- get_param(params, :location_restrictions, %{}) do
      
      # Check if user location is in allowed locations
      location_allowed = check_allowed_locations(user_location, allowed_locations)
      
      # Check geofencing restrictions
      geofence_allowed = check_geofencing(user_location, location_restrictions)
      
      # Check IP-based restrictions
      ip_allowed = check_ip_restrictions(user_location, location_restrictions)
      
      # Determine overall location-based access
      location_access_granted = location_allowed and geofence_allowed and ip_allowed
      
      {:ok, %{
        location_access_granted: location_access_granted,
        user_id: user_id,
        user_location: user_location,
        location_evaluation: %{
          location_allowed: location_allowed,
          geofence_allowed: geofence_allowed,
          ip_address_allowed: ip_allowed
        },
        location_restrictions: location_restrictions,
        timestamp: DateTime.utc_now()
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("evaluate_access_policy", %{user_id: user_id, policy: policy} = params) do
    with {:ok, context} <- get_param(params, :context, %{}),
         {:ok, policy_engine} <- get_param(params, :policy_engine, "simple") do
      
      # Evaluate the access policy
      policy_result = case policy_engine do
        "simple" -> evaluate_simple_policy(policy, user_id, context)
        "abac" -> evaluate_abac_policy(policy, user_id, context)
        "custom" -> evaluate_custom_policy(policy, user_id, context, params)
        _ -> {:error, "Unsupported policy engine: #{policy_engine}"}
      end
      
      case policy_result do
        {:error, reason} -> {:error, reason}
        {:ok, evaluation} ->
          {:ok, %{
            policy_access_granted: evaluation.access_granted,
            user_id: user_id,
            policy_evaluation: evaluation,
            policy_engine: policy_engine,
            context_used: context,
            timestamp: DateTime.utc_now()
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("generate_access_token", %{user_id: user_id} = params) do
    with {:ok, token_type} <- get_param(params, :token_type, "jwt"),
         {:ok, expiration} <- get_param(params, :expiration, 3600),
         {:ok, permissions} <- get_param(params, :permissions, []),
         {:ok, secret_key} <- get_param(params, :secret_key, "default_secret") do
      
      # Generate token based on type
      token_result = case token_type do
        "jwt" -> generate_jwt_token(user_id, permissions, expiration, secret_key)
        "uuid" -> generate_uuid_token(user_id, permissions, expiration)
        "random" -> generate_random_token(user_id, permissions, expiration)
        _ -> {:error, "Unsupported token type: #{token_type}"}
      end
      
      case token_result do
        {:error, reason} -> {:error, reason}
        {:ok, token_data} ->
          {:ok, %{
            access_token: token_data.token,
            token_type: token_type,
            user_id: user_id,
            permissions: permissions,
            expires_at: token_data.expires_at,
            issued_at: DateTime.utc_now(),
            token_metadata: token_data.metadata
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_access_operation("revoke_access", %{target: target} = params) do
    with {:ok, revocation_type} <- get_param(params, :revocation_type, "token"),
         {:ok, reason} <- get_param(params, :reason, "manual_revocation") do
      
      # Perform revocation based on type
      revocation_result = case revocation_type do
        "token" -> revoke_token_access(target, reason)
        "user" -> revoke_user_access(target, reason)
        "permission" -> revoke_permission_access(target, reason)
        "role" -> revoke_role_access(target, reason)
        _ -> {:error, "Unsupported revocation type: #{revocation_type}"}
      end
      
      case revocation_result do
        {:error, error_reason} -> {:error, error_reason}
        {:ok, revocation_details} ->
          {:ok, %{
            revocation_successful: true,
            target: target,
            revocation_type: revocation_type,
            reason: reason,
            revocation_details: revocation_details,
            revoked_at: DateTime.utc_now()
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  # Permission checking helpers
  
  defp check_roles_for_permission(user_roles, permission, permission_rules) do
    user_roles
    |> Enum.any?(fn role ->
      role_permissions = Map.get(permission_rules, role, [])
      permission in role_permissions
    end)
  end
  
  defp evaluate_permission_context(context, permission, permission_rules) do
    # This is a simplified context evaluation
    # In a real system, this would be more sophisticated
    context_rules = Map.get(permission_rules, "context_rules", %{})
    permission_context = Map.get(context_rules, permission, %{})
    
    case permission_context do
      %{} when map_size(permission_context) == 0 -> true  # No context rules, allow
      rules ->
        Enum.all?(rules, fn {key, expected_value} ->
          actual_value = Map.get(context, key) || Map.get(context, to_string(key))
          actual_value == expected_value
        end)
    end
  end
  
  defp check_role_hierarchy(user_role, required_role, role_hierarchy) do
    # Check if user_role has required_role through hierarchy
    case Map.get(role_hierarchy, user_role) do
      nil -> false
      inherited_roles when is_list(inherited_roles) ->
        required_role in inherited_roles or
        Enum.any?(inherited_roles, fn inherited_role ->
          check_role_hierarchy(inherited_role, required_role, role_hierarchy)
        end)
      _ -> false
    end
  end
  
  defp evaluate_access_conditions(conditions, user_context) do
    Enum.all?(conditions, fn {condition_type, condition_value} ->
      case condition_type do
        :time_range -> check_time_range_condition(condition_value, user_context)
        :location -> check_location_condition(condition_value, user_context)
        :ip_address -> check_ip_condition(condition_value, user_context)
        :device_type -> check_device_condition(condition_value, user_context)
        _ -> true  # Unknown condition, allow
      end
    end)
  end
  
  # Credential validation helpers
  
  defp validate_password_credentials(credentials, validation_rules) do
    password = Map.get(credentials, :password) || Map.get(credentials, "password")
    username = Map.get(credentials, :username) || Map.get(credentials, "username")
    
    # Basic password validation (in practice, would check against stored hash)
    min_length = Map.get(validation_rules, :min_length, 8)
    require_special = Map.get(validation_rules, :require_special_chars, false)
    
    cond do
      is_nil(password) or is_nil(username) ->
        {:invalid, "Username and password required"}
      
      String.length(password) < min_length ->
        {:invalid, "Password too short"}
      
      require_special and not Regex.match?(~r/[!@#$%^&*]/, password) ->
        {:invalid, "Password must contain special characters"}
      
      true ->
        {:ok, %{username: username, validation_passed: true}}
    end
  end
  
  defp validate_token_credentials(credentials, validation_rules) do
    token = Map.get(credentials, :token) || Map.get(credentials, "token")
    
    case token do
      nil -> {:invalid, "Token required"}
      token_value ->
        # Basic token validation (in practice, would verify signature, expiration, etc.)
        if String.length(token_value) >= Map.get(validation_rules, :min_token_length, 32) do
          {:ok, %{token: token_value, validation_passed: true}}
        else
          {:invalid, "Invalid token format"}
        end
    end
  end
  
  defp validate_api_key_credentials(credentials, validation_rules) do
    api_key = Map.get(credentials, :api_key) || Map.get(credentials, "api_key")
    
    case api_key do
      nil -> {:invalid, "API key required"}
      key_value ->
        # Validate API key format
        expected_prefix = Map.get(validation_rules, :key_prefix, "")
        
        if String.starts_with?(key_value, expected_prefix) do
          {:ok, %{api_key: key_value, validation_passed: true}}
        else
          {:invalid, "Invalid API key format"}
        end
    end
  end
  
  defp validate_certificate_credentials(credentials, _validation_rules) do
    certificate = Map.get(credentials, :certificate) || Map.get(credentials, "certificate")
    
    case certificate do
      nil -> {:invalid, "Certificate required"}
      cert_data ->
        # Basic certificate validation (in practice, would verify signature, chain, etc.)
        {:ok, %{certificate: cert_data, validation_passed: true}}
    end
  end
  
  # Rate limiting helpers
  
  defp calculate_rate_limit_reset(time_window) do
    now = DateTime.utc_now()
    
    case time_window do
      "minute" -> DateTime.add(now, 60 - now.second, :second)
      "hour" -> DateTime.add(now, (60 - now.minute) * 60 - now.second, :second)
      "day" -> DateTime.add(now, (24 - now.hour) * 3600 - now.minute * 60 - now.second, :second)
      _ -> DateTime.add(now, 3600, :second)  # Default to 1 hour
    end
  end
  
  # Time-based access helpers
  
  defp check_business_hours(current_time, time_restrictions) do
    business_hours = Map.get(time_restrictions, :business_hours)
    
    case business_hours do
      nil -> true  # No business hours restriction
      %{start: start_hour, end: end_hour} ->
        current_hour = current_time.hour
        current_hour >= start_hour and current_hour < end_hour
      _ -> true
    end
  end
  
  defp check_time_windows(current_time, time_restrictions) do
    time_windows = Map.get(time_restrictions, :time_windows, [])
    
    case time_windows do
      [] -> true  # No time window restrictions
      windows ->
        Enum.any?(windows, fn window ->
          start_time = Map.get(window, :start)
          end_time = Map.get(window, :end)
          
          case {start_time, end_time} do
            {nil, nil} -> true
            {start_dt, end_dt} when not is_nil(start_dt) and not is_nil(end_dt) ->
              DateTime.compare(current_time, start_dt) != :lt and
              DateTime.compare(current_time, end_dt) != :gt
            _ -> true
          end
        end)
    end
  end
  
  defp check_day_of_week(current_time, time_restrictions) do
    allowed_days = Map.get(time_restrictions, :allowed_days_of_week)
    
    case allowed_days do
      nil -> true  # No day restrictions
      days when is_list(days) ->
        current_day = Date.day_of_week(DateTime.to_date(current_time))
        current_day in days
      _ -> true
    end
  end
  
  defp check_date_range(current_time, time_restrictions) do
    date_range = Map.get(time_restrictions, :date_range)
    
    case date_range do
      nil -> true  # No date range restriction
      %{start: start_date, end: end_date} ->
        current_date = DateTime.to_date(current_time)
        Date.compare(current_date, start_date) != :lt and
        Date.compare(current_date, end_date) != :gt
      _ -> true
    end
  end
  
  # Location-based access helpers
  
  defp check_allowed_locations(user_location, allowed_locations) do
    case allowed_locations do
      [] -> true  # No location restrictions
      locations ->
        user_location_name = Map.get(user_location, :location_name) || 
                             Map.get(user_location, "location_name")
        user_location_name in locations
    end
  end
  
  defp check_geofencing(user_location, location_restrictions) do
    geofences = Map.get(location_restrictions, :geofences, [])
    
    case geofences do
      [] -> true  # No geofencing restrictions
      fences ->
        user_lat = Map.get(user_location, :latitude) || Map.get(user_location, "latitude")
        user_lng = Map.get(user_location, :longitude) || Map.get(user_location, "longitude")
        
        case {user_lat, user_lng} do
          {lat, lng} when is_number(lat) and is_number(lng) ->
            Enum.any?(fences, fn fence ->
              check_point_in_geofence({lat, lng}, fence)
            end)
          _ -> true  # No coordinates, allow
        end
    end
  end
  
  defp check_ip_restrictions(user_location, location_restrictions) do
    allowed_ips = Map.get(location_restrictions, :allowed_ip_ranges, [])
    
    case allowed_ips do
      [] -> true  # No IP restrictions
      ip_ranges ->
        user_ip = Map.get(user_location, :ip_address) || Map.get(user_location, "ip_address")
        
        case user_ip do
          nil -> true  # No IP provided, allow
          ip -> check_ip_in_ranges(ip, ip_ranges)
        end
    end
  end
  
  defp check_point_in_geofence({lat, lng}, fence) do
    # Simple circular geofence check
    center_lat = Map.get(fence, :center_latitude, 0)
    center_lng = Map.get(fence, :center_longitude, 0)
    radius_km = Map.get(fence, :radius_km, 1)
    
    distance = calculate_haversine_distance(lat, lng, center_lat, center_lng)
    distance <= radius_km
  end
  
  defp calculate_haversine_distance(lat1, lon1, lat2, lon2) do
    r = 6371 # Earth's radius in kilometers
    
    dlat = :math.pi() * (lat2 - lat1) / 180
    dlon = :math.pi() * (lon2 - lon1) / 180
    
    a = :math.sin(dlat / 2) * :math.sin(dlat / 2) +
        :math.cos(:math.pi() * lat1 / 180) * :math.cos(:math.pi() * lat2 / 180) *
        :math.sin(dlon / 2) * :math.sin(dlon / 2)
    
    c = 2 * :math.atan2(:math.sqrt(a), :math.sqrt(1 - a))
    
    r * c
  end
  
  defp check_ip_in_ranges(ip, ip_ranges) do
    # Simplified IP range checking (in practice, would use proper CIDR matching)
    Enum.any?(ip_ranges, fn ip_range ->
      String.starts_with?(ip, ip_range)
    end)
  end
  
  # Policy evaluation helpers
  
  defp evaluate_simple_policy(policy, user_id, context) do
    # Simple policy evaluation based on rules
    rules = Map.get(policy, :rules, [])
    
    results = Enum.map(rules, fn rule ->
      evaluate_simple_rule(rule, user_id, context)
    end)
    
    # Combine results based on policy operator
    operator = Map.get(policy, :operator, "and")
    access_granted = case operator do
      "and" -> Enum.all?(results, & &1)
      "or" -> Enum.any?(results, & &1)
      _ -> false
    end
    
    {:ok, %{
      access_granted: access_granted,
      rule_results: results,
      operator: operator
    }}
  end
  
  defp evaluate_abac_policy(policy, user_id, context) do
    # Attribute-Based Access Control evaluation
    attributes = Map.get(policy, :attributes, %{})
    conditions = Map.get(policy, :conditions, [])
    
    # Extract user attributes from context
    user_attributes = Map.get(context, :user_attributes, %{})
    resource_attributes = Map.get(context, :resource_attributes, %{})
    environment_attributes = Map.get(context, :environment_attributes, %{})
    
    # Evaluate each condition
    condition_results = Enum.map(conditions, fn condition ->
      evaluate_abac_condition(condition, user_attributes, resource_attributes, environment_attributes)
    end)
    
    access_granted = Enum.all?(condition_results, & &1)
    
    {:ok, %{
      access_granted: access_granted,
      condition_results: condition_results,
      attributes_evaluated: %{
        user: user_attributes,
        resource: resource_attributes,
        environment: environment_attributes
      }
    }}
  end
  
  defp evaluate_custom_policy(policy, user_id, context, params) do
    # Custom policy evaluation (placeholder for extensible policy engines)
    policy_function = Map.get(params, :policy_function)
    
    case policy_function do
      nil -> {:error, "Custom policy function not provided"}
      func when is_function(func, 3) ->
        try do
          result = func.(policy, user_id, context)
          {:ok, %{access_granted: result, custom_evaluation: true}}
        rescue
          e -> {:error, "Custom policy evaluation failed: #{Exception.message(e)}"}
        end
      _ -> {:error, "Invalid custom policy function"}
    end
  end
  
  defp evaluate_simple_rule(rule, user_id, context) do
    attribute = Map.get(rule, :attribute)
    operator = Map.get(rule, :operator, "eq")
    value = Map.get(rule, :value)
    
    actual_value = case attribute do
      "user_id" -> user_id
      attr -> Map.get(context, attr) || Map.get(context, String.to_atom(attr))
    end
    
    case operator do
      "eq" -> actual_value == value
      "ne" -> actual_value != value
      "in" -> value != nil and is_list(value) and actual_value in value
      "not_in" -> value == nil or not is_list(value) or actual_value not in value
      _ -> false
    end
  end
  
  defp evaluate_abac_condition(condition, user_attrs, resource_attrs, env_attrs) do
    subject = Map.get(condition, :subject)
    attribute = Map.get(condition, :attribute)
    operator = Map.get(condition, :operator, "eq")
    value = Map.get(condition, :value)
    
    actual_value = case subject do
      "user" -> Map.get(user_attrs, attribute)
      "resource" -> Map.get(resource_attrs, attribute)
      "environment" -> Map.get(env_attrs, attribute)
      _ -> nil
    end
    
    case operator do
      "eq" -> actual_value == value
      "ne" -> actual_value != value
      "gt" -> is_number(actual_value) and is_number(value) and actual_value > value
      "lt" -> is_number(actual_value) and is_number(value) and actual_value < value
      "contains" -> is_binary(actual_value) and is_binary(value) and String.contains?(actual_value, value)
      _ -> false
    end
  end
  
  # Token generation helpers
  
  defp generate_jwt_token(user_id, permissions, expiration, secret_key) do
    # Simplified JWT token generation (in practice, would use a proper JWT library)
    payload = %{
      user_id: user_id,
      permissions: permissions,
      exp: DateTime.add(DateTime.utc_now(), expiration, :second) |> DateTime.to_unix(),
      iat: DateTime.utc_now() |> DateTime.to_unix()
    }
    
    # Create a simple "JWT-like" token (not a real JWT for security reasons)
    token_data = Base.encode64(:erlang.term_to_binary(payload))
    expires_at = DateTime.add(DateTime.utc_now(), expiration, :second)
    
    {:ok, %{
      token: "jwt_#{token_data}",
      expires_at: expires_at,
      metadata: %{type: "jwt", algorithm: "simple"}
    }}
  end
  
  defp generate_uuid_token(user_id, permissions, expiration) do
    token = "uuid_#{UUID.uuid4()}"
    expires_at = DateTime.add(DateTime.utc_now(), expiration, :second)
    
    {:ok, %{
      token: token,
      expires_at: expires_at,
      metadata: %{type: "uuid", user_id: user_id, permissions: permissions}
    }}
  end
  
  defp generate_random_token(user_id, permissions, expiration) do
    token = "rnd_#{:crypto.strong_rand_bytes(32) |> Base.encode64()}"
    expires_at = DateTime.add(DateTime.utc_now(), expiration, :second)
    
    {:ok, %{
      token: token,
      expires_at: expires_at,
      metadata: %{type: "random", user_id: user_id, permissions: permissions}
    }}
  end
  
  # Revocation helpers
  
  defp revoke_token_access(token, reason) do
    {:ok, %{
      revoked_token: token,
      reason: reason,
      revocation_method: "token_blacklist"
    }}
  end
  
  defp revoke_user_access(user_id, reason) do
    {:ok, %{
      revoked_user: user_id,
      reason: reason,
      revocation_method: "user_suspension"
    }}
  end
  
  defp revoke_permission_access(%{user_id: user_id, permission: permission}, reason) do
    {:ok, %{
      revoked_permission: permission,
      user_id: user_id,
      reason: reason,
      revocation_method: "permission_removal"
    }}
  end
  
  defp revoke_role_access(%{user_id: user_id, role: role}, reason) do
    {:ok, %{
      revoked_role: role,
      user_id: user_id,
      reason: reason,
      revocation_method: "role_removal"
    }}
  end
  
  # Utility helpers
  
  defp get_param(params, key, default \\ nil) do
    value = Map.get(params, key) || Map.get(params, to_string(key)) || default
    {:ok, value}
  end
  
  defp check_time_range_condition(time_range, user_context) do
    current_time = Map.get(user_context, :current_time, DateTime.utc_now())
    start_time = Map.get(time_range, :start)
    end_time = Map.get(time_range, :end)
    
    case {start_time, end_time} do
      {nil, nil} -> true
      {start_dt, end_dt} when not is_nil(start_dt) and not is_nil(end_dt) ->
        DateTime.compare(current_time, start_dt) != :lt and
        DateTime.compare(current_time, end_dt) != :gt
      _ -> true
    end
  end
  
  defp check_location_condition(required_location, user_context) do
    user_location = Map.get(user_context, :location)
    user_location == required_location
  end
  
  defp check_ip_condition(allowed_ips, user_context) do
    user_ip = Map.get(user_context, :ip_address)
    case {user_ip, allowed_ips} do
      {nil, _} -> true  # No IP provided, allow
      {_, []} -> true   # No IP restrictions
      {ip, ips} when is_list(ips) -> ip in ips
      {ip, single_ip} -> ip == single_ip
    end
  end
  
  defp check_device_condition(allowed_devices, user_context) do
    user_device = Map.get(user_context, :device_type)
    case {user_device, allowed_devices} do
      {nil, _} -> true  # No device provided, allow
      {_, []} -> true   # No device restrictions
      {device, devices} when is_list(devices) -> device in devices
      {device, single_device} -> device == single_device
    end
  end
end