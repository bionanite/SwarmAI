# 🏗️ Sales Analytics Platform - Architecture Blueprint

## System Overview

A comprehensive **multi-tenant SaaS** sales analytics platform that integrates multiple data sources (Amazon, eBay, Google Ads, website analytics, Google Trends) to calculate ROI, predict future demand using AI, and provide strategic product planning insights. Designed to serve multiple customers with complete data isolation and customizable feature sets.

---

## 🎯 Core Objectives

- **Multi-Tenant SaaS**: Complete tenant isolation with customizable plans and limits
- **Multi-Source Integration**: Unified data from Amazon, eBay, Google Ads, website, and Google Trends
- **Real-time Analytics**: Live ROI calculations and performance metrics
- **AI-Powered Forecasting**: Machine learning models for demand prediction
- **Strategic Planning**: Product opportunity identification using trend analysis
- **Scalable Architecture**: Microservices-based, cloud-native design with tenant-aware scaling
- **Enterprise Security**: Row-level security, audit trails, and compliance-ready

---

## 🏛️ System Architecture

### High-Level Multi-Tenant Architecture Diagram
```
┌─────────────────────────────────────────────────────────────────┐
│                        External Data Sources                    │
├─────────────┬─────────────┬─────────────┬─────────────┬─────────┤
│   Amazon    │    eBay     │ Google Ads  │  Website    │ Google  │
│     API     │     API     │     API     │ Analytics   │ Trends  │
└─────────────┴─────────────┴─────────────┴─────────────┴─────────┘
       │              │              │              │         │
       └──────────────┼──────────────┼──────────────┼─────────┘
                      │              │              │
┌─────────────────────────────────────────────────────────────────┐
│                Multi-Tenant Data Ingestion Layer                │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │   Amazon    │ │    eBay     │ │ Google Ads  │ │   Trends    ││
│  │ Connector   │ │ Connector   │ │ Connector   │ │ Connector   ││
│  │(Tenant-Aware)││(Tenant-Aware)││(Tenant-Aware)││(Tenant-Aware)││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────────┐
│               Tenant-Aware Data Processing Engine               │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │Tenant-Aware │ │ Validation  │ │Data Quality │ │ Real-time   ││
│  │ETL Pipeline │ │& Isolation  │ │Per Tenant   │ │ Processing  ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────────┐
│                 Multi-Tenant Data Storage Layer                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │ PostgreSQL  │ │ ClickHouse  │ │    Redis    │ │   AWS S3    ││
│  │(RLS + Hash  │ │(Tenant Cols)│ │(Tenant Keys)│ │(Tenant Path)││
│  │Partitioning)│ │             │ │             │ │Isolation)   ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────────┐
│                Tenant-Aware Business Logic Layer                │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │ Tenant ROI  │ │ Tenant ML   │ │   Trends    │ │  Product    ││
│  │   Engine    │ │   Models    │ │  Analysis   │ │  Planning   ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────────┐
│                   Multi-Tenant API Gateway                      │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │   RESTful   │ │   GraphQL   │ │Multi-Tenant │ │Rate Limiting││
│  │     API     │ │     API     │ │    Auth     │ │Per Tenant   ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────────┐
│                 Multi-Tenant Presentation Layer                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│
│  │   React     │ │ Tenant-     │ │White-Label  │ │   Tenant    ││
│  │  Frontend   │ │ Specific    │ │   Mobile    │ │  Reports    ││
│  │(Tenant-Aware)│ │ Dashboards  │ │     App     │ │   Engine    ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘│
└─────────────────────────────────────────────────────────────────┘

                   ┌─────────────────────────────┐
                   │     Tenant Management       │
                   │  ┌─────────┐ ┌─────────────┐ │
                   │  │ Billing │ │   Usage     │ │
                   │  │ System  │ │ Monitoring  │ │
                   │  └─────────┘ └─────────────┘ │
                   └─────────────────────────────┘
```

---

## 🔧 Technology Stack

### Backend Technologies
```yaml
Core Framework:
  - Python: FastAPI (primary), Django (admin with multi-tenancy)
  - Node.js: Real-time features, WebSocket connections
  - Go: High-performance data processing services

Multi-Tenancy:
  - Tenant isolation: Row Level Security (RLS)
  - Database partitioning: Hash partitioning by tenant_id
  - Redis: Tenant-specific cache namespacing
  - JWT tokens: Tenant context in claims

Data Processing:
  - Apache Airflow: Workflow orchestration
  - dbt: Data transformation
  - Pandas/Polars: Data manipulation
  - Apache Kafka: Real-time streaming

Machine Learning:
  - TensorFlow/PyTorch: Deep learning models
  - scikit-learn: Traditional ML algorithms
  - MLflow: Model lifecycle management
  - AWS SageMaker: Model training and deployment

Databases:
  - PostgreSQL: Transactional data
  - ClickHouse: Time-series analytics
  - Redis: Caching and session storage
  - AWS S3: Data lake storage
```

### Frontend Technologies
```yaml
Web Application:
  - React.js: UI framework with tenant-aware routing
  - TypeScript: Type safety
  - Redux Toolkit: State management with tenant context
  - Material-UI: Component library with theming
  - D3.js: Data visualizations
  - Chart.js: Standard charts
  - Subdomain routing: tenant.salesanalytics.com

Multi-Tenant Features:
  - Tenant-specific themes and branding
  - White-label customization
  - Custom domain support
  - Tenant-aware URL structure

Mobile (Future):
  - React Native: Cross-platform mobile
  - Expo: Development platform
  - Tenant-specific mobile apps
```

### DevOps & Infrastructure
```yaml
Cloud Platform:
  - AWS: Primary cloud provider with multi-tenant account structure
  - Docker: Containerization with tenant context
  - Kubernetes: Container orchestration with tenant isolation
  - Terraform: Infrastructure as code with tenant modules

CI/CD:
  - GitHub Actions: Build and tenant-specific deployment
  - ArgoCD: GitOps deployment with tenant environments
  - SonarQube: Code quality with multi-tenant considerations
  - Jest/Pytest: Testing frameworks with tenant test isolation

Monitoring:
  - Prometheus: Metrics collection with tenant labels
  - Grafana: Visualization with tenant-specific dashboards
  - ELK Stack: Logging with tenant context
  - Sentry: Error tracking with tenant isolation
```

