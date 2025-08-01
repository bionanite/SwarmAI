-- =====================================================
-- Sales Analytics Platform - Database Schema
-- PostgreSQL Schema for Operational Data
-- Multi-Tenant SaaS Architecture
-- =====================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- =====================================================
-- ENUMS
-- =====================================================

CREATE TYPE sales_platform_enum AS ENUM (
    'amazon',
    'ebay',
    'website',
    'shopify',
    'woocommerce'
);

CREATE TYPE marketing_platform_enum AS ENUM (
    'google_ads',
    'amazon_ads',
    'ebay_ads',
    'facebook_ads',
    'instagram_ads'
);

CREATE TYPE campaign_status_enum AS ENUM (
    'active',
    'paused',
    'completed',
    'draft'
);

CREATE TYPE user_role_enum AS ENUM (
    'super_admin',
    'tenant_admin',
    'analyst',
    'manager',
    'viewer',
    'api_user'
);

CREATE TYPE tenant_plan_enum AS ENUM (
    'starter',
    'professional',
    'enterprise',
    'custom'
);

CREATE TYPE tenant_status_enum AS ENUM (
    'active',
    'suspended',
    'trial',
    'cancelled'
);

CREATE TYPE alert_priority_enum AS ENUM (
    'low',
    'medium',
    'high',
    'critical'
);

CREATE TYPE forecast_model_enum AS ENUM (
    'arima',
    'prophet',
    'lstm',
    'xgboost',
    'ensemble'
);

-- =====================================================
-- CORE TABLES
-- =====================================================

-- Tenants/Organizations (Multi-tenancy)
CREATE TABLE tenants (
    tenant_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    subdomain VARCHAR(100) UNIQUE NOT NULL,
    custom_domain VARCHAR(255),
    plan tenant_plan_enum NOT NULL DEFAULT 'starter',
    status tenant_status_enum NOT NULL DEFAULT 'trial',
    max_users INTEGER DEFAULT 5,
    max_products INTEGER DEFAULT 1000,
    max_api_calls_per_month INTEGER DEFAULT 10000,
    settings JSONB DEFAULT '{}',
    billing_email VARCHAR(255),
    trial_ends_at TIMESTAMP,
    subscription_ends_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Tenant Usage Tracking
CREATE TABLE tenant_usage (
    usage_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    metric_name VARCHAR(100) NOT NULL, -- 'api_calls', 'storage_mb', 'users', etc.
    metric_value BIGINT NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, metric_name, period_start)
);

-- Users and Authentication
CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    role user_role_enum NOT NULL DEFAULT 'viewer',
    is_active BOOLEAN DEFAULT TRUE,
    last_login TIMESTAMP,
    mfa_enabled BOOLEAN DEFAULT FALSE,
    mfa_secret VARCHAR(32),
    timezone VARCHAR(50) DEFAULT 'UTC',
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, email)
);

-- Products Master Table
CREATE TABLE products (
    product_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    sku VARCHAR(50) NOT NULL,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    subcategory VARCHAR(100),
    brand VARCHAR(100),
    cost DECIMAL(10,2),
    price DECIMAL(10,2),
    weight DECIMAL(8,2),
    dimensions JSONB, -- {length, width, height}
    tags TEXT[],
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, sku)
);

-- Platform-specific product mappings
CREATE TABLE product_platform_mappings (
    mapping_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id) ON DELETE CASCADE,
    platform sales_platform_enum NOT NULL,
    platform_product_id VARCHAR(100) NOT NULL,
    platform_listing_url TEXT,
    platform_specific_data JSONB,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, platform, platform_product_id)
);

-- Sales Transactions (Partitioned by tenant_id and month)
CREATE TABLE sales_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id),
    platform_order_id VARCHAR(100),
    platform sales_platform_enum NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    total_revenue DECIMAL(10,2) NOT NULL CHECK (total_revenue >= 0),
    platform_fees DECIMAL(10,2) DEFAULT 0,
    shipping_cost DECIMAL(10,2) DEFAULT 0,
    tax_amount DECIMAL(10,2) DEFAULT 0,
    transaction_date TIMESTAMP NOT NULL,
    customer_id VARCHAR(100),
    customer_email VARCHAR(255),
    shipping_address JSONB,
    transaction_status VARCHAR(50) DEFAULT 'completed',
    refund_amount DECIMAL(10,2) DEFAULT 0,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, platform_order_id, platform)
) PARTITION BY HASH (tenant_id);

