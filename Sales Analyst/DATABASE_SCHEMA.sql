-- ============================================================================
-- Sales Analytics Platform - Database Schema
-- Multi-Tenant SaaS Application with Row-Level Security (RLS)
-- ============================================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- ============================================================================
-- ENUMS AND CUSTOM TYPES
-- ============================================================================

-- Tenant and User related enums
CREATE TYPE tenant_status AS ENUM ('trial', 'active', 'suspended', 'cancelled');
CREATE TYPE subscription_plan AS ENUM ('starter', 'professional', 'enterprise', 'custom');
CREATE TYPE user_role AS ENUM ('super_admin', 'tenant_admin', 'user_manager', 'analyst', 'viewer', 'api_user');
CREATE TYPE user_status AS ENUM ('pending', 'active', 'suspended', 'deactivated');

-- Platform and business enums
CREATE TYPE sales_platform AS ENUM ('amazon', 'ebay', 'website');
CREATE TYPE marketing_platform AS ENUM ('google_ads', 'amazon_ads', 'ebay_ads');
CREATE TYPE campaign_status AS ENUM ('active', 'paused', 'completed', 'cancelled');
CREATE TYPE data_source_status AS ENUM ('connected', 'disconnected', 'error', 'pending');

-- Forecasting and ML enums
CREATE TYPE forecast_horizon AS ENUM ('7_days', '14_days', '30_days', '90_days');
CREATE TYPE model_status AS ENUM ('training', 'active', 'deprecated', 'failed');
CREATE TYPE opportunity_priority AS ENUM ('high', 'medium', 'low');

-- ============================================================================
-- CORE MULTI-TENANT TABLES
-- ============================================================================

-- Tenants table - Core multi-tenancy
CREATE TABLE tenants (
    tenant_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subdomain VARCHAR(50) UNIQUE NOT NULL,
    company_name VARCHAR(200) NOT NULL,
    custom_domain VARCHAR(255),
    plan subscription_plan NOT NULL DEFAULT 'starter',
    status tenant_status NOT NULL DEFAULT 'trial',
    trial_ends_at TIMESTAMP WITH TIME ZONE,
    subscription_ends_at TIMESTAMP WITH TIME ZONE,
    settings JSONB DEFAULT '{}',
    
    -- Billing and limits
    max_users INTEGER NOT NULL DEFAULT 5,
    max_products INTEGER NOT NULL DEFAULT 1000,
    api_calls_per_month INTEGER NOT NULL DEFAULT 10000,
    data_retention_months INTEGER NOT NULL DEFAULT 12,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    
    -- Constraints
    CONSTRAINT valid_subdomain CHECK (subdomain ~ '^[a-z0-9-]+$'),
    CONSTRAINT valid_plan_limits CHECK (
        (plan = 'starter' AND max_users <= 5) OR
        (plan = 'professional' AND max_users <= 25) OR
        (plan = 'enterprise' AND max_users <= 500)
    )
);

-- Tenant usage tracking
CREATE TABLE tenant_usage (
    usage_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    usage_date DATE NOT NULL,
    
    -- Usage metrics
    api_calls_count INTEGER DEFAULT 0,
    data_ingestion_mb DECIMAL(10,2) DEFAULT 0,
    storage_used_mb DECIMAL(10,2) DEFAULT 0,
    active_users_count INTEGER DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, usage_date)
);

-- Users table with multi-tenant support
CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    role user_role NOT NULL DEFAULT 'viewer',
    status user_status NOT NULL DEFAULT 'pending',
    
    -- Authentication
    email_verified_at TIMESTAMP WITH TIME ZONE,
    two_factor_enabled BOOLEAN DEFAULT FALSE,
    two_factor_secret VARCHAR(32),
    last_login_at TIMESTAMP WITH TIME ZONE,
    login_attempts INTEGER DEFAULT 0,
    locked_until TIMESTAMP WITH TIME ZONE,
    
    -- Preferences
    timezone VARCHAR(50) DEFAULT 'UTC',
    language VARCHAR(10) DEFAULT 'en',
    preferences JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    
    UNIQUE(tenant_id, email)
);

-- ============================================================================
-- PRODUCT AND INVENTORY MANAGEMENT
-- ============================================================================

