-- ============================================================================
-- Sales Analytics Platform - Future Database Schema
-- Multi-Tenant SaaS Application with Advanced AI/ML, Global Features
-- Enhanced Row-Level Security (RLS) and Multi-Region Support
-- ============================================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";
CREATE EXTENSION IF NOT EXISTS "btree_gin";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "hstore";
CREATE EXTENSION IF NOT EXISTS "ltree";
CREATE EXTENSION IF NOT EXISTS "pg_partman";
CREATE EXTENSION IF NOT EXISTS "vector"; -- For AI embeddings

-- ============================================================================
-- ENHANCED ENUMS AND CUSTOM TYPES
-- ============================================================================

-- Enhanced tenant and user related enums
CREATE TYPE tenant_status AS ENUM ('trial', 'active', 'suspended', 'cancelled', 'enterprise', 'white_label');
CREATE TYPE subscription_plan AS ENUM (
    'starter', 'professional', 'enterprise', 'custom', 
    'global_enterprise', 'white_label', 'api_only'
);
CREATE TYPE user_role AS ENUM (
    'super_admin', 'tenant_admin', 'user_manager', 'analyst', 'viewer', 'api_user',
    'data_scientist', 'marketing_manager', 'finance_manager', 'operations_manager',
    'compliance_officer', 'regional_admin', 'guest_user'
);
CREATE TYPE user_status AS ENUM ('pending', 'active', 'suspended', 'deactivated', 'invited', 'locked');

-- Enhanced platform and business enums
CREATE TYPE sales_platform AS ENUM (
    'amazon', 'ebay', 'website', 'shopify', 'woocommerce', 'bigcommerce', 'magento',
    'facebook_shop', 'instagram_shop', 'tiktok_shop', 'pinterest_shop', 'etsy',
    'walmart', 'alibaba', 'jd_com', 'rakuten', 'mercadolibre'
);
CREATE TYPE marketing_platform AS ENUM (
    'google_ads', 'amazon_ads', 'ebay_ads', 'facebook_ads', 'instagram_ads',
    'tiktok_ads', 'linkedin_ads', 'twitter_ads', 'pinterest_ads', 'snapchat_ads',
    'microsoft_ads', 'youtube_ads'
);
CREATE TYPE payment_platform AS ENUM (
    'stripe', 'paypal', 'square', 'klarna', 'afterpay', 'apple_pay', 'google_pay',
    'shopify_payments', 'woocommerce_payments', 'amazon_payments'
);
CREATE TYPE campaign_status AS ENUM ('active', 'paused', 'completed', 'cancelled', 'draft', 'scheduled');
CREATE TYPE data_source_status AS ENUM ('connected', 'disconnected', 'error', 'pending', 'rate_limited', 'expired');

-- AI/ML and forecasting enums
CREATE TYPE forecast_horizon AS ENUM ('1_day', '7_days', '14_days', '30_days', '60_days', '90_days', '180_days', '365_days');
CREATE TYPE model_status AS ENUM ('training', 'active', 'deprecated', 'failed', 'testing', 'staged', 'challenger');
CREATE TYPE model_type AS ENUM (
    'forecasting', 'classification', 'regression', 'clustering', 'anomaly_detection',
    'recommendation', 'nlp', 'computer_vision', 'time_series', 'ensemble'
);
CREATE TYPE opportunity_priority AS ENUM ('critical', 'high', 'medium', 'low', 'info');

-- Global and collaboration enums
CREATE TYPE region_code AS ENUM (
    'us_east', 'us_west', 'eu_west', 'eu_central', 'asia_pacific', 'asia_northeast',
    'canada_central', 'australia_southeast', 'latin_america', 'middle_east', 'africa'
);
CREATE TYPE language_code AS ENUM (
    'en_US', 'en_GB', 'es_ES', 'fr_FR', 'de_DE', 'it_IT', 'pt_BR', 'zh_CN', 'ja_JP',
    'ko_KR', 'ru_RU', 'ar_AE', 'hi_IN', 'th_TH', 'vi_VN', 'tr_TR'
);
CREATE TYPE currency_code AS ENUM (
    'USD', 'EUR', 'GBP', 'JPY', 'CNY', 'CAD', 'AUD', 'BRL', 'MXN', 'KRW',
    'INR', 'THB', 'VND', 'TRY', 'RUB', 'AED', 'SGD', 'HKD'
);

-- Notification and collaboration enums
CREATE TYPE notification_type AS ENUM (
    'alert', 'warning', 'info', 'success', 'forecast_update', 'anomaly_detected',
    'report_ready', 'collaboration_invite', 'mention', 'deadline_reminder'
);
CREATE TYPE notification_channel AS ENUM ('email', 'sms', 'push', 'slack', 'teams', 'webhook', 'in_app');
CREATE TYPE collaboration_action AS ENUM ('comment', 'mention', 'share', 'edit', 'approve', 'reject', 'view');

-- ============================================================================
-- ENHANCED CORE MULTI-TENANT TABLES
-- ============================================================================