-- Create hash partitions for sales_transactions (8 partitions for better distribution)
CREATE TABLE sales_transactions_part_0 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 0);
CREATE TABLE sales_transactions_part_1 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 1);
CREATE TABLE sales_transactions_part_2 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 2);
CREATE TABLE sales_transactions_part_3 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 3);
CREATE TABLE sales_transactions_part_4 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 4);
CREATE TABLE sales_transactions_part_5 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 5);
CREATE TABLE sales_transactions_part_6 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 6);
CREATE TABLE sales_transactions_part_7 PARTITION OF sales_transactions
    FOR VALUES WITH (MODULUS 8, REMAINDER 7);

-- Marketing Campaigns
CREATE TABLE marketing_campaigns (
    campaign_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    platform_campaign_id VARCHAR(100),
    platform marketing_platform_enum NOT NULL,
    campaign_name VARCHAR(200) NOT NULL,
    campaign_type VARCHAR(50),
    target_product_id UUID REFERENCES products(product_id),
    daily_budget DECIMAL(10,2),
    total_budget DECIMAL(10,2),
    start_date DATE,
    end_date DATE,
    status campaign_status_enum DEFAULT 'active',
    targeting_criteria JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, platform_campaign_id, platform)
);

-- Marketing Performance Data (Daily aggregates)
CREATE TABLE marketing_performance (
    performance_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    campaign_id UUID REFERENCES marketing_campaigns(campaign_id) ON DELETE CASCADE,
    date DATE NOT NULL,
    impressions INTEGER DEFAULT 0,
    clicks INTEGER DEFAULT 0,
    spend DECIMAL(10,2) DEFAULT 0,
    conversions INTEGER DEFAULT 0,
    conversion_value DECIMAL(10,2) DEFAULT 0,
    cpc DECIMAL(8,4) DEFAULT 0, -- Cost per click
    cpm DECIMAL(8,4) DEFAULT 0, -- Cost per thousand impressions
    ctr DECIMAL(6,4) DEFAULT 0, -- Click-through rate
    cvr DECIMAL(6,4) DEFAULT 0, -- Conversion rate
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, campaign_id, date)
);

-- Inventory Levels
CREATE TABLE inventory_levels (
    inventory_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id) ON DELETE CASCADE,
    platform sales_platform_enum NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity >= 0),
    reserved_quantity INTEGER DEFAULT 0 CHECK (reserved_quantity >= 0),
    available_quantity INTEGER GENERATED ALWAYS AS (quantity - reserved_quantity) STORED,
    reorder_point INTEGER DEFAULT 0,
    max_stock_level INTEGER,
    warehouse_location VARCHAR(100),
    last_updated TIMESTAMP DEFAULT NOW(),
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, product_id, platform)
);

-- Google Trends Data (Shared across tenants but with access controls)
CREATE TABLE google_trends_data (
    trend_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    keyword VARCHAR(255) NOT NULL,
    interest_score INTEGER CHECK (interest_score >= 0 AND interest_score <= 100),
    region VARCHAR(10) DEFAULT 'US',
    category INTEGER,
    timeframe VARCHAR(20),
    date DATE NOT NULL,
    related_queries JSONB,
    rising_queries JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(keyword, region, date, timeframe)
);

-- Tenant-specific Google Trends subscriptions
CREATE TABLE tenant_trends_subscriptions (
    subscription_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    keyword VARCHAR(255) NOT NULL,
    region VARCHAR(10) DEFAULT 'US',
    category INTEGER,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, keyword, region)
);

-- Demand Forecasts
CREATE TABLE demand_forecasts (
    forecast_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id) ON DELETE CASCADE,
    forecast_date DATE NOT NULL,
    horizon_days INTEGER NOT NULL CHECK (horizon_days > 0),
    predicted_demand INTEGER NOT NULL CHECK (predicted_demand >= 0),
    confidence_interval_lower INTEGER,
    confidence_interval_upper INTEGER,
    confidence_level DECIMAL(3,2) DEFAULT 0.95,
    model_type forecast_model_enum NOT NULL,
    model_version VARCHAR(50),
    features_used JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, product_id, forecast_date, horizon_days, model_type)
);