---

## 🏢 Multi-Tenancy Architecture Details

### Tenant Isolation Strategy
```yaml
Isolation_Levels:
  physical_isolation:
    description: "Separate infrastructure per tenant"
    use_case: "Enterprise customers requiring complete isolation"
    implementation: "Dedicated AWS accounts, VPCs, databases"
    cost: "High"
    security: "Highest"
    
  logical_isolation:
    description: "Shared infrastructure with logical separation"
    use_case: "Professional and starter customers"
    implementation: "Shared database with RLS, tenant-aware application logic"
    cost: "Medium"
    security: "High"
    
  hybrid_isolation:
    description: "Mix of physical and logical based on tenant needs"
    use_case: "Flexible enterprise options"
    implementation: "Dedicated compute with shared services"
    cost: "Variable"
    security: "Configurable"

Chosen_Strategy: "Logical isolation with hybrid options for enterprise"
```

### Tenant Data Model
```yaml
Tenant_Hierarchy:
  tenant:
    - tenant_id (UUID, primary identifier)
    - subdomain (unique, for routing)
    - custom_domain (optional, for white-labeling)
    - plan (starter, professional, enterprise, custom)
    - status (trial, active, suspended, cancelled)
    - settings (JSON, tenant-specific configurations)
    
  tenant_limits:
    starter:
      max_users: 5
      max_products: 1000
      api_calls_per_month: 10000
      data_retention_months: 12
      support_level: "community"
      
    professional:
      max_users: 25
      max_products: 10000
      api_calls_per_month: 100000
      data_retention_months: 24
      support_level: "business"
      
    enterprise:
      max_users: 500
      max_products: 100000
      api_calls_per_month: 1000000
      data_retention_months: 60
      support_level: "premium"
      custom_features: true
```

### Tenant Routing & Discovery
```yaml
Routing_Methods:
  subdomain_routing:
    pattern: "https://{tenant}.salesanalytics.com"
    implementation: "DNS wildcards + application routing"
    benefits: ["Clean URLs", "Tenant branding", "Easy identification"]
    
  path_based_routing:
    pattern: "https://app.salesanalytics.com/{tenant_id}"
    implementation: "Application-level routing"
    benefits: ["Single SSL certificate", "Simpler DNS"]
    
  header_based_routing:
    pattern: "X-Tenant-ID header"
    implementation: "API gateway + middleware"
    benefits: ["API-friendly", "Programmatic access"]

Chosen_Primary: "Subdomain routing with fallback to path-based"
```

### Tenant Provisioning & Management
```yaml
Tenant_Lifecycle:
  onboarding:
    steps:
      1. "Account registration and email verification"
      2. "Tenant creation and subdomain assignment"
      3. "Initial user setup and role assignment"
      4. "Database schema initialization"
      5. "Default settings and configurations"
      6. "Welcome tour and sample data"
    automation: "Fully automated via API"
    
  scaling:
    triggers:
      - "Plan upgrades/downgrades"
      - "Usage threshold breaches"
      - "Performance requirements"
    actions:
      - "Resource limit adjustments"
      - "Feature flag updates"
      - "Infrastructure scaling"
    
  offboarding:
    steps:
      1. "Data export and backup"
      2. "User notification and grace period"
      3. "Service suspension"
      4. "Data anonymization/deletion"
      5. "Resource cleanup"
    compliance: "GDPR right to be forgotten"
```

### Multi-Tenant Security Model
```yaml
Authentication:
  tenant_context:
    jwt_claims:
      - "tenant_id": "UUID of the tenant"
      - "user_id": "User identifier within tenant"
      - "roles": "Array of user roles within tenant"
      - "permissions": "Specific permissions within tenant"
    
  session_management:
    - "Tenant-scoped sessions"
    - "Cross-tenant session prevention"
    - "Tenant-specific token expiration"

Authorization:
  rbac_model:
    roles:
      - "super_admin": "System-wide administration"
      - "tenant_admin": "Full tenant administration"
      - "user_manager": "User management within tenant"
      - "analyst": "Data analysis within tenant"
      - "viewer": "Read-only access within tenant"
    
  permission_enforcement:
    - "Middleware-level tenant checking"
    - "Database-level RLS policies"
    - "API-level tenant filtering"
    - "UI-level feature toggling"

Data_Protection:
  encryption:
    - "Tenant-specific encryption keys"
    - "Field-level encryption for sensitive data"
    - "Encrypted inter-service communication"
  
  audit_trails:
    - "All tenant data access logged"
    - "Cross-tenant access attempts blocked and logged"
    - "Compliance reporting per tenant"
```

### Performance & Resource Management
```yaml
Resource_Allocation:
  compute_resources:
    starter: "Shared compute pool with CPU/memory limits"
    professional: "Dedicated CPU cores with memory guarantees"
    enterprise: "Isolated compute nodes with SLA guarantees"
  
  storage_resources:
    data_limits:
      starter: "10GB per tenant"
      professional: "100GB per tenant"
      enterprise: "1TB+ per tenant (custom)"
    
  network_resources:
    bandwidth_limits:
      starter: "10 Mbps sustained"
      professional: "100 Mbps sustained"
      enterprise: "1 Gbps+ sustained (custom)"

Performance_Isolation:
  database:
    - "Connection pool limits per tenant"
    - "Query timeout limits per plan"
    - "Read replica routing for large tenants"
  
  caching:
    - "Tenant-specific cache namespaces"
    - "Cache size limits per plan"
    - "Cache eviction policies per tenant"
  
  api_throttling:
    - "Rate limits per tenant plan"
    - "Burst allowances per subscription tier"
    - "Fair usage policy enforcement"
```

---

## 📊 Data Architecture

