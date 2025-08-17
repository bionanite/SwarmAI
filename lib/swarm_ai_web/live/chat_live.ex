defmodule SwarmAIWeb.ChatLive do
  use SwarmAIWeb, :live_view

  alias SwarmAI.Orchestrator
  alias SwarmAI.LLM.Providers.{OpenAI, Anthropic}

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(
       messages: [
         %{role: :assistant, content: intro_message()}
       ],
       input: "",
       thinking: false,
       last_yaml: nil
     )}
  end

  @impl true
  def handle_event("update_input", %{"input" => input}, socket) do
    {:noreply, assign(socket, input: input)}
  end

  @impl true
  def handle_event("send", %{"input" => input}, socket) do
    IO.puts("ChatLive: Received message: #{input}")
    message = String.trim(input)
    case message do
      "" -> {:noreply, socket}
      _ ->
        user_msg = %{role: :user, content: message}
        messages = socket.assigns.messages ++ [user_msg]

        socket = assign(socket, messages: messages, input: "", thinking: true)
        send(self(), {:llm_reply, messages})
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("save_yaml", _params, socket) do
    case socket.assigns.last_yaml do
      nil -> {:noreply, socket}
      yaml ->
        path = save_yaml!(yaml)
        msg = %{role: :assistant, content: "Saved DNA to #{path}"}
        {:noreply, assign(socket, messages: socket.assigns.messages ++ [msg])}
    end
  end

  @impl true
  def handle_event("run_yaml", _params, socket) do
    case socket.assigns.last_yaml do
      nil -> {:noreply, socket}
      yaml ->
        path = save_yaml!(yaml)
        result = run_playbook_safe(path)
        msg = %{role: :assistant, content: format_result(result, path)}
        {:noreply, assign(socket, messages: socket.assigns.messages ++ [msg])}
    end
  end

  @impl true
  def handle_info({:llm_reply, messages}, socket) do
    reply = llm_reply(messages)
    {clean_reply, maybe_yaml} = extract_yaml(reply)

    new_msgs = socket.assigns.messages ++ [%{role: :assistant, content: clean_reply}]

    {:noreply,
     socket
     |> assign(messages: new_msgs, thinking: false, last_yaml: maybe_yaml)}
  end

  defp save_yaml!(yaml) do
    File.mkdir_p!("priv/playbooks")
    ts = System.system_time(:second)
    path = "priv/playbooks/chat_#{ts}.yml"
    File.write!(path, yaml)
    path
  end

  defp run_playbook_safe(path) do
    try do
      Orchestrator.run_playbook!(path, nil)
    rescue
      e -> {:error, Exception.message(e)}
    end
  end

  defp format_result({:error, reason}, path), do: "Failed running #{path}: #{inspect(reason)}"
  defp format_result(result, path), do: "Ran #{path}. Result: #{inspect(result)}"

  defp llm_reply(messages) do
    system = system_prompt()
    prompt = render_prompt(system, messages)

    case choose_provider() do
      {:openai, key, model} ->
        case OpenAI.chat(%{api_key: key, model: model, prompt: prompt}) do
          {:ok, %{content: content}} -> content
          {:error, reason} -> "OpenAI error: #{reason}"
          other -> inspect(other)
        end

      {:anthropic, key, model} ->
        case Anthropic.chat(%{api_key: key, model: model, prompt: prompt}) do
          {:ok, %{content: content}} -> content
          {:error, reason} -> "Anthropic error: #{reason}"
          other -> inspect(other)
        end

      :none ->
        fallback_reply(prompt)
    end
  end

  defp choose_provider do
    cond do
      key = System.get_env("OPENAI_API_KEY") -> {:openai, key, System.get_env("OPENAI_MODEL") || "gpt-4o-mini"}
      key = System.get_env("ANTHROPIC_API_KEY") -> {:anthropic, key, System.get_env("ANTHROPIC_MODEL") || "claude-3-haiku-20240307"}
      true -> :none
    end
  end

  defp extract_yaml(reply) do
    # Look for triple-backtick fenced yaml block
    case Regex.run(~r/```(?:yaml)?\n([\s\S]*?)\n```/m, reply) do
      [_, yaml] -> {reply, yaml}
      _ -> {reply, nil}
    end
  end

  defp render_prompt(system, messages) do
    conv =
      messages
      |> Enum.map(fn
        %{role: :user, content: c} -> "User: \n" <> c
        %{role: :assistant, content: c} -> "Assistant: \n" <> c
      end)
      |> Enum.join("\n\n")

    system <> "\n\n" <> conv <> "\n\nAssistant:"
  end

  defp intro_message do
    """
    Hello! I am the SwarmAI chat builder. Describe what you want:
    - Create DNA (YAML playbook) for a process
    - Compose agents from available genes
    - Run and iterate entirely by text

    You can say: "Create a DNA to fetch a page, extract text, and summarize",
    or "Design an agent pipeline using available genes". I'll propose DNA as
    a YAML block in triple backticks which you can save and run.
    """
  end

  defp system_prompt do
    genes = available_genes_markdown()

    """
    You are GPT-5, the Orchestrator of SwarmAI. You know these genes and how to wire them:

    #{genes}

    Rules:
    - Prefer creating YAML DNA playbooks compatible with SwarmAI's Orchestrator.
    - Always include a 'policies' section (allowlist, budgets, approvals) and a 'workflow' with steps.
    - Each step must specify role (agent/role by name), and params.
    - If user asks to run or test, propose DNA and then wait for confirmation.
    - When returning DNA, wrap it in triple backticks with yaml tag: ```yaml ... ```
    - Use only the available genes listed. Avoid referencing archived ones.
    - Keep output concise and actionable.
    """
  end

  defp available_genes_markdown do
    [
      {"AdParser", "Extract ad claims/benefits/social proof from text"},
      {"ComplianceChecker", "Keyword/regex compliance checks with block/require lists"},
      {"CurrencyConverter", "Convert currency via exchangerate.host with fallback"},
      {"DataValidator", "Validate maps against simple rule sets"},
      {"DocumentGenerator", "Render EEx templates from assigns"},
      {"EmailParser", "Extract emails, phones, dates, urls, money from email text"},
      {"Extractor", "Helpers like word_count and numbers extraction"},
      {"HttpClient", "HTTP GET/POST with sane defaults via Req"},
      {"RealTimeAnalytics", "In-memory ETS counters and snapshot"},
      {"Scraper", "HTML to text via Floki"}
    ]
    |> Enum.map(fn {n, d} -> "- " <> n <> ": " <> d end)
    |> Enum.join("\n")
  end

  defp fallback_reply(prompt) do
    # Provide a helpful response when no LLM is configured
    IO.puts("ChatLive: Using fallback reply (no LLM configured)")
    
    # Extract the last user message
    last_user_msg = 
      prompt
      |> String.split("User:")
      |> List.last()
      |> String.trim()
    
    cond do
      String.contains?(String.downcase(last_user_msg), ["create", "dna", "yaml", "playbook"]) ->
        """
        I understand you want to create a DNA/playbook. Here's a sample template:
        
        ```yaml
        name: sample_workflow
        version: 1.0.0
        policies:
          allowlist:
            - Scraper
            - Extractor
          budget_usd: 1.0
        workflow:
          - role: Scraper
            params:
              url: "https://example.com"
          - role: Extractor
            params:
              operation: word_count
        ```
        
        Note: To use AI features, set OPENAI_API_KEY or ANTHROPIC_API_KEY environment variable.
        """
      
      String.contains?(String.downcase(last_user_msg), ["help", "what can"]) ->
        """
        I'm SwarmAI Chat Builder (offline mode). I can help you:
        - Create DNA/YAML playbooks for workflows
        - Compose agents from available genes
        - Save and run playbooks
        
        Available genes: AdParser, ComplianceChecker, CurrencyConverter, DataValidator, 
        DocumentGenerator, EmailParser, Extractor, HttpClient, RealTimeAnalytics, Scraper
        
        Note: For AI-powered responses, configure OPENAI_API_KEY or ANTHROPIC_API_KEY.
        """
      
      true ->
        """
        I'm in offline mode (no LLM configured). 
        
        Your message: "#{String.slice(last_user_msg, 0..100)}"
        
        I can help create YAML playbooks. Try asking:
        - "Create a DNA to scrape a website"
        - "Help me build a workflow"
        
        To enable AI responses, set OPENAI_API_KEY or ANTHROPIC_API_KEY in your environment.
        """
    end
  end
end