-- Products table (tenant-specific)
CREATE TABLE products (
    product_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    sku VARCHAR(100) NOT NULL,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    subcategory VARCHAR(100),
    brand VARCHAR(100),
    
    -- Pricing and costs
    base_cost DECIMAL(12,4),
    base_price DECIMAL(12,4),
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Physical attributes
    weight_grams DECIMAL(8,2),
    dimensions_cm JSONB, -- {length: 10, width: 8, height: 5}
    color VARCHAR(50),
    size VARCHAR(50),
    
    -- Product status
    is_active BOOLEAN DEFAULT TRUE,
    is_discontinued BOOLEAN DEFAULT FALSE,
    
    -- SEO and marketing
    tags TEXT[],
    keywords TEXT[],
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES users(user_id),
    
    UNIQUE(tenant_id, sku)
);

-- Product platform mappings (for cross-platform SKU management)
CREATE TABLE product_platform_mappings (
    mapping_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    platform sales_platform NOT NULL,
    platform_product_id VARCHAR(255) NOT NULL, -- Platform-specific product ID
    platform_sku VARCHAR(255),
    platform_title VARCHAR(500),
    platform_price DECIMAL(12,4),
    platform_fees_percentage DECIMAL(5,4) DEFAULT 0,
    
    is_active BOOLEAN DEFAULT TRUE,
    last_sync_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, platform, platform_product_id)
);

-- Inventory levels (real-time inventory tracking)
CREATE TABLE inventory_levels (
    inventory_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    platform sales_platform NOT NULL,
    location VARCHAR(100) DEFAULT 'default', -- warehouse location
    
    -- Inventory quantities
    quantity_available INTEGER NOT NULL DEFAULT 0,
    quantity_reserved INTEGER NOT NULL DEFAULT 0,
    quantity_incoming INTEGER NOT NULL DEFAULT 0,
    
    -- Reorder management
    reorder_point INTEGER DEFAULT 0,
    reorder_quantity INTEGER DEFAULT 0,
    max_stock_level INTEGER,
    
    -- Costs
    unit_cost DECIMAL(10,4),
    carrying_cost_percentage DECIMAL(5,4) DEFAULT 0,
    
    -- Last update tracking
    last_updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_sync_at TIMESTAMP WITH TIME ZONE,
    
    UNIQUE(tenant_id, product_id, platform, location)
);

-- ============================================================================
-- SALES AND TRANSACTIONS
-- ============================================================================

-- Sales transactions (main transaction table)
CREATE TABLE sales_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id),
    platform sales_platform NOT NULL,
    
    -- Transaction identifiers
    platform_order_id VARCHAR(255) NOT NULL,
    platform_transaction_id VARCHAR(255),
    
    -- Customer information
    customer_id VARCHAR(255),
    customer_email VARCHAR(255),
    customer_name VARCHAR(255),
    
    -- Transaction details
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(12,4) NOT NULL,
    total_price DECIMAL(12,4) NOT NULL,
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Fees and costs
    platform_fees DECIMAL(12,4) DEFAULT 0,
    payment_processing_fees DECIMAL(12,4) DEFAULT 0,
    shipping_cost DECIMAL(12,4) DEFAULT 0,
    tax_amount DECIMAL(12,4) DEFAULT 0,
    
    -- Geographic information
    shipping_country VARCHAR(2),
    shipping_state VARCHAR(100),
    shipping_city VARCHAR(100),
    
    -- Timestamps
    transaction_date TIMESTAMP WITH TIME ZONE NOT NULL,
    shipped_date TIMESTAMP WITH TIME ZONE,
    delivered_date TIMESTAMP WITH TIME ZONE,
    
    -- Status and metadata
    transaction_status VARCHAR(50) DEFAULT 'completed',
    metadata JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, platform, platform_order_id, product_id)
);

-- Partition sales_transactions by month for performance
CREATE TABLE sales_transactions_y2024m01 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE sales_transactions_y2024m02 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
-- Additional partitions would be created programmatically