-- Product Opportunities
CREATE TABLE product_opportunities (
    opportunity_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    keyword VARCHAR(255) NOT NULL,
    category VARCHAR(100),
    opportunity_score INTEGER CHECK (opportunity_score >= 0 AND opportunity_score <= 100),
    market_potential DECIMAL(12,2),
    competition_score INTEGER CHECK (competition_score >= 0 AND competition_score <= 100),
    trend_velocity DECIMAL(8,4),
    search_volume INTEGER,
    seasonal_stability DECIMAL(4,2),
    optimal_launch_date DATE,
    risk_assessment JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    expires_at TIMESTAMP,
    UNIQUE(tenant_id, keyword, category)
);

-- Alerts and Notifications
CREATE TABLE alerts (
    alert_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    alert_type VARCHAR(100) NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    priority alert_priority_enum DEFAULT 'medium',
    entity_type VARCHAR(50), -- 'product', 'campaign', 'inventory', etc.
    entity_id UUID,
    threshold_value DECIMAL(15,4),
    actual_value DECIMAL(15,4),
    is_read BOOLEAN DEFAULT FALSE,
    is_resolved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT NOW(),
    resolved_at TIMESTAMP,
    resolved_by UUID REFERENCES users(user_id)
);

-- User Alert Subscriptions
CREATE TABLE user_alert_subscriptions (
    subscription_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    alert_type VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50),
    entity_id UUID,
    threshold_value DECIMAL(15,4),
    notification_channels TEXT[], -- ['email', 'sms', 'slack']
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- API Keys for external integrations
CREATE TABLE api_keys (
    key_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    key_name VARCHAR(100) NOT NULL,
    api_key_hash VARCHAR(255) NOT NULL,
    platform VARCHAR(50), -- 'amazon', 'ebay', 'google_ads', etc.
    permissions JSONB,
    last_used TIMESTAMP,
    expires_at TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, key_name)
);

-- External Platform Connections
CREATE TABLE platform_connections (
    connection_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    platform sales_platform_enum NOT NULL,
    connection_name VARCHAR(100),
    api_credentials JSONB, -- Encrypted credentials
    connection_status VARCHAR(20) DEFAULT 'active',
    last_sync TIMESTAMP,
    sync_frequency INTEGER DEFAULT 15, -- minutes
    error_count INTEGER DEFAULT 0,
    last_error TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(tenant_id, platform)
);

-- Data Quality Metrics
CREATE TABLE data_quality_metrics (
    metric_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    table_name VARCHAR(100) NOT NULL,
    metric_type VARCHAR(50) NOT NULL, -- 'completeness', 'accuracy', 'timeliness'
    metric_value DECIMAL(5,2) NOT NULL,
    threshold_value DECIMAL(5,2) NOT NULL,
    is_passing BOOLEAN GENERATED ALWAYS AS (metric_value >= threshold_value) STORED,
    check_timestamp TIMESTAMP DEFAULT NOW(),
    details JSONB
);

-- Audit Log
CREATE TABLE audit_log (
    log_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(user_id),
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50),
    entity_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);

-- =====================================================
-- INDEXES FOR PERFORMANCE
-- =====================================================

-- Tenant indexes
CREATE INDEX idx_tenants_subdomain ON tenants(subdomain);
CREATE INDEX idx_tenants_status ON tenants(status);
CREATE INDEX idx_tenants_plan ON tenants(plan);

-- Users indexes
CREATE INDEX idx_users_tenant ON users(tenant_id);
CREATE INDEX idx_users_email ON users(tenant_id, email);
CREATE INDEX idx_users_active ON users(tenant_id, is_active);

-- Products indexes
CREATE INDEX idx_products_tenant ON products(tenant_id);
CREATE INDEX idx_products_tenant_sku ON products(tenant_id, sku);
CREATE INDEX idx_products_category ON products(tenant_id, category);
CREATE INDEX idx_products_brand ON products(tenant_id, brand);
CREATE INDEX idx_products_active ON products(tenant_id, is_active);
CREATE INDEX idx_products_text_search ON products USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));

-- Sales transactions indexes
CREATE INDEX idx_sales_tenant_product_date ON sales_transactions(tenant_id, product_id, transaction_date);
CREATE INDEX idx_sales_tenant_platform_date ON sales_transactions(tenant_id, platform, transaction_date);
CREATE INDEX idx_sales_tenant_customer ON sales_transactions(tenant_id, customer_id);
CREATE INDEX idx_sales_tenant_date_desc ON sales_transactions(tenant_id, transaction_date DESC);

