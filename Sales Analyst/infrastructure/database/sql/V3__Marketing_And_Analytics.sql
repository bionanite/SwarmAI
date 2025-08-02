-- ============================================================================
-- Sales Analytics Platform - Marketing and Analytics Tables
-- Migration V3: Marketing Campaigns and Google Trends
-- Task 1.2.2: Schema Implementation (Part 3)
-- ============================================================================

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
-- ROI ANALYTICS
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

-- ============================================================================
-- PERFORMANCE INDEXES FOR MARKETING AND ANALYTICS
-- ============================================================================

-- Marketing indexes
CREATE INDEX idx_marketing_perf_tenant_date ON marketing_performance(tenant_id, date DESC);
CREATE INDEX idx_campaigns_tenant_platform ON marketing_campaigns(tenant_id, platform);
CREATE INDEX idx_campaigns_status ON marketing_campaigns(tenant_id, status) WHERE status = 'active';

-- Trends and opportunities indexes
CREATE INDEX idx_trends_tenant_keyword_date ON google_trends_data(tenant_id, keyword, data_date DESC);
CREATE INDEX idx_trends_keyword_search ON google_trends_data USING gin(keyword gin_trgm_ops);
CREATE INDEX idx_opportunities_tenant_score ON product_opportunities(tenant_id, opportunity_score DESC);
CREATE INDEX idx_opportunities_priority ON product_opportunities(tenant_id, priority) WHERE priority IN ('high', 'medium');

-- Analytics indexes
CREATE INDEX idx_roi_tenant_date ON roi_analytics(tenant_id, calculation_date DESC);
CREATE INDEX idx_roi_product_date ON roi_analytics(tenant_id, product_id, calculation_date DESC) WHERE product_id IS NOT NULL;
CREATE INDEX idx_roi_platform_date ON roi_analytics(tenant_id, platform, calculation_date DESC) WHERE platform IS NOT NULL;

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE marketing_campaigns IS 'Marketing campaigns across platforms (Google Ads, Amazon Ads, eBay Ads)';
COMMENT ON TABLE marketing_performance IS 'Daily aggregated performance metrics for marketing campaigns';
COMMENT ON TABLE google_trends_data IS 'Google Trends data for market intelligence and opportunity identification';
COMMENT ON TABLE product_opportunities IS 'AI-analyzed product opportunities based on market trends and competition';
COMMENT ON TABLE roi_analytics IS 'Pre-computed ROI calculations for performance dashboards';

COMMENT ON COLUMN marketing_performance.return_on_ad_spend IS 'ROAS calculated as revenue/cost for the campaign';
COMMENT ON COLUMN google_trends_data.interest_score IS 'Google Trends interest score (0-100) normalized by peak popularity';
COMMENT ON COLUMN product_opportunities.opportunity_score IS 'AI-calculated opportunity score (0-100) for market entry';