-- Customer analytics (aggregated customer data)
CREATE TABLE customer_analytics (
    customer_analytics_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    customer_id VARCHAR(255) NOT NULL,
    platform sales_platform NOT NULL,
    
    -- Customer metrics
    first_order_date TIMESTAMP WITH TIME ZONE,
    last_order_date TIMESTAMP WITH TIME ZONE,
    total_orders INTEGER DEFAULT 0,
    total_revenue DECIMAL(12,4) DEFAULT 0,
    average_order_value DECIMAL(12,4) DEFAULT 0,
    
    -- Behavioral metrics
    days_since_last_order INTEGER,
    order_frequency_days DECIMAL(8,2),
    customer_lifetime_value DECIMAL(12,4) DEFAULT 0,
    
    -- Segmentation
    customer_segment VARCHAR(50), -- 'new', 'regular', 'vip', 'at_risk', 'churned'
    
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, customer_id, platform)
);

-- ============================================================================
-- MARKETING AND ADVERTISING
-- ============================================================================

-- Marketing campaigns
CREATE TABLE marketing_campaigns (
    campaign_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    platform marketing_platform NOT NULL,
    
    -- Campaign identifiers
    platform_campaign_id VARCHAR(255) NOT NULL,
    campaign_name VARCHAR(200) NOT NULL,
    campaign_type VARCHAR(100), -- 'search', 'display', 'shopping', etc.
    
    -- Campaign details
    start_date DATE,
    end_date DATE,
    status campaign_status DEFAULT 'active',
    
    -- Budget and bidding
    daily_budget DECIMAL(12,4),
    total_budget DECIMAL(12,4),
    bid_strategy VARCHAR(100),
    
    -- Targeting
    target_keywords TEXT[],
    target_demographics JSONB,
    target_locations TEXT[],
    
    -- Campaign settings
    settings JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, platform, platform_campaign_id)
);

-- Marketing performance metrics (daily aggregated data)
CREATE TABLE marketing_performance (
    performance_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    campaign_id UUID NOT NULL REFERENCES marketing_campaigns(campaign_id) ON DELETE CASCADE,
    date DATE NOT NULL,
    
    -- Performance metrics
    impressions INTEGER DEFAULT 0,
    clicks INTEGER DEFAULT 0,
    conversions INTEGER DEFAULT 0,
    cost DECIMAL(12,4) DEFAULT 0,
    revenue DECIMAL(12,4) DEFAULT 0,
    
    -- Calculated metrics
    click_through_rate DECIMAL(8,6) DEFAULT 0,
    conversion_rate DECIMAL(8,6) DEFAULT 0,
    cost_per_click DECIMAL(12,4) DEFAULT 0,
    cost_per_conversion DECIMAL(12,4) DEFAULT 0,
    return_on_ad_spend DECIMAL(8,4) DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, campaign_id, date)
);

-- ============================================================================
-- GOOGLE TRENDS AND MARKET INTELLIGENCE
-- ============================================================================

-- Google Trends data
CREATE TABLE google_trends_data (
    trends_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    keyword VARCHAR(255) NOT NULL,
    region VARCHAR(10) DEFAULT 'US',
    category INTEGER, -- Google Trends category ID
    
    -- Trend metrics
    interest_score INTEGER CHECK (interest_score >= 0 AND interest_score <= 100),
    timeframe VARCHAR(20), -- '1h', '4h', '1d', '7d', '1m', etc.
    
    -- Related data
    related_queries JSONB DEFAULT '[]',
    rising_queries JSONB DEFAULT '[]',
    related_topics JSONB DEFAULT '[]',
    
    -- Temporal data
    data_date DATE NOT NULL,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Trend analysis
    trend_direction VARCHAR(20), -- 'rising', 'falling', 'stable'
    velocity_score DECIMAL(8,4) DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, keyword, region, data_date, timeframe)
);

-- Product opportunity analysis
CREATE TABLE product_opportunities (
    opportunity_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    keyword VARCHAR(255) NOT NULL,
    category VARCHAR(100),
    
    -- Opportunity metrics
    opportunity_score DECIMAL(8,4) CHECK (opportunity_score >= 0 AND opportunity_score <= 100),
    market_potential DECIMAL(15,4),
    competition_score DECIMAL(8,4),
    trend_velocity DECIMAL(8,4),
    seasonality_score DECIMAL(8,4),
    
    -- Market analysis
    search_volume_monthly INTEGER,
    competition_level VARCHAR(20), -- 'low', 'medium', 'high'
    entry_barrier_score DECIMAL(8,4),
    profit_potential DECIMAL(8,4),
    
    -- Recommendations
    priority opportunity_priority DEFAULT 'medium',
    recommended_action TEXT,
    optimal_launch_timing DATE,
    
    -- Analysis metadata
    analyzed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, keyword, analyzed_at::date)
);