-- Marketing performance indexes
CREATE INDEX idx_marketing_tenant_campaign_date ON marketing_performance(tenant_id, campaign_id, date);
CREATE INDEX idx_marketing_tenant_date ON marketing_performance(tenant_id, date DESC) 
    INCLUDE (spend, conversions, conversion_value);

-- Inventory indexes
CREATE INDEX idx_inventory_tenant_product_platform ON inventory_levels(tenant_id, product_id, platform);
CREATE INDEX idx_inventory_tenant_low_stock ON inventory_levels(tenant_id, product_id) 
    WHERE available_quantity <= reorder_point;

-- Google Trends indexes
CREATE INDEX idx_trends_keyword_date ON google_trends_data(keyword, date DESC);
CREATE INDEX idx_trends_region_date ON google_trends_data(region, date DESC);
CREATE INDEX idx_trends_interest_score ON google_trends_data(interest_score DESC);

-- Tenant trends subscriptions indexes
CREATE INDEX idx_tenant_trends_tenant_keyword ON tenant_trends_subscriptions(tenant_id, keyword);
CREATE INDEX idx_tenant_trends_active ON tenant_trends_subscriptions(tenant_id, is_active);

-- Forecasts indexes
CREATE INDEX idx_forecast_tenant_product_date ON demand_forecasts(tenant_id, product_id, forecast_date DESC);
CREATE INDEX idx_forecast_tenant_horizon ON demand_forecasts(tenant_id, horizon_days, forecast_date DESC);

-- Opportunities indexes
CREATE INDEX idx_opportunities_tenant_score ON product_opportunities(tenant_id, opportunity_score DESC);
CREATE INDEX idx_opportunities_tenant_category ON product_opportunities(tenant_id, category);

-- Alerts indexes
CREATE INDEX idx_alerts_tenant_unread ON alerts(tenant_id, is_read, created_at DESC) WHERE NOT is_read;
CREATE INDEX idx_alerts_tenant_priority ON alerts(tenant_id, priority, created_at DESC);
CREATE INDEX idx_alerts_tenant_entity ON alerts(tenant_id, entity_type, entity_id);

-- Audit log indexes
CREATE INDEX idx_audit_tenant_user_time ON audit_log(tenant_id, user_id, created_at DESC);
CREATE INDEX idx_audit_tenant_entity ON audit_log(tenant_id, entity_type, entity_id, created_at DESC);

-- Usage tracking indexes
CREATE INDEX idx_usage_tenant_metric_period ON tenant_usage(tenant_id, metric_name, period_start);

-- =====================================================
-- TRIGGERS FOR UPDATED_AT
-- =====================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply updated_at triggers
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_product_platform_mappings_updated_at BEFORE UPDATE ON product_platform_mappings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sales_transactions_updated_at BEFORE UPDATE ON sales_transactions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tenants_updated_at BEFORE UPDATE ON tenants
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_marketing_campaigns_updated_at BEFORE UPDATE ON marketing_campaigns
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_alert_subscriptions_updated_at BEFORE UPDATE ON user_alert_subscriptions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_platform_connections_updated_at BEFORE UPDATE ON platform_connections
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tenant_trends_subscriptions_updated_at BEFORE UPDATE ON tenant_trends_subscriptions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_product_platform_mappings_updated_at BEFORE UPDATE ON product_platform_mappings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- VIEWS FOR COMMON QUERIES
-- =====================================================

-- Product Performance Summary View (Tenant-specific)
CREATE VIEW product_performance_summary AS
SELECT 
    p.tenant_id,
    p.product_id,
    p.sku,
    p.title,
    p.category,
    p.brand,
    COUNT(st.transaction_id) as total_orders,
    SUM(st.quantity) as total_quantity_sold,
    SUM(st.total_revenue) as total_revenue,
    SUM(st.platform_fees) as total_platform_fees,
    AVG(st.unit_price) as avg_selling_price,
    MAX(st.transaction_date) as last_sale_date,
    COUNT(DISTINCT st.platform) as platforms_count
FROM products p
LEFT JOIN sales_transactions st ON p.product_id = st.product_id AND p.tenant_id = st.tenant_id
WHERE p.is_active = TRUE
GROUP BY p.tenant_id, p.product_id, p.sku, p.title, p.category, p.brand;