-- Enhanced tenants table with global features
CREATE TABLE tenants (
    tenant_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subdomain VARCHAR(50) UNIQUE NOT NULL,
    company_name VARCHAR(200) NOT NULL,
    custom_domain VARCHAR(255),
    plan subscription_plan NOT NULL DEFAULT 'starter',
    status tenant_status NOT NULL DEFAULT 'trial',
    
    -- Global settings
    primary_region region_code NOT NULL DEFAULT 'us_east',
    allowed_regions region_code[] DEFAULT ARRAY['us_east'],
    primary_language language_code NOT NULL DEFAULT 'en_US',
    supported_languages language_code[] DEFAULT ARRAY['en_US'],
    primary_currency currency_code NOT NULL DEFAULT 'USD',
    supported_currencies currency_code[] DEFAULT ARRAY['USD'],
    timezone VARCHAR(50) NOT NULL DEFAULT 'UTC',
    
    -- Subscription and billing
    trial_ends_at TIMESTAMP WITH TIME ZONE,
    subscription_starts_at TIMESTAMP WITH TIME ZONE,
    subscription_ends_at TIMESTAMP WITH TIME ZONE,
    billing_cycle_days INTEGER NOT NULL DEFAULT 30,
    
    -- Limits and quotas
    max_users INTEGER NOT NULL DEFAULT 5,
    max_products INTEGER NOT NULL DEFAULT 1000,
    max_transactions_per_month BIGINT NOT NULL DEFAULT 10000,
    api_calls_per_month BIGINT NOT NULL DEFAULT 100000,
    data_retention_months INTEGER NOT NULL DEFAULT 12,
    max_integrations INTEGER NOT NULL DEFAULT 5,
    max_ai_queries_per_month BIGINT NOT NULL DEFAULT 1000,
    max_storage_gb INTEGER NOT NULL DEFAULT 10,
    
    -- Feature flags
    features_enabled JSONB DEFAULT '{}',
    white_label_enabled BOOLEAN DEFAULT FALSE,
    api_access_enabled BOOLEAN DEFAULT TRUE,
    ai_features_enabled BOOLEAN DEFAULT FALSE,
    collaboration_enabled BOOLEAN DEFAULT FALSE,
    mobile_access_enabled BOOLEAN DEFAULT TRUE,
    
    -- Customization
    branding_config JSONB DEFAULT '{}',
    ui_theme_config JSONB DEFAULT '{}',
    custom_css TEXT,
    custom_logo_url TEXT,
    
    -- Compliance and security
    data_residency_requirements TEXT[],
    compliance_certifications TEXT[],
    security_level INTEGER DEFAULT 1, -- 1=Basic, 2=Standard, 3=Enterprise
    gdpr_enabled BOOLEAN DEFAULT FALSE,
    ccpa_enabled BOOLEAN DEFAULT FALSE,
    
    -- AI/ML settings
    ai_model_preferences JSONB DEFAULT '{}',
    custom_model_configs JSONB DEFAULT '{}',
    ml_training_enabled BOOLEAN DEFAULT FALSE,
    
    -- Settings and metadata
    settings JSONB DEFAULT '{}',
    metadata JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    
    -- Constraints
    CONSTRAINT valid_subdomain CHECK (subdomain ~ '^[a-z0-9-]+$'),
    CONSTRAINT valid_plan_limits CHECK (
        (plan = 'starter' AND max_users <= 5) OR
        (plan = 'professional' AND max_users <= 25) OR
        (plan = 'enterprise' AND max_users <= 500) OR
        (plan IN ('custom', 'global_enterprise', 'white_label'))
    ),
    CONSTRAINT valid_security_level CHECK (security_level BETWEEN 1 AND 3)
);

-- Enhanced tenant usage tracking with detailed metrics
CREATE TABLE tenant_usage (
    usage_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    usage_date DATE NOT NULL,
    region region_code NOT NULL DEFAULT 'us_east',
    
    -- Usage metrics
    api_calls_count BIGINT DEFAULT 0,
    ai_queries_count BIGINT DEFAULT 0,
    data_ingestion_mb DECIMAL(12,2) DEFAULT 0,
    data_egress_mb DECIMAL(12,2) DEFAULT 0,
    storage_used_mb DECIMAL(12,2) DEFAULT 0,
    compute_hours DECIMAL(8,2) DEFAULT 0,
    ml_training_hours DECIMAL(8,2) DEFAULT 0,
    
    -- User metrics
    active_users_count INTEGER DEFAULT 0,
    unique_logins_count INTEGER DEFAULT 0,
    mobile_sessions_count INTEGER DEFAULT 0,
    api_sessions_count INTEGER DEFAULT 0,
    
    -- Feature usage
    dashboards_viewed INTEGER DEFAULT 0,
    reports_generated INTEGER DEFAULT 0,
    forecasts_requested INTEGER DEFAULT 0,
    exports_count INTEGER DEFAULT 0,
    collaboration_actions INTEGER DEFAULT 0,
    
    -- Performance metrics
    avg_response_time_ms DECIMAL(8,2),
    error_rate_percent DECIMAL(5,2),
    uptime_percent DECIMAL(5,2),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, usage_date, region)
);

-- Enhanced users table with global and collaboration features
CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255),
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    display_name VARCHAR(200),
    role user_role NOT NULL DEFAULT 'viewer',
    status user_status NOT NULL DEFAULT 'pending',
    
    -- Global settings
    preferred_language language_code DEFAULT 'en_US',
    preferred_currency currency_code DEFAULT 'USD',
    timezone VARCHAR(50) DEFAULT 'UTC',
    region region_code,
    
    -- Authentication and security
    email_verified_at TIMESTAMP WITH TIME ZONE,
    phone_number VARCHAR(20),
    phone_verified_at TIMESTAMP WITH TIME ZONE,
    two_factor_enabled BOOLEAN DEFAULT FALSE,
    two_factor_secret VARCHAR(64),
    backup_codes TEXT[],
    security_questions JSONB,
    
    -- Session management
    last_login_at TIMESTAMP WITH TIME ZONE,
    last_active_at TIMESTAMP WITH TIME ZONE,
    login_count INTEGER DEFAULT 0,
    failed_login_attempts INTEGER DEFAULT 0,
    account_locked_until TIMESTAMP WITH TIME ZONE,
    password_changed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    force_password_change BOOLEAN DEFAULT FALSE,
    
    -- Permissions and access
    permissions JSONB DEFAULT '{}',
    department VARCHAR(100),
    job_title VARCHAR(100),
    manager_user_id UUID REFERENCES users(user_id),
    access_level INTEGER DEFAULT 1, -- 1=Basic, 2=Advanced, 3=Admin
    
    -- Collaboration features
    avatar_url TEXT,
    bio TEXT,
    social_profiles JSONB DEFAULT '{}',
    notification_preferences JSONB DEFAULT '{}',
    collaboration_settings JSONB DEFAULT '{}',
    
    -- API and integration
    api_key_hash VARCHAR(255),
    api_rate_limit INTEGER DEFAULT 1000,
    api_last_used_at TIMESTAMP WITH TIME ZONE,
    
    -- Preferences and customization
    ui_preferences JSONB DEFAULT '{}',
    dashboard_layout JSONB DEFAULT '{}',
    favorite_reports UUID[],
    favorite_dashboards UUID[],
    
    -- AI/ML preferences
    ai_assistant_enabled BOOLEAN DEFAULT TRUE,
    ai_suggestions_enabled BOOLEAN DEFAULT TRUE,
    ml_model_preferences JSONB DEFAULT '{}',
    
    -- Compliance and privacy
    gdpr_consent_given BOOLEAN DEFAULT FALSE,
    gdpr_consent_date TIMESTAMP WITH TIME ZONE,
    data_processing_consent JSONB DEFAULT '{}',
    marketing_consent BOOLEAN DEFAULT FALSE,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID,
    
    UNIQUE(tenant_id, email),
    CONSTRAINT valid_access_level CHECK (access_level BETWEEN 1 AND 3)
);

