# 🔗 Gene Data Interoperability Specification (UGDI)
## Universal Gene Data Interchange Format v1.0

This specification defines a standardized data format that ensures seamless interoperability between all SwarmAI genes, enabling plug-and-play composition without data transformation issues.

---

## 🎯 **Design Goals**

1. **Universal Compatibility**: All genes can consume any other gene's output
2. **Type Safety**: Strong typing with validation and conversion utilities
3. **Metadata Preservation**: Rich context and provenance tracking
4. **Performance**: Minimal overhead with efficient serialization
5. **Extensibility**: Forward-compatible with future data types
6. **Human Readable**: JSON-based format for debugging and inspection

---

## 📋 **Current Problems Identified**

### **Existing Format Issues**:
- **Inconsistent Return Types**: Some genes return `{:ok, result}`, others return different formats
- **Mixed Data Wrapping**: Some use `DataFormat` struct, others use raw data
- **Context Loss**: No standardized context propagation
- **Metadata Fragmentation**: Inconsistent metadata structure
- **Type Ambiguity**: Unclear data types between genes
- **Chaining Complexity**: Manual data transformation required

---

## 🏗️ **Universal Gene Data Interchange (UGDI) Format**

### **Core Structure**
```json
{
  "status": "success" | "error",
  "data": {
    "primary": <primary_output_data>,
    "secondary": {
      "<output_key>": <value>,
      "...": "..."
    }
  },
  "metadata": {
    "gene_info": {
      "id": "category/gene_name@version",
      "execution_id": "uuid",
      "timestamp": "ISO8601",
      "processing_time_ms": 123
    },
    "data_info": {
      "type": "text|json|binary|list|number|boolean|mixed",
      "format": "utf8|base64|json|csv|xml|...",
      "size": 1024,
      "encoding": "utf-8",
      "schema_version": "1.0"
    },
    "quality": {
      "confidence": 0.95,
      "completeness": 1.0,
      "accuracy": 0.98,
      "reliability": "high|medium|low"
    },
    "provenance": {
      "source_gene": "category/source@version",
      "transformation_chain": ["gene1@v1", "gene2@v2"],
      "original_input_hash": "sha256:...",
      "data_lineage": ["step1", "step2"]
    }
  },
  "context": {
    "execution": {
      "gene_execution_count": 5,
      "total_processing_time_ms": 1234,
      "last_gene_executed": "category/gene@version",
      "execution_path": ["gene1", "gene2", "gene3"]
    },
    "user": {
      "user_id": "user123",
      "session_id": "session456",
      "preferences": {},
      "permissions": ["read", "write"]
    },
    "system": {
      "budget": {
        "llm_max_cost_usd": 2.00,
        "llm_spent_usd": 0.45,
        "api_calls_remaining": 1000
      },
      "policies": {
        "content_filtering": true,
        "data_retention_days": 30,
        "audit_level": "detailed"
      },
      "resources": {
        "memory_used_mb": 128,
        "cpu_time_ms": 500,
        "storage_used_mb": 10
      }
    },
    "custom": {
      "workflow_id": "wf123",
      "tenant_id": "tenant456",
      "custom_key": "custom_value"
    }
  },
  "errors": [
    {
      "code": "VALIDATION_ERROR",
      "message": "Input validation failed",
      "details": {"field": "text", "reason": "empty"},
      "severity": "error|warning|info",
      "timestamp": "ISO8601"
    }
  ],
  "links": {
    "next_suggested_genes": ["gene1@v1", "gene2@v1"],
    "alternative_outputs": ["format1", "format2"],
    "related_data": {"key": "ref://data_id"}
  }
}
```

---

## 📊 **Data Type Specifications**

### **Primary Data Types**
```elixir
# Text Data
%{
  "status" => "success",
  "data" => %{
    "primary" => "Clean processed text content",
    "secondary" => %{
      "word_count" => 150,
      "language" => "en",
      "sentiment" => "positive"
    }
  },
  "metadata" => %{
    "data_info" => %{
      "type" => "text",
      "format" => "utf8",
      "size" => 1024
    }
  }
}

# Structured Data (JSON/Map)
%{
  "status" => "success", 
  "data" => %{
    "primary" => %{
      "keywords" => ["ai", "machine", "learning"],
      "phrases" => ["machine learning", "artificial intelligence"]
    },
    "secondary" => %{
      "relevance_scores" => %{"ai" => 0.95, "machine" => 0.87},
      "extraction_method" => "hybrid"
    }
  },
  "metadata" => %{
    "data_info" => %{
      "type" => "json", 
      "format" => "elixir_map",
      "schema_version" => "1.0"
    }
  }
}

# Binary Data
%{
  "status" => "success",
  "data" => %{
    "primary" => "base64_encoded_binary_data",
    "secondary" => %{
      "original_filename" => "document.pdf",
      "mime_type" => "application/pdf",
      "page_count" => 5
    }
  },
  "metadata" => %{
    "data_info" => %{
      "type" => "binary",
      "format" => "base64",
      "encoding" => "base64"
    }
  }
}

# List/Array Data
%{
  "status" => "success",
  "data" => %{
    "primary" => [
      {"item1", "value1"},
      {"item2", "value2"}
    ],
    "secondary" => %{
      "total_items" => 2,
      "list_type" => "key_value_pairs",
      "sorted" => true
    }
  },
  "metadata" => %{
    "data_info" => %{
      "type" => "list",
      "format" => "tuple_list",
      "item_type" => "mixed"
    }
  }
}
```

