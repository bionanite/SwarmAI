-- ============================================================================
-- Sales Analytics Platform - AI/ML and Forecasting Tables
-- Migration V4: Machine Learning Models and Demand Forecasting
-- Task 1.2.2: Schema Implementation (Part 4)
-- ============================================================================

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
-- DATA INTEGRATION AND SOURCES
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
-- ALERTS AND MONITORING
-- ============================================================================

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
-- PERFORMANCE INDEXES FOR AI/ML AND INTEGRATION
-- ============================================================================

-- ML and forecasting indexes
CREATE INDEX idx_ml_models_tenant_type ON ml_models(tenant_id, model_type, status);
CREATE INDEX idx_forecasts_tenant_product_date ON demand_forecasts(tenant_id, product_id, forecast_date DESC);
CREATE INDEX idx_forecasts_horizon ON demand_forecasts(tenant_id, horizon, forecast_date DESC);
CREATE INDEX idx_features_tenant_product_date ON ml_features(tenant_id, product_id, feature_date DESC);
CREATE INDEX idx_features_date ON ml_features(tenant_id, feature_date DESC);

-- Data integration indexes
CREATE INDEX idx_data_sources_tenant_type ON data_source_connections(tenant_id, source_type);
CREATE INDEX idx_data_sources_status ON data_source_connections(tenant_id, status);
CREATE INDEX idx_sync_logs_tenant_connection ON data_sync_logs(tenant_id, connection_id, started_at DESC);
CREATE INDEX idx_sync_logs_status ON data_sync_logs(tenant_id, status, started_at DESC);

-- Alert indexes
CREATE INDEX idx_alerts_tenant_unresolved ON performance_alerts(tenant_id, triggered_at DESC) WHERE resolved_at IS NULL;
CREATE INDEX idx_alerts_severity ON performance_alerts(tenant_id, severity, triggered_at DESC);
CREATE INDEX idx_alerts_entity ON performance_alerts(affected_entity_type, affected_entity_id);

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE ml_models IS 'ML model registry with versioning and performance tracking';
COMMENT ON TABLE demand_forecasts IS 'AI-generated demand forecasts with confidence intervals and accuracy tracking';
COMMENT ON TABLE ml_features IS 'Feature store for machine learning with product and market features';
COMMENT ON TABLE data_source_connections IS 'External data source connections with sync and rate limiting configuration';
COMMENT ON TABLE data_sync_logs IS 'Comprehensive logging of all data synchronization operations';
COMMENT ON TABLE performance_alerts IS 'System-generated alerts for performance monitoring and issue detection';

COMMENT ON COLUMN demand_forecasts.horizon IS 'Forecast time horizon (7_days, 14_days, 30_days, 90_days)';
COMMENT ON COLUMN ml_features.sales_velocity_7d IS 'Sales velocity over the last 7 days (units per day)';
COMMENT ON COLUMN data_source_connections.credentials IS 'Encrypted API credentials and authentication tokens';
COMMENT ON COLUMN performance_alerts.severity IS 'Alert severity level affects notification urgency and escalation';