-- ============================================================================
-- ENHANCED DATA SOURCE INTEGRATION TABLES
-- ============================================================================

-- Enhanced data sources with new platforms
CREATE TABLE data_sources (
    source_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    platform sales_platform NOT NULL,
    source_name VARCHAR(100) NOT NULL,
    
    -- Connection details
    connection_config JSONB NOT NULL,
    authentication_config JSONB NOT NULL,
    api_version VARCHAR(20),
    last_sync_at TIMESTAMP WITH TIME ZONE,
    next_sync_at TIMESTAMP WITH TIME ZONE,
    sync_frequency_minutes INTEGER DEFAULT 60,
    
    -- Status and health
    status data_source_status DEFAULT 'pending',
    health_score INTEGER DEFAULT 100, -- 0-100
    error_count INTEGER DEFAULT 0,
    last_error_message TEXT,
    last_error_at TIMESTAMP WITH TIME ZONE,
    
    -- Rate limiting and quotas
    rate_limit_per_hour INTEGER,
    rate_limit_remaining INTEGER,
    rate_limit_reset_at TIMESTAMP WITH TIME ZONE,
    monthly_quota_used BIGINT DEFAULT 0,
    monthly_quota_limit BIGINT,
    
    -- Data quality metrics
    data_quality_score DECIMAL(5,2) DEFAULT 100.0,
    duplicate_detection_enabled BOOLEAN DEFAULT TRUE,
    data_validation_rules JSONB DEFAULT '{}',
    
    -- Regional and compliance
    data_region region_code,
    compliance_tags TEXT[],
    pii_handling_config JSONB DEFAULT '{}',
    
    -- Integration metadata
    supported_features TEXT[],
    webhook_url TEXT,
    webhook_secret VARCHAR(255),
    custom_field_mappings JSONB DEFAULT '{}',
    
    -- Performance metrics
    avg_sync_duration_seconds INTEGER,
    total_records_synced BIGINT DEFAULT 0,
    sync_success_rate DECIMAL(5,2) DEFAULT 100.0,
    
    -- Settings
    settings JSONB DEFAULT '{}',
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, platform, source_name)
);

-- Enhanced marketing data sources
CREATE TABLE marketing_data_sources (
    source_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    platform marketing_platform NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    account_name VARCHAR(200),
    
    -- Connection and authentication
    access_token_hash VARCHAR(255),
    refresh_token_hash VARCHAR(255),
    token_expires_at TIMESTAMP WITH TIME ZONE,
    client_id VARCHAR(100),
    
    -- Sync configuration
    last_sync_at TIMESTAMP WITH TIME ZONE,
    sync_frequency_minutes INTEGER DEFAULT 120,
    sync_lookback_days INTEGER DEFAULT 30,
    
    -- Status and performance
    status data_source_status DEFAULT 'pending',
    daily_spend_limit DECIMAL(12,2),
    monthly_budget DECIMAL(12,2),
    
    -- Attribution settings
    attribution_window_days INTEGER DEFAULT 30,
    view_through_attribution BOOLEAN DEFAULT TRUE,
    cross_device_tracking BOOLEAN DEFAULT FALSE,
    
    -- Regional settings
    currency currency_code DEFAULT 'USD',
    timezone VARCHAR(50) DEFAULT 'UTC',
    target_regions region_code[],
    
    -- Settings and metadata
    campaign_import_settings JSONB DEFAULT '{}',
    conversion_tracking_config JSONB DEFAULT '{}',
    custom_metrics JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, platform, account_id)
);

-- Payment platform integrations
CREATE TABLE payment_data_sources (
    source_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    platform payment_platform NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    merchant_name VARCHAR(200),
    
    -- Connection details
    api_key_hash VARCHAR(255),
    webhook_endpoint_id VARCHAR(100),
    webhook_secret_hash VARCHAR(255),
    
    -- Configuration
    supported_currencies currency_code[],
    fee_structure JSONB,
    settlement_config JSONB,
    
    -- Sync settings
    last_sync_at TIMESTAMP WITH TIME ZONE,
    sync_frequency_minutes INTEGER DEFAULT 30,
    real_time_webhook_enabled BOOLEAN DEFAULT TRUE,
    
    -- Status
    status data_source_status DEFAULT 'pending',
    monthly_volume DECIMAL(15,2) DEFAULT 0,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, platform, account_id)
);

-- ============================================================================
-- ENHANCED PRODUCT AND CATALOG MANAGEMENT
-- ============================================================================

-- Enhanced products table with global features
CREATE TABLE products (
    product_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    sku VARCHAR(100) NOT NULL,
    parent_sku VARCHAR(100), -- For product variations
    
    -- Basic product information
    name VARCHAR(500) NOT NULL,
    description TEXT,
    short_description VARCHAR(1000),
    brand VARCHAR(100),
    manufacturer VARCHAR(100),
    
    -- Categories and classification
    category VARCHAR(200),
    subcategory VARCHAR(200),
    product_type VARCHAR(100),
    tags TEXT[],
    
    -- Dimensions and physical properties
    weight_grams DECIMAL(10,2),
    length_cm DECIMAL(8,2),
    width_cm DECIMAL(8,2),
    height_cm DECIMAL(8,2),
    volume_cubic_cm DECIMAL(12,2),
    
    -- Pricing
    cost_price DECIMAL(12,2),
    list_price DECIMAL(12,2),
    min_price DECIMAL(12,2),
    max_price DECIMAL(12,2),
    currency currency_code DEFAULT 'USD',
    
    -- Inventory
    total_inventory INTEGER DEFAULT 0,
    available_inventory INTEGER DEFAULT 0,
    reserved_inventory INTEGER DEFAULT 0,
    reorder_point INTEGER DEFAULT 0,
    reorder_quantity INTEGER DEFAULT 0,
    safety_stock INTEGER DEFAULT 0,
    
    -- Multi-platform presence
    platform_listings JSONB DEFAULT '{}', -- {platform: {listing_id, url, status}}
    platform_prices JSONB DEFAULT '{}',   -- {platform: {price, currency, last_updated}}
    platform_inventory JSONB DEFAULT '{}', -- {platform: {quantity, last_updated}}
    
    -- SEO and marketing
    seo_title VARCHAR(200),
    seo_description VARCHAR(500),
    keywords TEXT[],
    images JSONB DEFAULT '[]', -- Array of image URLs
    videos JSONB DEFAULT '[]', -- Array of video URLs
    
    -- AI and ML features
    embedding vector(1536), -- OpenAI embedding dimension
    ai_generated_tags TEXT[],
    predicted_demand DECIMAL(12,2),
    trend_score DECIMAL(5,2),
    opportunity_score DECIMAL(5,2),
    
    -- Regional and localization
    available_regions region_code[],
    localized_names JSONB DEFAULT '{}', -- {language: name}
    localized_descriptions JSONB DEFAULT '{}', -- {language: description}
    restricted_countries VARCHAR(2)[], -- ISO country codes
    
    -- Compliance and certifications
    certifications TEXT[],
    safety_warnings TEXT[],
    age_restrictions INTEGER,
    hazmat_classification VARCHAR(50),
    
    -- Performance metrics
    total_sales_quantity BIGINT DEFAULT 0,
    total_sales_revenue DECIMAL(15,2) DEFAULT 0,
    avg_rating DECIMAL(3,2),
    review_count INTEGER DEFAULT 0,
    return_rate DECIMAL(5,2) DEFAULT 0,
    
    -- Status and lifecycle
    status VARCHAR(20) DEFAULT 'draft', -- draft, active, discontinued, seasonal
    launch_date DATE,
    discontinue_date DATE,
    seasonal_availability JSONB, -- {start_month, end_month}
    
    -- Custom attributes
    custom_attributes JSONB DEFAULT '{}',
    supplier_info JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    last_modified_by UUID REFERENCES users(user_id),
    
    UNIQUE(tenant_id, sku)
);

