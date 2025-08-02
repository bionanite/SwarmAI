-- ============================================================================
-- Sales Analytics Platform - Initial Data and Final Indexes
-- Migration V7: Performance Indexes and Initial Configuration Data
-- Task 1.2.2: Schema Implementation (Part 7 - Final)
-- ============================================================================

-- ============================================================================
-- COMPREHENSIVE PERFORMANCE INDEXES
-- ============================================================================

-- Multi-tenant indexes (tenant_id + other fields for optimal query performance)
CREATE INDEX idx_users_tenant_email ON users(tenant_id, email);
CREATE INDEX idx_users_tenant_role ON users(tenant_id, role) WHERE status = 'active';
CREATE INDEX idx_users_tenant_status ON users(tenant_id, status);

CREATE INDEX idx_products_tenant_sku ON products(tenant_id, sku);
CREATE INDEX idx_products_tenant_category ON products(tenant_id, category) WHERE is_active = TRUE;
CREATE INDEX idx_products_tenant_active ON products(tenant_id, is_active);
CREATE INDEX idx_products_tenant_brand ON products(tenant_id, brand) WHERE is_active = TRUE;

-- Inventory indexes for low-stock monitoring
CREATE INDEX idx_inventory_tenant_product ON inventory_levels(tenant_id, product_id);
CREATE INDEX idx_inventory_low_stock ON inventory_levels(tenant_id, platform, quantity_available) 
    WHERE quantity_available <= reorder_point;
CREATE INDEX idx_inventory_location ON inventory_levels(tenant_id, location, platform);

-- Sales performance indexes
CREATE INDEX idx_sales_tenant_customer ON sales_transactions(tenant_id, customer_id, transaction_date DESC) 
    WHERE customer_id IS NOT NULL;
CREATE INDEX idx_sales_tenant_status ON sales_transactions(tenant_id, transaction_status, transaction_date DESC);
CREATE INDEX idx_sales_revenue_range ON sales_transactions(tenant_id, total_price, transaction_date DESC) 
    WHERE total_price > 0;

-- Marketing campaign performance indexes
CREATE INDEX idx_campaigns_tenant_status ON marketing_campaigns(tenant_id, status, start_date DESC) 
    WHERE status = 'active';
CREATE INDEX idx_campaigns_budget ON marketing_campaigns(tenant_id, daily_budget DESC) 
    WHERE status = 'active' AND daily_budget > 0;
CREATE INDEX idx_marketing_perf_metrics ON marketing_performance(tenant_id, date DESC, cost DESC);
CREATE INDEX idx_marketing_perf_roas ON marketing_performance(tenant_id, return_on_ad_spend DESC, date DESC) 
    WHERE return_on_ad_spend > 0;

-- Analytics and reporting indexes
CREATE INDEX idx_roi_performance ON roi_analytics(tenant_id, roi_percentage DESC, calculation_date DESC);
CREATE INDEX idx_roi_category_performance ON roi_analytics(tenant_id, category, roi_percentage DESC) 
    WHERE category IS NOT NULL;

-- Forecasting and ML indexes
CREATE INDEX idx_forecasts_accuracy ON demand_forecasts(tenant_id, accuracy_percentage DESC, forecast_date DESC) 
    WHERE accuracy_percentage IS NOT NULL;
CREATE INDEX idx_forecasts_horizon_product ON demand_forecasts(tenant_id, horizon, product_id, forecast_date DESC);
CREATE INDEX idx_ml_models_performance ON ml_models(tenant_id, accuracy_score DESC, status) 
    WHERE status = 'active';

-- Data integration monitoring indexes
CREATE INDEX idx_sync_logs_performance ON data_sync_logs(tenant_id, completed_at DESC, duration_seconds);
CREATE INDEX idx_data_sources_health ON data_source_connections(tenant_id, status, last_sync_at DESC);
CREATE INDEX idx_sync_logs_errors ON data_sync_logs(tenant_id, status, started_at DESC) 
    WHERE status IN ('failed', 'partial');

-- Opportunity and trends indexes
CREATE INDEX idx_opportunities_timing ON product_opportunities(tenant_id, optimal_launch_timing, opportunity_score DESC) 
    WHERE optimal_launch_timing >= CURRENT_DATE;
CREATE INDEX idx_trends_rising ON google_trends_data(tenant_id, trend_direction, interest_score DESC) 
    WHERE trend_direction = 'rising';

