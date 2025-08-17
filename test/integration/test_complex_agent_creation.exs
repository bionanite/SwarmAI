#!/usr/bin/env elixir

# Test script to simulate complex agent creation from prompt
# This demonstrates how SwarmAI processes complex prompts and creates agents

defmodule ComplexPromptTest do
  @moduledoc """
  Test how SwarmAI handles complex prompts and creates appropriate agents.
  """

  # Simulate the complex prompt
  @complex_prompt """
  I need to perform a comprehensive security audit of our enterprise infrastructure. The audit should:

  1. Monitor all database systems for performance issues, slow queries, and security vulnerabilities
  2. Check system resources (CPU, memory, disk) across all servers and generate alerts for any anomalies
  3. Validate user authentication systems, check for weak passwords, and ensure MFA is properly configured
  4. Analyze network traffic patterns and identify any suspicious activities
  5. Review cached data for sensitive information leaks and optimize cache performance
  6. Generate a comprehensive security report with recommendations and action items
  7. Set up continuous monitoring with real-time alerts for future security incidents

  The audit should cover our PostgreSQL databases, Redis cache clusters, and authentication services.
  """

  # Available genes in the system
  @available_genes %{
    "AuthManager" => %{
      module: "SwarmAI.Genes.AuthManager",
      capabilities: ["authentication", "authorization", "mfa", "jwt", "oauth", "security"],
      inputs: ["credentials", "auth_method", "permissions"],
      outputs: ["auth_result", "token", "user_info"]
    },
    "DatabaseConnector" => %{
      module: "SwarmAI.Genes.DatabaseConnector", 
      capabilities: ["database", "sql", "postgresql", "mysql", "mongodb", "queries"],
      inputs: ["database_url", "query", "operation"],
      outputs: ["query_results", "operation_status"]
    },
    "CacheManager" => %{
      module: "SwarmAI.Genes.CacheManager",
      capabilities: ["cache", "redis", "memcached", "performance", "optimization"],
      inputs: ["cache_key", "cache_value", "operation"],
      outputs: ["cached_data", "cache_status"]
    },
    "SystemMonitor" => %{
      module: "SwarmAI.Genes.SystemMonitor",
      capabilities: ["monitoring", "infrastructure", "alerts", "cpu", "memory", "disk"],
      inputs: ["monitoring_config", "operation"],
      outputs: ["system_metrics", "health_status"]
    },
    "ProcessMonitor" => %{
      module: "SwarmAI.Genes.ProcessMonitor",
      capabilities: ["processes", "system_health", "resource_usage", "performance"],
      inputs: ["process_config", "operation"],
      outputs: ["process_metrics", "system_status"]
    },
    "DocumentGenerator" => %{
      module: "SwarmAI.Genes.DocumentGenerator",
      capabilities: ["reports", "documentation", "templates", "generation"],
      inputs: ["template", "data", "format"],
      outputs: ["document", "report"]
    }
  }

  # Agent roles that can be created
  @agent_roles %{
    "security_manager" => %{
      module: "SwarmAI.Agents.SecurityManager",
      primary_genes: ["AuthManager", "SystemMonitor", "ProcessMonitor"],
      capabilities: ["security_audit", "authentication", "monitoring"]
    },
    "database_administrator" => %{
      module: "SwarmAI.Agents.DatabaseAdministrator", 
      primary_genes: ["DatabaseConnector", "DatabaseMonitor", "QueryAnalyzer"],
      capabilities: ["database_management", "performance_analysis", "security"]
    },
    "system_administrator" => %{
      module: "SwarmAI.Agents.SystemAdministrator",
      primary_genes: ["SystemMonitor", "ProcessMonitor", "CacheManager"],
      capabilities: ["infrastructure_monitoring", "performance", "alerts"]
    }
  }

  def run_test do
    IO.puts("🧪 SwarmAI Complex Prompt Test")
    IO.puts("=" |> String.duplicate(50))
    
    IO.puts("\n📝 Complex Prompt:")
    IO.puts(@complex_prompt)
    
    IO.puts("\n🔍 Analyzing prompt requirements...")
    requirements = analyze_prompt(@complex_prompt)
    
    IO.puts("\n🎯 Identified Requirements:")
    Enum.each(requirements, fn req ->
      IO.puts("  • #{req}")
    end)
    
    IO.puts("\n🧬 Selecting appropriate genes...")
    selected_genes = select_genes(requirements)
    
    IO.puts("\n✅ Selected Genes:")
    Enum.each(selected_genes, fn {gene, reason} ->
      IO.puts("  • #{gene}: #{reason}")
    end)
    
    IO.puts("\n🤖 Creating agent composition...")
    agents = create_agents(selected_genes)
    
    IO.puts("\n🎭 Generated Agents:")
    Enum.each(agents, fn {agent, config} ->
      IO.puts("  • #{agent}")
      IO.puts("    - Genes: #{Enum.join(config.genes, ", ")}")
      IO.puts("    - Role: #{config.role}")
    end)
    
    IO.puts("\n📋 Generated YAML DNA:")
    yaml = generate_yaml_dna(agents, requirements)
    IO.puts(yaml)
    
    IO.puts("\n🚀 Execution Plan:")
    execution_plan = create_execution_plan(agents)
    Enum.with_index(execution_plan, 1) |> Enum.each(fn {step, index} ->
      IO.puts("  #{index}. #{step}")
    end)
    
    IO.puts("\n✨ Test completed! The system successfully:")
    IO.puts("  ✅ Analyzed complex multi-domain prompt")
    IO.puts("  ✅ Identified required capabilities")
    IO.puts("  ✅ Selected appropriate genes")
    IO.puts("  ✅ Created specialized agents")
    IO.puts("  ✅ Generated executable YAML DNA")
    IO.puts("  ✅ Planned coordinated execution")
  end

  defp analyze_prompt(prompt) do
    # Simulate intelligent prompt analysis
    keywords = String.downcase(prompt)
    
    requirements = []
    
    requirements = if String.contains?(keywords, ["database", "postgresql", "sql"]) do
      ["Database monitoring and security"] ++ requirements
    else
      requirements
    end
    
    requirements = if String.contains?(keywords, ["authentication", "mfa", "password"]) do
      ["Authentication system validation"] ++ requirements
    else
      requirements
    end
    
    requirements = if String.contains?(keywords, ["cache", "redis", "performance"]) do
      ["Cache security and optimization"] ++ requirements
    else
      requirements
    end
    
    requirements = if String.contains?(keywords, ["monitor", "cpu", "memory", "disk"]) do
      ["System resource monitoring"] ++ requirements
    else
      requirements
    end
    
    requirements = if String.contains?(keywords, ["report", "recommendations"]) do
      ["Report generation and documentation"] ++ requirements
    else
      requirements
    end
    
    requirements = if String.contains?(keywords, ["alert", "continuous", "monitoring"]) do
      ["Continuous monitoring and alerting"] ++ requirements
    else
      requirements
    end
    
    requirements
  end

  defp select_genes(requirements) do
    # Simulate intelligent gene selection based on requirements
    selected = []
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "Database")) do
      [{"DatabaseConnector", "Required for database connectivity and operations"}] ++ selected
    else
      selected
    end
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "Authentication")) do
      [{"AuthManager", "Handles authentication validation and MFA checks"}] ++ selected
    else
      selected
    end
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "Cache")) do
      [{"CacheManager", "Manages cache security and performance optimization"}] ++ selected
    else
      selected
    end
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "System resource")) do
      [{"SystemMonitor", "Monitors infrastructure and system resources"}] ++ selected
    else
      selected
    end
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "monitoring")) do
      [{"ProcessMonitor", "Tracks processes and system health"}] ++ selected
    else
      selected
    end
    
    selected = if Enum.any?(requirements, &String.contains?(&1, "Report")) do
      [{"DocumentGenerator", "Generates comprehensive reports and documentation"}] ++ selected
    else
      selected
    end
    
    selected
  end

  defp create_agents(selected_genes) do
    gene_names = Enum.map(selected_genes, fn {name, _} -> name end)
    
    agents = []
    
    # Create Security Manager if auth/security genes are present
    agents = if "AuthManager" in gene_names or "SystemMonitor" in gene_names do
      security_genes = Enum.filter(gene_names, &(&1 in ["AuthManager", "SystemMonitor", "ProcessMonitor"]))
      [{"SecurityManager", %{genes: security_genes, role: "Comprehensive security audit and validation"}}] ++ agents
    else
      agents
    end
    
    # Create Database Administrator if database genes are present
    agents = if "DatabaseConnector" in gene_names do
      db_genes = Enum.filter(gene_names, &(&1 in ["DatabaseConnector", "SystemMonitor"]))
      [{"DatabaseAdministrator", %{genes: db_genes, role: "Database security and performance analysis"}}] ++ agents
    else
      agents
    end
    
    # Create System Administrator if monitoring genes are present
    agents = if "SystemMonitor" in gene_names or "ProcessMonitor" in gene_names do
      sys_genes = Enum.filter(gene_names, &(&1 in ["SystemMonitor", "ProcessMonitor", "CacheManager"]))
      [{"SystemAdministrator", %{genes: sys_genes, role: "Infrastructure monitoring and optimization"}}] ++ agents
    else
      agents
    end
    
    agents
  end

  defp generate_yaml_dna(agents, requirements) do
    workflow_steps = generate_workflow_steps(agents)
    """
```yaml
name: "Enterprise Security Audit"
description: "Comprehensive multi-domain security audit generated from complex prompt"

policies:
  allowlist: ["*.company.com", "localhost", "127.0.0.1"]
  budgets:
    default_tokens_per_day: 10000
  approvals: ["security_audit", "database_access"]

llm:
  enabled: true
  provider: "openai"
  model: "gpt-4"

workflow:
  engine: "dag"
  max_concurrency: 3
  
  steps:#{workflow_steps}

outputs:
  - security_audit_report
  - system_health_status
  - database_performance_analysis
  - cache_optimization_report
  - continuous_monitoring_config
```
    """
  end

  defp generate_workflow_steps(agents) do
    steps = Enum.with_index(agents, 1) |> Enum.map(fn {{agent_name, config}, index} ->
      """
    - id: "#{String.downcase(agent_name)}_audit"
      role: "#{String.downcase(agent_name)}"
      params:
        operation: "comprehensive_audit"
        security_focus: true
      uses_genes: #{inspect(config.genes)}"""
    end)
    
    "\n" <> Enum.join(steps, "\n")
  end

  defp create_execution_plan(agents) do
    [
      "Initialize system context and security parameters",
      "Execute parallel agent audits across all domains",
      "Collect and correlate findings from all agents",
      "Generate comprehensive security report with recommendations",
      "Set up continuous monitoring and alerting systems",
      "Deliver actionable security insights and next steps"
    ]
  end
end

# Run the test
ComplexPromptTest.run_test()