-- Product variations and bundles
CREATE TABLE product_variations (
    variation_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    parent_product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    child_product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    
    -- Variation details
    variation_type VARCHAR(50) NOT NULL, -- size, color, style, bundle
    variation_attributes JSONB NOT NULL,
    quantity_in_bundle INTEGER DEFAULT 1,
    
    -- Pricing for variations
    price_adjustment DECIMAL(12,2) DEFAULT 0,
    price_adjustment_type VARCHAR(20) DEFAULT 'absolute', -- absolute, percentage
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INTEGER DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, parent_product_id, child_product_id)
);

-- ============================================================================
-- ENHANCED SALES AND TRANSACTION TABLES
-- ============================================================================

-- Enhanced sales transactions with global features
CREATE TABLE sales_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    
    -- External references
    external_transaction_id VARCHAR(100),
    platform_order_id VARCHAR(100),
    platform sales_platform NOT NULL,
    
    -- Transaction details
    transaction_date TIMESTAMP WITH TIME ZONE NOT NULL,
    currency currency_code NOT NULL DEFAULT 'USD',
    exchange_rate DECIMAL(12,6) DEFAULT 1.0,
    
    -- Amounts in original currency
    subtotal DECIMAL(12,2) NOT NULL,
    tax_amount DECIMAL(12,2) DEFAULT 0,
    shipping_amount DECIMAL(12,2) DEFAULT 0,
    discount_amount DECIMAL(12,2) DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL,
    
    -- Amounts in tenant's base currency
    subtotal_base_currency DECIMAL(12,2),
    total_amount_base_currency DECIMAL(12,2),
    base_currency currency_code,
    
    -- Fees and costs
    platform_fees DECIMAL(12,2) DEFAULT 0,
    payment_processing_fees DECIMAL(12,2) DEFAULT 0,
    shipping_cost DECIMAL(12,2) DEFAULT 0,
    other_costs DECIMAL(12,2) DEFAULT 0,
    total_costs DECIMAL(12,2) DEFAULT 0,
    
    -- Customer information
    customer_id VARCHAR(100),
    customer_email VARCHAR(255),
    customer_name VARCHAR(200),
    customer_segment VARCHAR(50),
    
    -- Geographic information
    billing_country VARCHAR(2), -- ISO country code
    shipping_country VARCHAR(2),
    billing_region VARCHAR(100),
    shipping_region VARCHAR(100),
    sales_region region_code,
    
    -- Attribution and source tracking
    marketing_source VARCHAR(100),
    campaign_id VARCHAR(100),
    referrer_url TEXT,
    utm_source VARCHAR(100),
    utm_medium VARCHAR(100),
    utm_campaign VARCHAR(100),
    attribution_data JSONB DEFAULT '{}',
    
    -- Transaction status and fulfillment
    transaction_status VARCHAR(50) DEFAULT 'completed',
    fulfillment_status VARCHAR(50) DEFAULT 'pending',
    payment_method VARCHAR(50),
    payment_platform payment_platform,
    
    -- AI and analytics
    fraud_score DECIMAL(5,2) DEFAULT 0,
    predicted_ltv DECIMAL(12,2),
    churn_risk_score DECIMAL(5,2),
    
    -- Timestamps and tracking
    order_placed_at TIMESTAMP WITH TIME ZONE,
    shipped_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    cancelled_at TIMESTAMP WITH TIME ZONE,
    refunded_at TIMESTAMP WITH TIME ZONE,
    
    -- Additional metadata
    device_type VARCHAR(50),
    user_agent TEXT,
    ip_address INET,
    transaction_metadata JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    data_source_id UUID REFERENCES data_sources(source_id),
    
    -- Performance optimization indexes will be added separately
    CONSTRAINT valid_amounts CHECK (
        total_amount >= 0 AND 
        subtotal >= 0 AND 
        tax_amount >= 0 AND 
        shipping_amount >= 0
    )
) PARTITION BY RANGE (transaction_date);

-- Create partitions for sales_transactions (monthly)
CREATE TABLE sales_transactions_y2024m01 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE sales_transactions_y2024m02 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
-- Additional partitions would be created automatically