### **Error Format**
```elixir
%{
  "status" => "error",
  "data" => %{
    "primary" => nil,
    "secondary" => %{}
  },
  "metadata" => %{
    "gene_info" => %{
      "id" => "language/keyword_extractor@1.0.0",
      "execution_id" => "exec_123",
      "timestamp" => "2025-08-17T00:00:00Z"
    }
  },
  "errors" => [
    %{
      "code" => "INVALID_INPUT",
      "message" => "Text input is required",
      "details" => %{"received_type" => "nil"},
      "severity" => "error"
    }
  ]
}
```

---

## 🔧 **Implementation Guidelines**

### **Gene Output Requirements**
1. **All genes MUST return UGDI format**
2. **Primary data goes in `data.primary`**
3. **Additional outputs go in `data.secondary`**
4. **Always include complete metadata**
5. **Propagate and enhance context**
6. **Include execution metrics**

### **Input Processing Rules**
1. **Accept both UGDI and legacy formats**
2. **Auto-convert legacy formats to UGDI internally**
3. **Extract primary data for processing**
4. **Preserve metadata and context through processing**
5. **Validate input structure before processing**

### **Context Propagation Rules**
1. **Always accept `context` parameter**
2. **Merge incoming context with gene-specific updates**
3. **Increment execution counters**
4. **Track resource usage**
5. **Preserve user and system context**
6. **Update execution path**

---

## 🏷️ **Standard Data Keys**

### **Primary Data Keys** (in `data.primary`)
- **text**: String content
- **json**: Structured data/objects
- **list**: Arrays/lists
- **binary**: Binary data (base64 encoded)
- **number**: Numeric values
- **boolean**: True/false values

### **Secondary Data Keys** (in `data.secondary`)
- **word_count**: Number of words (for text data)
- **item_count**: Number of items (for lists)
- **file_size**: Size in bytes
- **language**: Language code (ISO 639-1)
- **confidence**: Confidence score (0.0-1.0)
- **version**: Data format version
- **checksum**: Data integrity hash
- **schema**: Data schema reference

### **Metadata Keys**
- **gene_info**: Gene execution information
- **data_info**: Data type and format information
- **quality**: Data quality metrics
- **provenance**: Data lineage and transformation history

### **Context Keys**
- **execution**: Gene execution state
- **user**: User session information
- **system**: System resources and policies
- **custom**: Application-specific context

---

## 🔄 **Migration Strategy**

### **Phase 1: Dual Format Support**
- All genes accept both legacy and UGDI formats
- Internal conversion utilities handle legacy → UGDI
- Output always in UGDI format

### **Phase 2: UGDI Enforcement**
- New genes must use UGDI format
- Legacy genes updated incrementally
- Deprecation warnings for non-UGDI inputs

### **Phase 3: Full Migration**
- All genes use UGDI format exclusively
- Legacy format support removed
- Full interoperability achieved

---

## 🧪 **Validation Schema**

### **JSON Schema** (for validation)
```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "Universal Gene Data Interchange Format",
  "type": "object",
  "required": ["status", "data", "metadata", "context"],
  "properties": {
    "status": {
      "type": "string",
      "enum": ["success", "error"]
    },
    "data": {
      "type": "object",
      "required": ["primary"],
      "properties": {
        "primary": true,
        "secondary": {"type": "object"}
      }
    },
    "metadata": {
      "type": "object",
      "required": ["gene_info", "data_info"],
      "properties": {
        "gene_info": {
          "type": "object",
          "required": ["id", "execution_id", "timestamp"],
          "properties": {
            "id": {"type": "string", "pattern": "^[a-z_]+/[a-z_]+@\\d+\\.\\d+\\.\\d+$"},
            "execution_id": {"type": "string"},
            "timestamp": {"type": "string", "format": "date-time"}
          }
        },
        "data_info": {
          "type": "object",
          "required": ["type", "format"],
          "properties": {
            "type": {"type": "string", "enum": ["text", "json", "binary", "list", "number", "boolean", "mixed"]},
            "format": {"type": "string"}
          }
        }
      }
    },
    "context": {"type": "object"},
    "errors": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["code", "message", "severity"],
        "properties": {
          "code": {"type": "string"},
          "message": {"type": "string"},
          "severity": {"type": "string", "enum": ["error", "warning", "info"]}
        }
      }
    }
  }
}
```

---

## 🎯 **Benefits**

1. **Seamless Gene Chaining**: Any gene output can feed into any other gene input
2. **Rich Metadata**: Complete context and provenance tracking
3. **Quality Assurance**: Built-in data quality metrics
4. **Debugging Support**: Clear error messages and execution traces
5. **Performance Monitoring**: Resource usage and timing information
6. **Security**: Budget tracking and permission management
7. **Compliance**: Audit trail and data lineage
8. **Extensibility**: Easy addition of new data types and metadata

---

## 📚 **Implementation Examples**

See the companion files:
- `lib/swarm_ai/genes/ugdi_format.ex` - Core format utilities
- `lib/swarm_ai/genes/ugdi_validator.ex` - Validation functions  
- `examples/ugdi_gene_examples.ex` - Gene implementations using UGDI
- `test/ugdi_interoperability_test.exs` - Comprehensive test suite

This specification ensures that SwarmAI genes achieve true plug-and-play interoperability while maintaining rich metadata and context throughout the processing pipeline.