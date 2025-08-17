#!/usr/bin/env elixir

# Demo script for KeywordExtractor gene following enhanced cursor rules
# This demonstrates all the advanced features implemented in the new gene

defmodule KeywordExtractorDemo do
  alias SwarmAI.Genes.Language.KeywordExtractor
  
  def run_demo do
    IO.puts("🧬 SwarmAI KeywordExtractor Gene Demo")
    IO.puts("=" |> String.duplicate(50))
    
    # Test 1: Basic keyword extraction
    IO.puts("\n📝 Test 1: Basic Keyword Extraction")
    test_basic_extraction()
    
    # Test 2: Health check
    IO.puts("\n🏥 Test 2: Health Check")
    test_health_check()
    
    # Test 3: Spec validation
    IO.puts("\n📋 Test 3: Gene Specification")
    test_spec_validation()
    
    # Test 4: Error handling
    IO.puts("\n⚠️  Test 4: Error Handling")
    test_error_handling()
    
    # Test 5: Context propagation
    IO.puts("\n🔗 Test 5: Context Propagation")
    test_context_propagation()
    
    IO.puts("\n✅ Demo completed successfully!")
  end
  
  defp test_basic_extraction do
    sample_text = """
    Machine learning and artificial intelligence are revolutionizing the technology industry.
    Deep learning algorithms analyze vast amounts of data to identify complex patterns.
    Natural language processing enables computers to understand human communication.
    These advanced technologies are transforming healthcare, finance, and education sectors.
    """
    
    input = %{
      text: sample_text,
      max_keywords: 8,
      language: "en",
      include_phrases: true,
      algorithm: :hybrid,
      ctx: %{user_id: "demo_user", session_id: "demo_session"}
    }
    
    case KeywordExtractor.process(input) do
      {:ok, result} ->
        IO.puts("✅ Keywords extracted: #{inspect(result.keywords)}")
        IO.puts("✅ Phrases found: #{inspect(result.phrases)}")
        IO.puts("✅ Top relevance scores:")
        
        result.relevance_scores
        |> Enum.sort_by(fn {_, score} -> score end, :desc)
        |> Enum.take(5)
        |> Enum.each(fn {term, score} ->
          IO.puts("   #{term}: #{score}")
        end)
        
        IO.puts("✅ Metadata: Processing time: #{result.metadata.processing_time_ms}ms")
        IO.puts("✅ Context updated: #{inspect(result.ctx)}")
        
      {:error, reason} ->
        IO.puts("❌ Error: #{inspect(reason)}")
    end
  end
  
  defp test_health_check do
    case KeywordExtractor.health_check() do
      {:ok, health_status} ->
        IO.puts("✅ Health check passed")
        IO.puts("   Status: #{health_status.status}")
        IO.puts("   Version: #{health_status.version}")
        IO.puts("   Test processing time: #{health_status.test_result.processing_time_ms}ms")
        
      {:error, health_error} ->
        IO.puts("❌ Health check failed: #{inspect(health_error)}")
    end
  end
  
  defp test_spec_validation do
    spec = KeywordExtractor.spec()
    
    IO.puts("✅ Gene ID: #{spec.id}")
    IO.puts("✅ Version: #{spec.version}")
    IO.puts("✅ Inputs: #{inspect(spec.inputs)}")
    IO.puts("✅ Outputs: #{inspect(spec.outputs)}")
    IO.puts("✅ Health check supported: #{spec.health_check}")
    IO.puts("✅ Categories: #{inspect(spec.categories)}")
    
    # Test smoke example
    IO.puts("\n🔥 Running smoke test...")
    case KeywordExtractor.process(spec.smoke_example) do
      {:ok, result} ->
        IO.puts("✅ Smoke test passed - extracted #{length(result.keywords)} keywords")
      {:error, reason} ->
        IO.puts("❌ Smoke test failed: #{inspect(reason)}")
    end
  end
  
  defp test_error_handling do
    test_cases = [
      %{description: "Empty text", input: %{text: "", ctx: %{}}},
      %{description: "Missing text", input: %{ctx: %{}}},
      %{description: "Invalid input", input: "not a map"},
      %{description: "Invalid config", input: %{text: "test", max_keywords: -1, ctx: %{}}}
    ]
    
    Enum.each(test_cases, fn %{description: desc, input: input} ->
      case KeywordExtractor.process(input) do
        {:error, reason} ->
          IO.puts("✅ #{desc}: Correctly handled error - #{inspect(reason)}")
        {:ok, _} ->
          IO.puts("⚠️  #{desc}: Expected error but got success")
      end
    end)
  end
  
  defp test_context_propagation do
    initial_ctx = %{
      user_id: "test_user",
      session_id: "test_session", 
      gene_execution_count: 5,
      custom_data: "preserved"
    }
    
    input = %{
      text: "Context propagation test with machine learning keywords",
      max_keywords: 3,
      ctx: initial_ctx
    }
    
    case KeywordExtractor.process(input) do
      {:ok, result} ->
        IO.puts("✅ Context propagated successfully:")
        IO.puts("   Original execution count: #{initial_ctx.gene_execution_count}")
        IO.puts("   Updated execution count: #{result.ctx.gene_execution_count}")
        IO.puts("   Custom data preserved: #{result.ctx.custom_data}")
        IO.puts("   Last gene executed: #{result.ctx.last_gene_executed}")
        
      {:error, reason} ->
        IO.puts("❌ Context propagation test failed: #{inspect(reason)}")
    end
  end
end

# Run the demo
KeywordExtractorDemo.run_demo()