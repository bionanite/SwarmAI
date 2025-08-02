-- ============================================================================
-- Sales Analytics Platform - Row Level Security Policies
-- Migration V5: Multi-Tenant Data Isolation with RLS
-- Task 1.2.2: Schema Implementation (Part 5)
-- ============================================================================

-- ============================================================================
-- ENABLE ROW LEVEL SECURITY ON ALL TENANT TABLES
-- ============================================================================

-- Core multi-tenant tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Product and inventory tables
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_platform_mappings ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_levels ENABLE ROW LEVEL SECURITY;

-- Sales and transaction tables
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE customer_analytics ENABLE ROW LEVEL SECURITY;

-- Marketing tables
ALTER TABLE marketing_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE marketing_performance ENABLE ROW LEVEL SECURITY;

-- Analytics and trends tables
ALTER TABLE google_trends_data ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_opportunities ENABLE ROW LEVEL SECURITY;
ALTER TABLE roi_analytics ENABLE ROW LEVEL SECURITY;

-- AI/ML tables
ALTER TABLE ml_models ENABLE ROW LEVEL SECURITY;
ALTER TABLE demand_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ml_features ENABLE ROW LEVEL SECURITY;

-- Integration tables
ALTER TABLE data_source_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_sync_logs ENABLE ROW LEVEL SECURITY;

-- Alert tables
ALTER TABLE performance_alerts ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- CREATE APPLICATION ROLES
-- ============================================================================

-- Application service role (used by the backend API)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_service') THEN
        CREATE ROLE app_service;
    END IF;
END
$$;

-- Read-only analytics role (used for reporting and BI)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'analytics_reader') THEN
        CREATE ROLE analytics_reader;
    END IF;
END
$$;

-- Migration role (used for schema changes)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'migration_service') THEN
        CREATE ROLE migration_service;
    END IF;
END
$$;

-- ============================================================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================================================

-- Tenants table policies
CREATE POLICY tenant_isolation_policy ON tenants
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY tenant_read_policy ON tenants
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Users table policies
CREATE POLICY users_tenant_isolation ON users
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY users_read_policy ON users
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Products table policies
CREATE POLICY products_tenant_isolation ON products
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY products_read_policy ON products
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Product platform mappings policies
CREATE POLICY product_mappings_tenant_isolation ON product_platform_mappings
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY product_mappings_read_policy ON product_platform_mappings
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Inventory levels policies
CREATE POLICY inventory_tenant_isolation ON inventory_levels
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY inventory_read_policy ON inventory_levels
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Sales transactions policies
CREATE POLICY sales_tenant_isolation ON sales_transactions
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY sales_read_policy ON sales_transactions
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Customer analytics policies
CREATE POLICY customer_analytics_tenant_isolation ON customer_analytics
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY customer_analytics_read_policy ON customer_analytics
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Marketing campaigns policies
CREATE POLICY campaigns_tenant_isolation ON marketing_campaigns
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY campaigns_read_policy ON marketing_campaigns
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Marketing performance policies
CREATE POLICY marketing_perf_tenant_isolation ON marketing_performance
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY marketing_perf_read_policy ON marketing_performance
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Google Trends data policies
CREATE POLICY trends_tenant_isolation ON google_trends_data
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY trends_read_policy ON google_trends_data
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Product opportunities policies
CREATE POLICY opportunities_tenant_isolation ON product_opportunities
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY opportunities_read_policy ON product_opportunities
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- ROI analytics policies
CREATE POLICY roi_tenant_isolation ON roi_analytics
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY roi_read_policy ON roi_analytics
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- ML models policies
CREATE POLICY ml_models_tenant_isolation ON ml_models
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY ml_models_read_policy ON ml_models
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Demand forecasts policies
CREATE POLICY forecasts_tenant_isolation ON demand_forecasts
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY forecasts_read_policy ON demand_forecasts
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- ML features policies
CREATE POLICY features_tenant_isolation ON ml_features
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY features_read_policy ON ml_features
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Data source connections policies
CREATE POLICY data_sources_tenant_isolation ON data_source_connections
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY data_sources_read_policy ON data_source_connections
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Data sync logs policies
CREATE POLICY sync_logs_tenant_isolation ON data_sync_logs
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY sync_logs_read_policy ON data_sync_logs
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Performance alerts policies
CREATE POLICY alerts_tenant_isolation ON performance_alerts
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY alerts_read_policy ON performance_alerts
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- Tenant usage policies
CREATE POLICY tenant_usage_isolation ON tenant_usage
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY tenant_usage_read_policy ON tenant_usage
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

