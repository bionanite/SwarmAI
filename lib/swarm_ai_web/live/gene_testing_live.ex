defmodule SwarmAIWeb.GeneTestingLive do
  use SwarmAIWeb, :live_view
  alias SwarmAI.Policy
  alias SwarmAI.Genes.{
    AdParser,
    ComplianceChecker,
    CurrencyConverter,
    DataValidator,
    DocumentGenerator,
    EmailParser,
    Extractor,
    HttpClient,
    RealTimeAnalytics,
    Scraper
  }

  @impl true
  def mount(_params, _session, socket) do
    genes = [
      {"AdParser", AdParser, "Extracts ad claims, benefits, and social proof from text",
       %{text: "This SPF 50 sunscreen is dermatologically tested and has 500+ 5-star reviews. It's fragrance-free and non-comedogenic."}},
      {"ComplianceChecker", ComplianceChecker, "Keyword/regex compliance checks",
       %{text: "This is a test document", blocked: ["secret", "confidential"], required: ["test"]}},
      {"CurrencyConverter", CurrencyConverter, "Currency conversion via exchangerate.host",
       %{amount: 100, from: "USD", to: "EUR"}},
      {"DataValidator", DataValidator, "Validates data against rules",
       %{data: %{name: "John", age: 25}, rules: %{name: %{required: true, type: :string, min: 2}, age: %{type: :integer, min: 18}}}},
      {"DocumentGenerator", DocumentGenerator, "Generates documents from EEx templates",
       %{template: "Hello <%= name %>! You are <%= age %> years old.", assigns: %{name: "World", age: 25}}},
      {"EmailParser", EmailParser, "Parses email content for structured data",
       %{subject: "Meeting Tomorrow", body: "Hi, let's meet at 2pm. My email is john@example.com and phone is +1-555-0123. Cost: $50"}},
      {"Extractor", Extractor, "Text extraction helpers",
       %{text: "Hello world 123 -45.67"}},
      {"HttpClient", HttpClient, "HTTP client wrapper with defaults",
       %{url: "https://httpbin.org/get"}},
      {"RealTimeAnalytics", RealTimeAnalytics, "In-memory metrics via ETS",
       %{action: "test_action"}},
      {"Scraper", Scraper, "HTML to text extraction",
       %{html: "<html><body><h1>Hello</h1><p>World</p></body></html>"}}
    ]

    socket = assign(socket,
      genes: genes,
      selected_gene: nil,
      test_input: "",
      test_result: nil,
      test_error: nil,
      is_running: false
    )

    {:ok, socket}
  end

  @impl true
  def handle_event("select_gene", %{"gene" => gene_name}, socket) do
    gene = Enum.find(socket.assigns.genes, fn {name, _mod, _desc, _example} -> name == gene_name end)

    socket = assign(socket,
      selected_gene: gene,
      test_input: Jason.encode!(elem(gene, 3), pretty: true),
      test_result: nil,
      test_error: nil
    )

    {:noreply, socket}
  end

  @impl true
  def handle_event("run_test", _params, socket) do
    case socket.assigns.selected_gene do
      nil ->
        {:noreply, socket}

      {_name, module, _desc, _example} ->
        case Jason.decode(socket.assigns.test_input) do
          {:ok, _parsed_input} ->
            socket = assign(socket, is_running: true, test_result: nil, test_error: nil)
            send(self(), {:run_gene_test, module, socket.assigns.test_input})
            {:noreply, socket}

          {:error, %Jason.DecodeError{data: data, position: pos}} ->
            socket = assign(socket,
              test_error: "Invalid JSON at position #{pos}: #{data}",
              test_result: nil
            )
            {:noreply, socket}
        end
    end
  end

  @impl true
  def handle_event("update_input", %{"value" => value}, socket) do
    {:noreply, assign(socket, test_input: value)}
  end

  @impl true
  def handle_info({:run_gene_test, module, input}, socket) do
    result = try do
      parsed_input = Jason.decode!(input)

      case module do
        AdParser ->
          AdParser.extract(parsed_input["text"])

        ComplianceChecker ->
          ComplianceChecker.check(parsed_input["text"], %{blocked: parsed_input["blocked"], required: parsed_input["required"]})

        CurrencyConverter ->
          CurrencyConverter.convert(parsed_input["amount"], parsed_input["from"], parsed_input["to"])

        DataValidator ->
          DataValidator.validate(parsed_input["data"], parsed_input["rules"])

        DocumentGenerator ->
          DocumentGenerator.render_string!(parsed_input["template"], parsed_input["assigns"])

        EmailParser ->
          EmailParser.parse(parsed_input)

        Extractor ->
          %{
            word_count: Extractor.word_count(parsed_input["text"]),
            numbers: Extractor.numbers(parsed_input["text"])
          }

        HttpClient ->
          url = parsed_input["url"]
          allow_env = System.get_env("SWARMAI_GENE_TEST_ALLOW_HOSTS") || "httpbin.org"
          allowed = allow_env |> String.split(",", trim: true) |> Enum.map(&String.trim/1)
          if Policy.allowed_host?(url, allowed) do
            HttpClient.get!(url)
          else
            {:error, "Host not allowlisted for gene test"}
          end

        RealTimeAnalytics ->
          # only allow existing atoms; otherwise, ignore to prevent atom leak
          action = parsed_input["action"]
          if is_binary(action) do
            try do
              RealTimeAnalytics.incr(String.to_existing_atom(action))
            rescue
              ArgumentError -> :ok
            end
          end
          RealTimeAnalytics.snapshot()

        Scraper ->
          Scraper.html_to_text!(parsed_input["html"])

        _ ->
          {:error, "Unknown module"}
      end
    rescue
      e ->
        {:error, Exception.message(e)}
    end

    socket = assign(socket,
      test_result: result,
      test_error: if(is_tuple(result) and elem(result, 0) == :error, do: elem(result, 1), else: nil),
      is_running: false
    )

    {:noreply, socket}
  end

  def render_result(result) when is_map(result) do
    Jason.encode!(result, pretty: true)
  end

  def render_result(result) when is_list(result) do
    Jason.encode!(result, pretty: true)
  end

  def render_result(result) when is_binary(result) do
    result
  end

  def render_result(result) when is_atom(result) do
    Atom.to_string(result)
  end

  def render_result(result) when is_number(result) do
    to_string(result)
  end

  def render_result(result) do
    inspect(result)
  end
end