### Data Sources
```yaml
External APIs:
  amazon_mws:
    endpoint: "https://mws.amazonservices.com"
    data_types: ["orders", "inventory", "advertising"]
    refresh_rate: "15 minutes"
    
  ebay_trading:
    endpoint: "https://api.ebay.com/ws/api/trading"
    data_types: ["listings", "sales", "analytics"]
    refresh_rate: "30 minutes"
    
  google_ads:
    endpoint: "https://googleads.googleapis.com"
    data_types: ["campaigns", "performance", "keywords"]
    refresh_rate: "1 hour"
    
  google_trends:
    library: "pytrends"
    data_types: ["search_interest", "related_queries", "regional_data"]
    refresh_rate: "6 hours"
    
  website_analytics:
    endpoint: "https://analyticsreporting.googleapis.com"
    data_types: ["traffic", "conversions", "user_behavior"]
    refresh_rate: "1 hour"
```

### Data Models
```yaml
Core Entities:
  products:
    fields:
      - sku: string (primary_key)
      - title: string
      - category: string
      - brand: string
      - cost: decimal
      - price: decimal
      - created_at: timestamp
      - updated_at: timestamp
    indexes: ["category", "brand", "created_at"]
    
  sales_transactions:
    fields:
      - transaction_id: string (primary_key)
      - sku: string (foreign_key)
      - platform: enum [amazon, ebay, website]
      - quantity: integer
      - unit_price: decimal
      - total_revenue: decimal
      - transaction_date: timestamp
      - customer_id: string
    indexes: ["sku", "platform", "transaction_date"]
    partitioning: "monthly by transaction_date"
    
  marketing_spend:
    fields:
      - campaign_id: string (primary_key)
      - platform: enum [google_ads, amazon_ads, ebay_ads]
      - campaign_name: string
      - daily_spend: decimal
      - clicks: integer
      - impressions: integer
      - conversions: integer
      - date: date
    indexes: ["platform", "date", "campaign_name"]
    
  inventory_levels:
    fields:
      - sku: string (foreign_key)
      - platform: enum [amazon, ebay, warehouse]
      - quantity: integer
      - reserved_quantity: integer
      - timestamp: timestamp
    indexes: ["sku", "platform", "timestamp"]
    
  google_trends_data:
    fields:
      - keyword: string
      - interest_score: integer (0-100)
      - region: string
      - timestamp: timestamp
      - related_queries: json
      - rising_queries: json
    indexes: ["keyword", "region", "timestamp"]
    
  demand_forecasts:
    fields:
      - forecast_id: string (primary_key)
      - sku: string (foreign_key)
      - forecast_date: date
      - predicted_demand: integer
      - confidence_interval: json
      - model_version: string
      - created_at: timestamp
    indexes: ["sku", "forecast_date", "model_version"]
```

### Data Flow Architecture
```yaml
Data Pipeline Stages:
  1. Ingestion:
     - API connectors extract data every 15min-6hrs
     - Raw data stored in S3 data lake
     - Metadata tracked in PostgreSQL
     
  2. Validation:
     - Schema validation using Pydantic
     - Data quality checks (completeness, accuracy)
     - Duplicate detection and deduplication
     - Anomaly detection for outliers
     
  3. Transformation:
     - dbt models for data standardization
     - Business logic calculations (ROI, margins)
     - Data aggregations for analytics
     - Feature engineering for ML models
     
  4. Loading:
     - Operational data → PostgreSQL
     - Analytics data → ClickHouse
     - Cached aggregations → Redis
     - ML features → S3/SageMaker
     
  5. Serving:
     - REST/GraphQL APIs for applications
     - Real-time data streams via WebSocket
     - Batch exports for external systems
```

---

## 🤖 AI/ML Architecture

### Model Pipeline
```yaml
Feature Engineering:
  sales_features:
    - sales_velocity: rolling average sales
    - seasonal_index: monthly/quarterly patterns
    - growth_rate: period-over-period growth
    - inventory_turnover: stock rotation rate
    
  market_features:
    - price_competitiveness: relative to market
    - market_share: category position
    - brand_strength: brand recognition metrics
    
  trends_features:
    - search_interest: Google Trends score
    - trend_velocity: rate of interest change
    - seasonal_search_pattern: search seasonality
    - related_keyword_performance: adjacent terms
    
  external_features:
    - economic_indicators: GDP, inflation, employment
    - weather_patterns: for seasonal products
    - holiday_calendar: shopping seasons
    - competitor_activity: launches, promotions

Model Types:
  demand_forecasting:
    models:
      - ARIMA: Statistical time series
      - Prophet: Facebook's forecasting tool
      - LSTM: Deep learning for sequences
      - XGBoost: Gradient boosting
    ensemble_method: "weighted_average"
    
  product_opportunity:
    models:
      - RandomForest: Feature importance
      - LightGBM: Fast gradient boosting
      - Neural Networks: Complex patterns
    evaluation_metric: "precision_at_k"
    
  market_timing:
    models:
      - Time Series Classification
      - Survival Analysis: Time to peak
      - Reinforcement Learning: Optimal timing
    success_metric: "launch_success_rate"

MLOps Pipeline:
  training:
    - Automated retraining on new data
    - Hyperparameter optimization
    - Cross-validation with time splits
    - Model versioning and registry
    
  deployment:
    - A/B testing framework
    - Canary deployments
    - Real-time inference APIs
    - Batch prediction jobs
    
  monitoring:
    - Model drift detection
    - Performance degradation alerts
    - Feature importance tracking
    - Prediction accuracy monitoring
```

### AI Model Specifications
```python
# Demand Forecasting Model
class DemandForecastingModel:
    """
    Multi-horizon demand forecasting using ensemble methods
    """
    features = [
        "historical_sales",
        "price_changes",
        "inventory_levels",
        "marketing_spend",
        "google_trends_score",
        "seasonal_indicators",
        "external_factors"
    ]
    
    horizons = [7, 14, 30, 90]  # days
    update_frequency = "daily"
    retrain_frequency = "weekly"
    
    performance_targets = {
        "mape": "<15%",  # Mean Absolute Percentage Error
        "smape": "<12%", # Symmetric MAPE
        "coverage": ">80%"  # Prediction interval coverage
    }

# Product Opportunity Model
class ProductOpportunityModel:
    """
    Identifies emerging product opportunities from trend data
    """
    features = [
        "trend_velocity",
        "search_volume_growth",
        "competition_density",
        "market_saturation",
        "price_gap_analysis",
        "seasonal_stability"
    ]
    
    output_metrics = [
        "opportunity_score",  # 0-100
        "market_potential",   # revenue estimate
        "competition_risk",   # risk assessment
        "optimal_timing"      # launch recommendation
    ]
    
    evaluation_window = "3_months"
    success_threshold = "70%_opportunity_score"
```