-- ============================================================================
-- AI/ML AND FORECASTING
-- ============================================================================

-- ML models registry
CREATE TABLE ml_models (
    model_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    model_name VARCHAR(200) NOT NULL,
    model_type VARCHAR(100) NOT NULL, -- 'demand_forecast', 'price_optimization', etc.
    version VARCHAR(50) NOT NULL,
    
    -- Model details
    algorithm VARCHAR(100), -- 'ARIMA', 'Prophet', 'LSTM', etc.
    hyperparameters JSONB DEFAULT '{}',
    features_used TEXT[],
    training_data_period DATERANGE,
    
    -- Performance metrics
    accuracy_score DECIMAL(8,6),
    mae DECIMAL(12,4), -- Mean Absolute Error
    mape DECIMAL(8,4), -- Mean Absolute Percentage Error
    rmse DECIMAL(12,4), -- Root Mean Square Error
    
    -- Model lifecycle
    status model_status DEFAULT 'training',
    trained_at TIMESTAMP WITH TIME ZONE,
    deployed_at TIMESTAMP WITH TIME ZONE,
    deprecated_at TIMESTAMP WITH TIME ZONE,
    
    -- Model artifacts
    model_path VARCHAR(500), -- S3 path or similar
    model_size_mb DECIMAL(10,2),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, model_name, version)
);

-- Demand forecasts
CREATE TABLE demand_forecasts (
    forecast_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id),
    model_id UUID NOT NULL REFERENCES ml_models(model_id),
    
    -- Forecast details
    forecast_date DATE NOT NULL,
    horizon forecast_horizon NOT NULL,
    predicted_demand DECIMAL(12,4) NOT NULL,
    
    -- Confidence intervals
    confidence_level DECIMAL(5,4) DEFAULT 0.95,
    prediction_lower_bound DECIMAL(12,4),
    prediction_upper_bound DECIMAL(12,4),
    
    -- Seasonality and trends
    seasonal_component DECIMAL(12,4) DEFAULT 0,
    trend_component DECIMAL(12,4) DEFAULT 0,
    
    -- External factors considered
    external_factors JSONB DEFAULT '{}', -- holidays, promotions, events
    
    -- Forecast metadata
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    actual_demand DECIMAL(12,4), -- Filled in after the forecast period
    accuracy_percentage DECIMAL(8,4), -- Calculated after actuals available
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, product_id, forecast_date, horizon)
);

-- Feature store for ML features
CREATE TABLE ml_features (
    feature_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id),
    feature_date DATE NOT NULL,
    
    -- Sales features
    sales_velocity_7d DECIMAL(12,4),
    sales_velocity_30d DECIMAL(12,4),
    sales_growth_rate DECIMAL(8,4),
    seasonality_index DECIMAL(8,4),
    
    -- Price features
    price_change_percentage DECIMAL(8,4),
    price_competitiveness DECIMAL(8,4),
    average_selling_price DECIMAL(12,4),
    
    -- Inventory features
    inventory_turnover DECIMAL(8,4),
    days_of_inventory DECIMAL(8,2),
    stockout_risk_score DECIMAL(8,4),
    
    -- Market features
    market_share_percentage DECIMAL(8,4),
    competition_intensity DECIMAL(8,4),
    search_interest_score DECIMAL(8,4),
    
    -- External features
    economic_indicator DECIMAL(8,4),
    weather_impact_score DECIMAL(8,4),
    holiday_impact_score DECIMAL(8,4),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, product_id, feature_date)
);

-- ============================================================================
-- INTEGRATION AND DATA SOURCES
-- ============================================================================

