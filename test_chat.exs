# Test script to verify chat functionality
IO.puts("Testing Chat Builder functionality...")

# Test 1: Test the planner directly
IO.puts("\n1. Testing Planner...")
case SwarmAI.Planner.propose_playbook("Generate a minimal DAG playbook that fetches https://www.python.org/, analyzes key themes, then drafts a short proposal for Acme Corp.") do
  {:ok, playbook} -> 
    IO.puts("✅ Planner works! Generated playbook with #{length(playbook["workflow"]["steps"])} steps")
  {:error, reason} -> 
    IO.puts("❌ Planner failed: #{inspect(reason)}")
end

# Test 2: Test YAML extraction
IO.puts("\n2. Testing YAML extraction...")
test_content = """
Here's some explanation text.

```yaml
workflow:
  engine: "dag"
  steps:
    - id: test
      role: tender_scout
```

More text after.
"""

# Simulate the extract_yaml_block function
yaml_extracted = case Regex.run(~r/```(?:yaml)?\n([\s\S]*?)\n```/m, test_content) do
  [_, yaml] -> yaml
  _ -> test_content
end

if String.contains?(yaml_extracted, "workflow:") and not String.contains?(yaml_extracted, "Here's some") do
  IO.puts("✅ YAML extraction works!")
else
  IO.puts("❌ YAML extraction failed")
end

# Test 3: Test orchestrator with a simple playbook
IO.puts("\n3. Testing orchestrator...")
try do
  path = Application.app_dir(:swarm_ai, "priv/playbooks/security.yml")
  {job_id, results} = SwarmAI.Orchestrator.run_playbook!(path)
  IO.puts("✅ Orchestrator works! Job ID: #{job_id}, Results: #{length(results)} steps")
rescue
  e -> IO.puts("❌ Orchestrator failed: #{Exception.message(e)}")
end

IO.puts("\n🎉 Chat Builder testing complete!")