---

## 🌐 API Architecture

### API Specification
```yaml
Base URL: https://api.salesanalytics.com/v1
Tenant URLs: 
  - https://{tenant}.salesanalytics.com/api/v1
  - https://api.salesanalytics.com/v1/{tenant_id}

Authentication:
  type: "OAuth 2.0 + API Keys with Tenant Context"
  token_expiry: "24 hours"
  refresh_token_expiry: "30 days"
  tenant_isolation: "JWT claims + RLS policies"
  rate_limiting: "Per tenant: starter(100/hr), pro(1000/hr), enterprise(10000/hr)"

Endpoints:

# Data Endpoints (Tenant-scoped)
GET /data/sales:
  description: "Retrieve tenant-specific sales data with filters"
  headers:
    - Authorization: "Bearer {jwt_with_tenant_context}"
    - X-Tenant-ID: "{tenant_id}" (alternative)
  parameters:
    - platform: [amazon, ebay, website, all]
    - date_range: [start_date, end_date]
    - sku: [product_identifier]
    - aggregation: [daily, weekly, monthly]
  response: "paginated sales transactions (tenant-isolated)"
  note: "Automatic tenant filtering via RLS"

GET /data/inventory:
  description: "Current inventory levels"
  parameters:
    - platform: [amazon, ebay, warehouse, all]
    - sku: [product_identifier]
    - low_stock_threshold: integer
  response: "inventory status and alerts"

GET /data/marketing:
  description: "Marketing performance data"
  parameters:
    - platform: [google_ads, amazon_ads, ebay_ads]
    - campaign_id: string
    - date_range: [start_date, end_date]
    - metrics: [spend, clicks, conversions, roi]
  response: "campaign performance metrics"

# Analytics Endpoints
GET /analytics/roi:
  description: "ROI calculations and analysis"
  parameters:
    - timeframe: [daily, weekly, monthly, quarterly]
    - breakdown: [platform, product, campaign]
    - comparison_period: boolean
  response: "ROI metrics and trends"

GET /analytics/performance:
  description: "Overall performance dashboard"
  parameters:
    - widgets: [sales_summary, top_products, alerts]
    - timeframe: [7d, 30d, 90d, 365d]
  response: "dashboard data for visualization"

GET /analytics/insights:
  description: "Automated insights and recommendations"
  parameters:
    - categories: [performance, inventory, marketing]
    - priority: [high, medium, low]
  response: "actionable business insights"

# Google Trends Endpoints
GET /trends/keywords/{keyword}:
  description: "Trend data for specific keyword"
  parameters:
    - timeframe: [1h, 4h, 1d, 7d, 1m, 3m, 12m, 5y]
    - region: [US, UK, global, custom]
    - category: integer (Google Trends category)
  response: "interest over time and related data"

GET /trends/opportunities:
  description: "Emerging product opportunities"
  parameters:
    - category: string
    - min_growth_rate: float
    - max_competition: float
    - region: string
  response: "ranked opportunity list"

GET /trends/seasonal/{category}:
  description: "Seasonal patterns for product category"
  parameters:
    - years: integer (historical years to analyze)
    - smoothing: [none, weekly, monthly]
  response: "seasonal trend patterns"

# AI/ML Endpoints
GET /predictions/demand:
  description: "Demand forecasting predictions"
  parameters:
    - sku: string
    - horizon: [7, 14, 30, 90] (days)
    - confidence_level: [0.8, 0.9, 0.95]
  response: "demand forecasts with confidence intervals"

POST /predictions/custom:
  description: "Custom prediction request"
  body:
    - model_type: [demand, opportunity, timing]
    - features: object
    - parameters: object
  response: "custom prediction results"

GET /recommendations/products:
  description: "New product recommendations"
  parameters:
    - category: string
    - investment_budget: float
    - risk_tolerance: [low, medium, high]
    - timeframe: [launch_timing_preference]
  response: "product recommendations with scores"

GET /recommendations/inventory:
  description: "Inventory optimization recommendations"
  parameters:
    - sku: string
    - target_service_level: float
    - lead_time: integer
  response: "optimal stock levels and reorder points"

# Real-time Endpoints
WebSocket /ws/live-data:
  description: "Real-time data stream"
  events: [sales_update, inventory_alert, trend_spike, roi_change]
  authentication: "WebSocket token"

WebSocket /ws/notifications:
  description: "Real-time notifications"
  events: [system_alerts, recommendations, threshold_breaches]
```

### API Response Formats
```json
{
  "success": true,
  "data": {
    "results": [],
    "pagination": {
      "page": 1,
      "per_page": 50,
      "total": 1250,
      "pages": 25
    },
    "metadata": {
      "generated_at": "2024-01-15T10:30:00Z",
      "query_time_ms": 45,
      "cache_hit": false
    }
  },
  "errors": []
}
```

---

## 🗄️ Database Design

### PostgreSQL Schema (Operational Data)
```sql
-- Core Tables
CREATE TABLE products (
    sku VARCHAR(50) PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    category VARCHAR(100),
    brand VARCHAR(100),
    cost DECIMAL(10,2),
    price DECIMAL(10,2),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE sales_transactions (
    transaction_id VARCHAR(100) PRIMARY KEY,
    sku VARCHAR(50) REFERENCES products(sku),
    platform sales_platform_enum NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    total_revenue DECIMAL(10,2) NOT NULL,
    transaction_date TIMESTAMP NOT NULL,
    customer_id VARCHAR(100)
);

CREATE TABLE marketing_campaigns (
    campaign_id VARCHAR(100) PRIMARY KEY,
    platform marketing_platform_enum NOT NULL,
    campaign_name VARCHAR(200),
    daily_spend DECIMAL(10,2),
    target_sku VARCHAR(50) REFERENCES products(sku),
    start_date DATE,
    end_date DATE,
    status campaign_status_enum DEFAULT 'active'
);

-- Partitioning for large tables
CREATE TABLE sales_transactions_y2024m01 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

-- Indexes for performance
CREATE INDEX idx_sales_sku_date ON sales_transactions(sku, transaction_date);
CREATE INDEX idx_sales_platform_date ON sales_transactions(platform, transaction_date);
```