-- Enhanced transaction line items
CREATE TABLE transaction_line_items (
    line_item_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    transaction_id UUID NOT NULL REFERENCES sales_transactions(transaction_id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(product_id),
    
    -- Product details (denormalized for performance)
    product_sku VARCHAR(100) NOT NULL,
    product_name VARCHAR(500) NOT NULL,
    product_category VARCHAR(200),
    
    -- Quantity and pricing
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(12,2) NOT NULL,
    unit_cost DECIMAL(12,2),
    line_total DECIMAL(12,2) NOT NULL,
    line_cost DECIMAL(12,2),
    currency currency_code NOT NULL,
    
    -- Discounts and adjustments
    discount_amount DECIMAL(12,2) DEFAULT 0,
    discount_type VARCHAR(50),
    tax_amount DECIMAL(12,2) DEFAULT 0,
    tax_rate DECIMAL(5,4) DEFAULT 0,
    
    -- Platform-specific data
    platform_product_id VARCHAR(100),
    platform_listing_id VARCHAR(100),
    variation_details JSONB DEFAULT '{}',
    
    -- Fulfillment tracking
    fulfillment_status VARCHAR(50) DEFAULT 'pending',
    shipped_quantity INTEGER DEFAULT 0,
    cancelled_quantity INTEGER DEFAULT 0,
    returned_quantity INTEGER DEFAULT 0,
    
    -- AI and analytics
    profit_margin DECIMAL(5,2),
    predicted_return_probability DECIMAL(5,2),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
) PARTITION BY RANGE (created_at);

-- ============================================================================
-- AI/ML AND FORECASTING TABLES
-- ============================================================================

-- Enhanced AI models registry
CREATE TABLE ai_models (
    model_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    model_name VARCHAR(100) NOT NULL,
    model_type model_type NOT NULL,
    model_version VARCHAR(20) NOT NULL,
    
    -- Model metadata
    description TEXT,
    algorithm VARCHAR(100),
    framework VARCHAR(50), -- tensorflow, pytorch, scikit-learn, etc.
    model_size_mb DECIMAL(10,2),
    
    -- Training information
    training_data_description TEXT,
    training_start_time TIMESTAMP WITH TIME ZONE,
    training_end_time TIMESTAMP WITH TIME ZONE,
    training_duration_minutes INTEGER,
    training_samples_count BIGINT,
    
    -- Model performance
    status model_status DEFAULT 'training',
    accuracy_score DECIMAL(5,4),
    precision_score DECIMAL(5,4),
    recall_score DECIMAL(5,4),
    f1_score DECIMAL(5,4),
    mse_score DECIMAL(12,6),
    mae_score DECIMAL(12,6),
    r2_score DECIMAL(5,4),
    
    -- Custom metrics
    business_metrics JSONB DEFAULT '{}',
    validation_metrics JSONB DEFAULT '{}',
    
    -- Model configuration
    hyperparameters JSONB DEFAULT '{}',
    feature_importance JSONB DEFAULT '{}',
    model_config JSONB DEFAULT '{}',
    
    -- Deployment information
    deployment_status VARCHAR(50) DEFAULT 'not_deployed',
    endpoint_url TEXT,
    deployment_config JSONB DEFAULT '{}',
    
    -- Performance monitoring
    prediction_count BIGINT DEFAULT 0,
    avg_prediction_time_ms DECIMAL(8,2),
    error_rate DECIMAL(5,4) DEFAULT 0,
    drift_score DECIMAL(5,4),
    
    -- Versioning and lifecycle
    parent_model_id UUID REFERENCES ai_models(model_id),
    is_champion BOOLEAN DEFAULT FALSE,
    challenger_model_id UUID REFERENCES ai_models(model_id),
    
    -- Model artifacts
    model_artifact_path TEXT,
    model_checksum VARCHAR(64),
    model_metadata JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES users(user_id),
    
    UNIQUE(tenant_id, model_name, model_version)
);

-- Enhanced demand forecasts with confidence intervals
CREATE TABLE demand_forecasts (
    forecast_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    model_id UUID REFERENCES ai_models(model_id),
    
    -- Forecast details
    forecast_date DATE NOT NULL,
    forecast_horizon forecast_horizon NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Forecast values
    predicted_demand DECIMAL(12,2) NOT NULL,
    confidence_interval_lower DECIMAL(12,2),
    confidence_interval_upper DECIMAL(12,2),
    confidence_score DECIMAL(5,4) DEFAULT 0,
    
    -- Seasonal and trend components
    trend_component DECIMAL(12,2),
    seasonal_component DECIMAL(12,2),
    residual_component DECIMAL(12,2),
    
    -- External factors
    external_factors JSONB DEFAULT '{}',
    weather_impact DECIMAL(5,2) DEFAULT 0,
    event_impact DECIMAL(5,2) DEFAULT 0,
    economic_impact DECIMAL(5,2) DEFAULT 0,
    
    -- Regional breakdown
    regional_forecasts JSONB DEFAULT '{}', -- {region: forecast_value}
    
    -- Model performance tracking
    actual_demand DECIMAL(12,2), -- Filled after the fact
    absolute_error DECIMAL(12,2),
    percentage_error DECIMAL(5,2),
    
    -- Forecast metadata
    input_features JSONB DEFAULT '{}',
    model_version VARCHAR(20),
    
    UNIQUE(tenant_id, product_id, forecast_date, forecast_horizon)
) PARTITION BY RANGE (forecast_date);

-- Product opportunities with AI scoring
CREATE TABLE product_opportunities (
    opportunity_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    
    -- Opportunity details
    keyword VARCHAR(200) NOT NULL,
    category VARCHAR(100),
    subcategory VARCHAR(100),
    
    -- Scoring and ranking
    opportunity_score DECIMAL(5,2) NOT NULL,
    trend_velocity DECIMAL(5,2),
    search_volume BIGINT,
    competition_level DECIMAL(5,2),
    profit_potential DECIMAL(5,2),
    
    -- Market analysis
    estimated_market_size DECIMAL(15,2),
    average_selling_price DECIMAL(12,2),
    estimated_monthly_sales BIGINT,
    seasonality_pattern JSONB DEFAULT '{}',
    
    -- Competitive analysis
    competitor_count INTEGER,
    top_competitors TEXT[],
    price_range_min DECIMAL(12,2),
    price_range_max DECIMAL(12,2),
    
    -- Priority and status
    priority opportunity_priority DEFAULT 'medium',
    status VARCHAR(50) DEFAULT 'new',
    assigned_to UUID REFERENCES users(user_id),
    
    -- Geographic data
    top_regions region_code[],
    regional_interest JSONB DEFAULT '{}',
    
    -- Time-based data
    discovered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    trending_since DATE,
    peak_interest_date DATE,
    
    -- AI insights
    ai_insights JSONB DEFAULT '{}',
    recommended_actions TEXT[],
    risk_factors TEXT[],
    
    -- Related data
    related_keywords TEXT[],
    related_products UUID[],
    source_data_id UUID,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(tenant_id, keyword)
);

-- ============================================================================
-- COLLABORATION AND NOTIFICATION TABLES
-- ============================================================================

-- Workspaces for team collaboration
CREATE TABLE workspaces (
    workspace_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    
    -- Access control
    owner_id UUID NOT NULL REFERENCES users(user_id),
    is_public BOOLEAN DEFAULT FALSE,
    allowed_roles user_role[],
    
    -- Workspace settings
    settings JSONB DEFAULT '{}',
    theme_config JSONB DEFAULT '{}',
    
    -- Collaboration features
    enable_comments BOOLEAN DEFAULT TRUE,
    enable_real_time_editing BOOLEAN DEFAULT TRUE,
    enable_version_control BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, name)
);