-- Platform ROI Summary View (Tenant-specific)
CREATE VIEW platform_roi_summary AS
SELECT 
    st.tenant_id,
    st.platform,
    COUNT(DISTINCT st.product_id) as unique_products,
    COUNT(st.transaction_id) as total_orders,
    SUM(st.total_revenue) as total_revenue,
    SUM(st.platform_fees) as total_platform_fees,
    SUM(mp.spend) as total_ad_spend,
    SUM(st.total_revenue) - SUM(st.platform_fees) - COALESCE(SUM(mp.spend), 0) as net_profit,
    CASE 
        WHEN SUM(st.platform_fees) + COALESCE(SUM(mp.spend), 0) > 0 
        THEN (SUM(st.total_revenue) - SUM(st.platform_fees) - COALESCE(SUM(mp.spend), 0)) / 
             (SUM(st.platform_fees) + COALESCE(SUM(mp.spend), 0)) * 100
        ELSE NULL 
    END as roi_percentage
FROM sales_transactions st
LEFT JOIN marketing_campaigns mc ON st.product_id = mc.target_product_id 
    AND st.tenant_id = mc.tenant_id AND st.platform::text = mc.platform::text
LEFT JOIN marketing_performance mp ON mc.campaign_id = mp.campaign_id 
    AND mp.date = st.transaction_date::date AND mp.tenant_id = st.tenant_id
GROUP BY st.tenant_id, st.platform;

-- Low Stock Alert View (Tenant-specific)
CREATE VIEW low_stock_alerts AS
SELECT 
    il.tenant_id,
    p.sku,
    p.title,
    il.platform,
    il.available_quantity,
    il.reorder_point,
    il.warehouse_location,
    il.last_updated
FROM inventory_levels il
JOIN products p ON il.product_id = p.product_id AND il.tenant_id = p.tenant_id
WHERE il.available_quantity <= il.reorder_point
  AND p.is_active = TRUE;

-- =====================================================
-- INITIAL DATA
-- =====================================================

-- Insert default super admin user (password should be changed)
-- Note: This is a system-wide admin, not tenant-specific
INSERT INTO tenants (name, subdomain, plan, status, max_users, max_products, max_api_calls_per_month) VALUES
('System Admin', 'admin', 'enterprise', 'active', 999, 999999, 999999999);

INSERT INTO users (tenant_id, email, password_hash, first_name, last_name, role, is_active) VALUES
((SELECT tenant_id FROM tenants WHERE subdomain = 'admin'), 
 'admin@salesanalytics.com', 
 '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/wGBVQvzum', 
 'Super', 'Admin', 'super_admin', TRUE);

-- Insert demo tenant for testing
INSERT INTO tenants (name, subdomain, plan, status, trial_ends_at) VALUES
('Demo Company', 'demo', 'professional', 'trial', NOW() + INTERVAL '30 days');

-- Insert demo user
INSERT INTO users (tenant_id, email, password_hash, first_name, last_name, role, is_active) VALUES
((SELECT tenant_id FROM tenants WHERE subdomain = 'demo'), 
 'demo@demo.com', 
 '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/wGBVQvzum', 
 'Demo', 'User', 'tenant_admin', TRUE);

-- Insert sample products for demo tenant
INSERT INTO products (tenant_id, sku, title, category, brand, cost, price) VALUES
((SELECT tenant_id FROM tenants WHERE subdomain = 'demo'), 'DEMO001', 'Demo Product 1', 'Electronics', 'DemoBrand', 10.00, 19.99),
((SELECT tenant_id FROM tenants WHERE subdomain = 'demo'), 'DEMO002', 'Demo Product 2', 'Electronics', 'DemoBrand', 15.00, 29.99),
((SELECT tenant_id FROM tenants WHERE subdomain = 'demo'), 'DEMO003', 'Demo Product 3', 'Home & Garden', 'DemoBrand', 8.00, 14.99);

-- =====================================================
-- FUNCTIONS FOR BUSINESS LOGIC
-- =====================================================