### ClickHouse Schema (Analytics Data)
```sql
-- Time-series optimized tables
CREATE TABLE sales_metrics (
    date Date,
    hour UInt8,
    sku String,
    platform Enum8('amazon'=1, 'ebay'=2, 'website'=3),
    revenue Decimal64(2),
    quantity UInt32,
    unique_customers UInt32,
    avg_order_value Decimal64(2)
) ENGINE = MergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (platform, sku, date, hour);

CREATE TABLE trends_metrics (
    date Date,
    keyword String,
    region String,
    interest_score UInt8,
    related_queries Array(String),
    rising_queries Array(String)
) ENGINE = MergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (keyword, region, date);

-- Materialized views for real-time aggregations
CREATE MATERIALIZED VIEW daily_sales_summary
ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (date, platform, sku)
AS SELECT
    date,
    platform,
    sku,
    sum(revenue) as total_revenue,
    sum(quantity) as total_quantity,
    uniq(customer_id) as unique_customers
FROM sales_raw_stream
GROUP BY date, platform, sku;
```

---

## 🚀 Implementation Roadmap

### Phase 1: Foundation (Weeks 1-4)
```yaml
Week 1-2: Multi-Tenant Infrastructure Setup
  tasks:
    - AWS account setup with multi-tenant IAM configuration
    - VPC, subnets, and security groups with tenant isolation
    - EKS cluster for Kubernetes with tenant-aware scheduling
    - RDS instances (PostgreSQL) with RLS and partitioning
    - S3 buckets with tenant path-based isolation
    - CI/CD pipeline setup (GitHub Actions) with tenant deployments
  deliverables:
    - Terraform infrastructure code (multi-tenant)
    - Kubernetes manifests with tenant isolation
    - Multi-tenant monitoring setup
    - Tenant-aware security policies and compliance

Week 3-4: Multi-Tenant Core Services Development
  tasks:
    - FastAPI application scaffold with tenant middleware
    - Multi-tenant database schema implementation
    - Tenant-aware authentication and authorization
    - Basic API endpoints with tenant isolation
    - Docker containerization with tenant context
    - Tenant management service
  deliverables:
    - Core API service with multi-tenancy
    - Multi-tenant database migrations
    - Tenant-aware authentication system
    - API documentation (OpenAPI) with tenant examples
    - Tenant onboarding/management endpoints
```

### Phase 2: Data Integration (Weeks 5-8)
```yaml
Week 5-6: API Connectors
  tasks:
    - Amazon MWS/Advertising API integration
    - eBay Trading/Analytics API setup
    - Google Ads API connector
    - Website analytics integration
    - Google Trends API (pytrends)
  deliverables:
    - Data connector modules
    - Error handling and retries
    - Rate limiting compliance
    - Data validation schemas

Week 7-8: Data Pipeline
  tasks:
    - Apache Airflow setup
    - ETL DAGs for each data source
    - Data quality monitoring
    - Real-time streaming setup
    - dbt transformations
  deliverables:
    - Automated data pipelines
    - Data quality dashboards
    - Monitoring and alerting
    - Documentation and runbooks
```

### Phase 3: Analytics Engine (Weeks 9-12)
```yaml
Week 9-10: ROI Analytics
  tasks:
    - ROI calculation algorithms
    - Cross-platform attribution
    - Performance metrics computation
    - Historical analysis tools
    - Automated reporting
  deliverables:
    - ROI analytics service
    - Performance dashboards
    - Automated reports
    - Business intelligence tools

Week 11-12: Google Trends Integration
  tasks:
    - Trend analysis algorithms
    - Opportunity detection engine
    - Seasonal pattern recognition
    - Market intelligence reports
    - Competitive analysis tools
  deliverables:
    - Trends analysis service
    - Opportunity scoring system
    - Market intelligence dashboard
    - Product planning tools
```

### Phase 4: AI/ML Development (Weeks 13-18)
```yaml
Week 13-14: ML Infrastructure
  tasks:
    - MLflow setup for model management
    - Feature engineering pipeline
    - Model training infrastructure
    - Data preprocessing automation
    - Model validation framework
  deliverables:
    - ML platform setup
    - Feature store
    - Training pipelines
    - Model registry

Week 15-16: Forecasting Models
  tasks:
    - Demand forecasting models (ARIMA, Prophet, LSTM)
    - Product opportunity models
    - Market timing algorithms
    - Model ensemble techniques
    - Backtesting framework
  deliverables:
    - Production-ready models
    - Model performance reports
    - Backtesting results
    - Model documentation

Week 17-18: Model Deployment
  tasks:
    - Real-time inference API
    - Batch prediction jobs
    - A/B testing framework
    - Model monitoring system
    - Performance optimization
  deliverables:
    - Deployed models
    - Inference APIs
    - Monitoring dashboards
    - Performance benchmarks
```

### Phase 5: Frontend Development (Weeks 19-22)
```yaml
Week 19-20: React Application
  tasks:
    - React.js application setup
    - Component library development
    - State management (Redux)
    - API integration
    - Responsive design
  deliverables:
    - Core web application
    - Component library
    - API integration layer
    - Mobile-responsive design

Week 21-22: Dashboard & Visualizations
  tasks:
    - D3.js visualizations
    - Interactive charts and graphs
    - Real-time data updates
    - Custom dashboard builder
    - Export and sharing features
  deliverables:
    - Interactive dashboards
    - Visualization library
    - Real-time updates
    - Export functionality
```