-- Workspace members
CREATE TABLE workspace_members (
    workspace_id UUID NOT NULL REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL DEFAULT 'member', -- owner, admin, member, viewer
    permissions JSONB DEFAULT '{}',
    
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    invited_by UUID REFERENCES users(user_id),
    
    PRIMARY KEY (workspace_id, user_id)
);

-- Comments and annotations
CREATE TABLE comments (
    comment_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    workspace_id UUID REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
    
    -- Content reference
    entity_type VARCHAR(50) NOT NULL, -- dashboard, report, product, forecast
    entity_id UUID NOT NULL,
    
    -- Comment details
    content TEXT NOT NULL,
    parent_comment_id UUID REFERENCES comments(comment_id),
    
    -- Author and mentions
    author_id UUID NOT NULL REFERENCES users(user_id),
    mentioned_users UUID[],
    
    -- Position and context (for annotations)
    position_x INTEGER,
    position_y INTEGER,
    context_data JSONB DEFAULT '{}',
    
    -- Status and resolution
    is_resolved BOOLEAN DEFAULT FALSE,
    resolved_by UUID REFERENCES users(user_id),
    resolved_at TIMESTAMP WITH TIME ZONE,
    
    -- Reactions and engagement
    reactions JSONB DEFAULT '{}', -- {user_id: reaction_type}
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Index for efficient querying
    INDEX(tenant_id, entity_type, entity_id, created_at)
);

-- Enhanced notifications system
CREATE TABLE notifications (
    notification_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    
    -- Notification content
    type notification_type NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    
    -- Delivery channels
    channels notification_channel[] NOT NULL DEFAULT ARRAY['in_app'],
    
    -- Priority and urgency
    priority INTEGER DEFAULT 3, -- 1=Critical, 2=High, 3=Normal, 4=Low
    is_urgent BOOLEAN DEFAULT FALSE,
    
    -- Status tracking
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    is_dismissed BOOLEAN DEFAULT FALSE,
    dismissed_at TIMESTAMP WITH TIME ZONE,
    
    -- Delivery tracking
    email_sent_at TIMESTAMP WITH TIME ZONE,
    sms_sent_at TIMESTAMP WITH TIME ZONE,
    push_sent_at TIMESTAMP WITH TIME ZONE,
    
    -- Related entities
    related_entity_type VARCHAR(50),
    related_entity_id UUID,
    
    -- Action buttons
    action_buttons JSONB DEFAULT '[]',
    action_taken VARCHAR(100),
    action_taken_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    metadata JSONB DEFAULT '{}',
    
    -- Expiry
    expires_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    INDEX(tenant_id, user_id, is_read, created_at)
) PARTITION BY RANGE (created_at);

-- ============================================================================
-- ANALYTICS AND REPORTING TABLES
-- ============================================================================

-- Custom dashboards
CREATE TABLE dashboards (
    dashboard_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    workspace_id UUID REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
    
    -- Dashboard metadata
    name VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    tags TEXT[],
    
    -- Layout and configuration
    layout_config JSONB NOT NULL DEFAULT '{}',
    widget_configs JSONB NOT NULL DEFAULT '[]',
    
    -- Access control
    owner_id UUID NOT NULL REFERENCES users(user_id),
    is_public BOOLEAN DEFAULT FALSE,
    shared_with_users UUID[],
    shared_with_roles user_role[],
    
    -- Customization
    theme VARCHAR(50) DEFAULT 'default',
    custom_css TEXT,
    
    -- Performance and usage
    view_count INTEGER DEFAULT 0,
    last_viewed_at TIMESTAMP WITH TIME ZONE,
    
    -- Collaboration
    enable_comments BOOLEAN DEFAULT TRUE,
    version_number INTEGER DEFAULT 1,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    is_template BOOLEAN DEFAULT FALSE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, name)
);

-- Custom reports
CREATE TABLE reports (
    report_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    
    -- Report metadata
    name VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    report_type VARCHAR(50) NOT NULL, -- summary, detailed, forecast, comparison
    
    -- Configuration
    query_config JSONB NOT NULL,
    filter_config JSONB DEFAULT '{}',
    visualization_config JSONB DEFAULT '{}',
    
    -- Scheduling
    is_scheduled BOOLEAN DEFAULT FALSE,
    schedule_cron VARCHAR(100),
    schedule_timezone VARCHAR(50),
    last_run_at TIMESTAMP WITH TIME ZONE,
    next_run_at TIMESTAMP WITH TIME ZONE,
    
    -- Output configuration
    output_formats VARCHAR(20)[] DEFAULT ARRAY['pdf'],
    email_recipients TEXT[],
    webhook_url TEXT,
    
    -- Access control
    owner_id UUID NOT NULL REFERENCES users(user_id),
    is_public BOOLEAN DEFAULT FALSE,
    
    -- Performance
    avg_generation_time_seconds INTEGER,
    last_generation_time_seconds INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES users(user_id),
    
    UNIQUE(tenant_id, name)
);

-- Report executions log
CREATE TABLE report_executions (
    execution_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    report_id UUID NOT NULL REFERENCES reports(report_id) ON DELETE CASCADE,
    
    -- Execution details
    executed_by UUID REFERENCES users(user_id),
    execution_trigger VARCHAR(50), -- manual, scheduled, webhook
    
    -- Status tracking
    status VARCHAR(50) DEFAULT 'running', -- running, completed, failed
    start_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    end_time TIMESTAMP WITH TIME ZONE,
    execution_time_seconds INTEGER,
    
    -- Output information
    output_size_bytes BIGINT,
    output_location TEXT,
    error_message TEXT,
    
    -- Metadata
    parameters_used JSONB DEFAULT '{}',
    records_processed BIGINT,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
) PARTITION BY RANGE (created_at);

-- ============================================================================
-- AUDIT AND SECURITY TABLES
-- ============================================================================

