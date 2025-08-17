# 🧬 SwarmAI Gene Testing Hub

A comprehensive testing interface for exploring and testing individual genes in the SwarmAI platform.

## 🚀 Features

- **Individual Gene Testing**: Test each gene module independently
- **Pre-configured Examples**: Each gene comes with sample test data
- **Real-time Results**: See test results and errors immediately
- **JSON Input Validation**: Built-in JSON validation with helpful error messages
- **Modern UI**: Clean, responsive interface built with Tailwind CSS
- **Navigation**: Easy access from both the Control Room and direct URL

## 🎯 How to Use

### 1. Access the Testing Hub

- Navigate to `/genes` in your browser
- Or click the "Gene Testing Hub" link from the Control Room

### 2. Select a Gene

- Browse the list of available genes on the left panel
- Each gene shows its name and description
- Click on any gene to select it for testing

### 3. Review Test Data

- The selected gene will display its description
- Pre-configured test data will appear in the JSON input field
- You can modify this data or use it as-is

### 4. Run the Test

- Click the "🚀 Run Test" button
- The system will validate your JSON input
- Test results or errors will be displayed below

### 5. Interpret Results

- **Success**: Green box with test results
- **Error**: Red box with error details
- **API Errors**: Some genes may fail if external APIs are not configured

## 🧪 Available Genes

### Data Processing
- **AdParser**: Extract ad claims, benefits, and social proof
- **EmailParser**: Parse emails for structured data (emails, phones, dates, URLs, money)
- **Extractor**: Text extraction helpers (word count, number extraction)
- **Scraper**: HTML to text conversion

### Validation & Compliance
- **ComplianceChecker**: Keyword/regex compliance checks
- **DataValidator**: Data validation against rules
- **DataEnricher**: Company/person data enrichment via Clearbit

### AI & ML
- **ImageRecognition**: Image recognition via Google Vision
- **MLModel**: Hugging Face model inference
- **SentimentAnalysis**: Sentiment analysis via APIs or heuristic
- **Translation**: Translation via DeepL or Azure

### External APIs
- **CurrencyConverter**: Currency conversion via exchangerate.host
- **GoogleAdsTransparency**: Google Ads Transparency data
- **HttpClient**: HTTP client wrapper
- **MetaAds**: Meta Ads Library data

### Workflow & Utilities
- **AuditLogger**: JSONL audit log writer
- **DocumentGenerator**: EEx template rendering
- **NaturalLanguageQuery**: Natural language to filter conversion
- **NotificationHub**: Slack/stdout notifications
- **Personalization**: Text personalization by tone
- **RealTimeAnalytics**: In-memory metrics via ETS
- **Scheduler**: Task scheduling with MFA
- **WorkflowOptimizer**: Workflow optimization suggestions

## ⚙️ Configuration

### Environment Variables

Some genes require API keys to function properly:

```bash
# Google Vision API
GOOGLE_VISION_API_KEY=your_key_here

# Hugging Face
HF_API_TOKEN=your_token_here

# Clearbit
CLEARBIT_KEY=your_key_here

# DeepL
DEEPL_API_KEY=your_key_here

# Azure Cognitive Services
AZURE_TEXT_KEY=your_key_here
AZURE_TEXT_ENDPOINT=your_endpoint_here
AZURE_TRANSLATOR_KEY=your_key_here
AZURE_TRANSLATOR_REGION=your_region_here

# Slack
SLACK_WEBHOOK_URL=your_webhook_url_here

# Audit Logging
SWARMAI_AUDIT_LOG=./audit.log
```

### Without API Keys

Genes will gracefully fall back to basic functionality or return errors when external APIs are unavailable.

## 🔧 Technical Details

### Architecture
- **LiveView**: Real-time updates and interactions
- **Tailwind CSS**: Modern, responsive styling
- **JSON Processing**: Input validation and result formatting
- **Error Handling**: Comprehensive error capture and display

### Testing Flow
1. User selects a gene
2. System loads pre-configured test data
3. User can modify input data
4. System validates JSON format
5. Gene function is executed
6. Results are formatted and displayed

### Error Handling
- **JSON Validation**: Invalid JSON is caught before execution
- **Runtime Errors**: Function execution errors are captured
- **API Errors**: External service failures are handled gracefully

## 🚨 Troubleshooting

### Common Issues

1. **"Invalid JSON" Error**
   - Check your JSON syntax
   - Ensure all quotes and brackets are properly closed
   - Use the pre-configured examples as a starting point

2. **"Unknown module" Error**
   - This indicates a missing gene module
   - Check that all gene files are properly compiled

3. **API Errors**
   - Verify environment variables are set correctly
   - Check API key validity and quotas
   - Some APIs may have rate limits

4. **Function Not Found**
   - Ensure the gene module is properly aliased
   - Check that the function name matches the module

### Debug Mode

For development, you can add logging to see what's happening:

```elixir
# In the gene testing live view
IO.inspect(parsed_input, label: "Input to gene")
result = module.function(parsed_input)
IO.inspect(result, label: "Result from gene")
```

## 🎨 Customization

### Adding New Genes

1. Create the gene module in `lib/swarm_ai/genes/`
2. Add it to the genes list in `gene_testing_live.ex`
3. Add a case statement in the `run_gene_test` function
4. Provide sample test data

### Modifying Test Data

Each gene's test data can be customized by modifying the `genes` list in the mount function:

```elixir
{"GeneName", GeneModule, "Description", %{key: "value"}}
```

### Styling

The interface uses Tailwind CSS classes and can be customized by modifying the HTML template.

## 📚 Examples

### Testing AdParser
```json
{
  "text": "This SPF 50 sunscreen is dermatologically tested and has 500+ 5-star reviews. It's fragrance-free and non-comedogenic."
}
```

### Testing DataValidator
```json
{
  "data": {"name": "John", "age": 25},
  "rules": {
    "name": {"required": true, "type": "string", "min": 2},
    "age": {"type": "integer", "min": 18}
  }
}
```

### Testing SentimentAnalysis
```json
{
  "text": "I love this product! It's amazing and wonderful."
}
```

## 🔗 Navigation

- **Control Room**: `/` - Main application interface
- **Gene Testing Hub**: `/genes` - This testing interface
- **API Endpoints**: `/api/*` - REST API for programmatic access

## 🚀 Getting Started

1. Start your SwarmAI application
2. Navigate to `/genes` in your browser
3. Select a gene from the left panel
4. Review the pre-configured test data
5. Click "Run Test" to see results
6. Experiment with different input data

Happy testing! 🧬✨