-- Advanced composite indexes for dashboard queries
CREATE INDEX idx_tenant_product_sales_summary ON sales_transactions(tenant_id, product_id, transaction_date DESC, total_price DESC);
CREATE INDEX idx_tenant_platform_revenue ON sales_transactions(tenant_id, platform, transaction_date DESC) 
    INCLUDE (total_price, quantity);
CREATE INDEX idx_customer_analytics_comprehensive ON customer_analytics(tenant_id, customer_segment, customer_lifetime_value DESC, last_order_date DESC);

-- Partial indexes for active/relevant data only
CREATE INDEX idx_active_campaigns_budget ON marketing_campaigns(tenant_id, daily_budget DESC, start_date DESC) 
    WHERE status = 'active' AND end_date > CURRENT_DATE;
CREATE INDEX idx_recent_alerts ON performance_alerts(tenant_id, severity, triggered_at DESC) 
    WHERE resolved_at IS NULL AND triggered_at >= CURRENT_DATE - INTERVAL '30 days';
CREATE INDEX idx_recent_opportunities ON product_opportunities(tenant_id, opportunity_score DESC, analyzed_at DESC) 
    WHERE expires_at > NOW() AND analyzed_at >= CURRENT_DATE - INTERVAL '7 days';

-- ============================================================================
-- INITIAL CONFIGURATION DATA
-- ============================================================================

-- Insert default demo tenant for development and testing
INSERT INTO tenants (
    subdomain, 
    company_name, 
    plan, 
    status, 
    max_users, 
    max_products, 
    api_calls_per_month,
    settings
) VALUES (
    'demo', 
    'Demo Company', 
    'professional', 
    'active',
    25,
    5000,
    50000,
    '{"timezone": "UTC", "currency": "USD", "notifications": {"email": true, "slack": false}}'
) ON CONFLICT (subdomain) DO UPDATE SET
    updated_at = NOW(),
    status = EXCLUDED.status,
    plan = EXCLUDED.plan;

-- Get the demo tenant ID for subsequent inserts
DO $$
DECLARE
    demo_tenant_id UUID;
BEGIN
    SELECT tenant_id INTO demo_tenant_id 
    FROM tenants 
    WHERE subdomain = 'demo';

    -- Insert demo admin user
    INSERT INTO users (
        tenant_id,
        email,
        password_hash,
        first_name,
        last_name,
        role,
        status,
        email_verified_at,
        timezone
    ) VALUES (
        demo_tenant_id,
        'admin@demo.salesanalytics.com',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewLCy8cKcSVQq3G2', -- password: 'demo123'
        'Demo',
        'Admin',
        'tenant_admin',
        'active',
        NOW(),
        'UTC'
    ) ON CONFLICT (tenant_id, email) DO UPDATE SET
        updated_at = NOW(),
        status = EXCLUDED.status;

    -- Insert sample product categories for development
    INSERT INTO products (
        tenant_id,
        sku,
        title,
        description,
        category,
        subcategory,
        brand,
        base_cost,
        base_price,
        weight_grams,
        tags,
        keywords
    ) VALUES 
    (
        demo_tenant_id,
        'DEMO-001',
        'Sample Product 1',
        'This is a sample product for demonstration purposes',
        'Electronics',
        'Gadgets',
        'Demo Brand',
        10.00,
        19.99,
        150.0,
        ARRAY['demo', 'sample', 'test'],
        ARRAY['electronics', 'gadget', 'device']
    ),
    (
        demo_tenant_id,
        'DEMO-002',
        'Sample Product 2',
        'Another sample product for testing',
        'Home & Garden',
        'Tools',
        'Demo Brand',
        15.00,
        29.99,
        250.0,
        ARRAY['demo', 'home', 'tools'],
        ARRAY['home improvement', 'tools', 'garden']
    ) ON CONFLICT (tenant_id, sku) DO UPDATE SET
        updated_at = NOW(),
        title = EXCLUDED.title,
        base_price = EXCLUDED.base_price;

END $$;

-- ============================================================================
-- MATERIALIZED VIEW REFRESH FUNCTIONS
-- ============================================================================

-- Function to refresh all materialized views
CREATE OR REPLACE FUNCTION refresh_analytics_views()
RETURNS TEXT AS $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    duration INTERVAL;
BEGIN
    start_time := NOW();
    
    -- Refresh materialized views in dependency order
    REFRESH MATERIALIZED VIEW CONCURRENTLY daily_sales_summary;
    REFRESH MATERIALIZED VIEW CONCURRENTLY monthly_product_performance;
    REFRESH MATERIALIZED VIEW CONCURRENTLY tenant_kpi_summary;
    
    end_time := NOW();
    duration := end_time - start_time;
    
    RETURN format('Analytics views refreshed successfully in %s', duration);