-- ============================================================================
-- SUPER ADMIN BYPASS POLICIES
-- ============================================================================

-- Create super admin bypass policies for emergency access
-- These policies allow users with super_admin role to access all tenant data

CREATE POLICY super_admin_tenants_bypass ON tenants
    FOR ALL
    TO app_service
    USING (
        EXISTS (
            SELECT 1 FROM users 
            WHERE users.user_id = current_setting('app.current_user_id', true)::UUID 
            AND users.role = 'super_admin'
        )
    );

CREATE POLICY super_admin_users_bypass ON users
    FOR ALL
    TO app_service
    USING (
        EXISTS (
            SELECT 1 FROM users 
            WHERE users.user_id = current_setting('app.current_user_id', true)::UUID 
            AND users.role = 'super_admin'
        )
    );

-- Add super admin bypass for all major tables
CREATE POLICY super_admin_products_bypass ON products
    FOR ALL
    TO app_service
    USING (
        EXISTS (
            SELECT 1 FROM users 
            WHERE users.user_id = current_setting('app.current_user_id', true)::UUID 
            AND users.role = 'super_admin'
        )
    );

CREATE POLICY super_admin_sales_bypass ON sales_transactions
    FOR ALL
    TO app_service
    USING (
        EXISTS (
            SELECT 1 FROM users 
            WHERE users.user_id = current_setting('app.current_user_id', true)::UUID 
            AND users.role = 'super_admin'
        )
    );

-- ============================================================================
-- GRANT PERMISSIONS TO ROLES
-- ============================================================================

-- Grant necessary permissions to app_service role
GRANT USAGE ON SCHEMA public TO app_service;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_service;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_service;

-- Grant read-only permissions to analytics_reader role
GRANT USAGE ON SCHEMA public TO analytics_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_reader;

-- Grant migration permissions to migration_service role
GRANT ALL PRIVILEGES ON SCHEMA public TO migration_service;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO migration_service;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO migration_service;

-- ============================================================================
-- SECURITY FUNCTIONS
-- ============================================================================

-- Function to set tenant context for RLS
CREATE OR REPLACE FUNCTION set_tenant_context(tenant_uuid UUID, user_uuid UUID DEFAULT NULL)
RETURNS void AS $$
BEGIN
    PERFORM set_config('app.current_tenant_id', tenant_uuid::text, true);
    IF user_uuid IS NOT NULL THEN
        PERFORM set_config('app.current_user_id', user_uuid::text, true);
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to clear tenant context
CREATE OR REPLACE FUNCTION clear_tenant_context()
RETURNS void AS $$
BEGIN
    PERFORM set_config('app.current_tenant_id', '', true);
    PERFORM set_config('app.current_user_id', '', true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get current tenant context
CREATE OR REPLACE FUNCTION get_current_tenant_id()
RETURNS UUID AS $$
BEGIN
    RETURN current_setting('app.current_tenant_id', true)::UUID;
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON FUNCTION set_tenant_context IS 'Set tenant context for Row Level Security enforcement';
COMMENT ON FUNCTION clear_tenant_context IS 'Clear tenant context to prevent accidental cross-tenant access';
COMMENT ON FUNCTION get_current_tenant_id IS 'Get current tenant ID from session context';

-- Add policy documentation
COMMENT ON POLICY tenant_isolation_policy ON tenants IS 'Ensure tenant can only access their own tenant record';
COMMENT ON POLICY users_tenant_isolation ON users IS 'Isolate user data by tenant_id using RLS';
COMMENT ON POLICY products_tenant_isolation ON products IS 'Enforce tenant isolation for product catalog';
COMMENT ON POLICY sales_tenant_isolation ON sales_transactions IS 'Multi-tenant isolation for sales transaction data';