-- Function to calculate ROI for a given time period (Tenant-aware)
CREATE OR REPLACE FUNCTION calculate_roi(
    tenant_uuid UUID,
    start_date DATE,
    end_date DATE,
    platform_filter sales_platform_enum DEFAULT NULL,
    product_id_filter UUID DEFAULT NULL
)
RETURNS TABLE (
    platform sales_platform_enum,
    total_revenue DECIMAL(15,2),
    total_costs DECIMAL(15,2),
    net_profit DECIMAL(15,2),
    roi_percentage DECIMAL(8,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        st.platform,
        SUM(st.total_revenue) as total_revenue,
        SUM(st.platform_fees) + COALESCE(SUM(mp.spend), 0) as total_costs,
        SUM(st.total_revenue) - SUM(st.platform_fees) - COALESCE(SUM(mp.spend), 0) as net_profit,
        CASE 
            WHEN SUM(st.platform_fees) + COALESCE(SUM(mp.spend), 0) > 0 
            THEN ((SUM(st.total_revenue) - SUM(st.platform_fees) - COALESCE(SUM(mp.spend), 0)) / 
                  (SUM(st.platform_fees) + COALESCE(SUM(mp.spend), 0)) * 100)::DECIMAL(8,2)
            ELSE NULL 
        END as roi_percentage
    FROM sales_transactions st
    LEFT JOIN marketing_campaigns mc ON st.product_id = mc.target_product_id 
        AND st.tenant_id = mc.tenant_id
    LEFT JOIN marketing_performance mp ON mc.campaign_id = mp.campaign_id 
        AND mp.date = st.transaction_date::date AND mp.tenant_id = st.tenant_id
    WHERE st.tenant_id = tenant_uuid
      AND st.transaction_date >= start_date 
      AND st.transaction_date <= end_date
      AND (platform_filter IS NULL OR st.platform = platform_filter)
      AND (product_id_filter IS NULL OR st.product_id = product_id_filter)
    GROUP BY st.platform;
END;
$$ LANGUAGE plpgsql;

-- Function to get product demand trend (Tenant-aware)
CREATE OR REPLACE FUNCTION get_demand_trend(
    tenant_uuid UUID,
    product_uuid UUID,
    days_back INTEGER DEFAULT 30
)
RETURNS TABLE (
    date DATE,
    daily_quantity INTEGER,
    daily_revenue DECIMAL(10,2),
    moving_avg_quantity DECIMAL(8,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        st.transaction_date::date as date,
        SUM(st.quantity)::INTEGER as daily_quantity,
        SUM(st.total_revenue) as daily_revenue,
        AVG(SUM(st.quantity)) OVER (
            ORDER BY st.transaction_date::date 
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) as moving_avg_quantity
    FROM sales_transactions st
    WHERE st.tenant_id = tenant_uuid
      AND st.product_id = product_uuid
      AND st.transaction_date >= CURRENT_DATE - INTERVAL '%s days' % days_back
    GROUP BY st.transaction_date::date
    ORDER BY st.transaction_date::date;
END;
$$ LANGUAGE plpgsql;

-- Function to check tenant limits
CREATE OR REPLACE FUNCTION check_tenant_limits(
    tenant_uuid UUID,
    limit_type VARCHAR(50)
)
RETURNS BOOLEAN AS $$
DECLARE
    current_count INTEGER;
    max_allowed INTEGER;
BEGIN
    -- Get the maximum allowed for this tenant
    SELECT 
        CASE limit_type
            WHEN 'users' THEN max_users
            WHEN 'products' THEN max_products
            WHEN 'api_calls' THEN max_api_calls_per_month
            ELSE 0
        END
    INTO max_allowed
    FROM tenants 
    WHERE tenant_id = tenant_uuid;
    
    -- Get current count
    current_count := CASE limit_type
        WHEN 'users' THEN (
            SELECT COUNT(*) FROM users WHERE tenant_id = tenant_uuid AND is_active = TRUE
        )
        WHEN 'products' THEN (
            SELECT COUNT(*) FROM products WHERE tenant_id = tenant_uuid AND is_active = TRUE
        )
        WHEN 'api_calls' THEN (
            SELECT COALESCE(metric_value, 0) 
            FROM tenant_usage 
            WHERE tenant_id = tenant_uuid 
              AND metric_name = 'api_calls'
              AND period_start = DATE_TRUNC('month', CURRENT_DATE)
        )
        ELSE 0
    END;
    
    RETURN current_count < max_allowed;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- SECURITY POLICIES (RLS)
-- =====================================================

-- Enable Row Level Security on all tenant-aware tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_platform_mappings ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_performance ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE demand_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_opportunities ENABLE ROW LEVEL SECURITY;
ALTER TABLE alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE api_keys ENABLE ROW LEVEL SECURITY;
ALTER TABLE platform_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_quality_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_alert_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_trends_subscriptions ENABLE ROW LEVEL SECURITY;

-- Tenant isolation policies
CREATE POLICY tenant_isolation_tenants ON tenants FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
    OR EXISTS (
        SELECT 1 FROM users 
        WHERE user_id = current_setting('app.current_user_id', true)::UUID 
        AND role = 'super_admin'
    )
);

CREATE POLICY tenant_isolation_users ON users FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
    OR EXISTS (
        SELECT 1 FROM users 
        WHERE user_id = current_setting('app.current_user_id', true)::UUID 
        AND role = 'super_admin'
    )
);

CREATE POLICY tenant_isolation_products ON products FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_sales ON sales_transactions FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_marketing_campaigns ON marketing_campaigns FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_marketing_performance ON marketing_performance FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_inventory ON inventory_levels FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_forecasts ON demand_forecasts FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_opportunities ON product_opportunities FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_alerts ON alerts FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_audit ON audit_log FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
    OR EXISTS (
        SELECT 1 FROM users 
        WHERE user_id = current_setting('app.current_user_id', true)::UUID 
        AND role = 'super_admin'
    )
);

-- Additional policies for other tables
CREATE POLICY tenant_isolation_mappings ON product_platform_mappings FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_api_keys ON api_keys FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_connections ON platform_connections FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

CREATE POLICY tenant_isolation_quality_metrics ON data_quality_metrics FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
    OR EXISTS (
        SELECT 1 FROM users 
        WHERE user_id = current_setting('app.current_user_id', true)::UUID 
        AND role = 'super_admin'
    )
);