-- Enhanced audit log
CREATE TABLE audit_logs (
    log_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    
    -- Event details
    event_type VARCHAR(100) NOT NULL,
    event_category VARCHAR(50) NOT NULL,
    event_description TEXT,
    
    -- Actor information
    user_id UUID REFERENCES users(user_id),
    session_id VARCHAR(255),
    ip_address INET,
    user_agent TEXT,
    
    -- Resource information
    resource_type VARCHAR(100),
    resource_id UUID,
    resource_name VARCHAR(200),
    
    -- Request details
    http_method VARCHAR(10),
    request_url TEXT,
    request_headers JSONB,
    request_body JSONB,
    response_status INTEGER,
    response_time_ms INTEGER,
    
    -- Changes made
    old_values JSONB,
    new_values JSONB,
    changes_summary TEXT,
    
    -- Geographic and device info
    country_code VARCHAR(2),
    region VARCHAR(100),
    city VARCHAR(100),
    device_type VARCHAR(50),
    browser VARCHAR(100),
    os VARCHAR(100),
    
    -- Risk and security
    risk_score INTEGER DEFAULT 0, -- 0-100
    security_flags TEXT[],
    is_suspicious BOOLEAN DEFAULT FALSE,
    
    -- Compliance
    gdpr_relevant BOOLEAN DEFAULT FALSE,
    pii_accessed BOOLEAN DEFAULT FALSE,
    compliance_tags TEXT[],
    
    -- Metadata
    metadata JSONB DEFAULT '{}',
    correlation_id UUID,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    INDEX(tenant_id, event_type, created_at),
    INDEX(user_id, created_at),
    INDEX(resource_type, resource_id, created_at)
) PARTITION BY RANGE (created_at);

-- Security events
CREATE TABLE security_events (
    event_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID REFERENCES tenants(tenant_id) ON DELETE CASCADE,
    
    -- Event classification
    event_type VARCHAR(100) NOT NULL,
    severity VARCHAR(20) NOT NULL, -- low, medium, high, critical
    category VARCHAR(50) NOT NULL, -- authentication, authorization, data_access, etc.
    
    -- Event details
    title VARCHAR(200) NOT NULL,
    description TEXT,
    
    -- Source information
    source_ip INET,
    user_id UUID REFERENCES users(user_id),
    session_id VARCHAR(255),
    user_agent TEXT,
    
    -- Detection information
    detection_method VARCHAR(100),
    detection_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    detector_name VARCHAR(100),
    
    -- Status and response
    status VARCHAR(50) DEFAULT 'open', -- open, investigating, resolved, false_positive
    assigned_to UUID REFERENCES users(user_id),
    resolution_notes TEXT,
    resolved_at TIMESTAMP WITH TIME ZONE,
    
    -- Impact assessment
    potential_impact TEXT,
    affected_resources JSONB DEFAULT '{}',
    data_compromised BOOLEAN DEFAULT FALSE,
    
    -- Automated response
    auto_response_taken BOOLEAN DEFAULT FALSE,
    response_actions JSONB DEFAULT '[]',
    
    -- Threat intelligence
    threat_indicators JSONB DEFAULT '{}',
    ioc_matches TEXT[],
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
) PARTITION BY RANGE (created_at);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all tenant-aware tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_data_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE payment_data_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_variations ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE transaction_line_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_models ENABLE ROW LEVEL SECURITY;
ALTER TABLE demand_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_opportunities ENABLE ROW LEVEL SECURITY;
ALTER TABLE workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE workspace_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE dashboards ENABLE ROW LEVEL SECURITY;
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE report_executions ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE security_events ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for tenant isolation
-- Users can only access data from their own tenant
CREATE POLICY tenant_isolation_policy ON tenants
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON tenant_usage
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON users
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON data_sources
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON marketing_data_sources
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON payment_data_sources
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON products
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON product_variations
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON sales_transactions
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON transaction_line_items
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON ai_models
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID OR tenant_id IS NULL);

CREATE POLICY tenant_isolation_policy ON demand_forecasts
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON product_opportunities
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON workspaces
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON comments
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON notifications
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON dashboards
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON reports
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON report_executions
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

CREATE POLICY tenant_isolation_policy ON audit_logs
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID OR tenant_id IS NULL);

CREATE POLICY tenant_isolation_policy ON security_events
    FOR ALL TO authenticated_users
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID OR tenant_id IS NULL);

-- ============================================================================
-- PERFORMANCE INDEXES
-- ============================================================================

-- Tenant and user indexes
CREATE INDEX idx_tenants_subdomain ON tenants(subdomain);
CREATE INDEX idx_tenants_status_plan ON tenants(status, plan);
CREATE INDEX idx_users_tenant_email ON users(tenant_id, email);
CREATE INDEX idx_users_tenant_role ON users(tenant_id, role);
CREATE INDEX idx_users_last_login ON users(last_login_at);

-- Data source indexes
CREATE INDEX idx_data_sources_tenant_platform ON data_sources(tenant_id, platform);
CREATE INDEX idx_data_sources_status ON data_sources(status);
CREATE INDEX idx_marketing_sources_tenant_platform ON marketing_data_sources(tenant_id, platform);
CREATE INDEX idx_payment_sources_tenant_platform ON payment_data_sources(tenant_id, platform);

-- Product indexes
CREATE INDEX idx_products_tenant_sku ON products(tenant_id, sku);
CREATE INDEX idx_products_tenant_category ON products(tenant_id, category);
CREATE INDEX idx_products_status ON products(status);
CREATE INDEX idx_products_embedding ON products USING ivfflat (embedding vector_cosine_ops);
CREATE INDEX idx_products_updated_at ON products(updated_at);

-- Transaction indexes (critical for performance)
CREATE INDEX idx_sales_transactions_tenant_date ON sales_transactions(tenant_id, transaction_date);
CREATE INDEX idx_sales_transactions_platform ON sales_transactions(platform);
CREATE INDEX idx_sales_transactions_customer ON sales_transactions(customer_id);
CREATE INDEX idx_sales_transactions_amount ON sales_transactions(total_amount);
CREATE INDEX idx_transaction_line_items_transaction ON transaction_line_items(transaction_id);
CREATE INDEX idx_transaction_line_items_product ON transaction_line_items(product_id);

-- AI/ML indexes
CREATE INDEX idx_ai_models_tenant_type ON ai_models(tenant_id, model_type);
CREATE INDEX idx_ai_models_status ON ai_models(status);
CREATE INDEX idx_demand_forecasts_product_date ON demand_forecasts(product_id, forecast_date);
CREATE INDEX idx_opportunities_tenant_score ON product_opportunities(tenant_id, opportunity_score DESC);

-- Collaboration indexes
CREATE INDEX idx_workspaces_tenant_owner ON workspaces(tenant_id, owner_id);
CREATE INDEX idx_comments_entity ON comments(entity_type, entity_id);
CREATE INDEX idx_notifications_user_read ON notifications(user_id, is_read);

-- Analytics indexes
CREATE INDEX idx_dashboards_tenant_owner ON dashboards(tenant_id, owner_id);
CREATE INDEX idx_reports_tenant_scheduled ON reports(tenant_id, is_scheduled);