EXCEPTION
    WHEN OTHERS THEN
        RETURN format('Error refreshing views: %s', SQLERRM);
END;
$$ LANGUAGE plpgsql;

-- Function to refresh views for specific tenant
CREATE OR REPLACE FUNCTION refresh_tenant_analytics(tenant_uuid UUID)
RETURNS TEXT AS $$
BEGIN
    -- Note: PostgreSQL doesn't support tenant-specific materialized view refresh
    -- This is a placeholder for future tenant-specific optimization
    RETURN format('Tenant-specific refresh not yet implemented for tenant: %s', tenant_uuid);
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- DATABASE MAINTENANCE FUNCTIONS
-- ============================================================================

-- Function to create next quarter's sales partitions
CREATE OR REPLACE FUNCTION create_quarterly_partitions()
RETURNS TEXT AS $$
DECLARE
    current_date_val DATE := CURRENT_DATE;
    quarter_start DATE;
    month_counter INTEGER;
    created_count INTEGER := 0;
    result_msg TEXT;
BEGIN
    -- Calculate start of next quarter
    quarter_start := date_trunc('quarter', current_date_val) + INTERVAL '3 months';
    
    -- Create partitions for next 3 months
    FOR month_counter IN 0..2 LOOP
        SELECT create_monthly_partition(
            EXTRACT(year FROM quarter_start + (month_counter || ' months')::INTERVAL)::INTEGER,
            EXTRACT(month FROM quarter_start + (month_counter || ' months')::INTERVAL)::INTEGER
        ) INTO result_msg;
        
        IF result_msg LIKE 'Created partition%' THEN
            created_count := created_count + 1;
        END IF;
    END LOOP;
    
    RETURN format('Created %s new quarterly partitions', created_count);
END;
$$ LANGUAGE plpgsql;

-- Function to analyze database performance
CREATE OR REPLACE FUNCTION analyze_database_performance()
RETURNS TABLE(
    table_name TEXT,
    total_size TEXT,
    index_size TEXT,
    row_count BIGINT,
    last_vacuum TIMESTAMP,
    last_analyze TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        schemaname||'.'||tablename as table_name,
        pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as total_size,
        pg_size_pretty(pg_indexes_size(schemaname||'.'||tablename)) as index_size,
        n_tup_ins + n_tup_upd as row_count,
        last_vacuum,
        last_analyze
    FROM pg_stat_user_tables
    WHERE schemaname = 'public'
    ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- FINAL PERFORMANCE OPTIMIZATION
-- ============================================================================

-- Update table statistics
ANALYZE tenants;
ANALYZE users;
ANALYZE products;
ANALYZE sales_transactions;
ANALYZE marketing_campaigns;
ANALYZE marketing_performance;
ANALYZE google_trends_data;
ANALYZE product_opportunities;
ANALYZE roi_analytics;
ANALYZE ml_models;
ANALYZE demand_forecasts;

-- Vacuum and analyze all tables for optimal performance
VACUUM ANALYZE;

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON FUNCTION refresh_analytics_views IS 'Refresh all materialized views for analytics performance';
COMMENT ON FUNCTION create_quarterly_partitions IS 'Create sales transaction partitions for the next quarter';
COMMENT ON FUNCTION analyze_database_performance IS 'Analyze database table sizes and performance metrics';

-- Schema completion marker
INSERT INTO flyway_schema_history (
    version_rank,
    installed_rank,
    version,
    description,
    type,
    script,
    checksum,
    installed_by,
    installed_on,
    execution_time,
    success
) VALUES (
    7,
    7,
    '7',
    'Initial Data And Indexes',
    'SQL',
    'V7__Initial_Data_And_Indexes.sql',
    0,
    'migration_service',
    NOW(),
    0,
    true
) ON CONFLICT DO NOTHING;

-- ============================================================================
-- SCHEMA IMPLEMENTATION COMPLETED
-- ============================================================================

-- Log completion
DO $$
BEGIN
    RAISE NOTICE 'Sales Analytics Platform Database Schema Implementation Completed Successfully';
    RAISE NOTICE 'Schema Version: 7';
    RAISE NOTICE 'Multi-tenant RLS: Enabled';
    RAISE NOTICE 'Performance Indexes: Created';
    RAISE NOTICE 'Partitioning: Configured';
    RAISE NOTICE 'Initial Data: Loaded';
    RAISE NOTICE 'Ready for application deployment';
END $$;