-- Data source connections
CREATE TABLE data_source_connections (
    connection_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    source_type VARCHAR(50) NOT NULL, -- 'amazon_mws', 'ebay_trading', 'google_ads', etc.
    connection_name VARCHAR(200) NOT NULL,
    
    -- Connection details
    status data_source_status DEFAULT 'pending',
    credentials JSONB NOT NULL, -- Encrypted credentials
    configuration JSONB DEFAULT '{}',
    
    -- Sync settings
    sync_frequency_minutes INTEGER DEFAULT 60,
    last_sync_at TIMESTAMP WITH TIME ZONE,
    next_sync_at TIMESTAMP WITH TIME ZONE,
    
    -- Error handling
    last_error_message TEXT,
    consecutive_failures INTEGER DEFAULT 0,
    
    -- Rate limiting
    api_calls_made_today INTEGER DEFAULT 0,
    daily_api_limit INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES users(user_id),
    
    UNIQUE(tenant_id, source_type, connection_name)
);

-- Data sync logs
CREATE TABLE data_sync_logs (
    sync_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    connection_id UUID NOT NULL REFERENCES data_source_connections(connection_id) ON DELETE CASCADE,
    
    -- Sync details
    sync_type VARCHAR(50) NOT NULL, -- 'full', 'incremental', 'manual'
    started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    
    -- Results
    status VARCHAR(50) NOT NULL, -- 'running', 'completed', 'failed', 'partial'
    records_processed INTEGER DEFAULT 0,
    records_added INTEGER DEFAULT 0,
    records_updated INTEGER DEFAULT 0,
    records_failed INTEGER DEFAULT 0,
    
    -- Error details
    error_message TEXT,
    error_details JSONB,
    
    -- Performance metrics
    duration_seconds INTEGER,
    api_calls_made INTEGER DEFAULT 0,
    data_size_mb DECIMAL(10,2) DEFAULT 0
);

-- ============================================================================
-- ANALYTICS AND REPORTING
-- ============================================================================

-- ROI calculations (pre-computed for performance)
CREATE TABLE roi_analytics (
    roi_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    calculation_date DATE NOT NULL,
    
    -- Scope of calculation
    product_id UUID REFERENCES products(product_id),
    platform sales_platform,
    category VARCHAR(100),
    
    -- Time period
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Financial metrics
    total_revenue DECIMAL(15,4) NOT NULL DEFAULT 0,
    total_costs DECIMAL(15,4) NOT NULL DEFAULT 0,
    gross_profit DECIMAL(15,4) NOT NULL DEFAULT 0,
    roi_percentage DECIMAL(8,4) NOT NULL DEFAULT 0,
    
    -- Cost breakdown
    product_costs DECIMAL(15,4) DEFAULT 0,
    platform_fees DECIMAL(15,4) DEFAULT 0,
    advertising_costs DECIMAL(15,4) DEFAULT 0,
    operational_costs DECIMAL(15,4) DEFAULT 0,
    
    -- Volume metrics
    units_sold INTEGER DEFAULT 0,
    orders_count INTEGER DEFAULT 0,
    
    -- Performance indicators
    average_order_value DECIMAL(12,4) DEFAULT 0,
    customer_acquisition_cost DECIMAL(12,4) DEFAULT 0,
    lifetime_value DECIMAL(12,4) DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, calculation_date, COALESCE(product_id::text, ''), COALESCE(platform::text, ''), COALESCE(category, ''))
);