### Phase 6: Testing & Optimization (Weeks 23-24)
```yaml
Week 23: Testing & Quality Assurance
  tasks:
    - Unit testing (95% coverage)
    - Integration testing
    - End-to-end testing
    - Performance testing
    - Security testing
  deliverables:
    - Comprehensive test suite
    - Performance benchmarks
    - Security assessment
    - Bug fixes and optimizations

Week 24: Production Deployment
  tasks:
    - Production environment setup
    - Load testing and optimization
    - Security hardening
    - Monitoring and alerting
    - Documentation and training
  deliverables:
    - Production-ready system
    - Operations documentation
    - User training materials
    - Go-live plan
```

---

## 🔒 Multi-Tenant Security Architecture

### Security Framework
```yaml
Authentication & Authorization:
  methods:
    - OAuth 2.0 with JWT tokens (tenant-aware)
    - API key authentication for services
    - Multi-factor authentication (MFA)
    - Role-based access control (RBAC) + Tenant isolation
  
  user_roles:
    - super_admin: System-wide access across all tenants
    - tenant_admin: Full access within tenant
    - analyst: Read access to tenant data
    - manager: Dashboard access and reports within tenant
    - viewer: Limited dashboard access within tenant
    - api_user: Programmatic access within tenant

Tenant Isolation:
  database_level:
    - Row Level Security (RLS) policies
    - Hash partitioning by tenant_id
    - Tenant-specific database schemas (optional)
  
  application_level:
    - JWT tokens include tenant context
    - Middleware enforces tenant isolation
    - API endpoints automatically filter by tenant
  
  infrastructure_level:
    - Tenant-specific Redis namespaces
    - S3 bucket path isolation
    - Container-level resource limits per tenant

Data Security:
  encryption:
    - TLS 1.3 for data in transit
    - AES-256 encryption for data at rest
    - Database field-level encryption for PII
    - Key management with AWS KMS (tenant-specific keys)
  
  privacy:
    - GDPR compliance for EU customers (per tenant)
    - CCPA compliance for California customers (per tenant)
    - Data anonymization for analytics
    - Audit logging for all data access (tenant-isolated)
    - Data residency options per tenant
    - Right to be forgotten (tenant-specific data deletion)
  
  tenant_data_isolation:
    - Complete logical separation of tenant data
    - Cross-tenant data access prevention
    - Tenant-specific backup and recovery
    - Data export/import per tenant

API Security:
  protection:
    - Rate limiting per tenant plan (100-10000 req/hour)
    - Request/response validation with tenant context
    - SQL injection prevention with RLS
    - CORS policy enforcement (tenant-specific origins)
    - API gateway with WAF and tenant isolation
    - DDoS protection per tenant
    - Tenant-specific API quotas and billing
  
  multi_tenant_specific:
    - Tenant subdomain validation
    - Cross-tenant request blocking
    - Tenant-aware error messages (no data leakage)
    - Usage monitoring per tenant
    - Automatic tenant suspension for abuse

Infrastructure Security:
  measures:
    - VPC with private subnets
    - Security groups and NACLs
    - Regular security patches
    - Vulnerability scanning
    - Intrusion detection system
```

### Compliance & Monitoring
```yaml
Compliance Standards:
  - SOC 2 Type II
  - ISO 27001
  - GDPR (General Data Protection Regulation)
  - CCPA (California Consumer Privacy Act)
  - PCI DSS (for payment data)

Monitoring & Alerting:
  security_monitoring:
    - Failed authentication attempts
    - Unusual API usage patterns
    - Data access anomalies
    - System vulnerability alerts
    - Compliance violation warnings
  
  incident_response:
    - 24/7 security monitoring
    - Automated threat detection
    - Incident response playbooks
    - Security event logging
    - Forensic analysis capabilities
```

---

## 📈 Performance & Scalability

### Performance Targets (Multi-Tenant)
```yaml
Response Times:
  - API responses: <200ms (95th percentile) per tenant
  - Dashboard loading: <2 seconds per tenant
  - Report generation: <30 seconds per tenant
  - ML predictions: <500ms (real-time) per tenant
  - Data pipeline processing: <1 hour per tenant
  - Tenant isolation overhead: <50ms

Throughput:
  - API requests: 10,000 RPS sustained (across all tenants)
  - Data ingestion: 1M records/hour (distributed across tenants)
  - Concurrent users: 10,000+ (across all tenants)
  - Database queries: <100ms average (with RLS overhead)
  - Tenant switching: <100ms

Scalability:
  - Support: 1000+ active tenants
  - Growth rate: 50+ new tenants/month
  - Tenant data size: Up to 10TB per enterprise tenant
  - Auto-scaling based on tenant usage patterns

Availability:
  - System uptime: 99.9% (8.77 hours downtime/year)
  - Planned maintenance: <4 hours/month
  - RTO (Recovery Time Objective): 4 hours
  - RPO (Recovery Point Objective): 1 hour
```

### Multi-Tenant Scalability Strategy
```yaml
Horizontal Scaling:
  - Microservices architecture with tenant-aware routing
  - Container orchestration (Kubernetes) with tenant-based pods
  - Auto-scaling based on per-tenant metrics
  - Load balancing with tenant affinity
  - Database read replicas with tenant distribution
  - Tenant-specific worker processes

Vertical Scaling:
  - Resource optimization per tenant tier
  - Tenant-aware caching strategies (Redis namespaces)
  - Database indexing optimization for multi-tenancy
  - Query optimization with RLS consideration
  - CDN for static assets with tenant path isolation

Tenant-Specific Scaling:
  - Resource allocation based on subscription plan
  - Isolated compute resources for enterprise tenants
  - Tenant usage monitoring and throttling
  - Automatic resource scaling per tenant growth
  - Cost allocation and chargeback per tenant

Data Scaling:
  - Database partitioning
  - Data archiving strategies
  - Distributed computing (Spark)
  - Stream processing (Kafka)
  - Data lake architecture (S3)
```

---

## 🔍 Monitoring & Observability