CREATE POLICY tenant_isolation_usage ON tenant_usage FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
    OR EXISTS (
        SELECT 1 FROM users 
        WHERE user_id = current_setting('app.current_user_id', true)::UUID 
        AND role = 'super_admin'
    )
);

CREATE POLICY tenant_isolation_subscriptions ON user_alert_subscriptions FOR ALL USING (
    EXISTS (
        SELECT 1 FROM users 
        WHERE users.user_id = user_alert_subscriptions.user_id 
        AND users.tenant_id = current_setting('app.current_tenant_id', true)::UUID
    )
);

CREATE POLICY tenant_isolation_trends_subscriptions ON tenant_trends_subscriptions FOR ALL USING (
    tenant_id = current_setting('app.current_tenant_id', true)::UUID
);

-- =====================================================
-- COMMENTS FOR DOCUMENTATION
-- =====================================================

COMMENT ON TABLE tenants IS 'Multi-tenant organizations/companies using the platform';
COMMENT ON TABLE users IS 'Users belonging to specific tenants with role-based access';
COMMENT ON TABLE products IS 'Master table for all products across platforms (tenant-isolated)';
COMMENT ON TABLE sales_transactions IS 'All sales transactions, partitioned by tenant for performance';
COMMENT ON TABLE marketing_campaigns IS 'Marketing campaigns across different advertising platforms (tenant-isolated)';
COMMENT ON TABLE inventory_levels IS 'Current inventory levels per platform (tenant-isolated)';
COMMENT ON TABLE google_trends_data IS 'Shared Google Trends data for market intelligence';
COMMENT ON TABLE tenant_trends_subscriptions IS 'Tenant-specific Google Trends keyword subscriptions';
COMMENT ON TABLE demand_forecasts IS 'AI-generated demand forecasts for products (tenant-isolated)';
COMMENT ON TABLE product_opportunities IS 'Identified product opportunities from trend analysis (tenant-isolated)';
COMMENT ON TABLE tenant_usage IS 'Usage tracking for tenant billing and limits';

COMMENT ON COLUMN tenants.plan IS 'Subscription plan: starter, professional, enterprise, custom';
COMMENT ON COLUMN tenants.subdomain IS 'Unique subdomain for tenant access (e.g., tenant.salesanalytics.com)';
COMMENT ON COLUMN sales_transactions.platform_fees IS 'Platform-specific fees (Amazon FBA, eBay final value fees, etc.)';
COMMENT ON COLUMN marketing_performance.ctr IS 'Click-through rate as decimal (0.05 = 5%)';
COMMENT ON COLUMN demand_forecasts.confidence_interval_lower IS 'Lower bound of prediction confidence interval';
COMMENT ON COLUMN google_trends_data.interest_score IS 'Google Trends interest score (0-100)';
COMMENT ON COLUMN users.role IS 'User role: super_admin (system), tenant_admin, analyst, manager, viewer, api_user';