-- Performance alerts
CREATE TABLE performance_alerts (
    alert_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    alert_type VARCHAR(100) NOT NULL, -- 'roi_decline', 'inventory_low', 'forecast_deviation', etc.
    severity VARCHAR(20) DEFAULT 'medium', -- 'low', 'medium', 'high', 'critical'
    
    -- Alert content
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    data JSONB DEFAULT '{}', -- Additional alert data
    
    -- Alert targeting
    affected_entity_type VARCHAR(50), -- 'product', 'campaign', 'platform'
    affected_entity_id UUID,
    
    -- Alert lifecycle
    triggered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    acknowledged_at TIMESTAMP WITH TIME ZONE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    acknowledged_by UUID REFERENCES users(user_id),
    
    -- Notification tracking
    notification_sent BOOLEAN DEFAULT FALSE,
    notification_channels TEXT[], -- ['email', 'slack', 'webhook']
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- AUDIT AND LOGGING
-- ============================================================================

-- Audit log for all significant actions
CREATE TABLE audit_logs (
    audit_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(user_id),
    
    -- Action details
    action VARCHAR(100) NOT NULL, -- 'create', 'update', 'delete', 'login', etc.
    entity_type VARCHAR(100) NOT NULL, -- 'product', 'user', 'campaign', etc.
    entity_id UUID,
    
    -- Change tracking
    old_values JSONB,
    new_values JSONB,
    changed_fields TEXT[],
    
    -- Context
    ip_address INET,
    user_agent TEXT,
    session_id UUID,
    api_endpoint VARCHAR(255),
    http_method VARCHAR(10),
    
    -- Result
    success BOOLEAN NOT NULL DEFAULT TRUE,
    error_message TEXT,
    
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================================

-- Multi-tenant indexes (tenant_id + other fields)
CREATE INDEX idx_users_tenant_email ON users(tenant_id, email);
CREATE INDEX idx_products_tenant_sku ON products(tenant_id, sku);
CREATE INDEX idx_products_tenant_category ON products(tenant_id, category) WHERE is_active = TRUE;

-- Sales transaction indexes
CREATE INDEX idx_sales_tenant_date ON sales_transactions(tenant_id, transaction_date DESC);
CREATE INDEX idx_sales_tenant_product ON sales_transactions(tenant_id, product_id);
CREATE INDEX idx_sales_tenant_platform ON sales_transactions(tenant_id, platform);
CREATE INDEX idx_sales_platform_order ON sales_transactions(platform, platform_order_id);

-- Inventory indexes
CREATE INDEX idx_inventory_tenant_product ON inventory_levels(tenant_id, product_id);
CREATE INDEX idx_inventory_low_stock ON inventory_levels(tenant_id) WHERE quantity_available <= reorder_point;

-- Marketing indexes
CREATE INDEX idx_marketing_perf_tenant_date ON marketing_performance(tenant_id, date DESC);
CREATE INDEX idx_campaigns_tenant_platform ON marketing_campaigns(tenant_id, platform);

-- Trends and opportunities indexes
CREATE INDEX idx_trends_tenant_keyword_date ON google_trends_data(tenant_id, keyword, data_date DESC);
CREATE INDEX idx_opportunities_tenant_score ON product_opportunities(tenant_id, opportunity_score DESC);

-- ML and forecasting indexes
CREATE INDEX idx_forecasts_tenant_product_date ON demand_forecasts(tenant_id, product_id, forecast_date DESC);
CREATE INDEX idx_features_tenant_product_date ON ml_features(tenant_id, product_id, feature_date DESC);

-- Analytics indexes
CREATE INDEX idx_roi_tenant_date ON roi_analytics(tenant_id, calculation_date DESC);
CREATE INDEX idx_alerts_tenant_unresolved ON performance_alerts(tenant_id, triggered_at DESC) WHERE resolved_at IS NULL;

-- Audit indexes
CREATE INDEX idx_audit_tenant_timestamp ON audit_logs(tenant_id, timestamp DESC);
CREATE INDEX idx_audit_entity ON audit_logs(entity_type, entity_id);

-- Full-text search indexes
CREATE INDEX idx_products_search ON products USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));
CREATE INDEX idx_trends_keyword_search ON google_trends_data USING gin(keyword gin_trgm_ops);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all tenant-specific tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_platform_mappings ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE customer_analytics ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_performance ENABLE ROW LEVEL SECURITY;
ALTER TABLE google_trends_data ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_opportunities ENABLE ROW LEVEL SECURITY;
ALTER TABLE ml_models ENABLE ROW LEVEL SECURITY;
ALTER TABLE demand_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ml_features ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_source_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_sync_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE roi_analytics ENABLE ROW LEVEL SECURITY;
ALTER TABLE performance_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Example RLS policy (would be created for each table)
CREATE POLICY tenant_isolation_policy ON products
    FOR ALL
    TO authenticated
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

-- Super admin bypass policy
CREATE POLICY super_admin_bypass ON products
    FOR ALL
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM users 
            WHERE users.user_id = current_setting('app.current_user_id')::UUID 
            AND users.role = 'super_admin'
        )
    );

-- ============================================================================
-- FUNCTIONS AND TRIGGERS
-- ============================================================================