### Multi-Tenant Monitoring Stack
```yaml
Application Monitoring:
  prometheus:
    metrics:
      - Request rates and latencies (per tenant)
      - Error rates and types (per tenant)
      - Resource utilization (per tenant)
      - Business metrics (sales, ROI per tenant)
      - Model performance metrics (per tenant)
      - Tenant-specific SLA compliance
      - Cross-tenant resource usage
      - Tenant onboarding/churn metrics
    
  grafana:
    dashboards:
      - System overview (multi-tenant)
      - API performance (per tenant)
      - Database metrics (with tenant breakdown)
      - ML model performance (per tenant)
      - Business KPIs (per tenant)
      - Tenant usage and billing metrics
      - Cross-tenant resource utilization
      - Tenant SLA compliance dashboard

Infrastructure Monitoring:
  cloudwatch:
    metrics:
      - EC2 instance health (tenant workload distribution)
      - RDS performance (tenant query patterns)
      - S3 usage statistics (per tenant path)
      - Lambda function metrics (tenant-specific executions)
      - EKS cluster status (tenant pod distribution)
    
  alerts:
    - High CPU/memory usage (per tenant/global)
    - Database connection pool exhaustion (tenant-specific)
    - API error rate spikes (per tenant)
    - Model prediction accuracy drops (per tenant)
    - Data pipeline failures (per tenant)
    - Tenant quota exceeded
    - Cross-tenant data access attempts
    - Tenant subscription expiration

Log Management:
  elk_stack:
    elasticsearch: "Centralized log storage with tenant field indexing"
    logstash: "Log processing with tenant context parsing"
    kibana: "Log visualization with tenant-based access control"
    
  log_categories:
    - Application logs (INFO, WARN, ERROR) with tenant_id
    - Audit logs (user actions, data access) per tenant
    - Security logs (authentication, authorization) with tenant context
    - Performance logs (slow queries, timeouts) per tenant
    - Business logs (transactions, conversions) per tenant
    - Multi-tenancy logs (tenant creation, suspension, deletion)
    - Cross-tenant access attempt logs
    - Billing and usage logs per tenant
```

### Health Checks & SLAs
```yaml
Health Check Endpoints:
  - /health/liveness: Basic service availability
  - /health/readiness: Service ready to accept traffic
  - /health/detailed: Comprehensive system status
  - /health/dependencies: External service status

Service Level Agreements:
  availability:
    - Enterprise tenants: 99.95% uptime
    - Professional tenants: 99.9% uptime
    - Starter tenants: 99.5% uptime
    - Maintenance windows: Sundays 2-6 AM UTC (tenant-specific)
    
  performance:
    - API response time: <200ms (95th percentile) per tenant
    - Dashboard load time: <2 seconds per tenant
    - Data freshness: <15 minutes for critical metrics per tenant
    - Tenant isolation: <50ms overhead
    
  support:
    - Enterprise: 24/7 dedicated support
    - Professional: Business hours support
    - Starter: Community support + email
    
  tenant_specific_slas:
    - Custom SLAs for enterprise customers
    - Tenant-specific maintenance windows
    - Guaranteed resource allocation per plan
    - Data residency compliance per tenant
```

---

## 🧪 Testing Strategy

### Test Pyramid
```yaml
Unit Tests (70%):
  frameworks: [pytest, jest]
  coverage_target: 95%
  scope:
    - Business logic functions
    - Data transformation logic
    - ML model functions
    - API endpoint handlers
    - Utility functions
  
  test_types:
    - Pure function testing
    - Mock external dependencies
    - Edge case validation
    - Error handling verification

Integration Tests (20%):
  frameworks: [pytest-integration, supertest]
  scope:
    - Database interactions
    - External API calls
    - Service-to-service communication
    - Data pipeline end-to-end
    - ML model training/inference
  
  test_environments:
    - Dedicated test databases
    - Mock external services
    - Test data fixtures
    - Container-based isolation

End-to-End Tests (10%):
  frameworks: [cypress, playwright]
  scope:
    - Complete user workflows
    - Dashboard functionality
    - Data ingestion to visualization
    - ML prediction pipeline
    - API integration scenarios
  
  environments:
    - Staging environment
    - Production-like data
    - Real external service connections
    - Performance validation
```

### Testing Automation
```yaml
Continuous Testing:
  pre_commit:
    - Code linting (black, flake8, eslint)
    - Type checking (mypy, typescript)
    - Security scanning (bandit, npm audit)
    - Unit test execution
  
  ci_pipeline:
    - Unit and integration tests
    - Code coverage reporting
    - Security vulnerability scanning
    - Performance regression testing
    - Docker image scanning
  
  deployment_pipeline:
    - Staging environment deployment
    - End-to-end test execution
    - Performance benchmarking
    - Security penetration testing
    - Production deployment approval

Quality Gates:
  - Code coverage: >95%
  - Test pass rate: 100%
  - Security scan: No high/critical issues
  - Performance: <200ms API response time
  - Accessibility: WCAG 2.1 AA compliance
```

---

## 📋 Project Deliverables

### Technical Deliverables
```yaml
Week 4:
  - Multi-tenant Infrastructure as Code (Terraform)
  - Core API service with tenant-aware authentication
  - Multi-tenant database schema and migrations
  - CI/CD pipeline with tenant deployment strategies
  - Tenant management and onboarding system

Week 8:
  - Complete tenant-aware data ingestion pipeline
  - All external API connectors with tenant isolation
  - Per-tenant data validation and quality monitoring
  - Real-time data streaming with tenant context
  - Tenant usage tracking and billing foundation

Week 12:
  - ROI analytics engine
  - Google Trends integration
  - Performance dashboards
  - Automated reporting system

Week 18:
  - Production-ready ML models
  - Demand forecasting API
  - Product opportunity detection
  - Model monitoring and retraining

Week 22:
  - Complete web application
  - Interactive dashboards
  - Real-time data visualization
  - Mobile-responsive design

Week 24:
  - Production deployment
  - Comprehensive documentation
  - User training materials
  - Operations runbooks
```