-- Audit and security indexes
CREATE INDEX idx_audit_logs_tenant_event ON audit_logs(tenant_id, event_type);
CREATE INDEX idx_audit_logs_user_time ON audit_logs(user_id, created_at);
CREATE INDEX idx_security_events_severity ON security_events(severity, status);

-- ============================================================================
-- FUNCTIONS AND TRIGGERS
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply updated_at triggers to all relevant tables
CREATE TRIGGER update_tenants_updated_at BEFORE UPDATE ON tenants
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sales_transactions_updated_at BEFORE UPDATE ON sales_transactions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_ai_models_updated_at BEFORE UPDATE ON ai_models
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to generate API keys
CREATE OR REPLACE FUNCTION generate_api_key()
RETURNS TEXT AS $$
BEGIN
    RETURN 'sa_' || encode(gen_random_bytes(32), 'hex');
END;
$$ LANGUAGE plpgsql;

-- Function to calculate tenant usage
CREATE OR REPLACE FUNCTION calculate_tenant_daily_usage(tenant_uuid UUID, usage_date DATE)
RETURNS VOID AS $$
BEGIN
    INSERT INTO tenant_usage (tenant_id, usage_date, api_calls_count, active_users_count)
    SELECT 
        tenant_uuid,
        usage_date,
        -- Calculate API calls from audit logs
        COALESCE((
            SELECT COUNT(*)
            FROM audit_logs
            WHERE tenant_id = tenant_uuid
            AND DATE(created_at) = usage_date
            AND event_category = 'api_call'
        ), 0),
        -- Calculate active users
        COALESCE((
            SELECT COUNT(DISTINCT user_id)
            FROM audit_logs
            WHERE tenant_id = tenant_uuid
            AND DATE(created_at) = usage_date
            AND user_id IS NOT NULL
        ), 0)
    ON CONFLICT (tenant_id, usage_date) DO UPDATE SET
        api_calls_count = EXCLUDED.api_calls_count,
        active_users_count = EXCLUDED.active_users_count;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- VIEWS FOR ANALYTICS
-- ============================================================================

-- Tenant analytics view
CREATE VIEW tenant_analytics AS
SELECT 
    t.tenant_id,
    t.company_name,
    t.plan,
    t.status,
    COUNT(DISTINCT u.user_id) as total_users,
    COUNT(DISTINCT p.product_id) as total_products,
    COUNT(DISTINCT ds.source_id) as total_data_sources,
    COALESCE(SUM(st.total_amount), 0) as total_revenue,
    COUNT(DISTINCT st.transaction_id) as total_transactions,
    t.created_at as tenant_created_at
FROM tenants t
LEFT JOIN users u ON t.tenant_id = u.tenant_id AND u.status = 'active'
LEFT JOIN products p ON t.tenant_id = p.tenant_id AND p.status = 'active'
LEFT JOIN data_sources ds ON t.tenant_id = ds.tenant_id AND ds.status = 'connected'
LEFT JOIN sales_transactions st ON t.tenant_id = st.tenant_id 
    AND st.transaction_date >= NOW() - INTERVAL '30 days'
GROUP BY t.tenant_id, t.company_name, t.plan, t.status, t.created_at;

-- Product performance view
CREATE VIEW product_performance AS
SELECT 
    p.tenant_id,
    p.product_id,
    p.sku,
    p.name,
    p.category,
    COUNT(DISTINCT st.transaction_id) as total_orders,
    SUM(tli.quantity) as total_quantity_sold,
    SUM(tli.line_total) as total_revenue,
    AVG(tli.unit_price) as avg_selling_price,
    AVG(tli.unit_cost) as avg_cost,
    AVG(tli.line_total - tli.line_cost) as avg_profit_per_sale,
    CASE 
        WHEN AVG(tli.unit_cost) > 0 
        THEN (AVG(tli.unit_price) - AVG(tli.unit_cost)) / AVG(tli.unit_cost) * 100
        ELSE NULL
    END as profit_margin_percent
FROM products p
LEFT JOIN transaction_line_items tli ON p.product_id = tli.product_id
LEFT JOIN sales_transactions st ON tli.transaction_id = st.transaction_id
WHERE st.transaction_date >= NOW() - INTERVAL '90 days' OR st.transaction_date IS NULL
GROUP BY p.tenant_id, p.product_id, p.sku, p.name, p.category;

-- ============================================================================
-- MATERIALIZED VIEWS FOR PERFORMANCE
-- ============================================================================

-- Daily sales summary (materialized for performance)
CREATE MATERIALIZED VIEW daily_sales_summary AS
SELECT 
    tenant_id,
    DATE(transaction_date) as sales_date,
    platform,
    sales_region,
    currency,
    COUNT(*) as transaction_count,
    SUM(total_amount) as total_revenue,
    SUM(total_costs) as total_costs,
    SUM(total_amount - total_costs) as total_profit,
    AVG(total_amount) as avg_order_value,
    COUNT(DISTINCT customer_id) as unique_customers
FROM sales_transactions
WHERE transaction_date >= NOW() - INTERVAL '2 years'
GROUP BY tenant_id, DATE(transaction_date), platform, sales_region, currency;

CREATE UNIQUE INDEX idx_daily_sales_summary_unique 
ON daily_sales_summary(tenant_id, sales_date, platform, sales_region, currency);

-- Refresh materialized views daily
-- Note: In production, set up automated refresh via pg_cron or application scheduler

-- ============================================================================
-- SAMPLE DATA AND INITIALIZATION
-- ============================================================================

-- Create system roles for RLS
CREATE ROLE authenticated_users;
CREATE ROLE tenant_admin;
CREATE ROLE system_admin;

-- Grant permissions
GRANT USAGE ON SCHEMA public TO authenticated_users;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated_users;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated_users;

-- ============================================================================
-- SCHEMA VERSION AND METADATA
-- ============================================================================

CREATE TABLE schema_migrations (
    version VARCHAR(20) PRIMARY KEY,
    description TEXT,
    applied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    checksum VARCHAR(64)
);

-- Insert current schema version
INSERT INTO schema_migrations (version, description, checksum) VALUES 
('2.0.0', 'Future Enhanced Schema with AI/ML, Global Features, and Collaboration', 
 md5('future_enhanced_schema_v2'));

-- Schema metadata
COMMENT ON SCHEMA public IS 'Sales Analytics Platform - Future Enhanced Multi-Tenant Schema v2.0';

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================