-- Function to update timestamps
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to relevant tables
CREATE TRIGGER update_tenants_updated_at BEFORE UPDATE ON tenants FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON products FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Function to calculate ROI
CREATE OR REPLACE FUNCTION calculate_roi(revenue DECIMAL, costs DECIMAL)
RETURNS DECIMAL AS $$
BEGIN
    IF costs = 0 THEN
        RETURN CASE WHEN revenue > 0 THEN 999999 ELSE 0 END;
    END IF;
    RETURN ((revenue - costs) / costs) * 100;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function to get tenant usage for billing
CREATE OR REPLACE FUNCTION get_tenant_monthly_usage(tenant_uuid UUID, usage_month DATE)
RETURNS TABLE(
    api_calls BIGINT,
    storage_mb DECIMAL,
    active_users BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        SUM(api_calls_count)::BIGINT,
        MAX(storage_used_mb),
        MAX(active_users_count)::BIGINT
    FROM tenant_usage
    WHERE tenant_id = tenant_uuid
    AND usage_date >= date_trunc('month', usage_month)
    AND usage_date < date_trunc('month', usage_month) + INTERVAL '1 month';
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- INITIAL DATA AND CONFIGURATION
-- ============================================================================

-- Insert default tenant for testing/development
INSERT INTO tenants (subdomain, company_name, plan, status)
VALUES ('demo', 'Demo Company', 'professional', 'active')
ON CONFLICT (subdomain) DO NOTHING;

-- Create materialized views for analytics performance
CREATE MATERIALIZED VIEW daily_sales_summary AS
SELECT 
    tenant_id,
    DATE(transaction_date) as sales_date,
    platform,
    COUNT(*) as transaction_count,
    SUM(quantity) as total_quantity,
    SUM(total_price) as total_revenue,
    AVG(total_price) as avg_order_value,
    COUNT(DISTINCT customer_id) as unique_customers
FROM sales_transactions
GROUP BY tenant_id, DATE(transaction_date), platform;

CREATE UNIQUE INDEX ON daily_sales_summary (tenant_id, sales_date, platform);

-- Create view for real-time dashboard metrics
CREATE VIEW dashboard_metrics AS
SELECT 
    t.tenant_id,
    t.company_name,
    (SELECT COUNT(*) FROM products p WHERE p.tenant_id = t.tenant_id AND p.is_active = TRUE) as active_products,
    (SELECT COUNT(*) FROM users u WHERE u.tenant_id = t.tenant_id AND u.status = 'active') as active_users,
    (SELECT SUM(total_price) FROM sales_transactions st WHERE st.tenant_id = t.tenant_id AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days') as revenue_30d,
    (SELECT COUNT(*) FROM performance_alerts pa WHERE pa.tenant_id = t.tenant_id AND pa.resolved_at IS NULL) as unresolved_alerts
FROM tenants t
WHERE t.status = 'active';

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE tenants IS 'Core multi-tenant table storing tenant information and subscription details';
COMMENT ON TABLE products IS 'Product catalog with SKU management and cross-platform mapping';
COMMENT ON TABLE sales_transactions IS 'All sales transactions across platforms with partitioning by month';
COMMENT ON TABLE google_trends_data IS 'Google Trends data for market intelligence and opportunity identification';
COMMENT ON TABLE demand_forecasts IS 'AI-generated demand forecasts with confidence intervals';
COMMENT ON TABLE roi_analytics IS 'Pre-computed ROI calculations for performance dashboards';

COMMENT ON COLUMN tenants.subdomain IS 'Unique subdomain for tenant routing (e.g., acme.salesanalytics.com)';
COMMENT ON COLUMN users.role IS 'User role within tenant context for authorization';
COMMENT ON COLUMN products.sku IS 'Stock Keeping Unit - unique within tenant';
COMMENT ON COLUMN sales_transactions.platform_order_id IS 'Platform-specific order identifier for reconciliation';

-- ============================================================================
-- PERFORMANCE MONITORING QUERIES
-- ============================================================================

-- View to monitor table sizes and growth
CREATE VIEW table_size_monitoring AS
SELECT 
    schemaname,
    tablename,
    attname as column_name,
    n_distinct,
    correlation,
    most_common_vals
FROM pg_stats 
WHERE schemaname = 'public' 
AND tablename IN (
    'sales_transactions', 
    'products', 
    'google_trends_data', 
    'demand_forecasts'
);

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================

-- Final performance check
VACUUM ANALYZE;