defmodule SwarmAI.Genes.TemplateProcessor do
  @moduledoc """
  Atomic Gene: Universal Template Processing Operations
  
  Pure functional unit for processing templates with dynamic content substitution.
  Provides atomic template capabilities that agents can compose for business workflows.
  
  ## Gene Classification: ATOMIC ✓
  - Single responsibility: Template processing and content generation
  - Cross-industry compatible: Universal template operations
  - No business logic: Pure template processing functions
  - Stateless operations: No workflow orchestration
  
  ## Supported Operations:
  - `process_template`: Process template with variable substitution
  - `validate_template`: Validate template syntax and variables
  - `extract_variables`: Extract variable placeholders from template
  - `process_batch_templates`: Process multiple templates with data sets
  - `merge_templates`: Combine multiple templates into one
  - `conditional_processing`: Process templates with conditional logic
  - `loop_processing`: Process templates with iterative content
  - `format_content`: Apply formatting to processed content
  - `sanitize_output`: Sanitize and clean processed output
  - `convert_format`: Convert between template formats
  
  ## Template Formats:
  - Mustache-style: {{variable}}
  - Handlebars-style: {{#if variable}}...{{/if}}
  - Custom delimiters: <%= variable %>
  - Plain substitution: $variable or ${variable}
  
  ## Example Usage:
  ```elixir
  # Basic template processing
  SwarmAI.Genes.TemplateProcessor.execute(%{
    operation: "process_template",
    template: "Hello {{name}}, your order #{{order_id}} is {{status}}.",
    data: %{
      name: "John Doe",
      order_id: "12345",
      status: "confirmed"
    },
    format: "mustache"
  })
  
  # Conditional template processing
  SwarmAI.Genes.TemplateProcessor.execute(%{
    operation: "conditional_processing",
    template: "{{#if premium}}Premium features available{{else}}Upgrade to premium{{/if}}",
    data: %{premium: true},
    format: "handlebars"
  })
  ```
  """
  
  use SwarmAI.Genes.BaseBehaviour
  
  require Logger
  
  @doc """
  Execute template processing operations
  """
  def execute(%{operation: operation} = params) when is_binary(operation) do
    Logger.info("TemplateProcessor executing operation: #{operation}")
    
    try do
      result = case operation do
        "process_template" -> execute_template_operation(operation, params)
        "validate_template" -> execute_template_operation(operation, params)
        "extract_variables" -> execute_template_operation(operation, params)
        "process_batch_templates" -> execute_template_operation(operation, params)
        "merge_templates" -> execute_template_operation(operation, params)
        "conditional_processing" -> execute_template_operation(operation, params)
        "loop_processing" -> execute_template_operation(operation, params)
        "format_content" -> execute_template_operation(operation, params)
        "sanitize_output" -> execute_template_operation(operation, params)
        "convert_format" -> execute_template_operation(operation, params)
        _ -> {:error, "Unknown operation: #{operation}"}
      end
      
      Logger.info("TemplateProcessor operation #{operation} completed")
      result
    rescue
      e ->
        Logger.error("TemplateProcessor operation failed: #{inspect(e)}")
        {:error, "Template processing operation failed: #{Exception.message(e)}"}
    end
  end
  
  def execute(params) do
    Logger.error("TemplateProcessor requires 'operation' parameter: #{inspect(params)}")
    {:error, "Missing required parameter: operation"}
  end
  
  # Private template operation implementations
  
  defp execute_template_operation("process_template", %{template: template, data: data} = params) do
    with {:ok, format} <- get_param(params, :format, "mustache"),
         {:ok, options} <- get_param(params, :options, %{}) do
      
      processed_content = case format do
        "mustache" -> process_mustache_template(template, data, options)
        "handlebars" -> process_handlebars_template(template, data, options)
        "custom" -> process_custom_template(template, data, options)
        "plain" -> process_plain_template(template, data, options)
        _ -> {:error, "Unsupported template format: #{format}"}
      end
      
      case processed_content do
        {:error, reason} -> {:error, reason}
        content ->
          # Extract processing statistics
          original_length = String.length(template)
          processed_length = String.length(content)
          variables_used = extract_used_variables(template, data, format)
          
          {:ok, %{
            processed_content: content,
            template_format: format,
            original_template: template,
            data_used: data,
            statistics: %{
              original_length: original_length,
              processed_length: processed_length,
              expansion_ratio: if(original_length > 0, do: processed_length / original_length, else: 1),
              variables_substituted: length(variables_used),
              variables_used: variables_used
            }
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("validate_template", %{template: template} = params) do
    with {:ok, format} <- get_param(params, :format, "mustache") do
      
      validation_results = case format do
        "mustache" -> validate_mustache_template(template)
        "handlebars" -> validate_handlebars_template(template)
        "custom" -> validate_custom_template(template, params)
        "plain" -> validate_plain_template(template)
        _ -> [{:error, "Unsupported template format: #{format}"}]
      end
      
      errors = Enum.filter(validation_results, fn 
        {:error, _} -> true
        _ -> false
      end)
      
      warnings = Enum.filter(validation_results, fn 
        {:warning, _} -> true
        _ -> false
      end)
      
      is_valid = length(errors) == 0
      
      {:ok, %{
        is_valid: is_valid,
        template: template,
        format: format,
        errors: Enum.map(errors, fn {:error, msg} -> msg end),
        warnings: Enum.map(warnings, fn {:warning, msg} -> msg end),
        validation_summary: %{
          total_issues: length(errors) + length(warnings),
          error_count: length(errors),
          warning_count: length(warnings)
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("extract_variables", %{template: template} = params) do
    with {:ok, format} <- get_param(params, :format, "mustache") do
      
      variables = case format do
        "mustache" -> extract_mustache_variables(template)
        "handlebars" -> extract_handlebars_variables(template)
        "custom" -> extract_custom_variables(template, params)
        "plain" -> extract_plain_variables(template)
        _ -> {:error, "Unsupported template format: #{format}"}
      end
      
      case variables do
        {:error, reason} -> {:error, reason}
        var_list ->
          # Categorize variables
          {simple_vars, conditional_vars, loop_vars} = categorize_variables(var_list, format)
          
          {:ok, %{
            template: template,
            format: format,
            variables: %{
              all: var_list,
              simple: simple_vars,
              conditional: conditional_vars,
              loops: loop_vars
            },
            statistics: %{
              total_variables: length(var_list),
              unique_variables: length(Enum.uniq(var_list)),
              simple_count: length(simple_vars),
              conditional_count: length(conditional_vars),
              loop_count: length(loop_vars)
            }
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("process_batch_templates", %{templates: templates, data_sets: data_sets} = params) do
    with {:ok, format} <- get_param(params, :format, "mustache"),
         {:ok, options} <- get_param(params, :options, %{}) do
      
      if length(templates) == length(data_sets) do
        results = Enum.zip(templates, data_sets)
                  |> Enum.with_index()
                  |> Enum.map(fn {{template, data}, index} ->
                    case execute_template_operation("process_template", %{
                      template: template,
                      data: data,
                      format: format,
                      options: options
                    }) do
                      {:ok, result} -> Map.put(result, :index, index)
                      {:error, reason} -> %{index: index, error: reason, template: template, data: data}
                    end
                  end)
        
        successful_results = Enum.filter(results, fn result -> not Map.has_key?(result, :error) end)
        failed_results = Enum.filter(results, fn result -> Map.has_key?(result, :error) end)
        
        {:ok, %{
          results: results,
          successful_count: length(successful_results),
          failed_count: length(failed_results),
          success_rate: length(successful_results) / length(results) * 100,
          failed_results: failed_results
        }}
      else
        {:error, "Number of templates must match number of data sets"}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("merge_templates", %{templates: templates} = params) do
    with {:ok, separator} <- get_param(params, :separator, "\n"),
         {:ok, merge_strategy} <- get_param(params, :merge_strategy, "concatenate") do
      
      merged_template = case merge_strategy do
        "concatenate" ->
          Enum.join(templates, separator)
        
        "sections" ->
          templates
          |> Enum.with_index()
          |> Enum.map(fn {template, index} ->
            "{{#section_#{index}}}#{template}{{/section_#{index}}}"
          end)
          |> Enum.join(separator)
        
        "conditional" ->
          templates
          |> Enum.with_index()
          |> Enum.map(fn {template, index} ->
            "{{#if use_template_#{index}}}#{template}{{/if}}"
          end)
          |> Enum.join(separator)
      end
      
      # Extract merged variables
      all_variables = templates
                      |> Enum.flat_map(fn template ->
                        case extract_mustache_variables(template) do
                          {:error, _} -> []
                          vars -> vars
                        end
                      end)
                      |> Enum.uniq()
      
      {:ok, %{
        merged_template: merged_template,
        merge_strategy: merge_strategy,
        separator: separator,
        original_templates: templates,
        merged_variables: all_variables,
        statistics: %{
          template_count: length(templates),
          total_original_length: Enum.reduce(templates, 0, fn t, acc -> acc + String.length(t) end),
          merged_length: String.length(merged_template),
          unique_variables: length(all_variables)
        }
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("conditional_processing", %{template: template, data: data} = params) do
    with {:ok, format} <- get_param(params, :format, "handlebars") do
      
      # Process conditional logic in templates
      processed_content = case format do
        "handlebars" -> process_handlebars_conditionals(template, data)
        "mustache" -> process_mustache_conditionals(template, data)
        _ -> {:error, "Conditional processing not supported for format: #{format}"}
      end
      
      case processed_content do
        {:error, reason} -> {:error, reason}
        content ->
          # Analyze conditional processing
          conditions_found = extract_conditional_blocks(template, format)
          conditions_evaluated = evaluate_conditions(conditions_found, data)
          
          {:ok, %{
            processed_content: content,
            template_format: format,
            original_template: template,
            data_used: data,
            conditional_analysis: %{
              conditions_found: conditions_found,
              conditions_evaluated: conditions_evaluated,
              active_conditions: Enum.filter(conditions_evaluated, fn {_, result} -> result end)
            }
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("loop_processing", %{template: template, data: data} = params) do
    with {:ok, format} <- get_param(params, :format, "handlebars") do
      
      # Process loop constructs in templates
      processed_content = case format do
        "handlebars" -> process_handlebars_loops(template, data)
        "mustache" -> process_mustache_loops(template, data)
        _ -> {:error, "Loop processing not supported for format: #{format}"}
      end
      
      case processed_content do
        {:error, reason} -> {:error, reason}
        content ->
          # Analyze loop processing
          loops_found = extract_loop_blocks(template, format)
          loop_iterations = calculate_loop_iterations(loops_found, data)
          
          {:ok, %{
            processed_content: content,
            template_format: format,
            original_template: template,
            data_used: data,
            loop_analysis: %{
              loops_found: loops_found,
              total_iterations: Enum.sum(Enum.map(loop_iterations, fn {_, count} -> count end)),
              loop_iterations: loop_iterations
            }
          }}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("format_content", %{content: content} = params) do
    with {:ok, formatting_rules} <- get_param(params, :formatting_rules, []) do
      
      formatted_content = Enum.reduce(formatting_rules, content, fn rule, acc_content ->
        apply_formatting_rule(acc_content, rule)
      end)
      
      {:ok, %{
        original_content: content,
        formatted_content: formatted_content,
        formatting_rules: formatting_rules,
        changes_applied: length(formatting_rules)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("sanitize_output", %{content: content} = params) do
    with {:ok, sanitization_rules} <- get_param(params, :sanitization_rules, ["html", "trim"]) do
      
      sanitized_content = Enum.reduce(sanitization_rules, content, fn rule, acc_content ->
        apply_sanitization_rule(acc_content, rule)
      end)
      
      {:ok, %{
        original_content: content,
        sanitized_content: sanitized_content,
        sanitization_rules: sanitization_rules,
        original_length: String.length(content),
        sanitized_length: String.length(sanitized_content)
      }}
    else
      {:error, reason} -> {:error, reason}
    end
  end
  
  defp execute_template_operation("convert_format", %{template: template, from_format: from_format, to_format: to_format} = _params) do
    converted_template = case {from_format, to_format} do
      {"mustache", "handlebars"} -> convert_mustache_to_handlebars(template)
      {"handlebars", "mustache"} -> convert_handlebars_to_mustache(template)
      {"plain", "mustache"} -> convert_plain_to_mustache(template)
      {"mustache", "plain"} -> convert_mustache_to_plain(template)
      {same, same} -> template  # No conversion needed
      _ -> {:error, "Conversion from #{from_format} to #{to_format} not supported"}
    end
    
    case converted_template do
      {:error, reason} -> {:error, reason}
      converted ->
        {:ok, %{
          original_template: template,
          converted_template: converted,
          from_format: from_format,
          to_format: to_format,
          conversion_successful: true
        }}
    end
  end
  
  # Template processing implementations
  
  defp process_mustache_template(template, data, _options) do
    # Simple mustache-style template processing: {{variable}}
    Regex.replace(~r/\{\{([^}]+)\}\}/, template, fn _, var_name ->
      var_key = String.trim(var_name)
      get_nested_value(data, var_key) |> to_string()
    end)
  end
  
  defp process_handlebars_template(template, data, _options) do
    # More complex handlebars processing with conditionals and loops
    template
    |> process_handlebars_conditionals(data)
    |> process_handlebars_loops(data)
    |> process_mustache_template(data, %{})  # Final variable substitution
  end
  
  defp process_custom_template(template, data, options) do
    delimiters = Map.get(options, :delimiters, %{start: "<%=", end: "%>"})
    
    start_delim = Regex.escape(delimiters.start)
    end_delim = Regex.escape(delimiters.end)
    pattern = ~r/#{start_delim}\s*([^#{end_delim}]+)\s*#{end_delim}/
    
    Regex.replace(pattern, template, fn _, var_name ->
      var_key = String.trim(var_name)
      get_nested_value(data, var_key) |> to_string()
    end)
  end
  
  defp process_plain_template(template, data, _options) do
    # Process $variable and ${variable} patterns
    template
    |> String.replace(~r/\$\{([^}]+)\}/, fn _, var_name ->
      var_key = String.trim(var_name)
      get_nested_value(data, var_key) |> to_string()
    end)
    |> String.replace(~r/\$([a-zA-Z_][a-zA-Z0-9_]*)/, fn _, var_name ->
      get_nested_value(data, var_name) |> to_string()
    end)
  end
  
  defp process_handlebars_conditionals(template, data) do
    # Process {{#if condition}}...{{else}}...{{/if}} blocks
    Regex.replace(~r/\{\{#if\s+([^}]+)\}\}(.*?)\{\{else\}\}(.*?)\{\{\/if\}\}/s, template, fn _, condition, if_content, else_content ->
      condition_key = String.trim(condition)
      if is_truthy(get_nested_value(data, condition_key)) do
        if_content
      else
        else_content
      end
    end)
    |> then(fn content ->
      # Process {{#if condition}}...{{/if}} blocks (without else)
      Regex.replace(~r/\{\{#if\s+([^}]+)\}\}(.*?)\{\{\/if\}\}/s, content, fn _, condition, if_content ->
        condition_key = String.trim(condition)
        if is_truthy(get_nested_value(data, condition_key)) do
          if_content
        else
          ""
        end
      end)
    end)
  end
  
  defp process_mustache_conditionals(template, data) do
    # Process {{#condition}}...{{/condition}} blocks (mustache style)
    Regex.replace(~r/\{\{#([^}]+)\}\}(.*?)\{\{\/\1\}\}/s, template, fn _, condition, content ->
      condition_key = String.trim(condition)
      if is_truthy(get_nested_value(data, condition_key)) do
        content
      else
        ""
      end
    end)
  end
  
  defp process_handlebars_loops(template, data) do
    # Process {{#each array}}...{{/each}} blocks
    Regex.replace(~r/\{\{#each\s+([^}]+)\}\}(.*?)\{\{\/each\}\}/s, template, fn _, array_name, loop_content ->
      array_key = String.trim(array_name)
      array_data = get_nested_value(data, array_key)
      
      case array_data do
        list when is_list(list) ->
          list
          |> Enum.with_index()
          |> Enum.map(fn {item, index} ->
            # Create context with item data and loop variables
            loop_context = Map.merge(data, %{
              "this" => item,
              "@index" => index,
              "@first" => index == 0,
              "@last" => index == length(list) - 1
            })
            
            process_mustache_template(loop_content, loop_context, %{})
          end)
          |> Enum.join("")
        
        _ -> ""  # Not an array, render nothing
      end
    end)
  end
  
  defp process_mustache_loops(template, data) do
    # Process {{#array}}...{{/array}} blocks (mustache style)
    Regex.replace(~r/\{\{#([^}]+)\}\}(.*?)\{\{\/\1\}\}/s, template, fn _, array_name, loop_content ->
      array_key = String.trim(array_name)
      array_data = get_nested_value(data, array_key)
      
      case array_data do
        list when is_list(list) ->
          Enum.map(list, fn item ->
            item_context = if is_map(item) do
              Map.merge(data, item)
            else
              Map.put(data, ".", item)
            end
            
            process_mustache_template(loop_content, item_context, %{})
          end)
          |> Enum.join("")
        
        _ -> ""
      end
    end)
  end
  
  # Variable extraction implementations
  
  defp extract_mustache_variables(template) do
    Regex.scan(~r/\{\{([^}]+)\}\}/, template)
    |> Enum.map(fn [_, var_name] -> String.trim(var_name) end)
    |> Enum.uniq()
  end
  
  defp extract_handlebars_variables(template) do
    # Extract all variable references including conditionals and loops
    mustache_vars = extract_mustache_variables(template)
    
    # Extract conditional variables
    conditional_vars = Regex.scan(~r/\{\{#if\s+([^}]+)\}\}/, template)
                       |> Enum.map(fn [_, var_name] -> String.trim(var_name) end)
    
    # Extract loop variables
    loop_vars = Regex.scan(~r/\{\{#each\s+([^}]+)\}\}/, template)
                |> Enum.map(fn [_, var_name] -> String.trim(var_name) end)
    
    (mustache_vars ++ conditional_vars ++ loop_vars)
    |> Enum.uniq()
    |> Enum.reject(&String.starts_with?(&1, "@"))  # Remove loop meta variables
  end
  
  defp extract_custom_variables(template, params) do
    options = Map.get(params, :options, %{})
    delimiters = Map.get(options, :delimiters, %{start: "<%=", end: "%>"})
    
    start_delim = Regex.escape(delimiters.start)
    end_delim = Regex.escape(delimiters.end)
    pattern = ~r/#{start_delim}\s*([^#{end_delim}]+)\s*#{end_delim}/
    
    Regex.scan(pattern, template)
    |> Enum.map(fn [_, var_name] -> String.trim(var_name) end)
    |> Enum.uniq()
  end
  
  defp extract_plain_variables(template) do
    # Extract ${variable} and $variable patterns
    brace_vars = Regex.scan(~r/\$\{([^}]+)\}/, template)
                 |> Enum.map(fn [_, var_name] -> String.trim(var_name) end)
    
    simple_vars = Regex.scan(~r/\$([a-zA-Z_][a-zA-Z0-9_]*)/, template)
                  |> Enum.map(fn [_, var_name] -> var_name end)
    
    (brace_vars ++ simple_vars) |> Enum.uniq()
  end
  
  # Template validation implementations
  
  defp validate_mustache_template(template) do
    results = []
    
    # Check for unmatched braces
    results = results ++ check_mustache_braces(template)
    
    # Check for valid variable names
    variables = extract_mustache_variables(template)
    results = results ++ validate_variable_names(variables)
    
    results
  end
  
  defp validate_handlebars_template(template) do
    results = validate_mustache_template(template)
    
    # Check for unmatched block helpers
    results = results ++ check_handlebars_blocks(template)
    
    results
  end
  
  defp validate_custom_template(template, params) do
    options = Map.get(params, :options, %{})
    delimiters = Map.get(options, :delimiters, %{start: "<%=", end: "%>"})
    
    # Check for unmatched custom delimiters
    start_count = String.split(template, delimiters.start) |> length() |> Kernel.-(1)
    end_count = String.split(template, delimiters.end) |> length() |> Kernel.-(1)
    
    if start_count != end_count do
      [{:error, "Unmatched custom delimiters: #{start_count} start vs #{end_count} end"}]
    else
      []
    end
  end
  
  defp validate_plain_template(template) do
    # Basic validation for plain templates
    variables = extract_plain_variables(template)
    validate_variable_names(variables)
  end
  
  defp check_mustache_braces(template) do
    open_count = String.split(template, "{{") |> length() |> Kernel.-(1)
    close_count = String.split(template, "}}") |> length() |> Kernel.-(1)
    
    if open_count != close_count do
      [{:error, "Unmatched mustache braces: #{open_count} open vs #{close_count} close"}]
    else
      []
    end
  end
  
  defp check_handlebars_blocks(template) do
    # Check for matching opening and closing block helpers
    if_opens = length(Regex.scan(~r/\{\{#if\s+[^}]+\}\}/, template))
    if_closes = length(Regex.scan(~r/\{\{\/if\}\}/, template))
    
    each_opens = length(Regex.scan(~r/\{\{#each\s+[^}]+\}\}/, template))
    each_closes = length(Regex.scan(~r/\{\{\/each\}\}/, template))
    
    results = []
    
    results = if if_opens != if_closes do
      [{:error, "Unmatched {{#if}} blocks: #{if_opens} open vs #{if_closes} close"} | results]
    else
      results
    end
    
    results = if each_opens != each_closes do
      [{:error, "Unmatched {{#each}} blocks: #{each_opens} open vs #{each_closes} close"} | results]
    else
      results
    end
    
    results
  end
  
  defp validate_variable_names(variables) do
    Enum.filter(variables, fn var_name ->
      not Regex.match?(~r/^[a-zA-Z_][a-zA-Z0-9_.]*$/, var_name)
    end)
    |> Enum.map(fn invalid_var ->
      {:warning, "Potentially invalid variable name: #{invalid_var}"}
    end)
  end
  
  # Helper functions
  
  defp get_param(params, key, default \\ nil) do
    value = Map.get(params, key) || Map.get(params, to_string(key)) || default
    {:ok, value}
  end
  
  defp get_nested_value(data, key_path) when is_map(data) do
    case String.contains?(key_path, ".") do
      true ->
        keys = String.split(key_path, ".")
        Enum.reduce(keys, data, fn key, acc ->
          case acc do
            map when is_map(map) -> Map.get(map, key) || Map.get(map, String.to_atom(key))
            _ -> nil
          end
        end)
      false ->
        Map.get(data, key_path) || Map.get(data, String.to_atom(key_path))
    end
  end
  
  defp get_nested_value(_, _), do: nil
  
  defp extract_used_variables(template, data, format) do
    all_variables = case format do
      "mustache" -> extract_mustache_variables(template)
      "handlebars" -> extract_handlebars_variables(template)
      "plain" -> extract_plain_variables(template)
      _ -> []
    end
    
    Enum.filter(all_variables, fn var ->
      get_nested_value(data, var) != nil
    end)
  end
  
  defp categorize_variables(variables, format) do
    case format do
      "handlebars" ->
        simple = Enum.reject(variables, fn var ->
          String.contains?(var, "#") || String.contains?(var, "/")
        end)
        conditional = Enum.filter(variables, &String.contains?(&1, "if"))
        loops = Enum.filter(variables, &String.contains?(&1, "each"))
        {simple, conditional, loops}
      
      _ ->
        {variables, [], []}  # Most formats only have simple variables
    end
  end
  
  defp is_truthy(nil), do: false
  defp is_truthy(false), do: false
  defp is_truthy(""), do: false
  defp is_truthy([]), do: false
  defp is_truthy(%{} = map) when map_size(map) == 0, do: false
  defp is_truthy(0), do: false
  defp is_truthy(_), do: true
  
  defp extract_conditional_blocks(template, "handlebars") do
    Regex.scan(~r/\{\{#if\s+([^}]+)\}\}/, template)
    |> Enum.map(fn [_, condition] -> String.trim(condition) end)
  end
  
  defp extract_conditional_blocks(template, "mustache") do
    Regex.scan(~r/\{\{#([^}]+)\}\}.*?\{\{\/\1\}\}/s, template)
    |> Enum.map(fn [_, condition] -> String.trim(condition) end)
  end
  
  defp extract_conditional_blocks(_, _), do: []
  
  defp evaluate_conditions(conditions, data) do
    Enum.map(conditions, fn condition ->
      {condition, is_truthy(get_nested_value(data, condition))}
    end)
  end
  
  defp extract_loop_blocks(template, "handlebars") do
    Regex.scan(~r/\{\{#each\s+([^}]+)\}\}/, template)
    |> Enum.map(fn [_, array_name] -> String.trim(array_name) end)
  end
  
  defp extract_loop_blocks(template, "mustache") do
    Regex.scan(~r/\{\{#([^}]+)\}\}.*?\{\{\/\1\}\}/s, template)
    |> Enum.map(fn [_, array_name] -> String.trim(array_name) end)
    |> Enum.filter(fn name ->
      # In mustache, loops use arrays, so check if the data is an array
      true  # Simplified - would need data context to determine
    end)
  end
  
  defp extract_loop_blocks(_, _), do: []
  
  defp calculate_loop_iterations(loops, data) do
    Enum.map(loops, fn loop_var ->
      array_data = get_nested_value(data, loop_var)
      count = case array_data do
        list when is_list(list) -> length(list)
        _ -> 0
      end
      {loop_var, count}
    end)
  end
  
  defp apply_formatting_rule(content, rule) do
    case rule do
      %{type: "uppercase"} -> String.upcase(content)
      %{type: "lowercase"} -> String.downcase(content)
      %{type: "trim"} -> String.trim(content)
      %{type: "replace", pattern: pattern, replacement: replacement} ->
        String.replace(content, pattern, replacement)
      %{type: "regex_replace", pattern: pattern, replacement: replacement} ->
        Regex.replace(~r/#{pattern}/, content, replacement)
      _ -> content
    end
  end
  
  defp apply_sanitization_rule(content, rule) do
    case rule do
      "html" -> 
        content
        |> String.replace("<", "&lt;")
        |> String.replace(">", "&gt;")
        |> String.replace("&", "&amp;")
        |> String.replace("\"", "&quot;")
        |> String.replace("'", "&#x27;")
      
      "trim" -> String.trim(content)
      
      "remove_newlines" -> String.replace(content, ~r/\r?\n/, " ")
      
      "collapse_whitespace" -> 
        content
        |> String.replace(~r/\s+/, " ")
        |> String.trim()
      
      "remove_special_chars" -> 
        String.replace(content, ~r/[^\w\s]/, "")
      
      _ -> content
    end
  end
  
  # Format conversion functions
  
  defp convert_mustache_to_handlebars(template) do
    # Basic conversion - mustache is mostly compatible with handlebars
    template
  end
  
  defp convert_handlebars_to_mustache(template) do
    # Remove handlebars-specific features
    template
    |> String.replace(~r/\{\{#if\s+([^}]+)\}\}(.*?)\{\{else\}\}(.*?)\{\{\/if\}\}/s, "{{#\\1}}\\2{{/\\1}}")
    |> String.replace(~r/\{\{#each\s+([^}]+)\}\}/, "{{#\\1}}")
    |> String.replace(~r/\{\{\/each\}\}/, "")
  end
  
  defp convert_plain_to_mustache(template) do
    template
    |> String.replace(~r/\$\{([^}]+)\}/, "{{\\1}}")
    |> String.replace(~r/\$([a-zA-Z_][a-zA-Z0-9_]*)/, "{{\\1}}")
  end
  
  defp convert_mustache_to_plain(template) do
    String.replace(template, ~r/\{\{([^}]+)\}\}/, "$\\1")
  end
end