### Documentation Deliverables
```yaml
Technical Documentation:
  - System architecture documentation
  - API documentation (OpenAPI/Swagger)
  - Database schema documentation
  - Deployment and operations guide
  - Monitoring and troubleshooting guide

User Documentation:
  - User manual and tutorials
  - Dashboard user guide
  - API integration guide
  - FAQ and troubleshooting
  - Video training materials

Business Documentation:
  - Project requirements document
  - Business process documentation
  - ROI calculation methodology
  - ML model explanations
  - Compliance and security documentation
```

---

## 🎯 Success Metrics & KPIs

### Technical KPIs
```yaml
System Performance:
  - API response time: <200ms (target)
  - System uptime: 99.9% (target)
  - Data processing latency: <1 hour
  - ML model accuracy: >85% (demand forecasting)
  - Dashboard load time: <2 seconds

Data Quality:
  - Data completeness: >98%
  - Data accuracy: >99%
  - Data freshness: <15 minutes
  - Pipeline success rate: >99.5%
  - Data validation pass rate: >99%

Development Metrics:
  - Code coverage: >95%
  - Deployment frequency: Daily
  - Lead time for changes: <1 day
  - Mean time to recovery: <4 hours
  - Change failure rate: <5%
```

### Business KPIs
```yaml
Multi-Tenant SaaS Metrics:
  - Monthly Recurring Revenue (MRR) growth
  - Customer Acquisition Cost (CAC) per plan
  - Customer Lifetime Value (CLV) per tenant
  - Churn rate by subscription tier
  - Tenant onboarding time and success rate
  - Support ticket resolution time per plan
  - Feature adoption rate per tenant

ROI Analysis (Per Tenant):
  - Platform ROI calculation accuracy per tenant
  - Cross-platform attribution insights per tenant
  - Marketing spend optimization per tenant
  - Inventory turnover improvement per tenant
  - Profit margin analysis per tenant

Demand Forecasting:
  - Forecast accuracy: >85%
  - Inventory optimization: 40% reduction in stockouts
  - Demand planning efficiency: 30% improvement
  - Revenue prediction accuracy: >80%
  - Planning cycle time reduction: 50%

Product Planning:
  - New product opportunity identification
  - Market timing optimization
  - Competitive advantage metrics
  - Product launch success rate
  - Market trend prediction accuracy

User Adoption (Multi-Tenant):
  - Daily active users per tenant
  - Feature utilization rates per plan tier
  - User satisfaction scores per tenant
  - Time to insight reduction per tenant
  - Decision-making speed improvement per tenant
  - Tenant expansion (plan upgrades)
  - User invitation and collaboration rates
  - API usage adoption per tenant
```

---

## 🔄 Maintenance & Support

### Ongoing Maintenance
```yaml
Regular Tasks:
  daily:
    - Multi-tenant system health monitoring
    - Per-tenant data pipeline status checks
    - Tenant-specific performance metrics review
    - Cross-tenant security alert monitoring
    - Tenant data backup verification
    - Billing usage tracking validation
  
  weekly:
    - Per-tenant ML model performance review
    - Tenant-specific data quality reports
    - Multi-tenant capacity planning assessment
    - Security patch evaluation (tenant impact)
    - Per-tenant user feedback review
    - Tenant churn risk assessment
  
  monthly:
    - Per-tenant model retraining evaluation
    - Multi-tenant performance optimization review
    - Tenant-specific cost optimization analysis
    - Multi-tenant documentation updates
    - Tenant-aware disaster recovery testing
    - Subscription plan effectiveness review
    - Tenant resource utilization analysis
    - Cross-tenant data isolation audits

Annual Tasks:
  - Multi-tenant security audit and penetration testing
  - Per-tenant compliance certification renewal
  - Technology stack evaluation for multi-tenancy
  - Multi-tenant capacity planning and scaling
  - Tenant-aware business continuity plan review
  - Tenant data retention and archival strategy
  - Subscription pricing model optimization
  - Multi-tenant architecture review and improvements
```

### Support Structure
```yaml
Support Tiers:
  tier_1: "Basic user support per subscription plan"
  tier_2: "Advanced technical support and tenant integrations"
  tier_3: "Multi-tenant system administration"
  tier_4: "Emergency response and critical tenant issues"
  tier_5: "Dedicated enterprise tenant support"

Plan-Based Support:
  starter_plan:
    - Community support forum
    - Email support (48h response)
    - Basic documentation
  
  professional_plan:
    - Priority email support (24h response)
    - Live chat during business hours
    - Advanced documentation and tutorials
  
  enterprise_plan:
    - Dedicated support representative
    - 24/7 phone and email support
    - Custom onboarding and training
    - Priority feature requests

Support Channels:
  - Help desk ticketing system
  - Live chat for urgent issues
  - Email support for general inquiries
  - Phone support for critical issues
  - Knowledge base and documentation

Response Times (Plan-Based):
  enterprise:
    - Critical (tenant down): 15 minutes
    - High (major functionality impaired): 1 hour
    - Medium (minor issues): 4 hours
    - Low (questions/enhancements): 24 hours
  
  professional:
    - Critical (tenant down): 1 hour
    - High (major functionality impaired): 4 hours
    - Medium (minor issues): 24 hours
    - Low (questions/enhancements): 48 hours
  
  starter:
    - Critical (tenant down): 4 hours
    - High (major functionality impaired): 24 hours
    - Medium (minor issues): 72 hours
    - Low (questions/enhancements): 1 week
```

---

This comprehensive architecture blueprint provides a complete roadmap for developing a scalable, multi-tenant, AI-powered sales analytics platform. The design emphasizes modularity, scalability, maintainability, and complete tenant isolation while incorporating modern best practices for SaaS applications, data engineering, machine learning, and software architecture.

### Multi-Tenancy Benefits

✅ **Cost Efficiency**: Shared infrastructure reduces per-tenant costs  
✅ **Faster Time-to-Market**: Single codebase serves multiple customers  
✅ **Centralized Management**: Unified monitoring, updates, and maintenance  
✅ **Elastic Scaling**: Automatic scaling based on aggregate demand  
✅ **Feature Consistency**: All tenants benefit from feature updates simultaneously  
✅ **Compliance Ready**: Built-in audit trails and data isolation for regulations  
✅ **Revenue Optimization**: Multiple subscription tiers and usage-based billing