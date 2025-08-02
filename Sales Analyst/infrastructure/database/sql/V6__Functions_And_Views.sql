-- ============================================================================
-- Sales Analytics Platform - Functions, Triggers, and Views
-- Migration V6: Database Functions and Materialized Views
-- Task 1.2.2: Schema Implementation (Part 6)
-- ============================================================================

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

-- Enable RLS on audit logs
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY audit_logs_tenant_isolation ON audit_logs
    FOR ALL
    TO app_service
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

CREATE POLICY audit_logs_read_policy ON audit_logs
    FOR SELECT
    TO analytics_reader
    USING (tenant_id = current_setting('app.current_tenant_id', true)::UUID);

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
CREATE TRIGGER update_product_mappings_updated_at BEFORE UPDATE ON product_platform_mappings FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_campaigns_updated_at BEFORE UPDATE ON marketing_campaigns FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_opportunities_updated_at BEFORE UPDATE ON product_opportunities FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_ml_models_updated_at BEFORE UPDATE ON ml_models FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_data_sources_updated_at BEFORE UPDATE ON data_source_connections FOR EACH ROW EXECUTE FUNCTION update_updated_at();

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

-- Function to calculate customer lifetime value
CREATE OR REPLACE FUNCTION calculate_customer_ltv(
    tenant_uuid UUID,
    customer_identifier VARCHAR(255),
    platform_name sales_platform
)
RETURNS DECIMAL AS $$
DECLARE
    total_revenue DECIMAL;
    order_count INTEGER;
    avg_order_value DECIMAL;
    days_active INTEGER;
    frequency DECIMAL;
    predicted_ltv DECIMAL;
BEGIN
    -- Get customer metrics
    SELECT 
        SUM(total_price),
        COUNT(*),
        AVG(total_price),
        EXTRACT(days FROM (MAX(transaction_date) - MIN(transaction_date)))
    INTO total_revenue, order_count, avg_order_value, days_active
    FROM sales_transactions
    WHERE tenant_id = tenant_uuid
    AND customer_id = customer_identifier
    AND platform = platform_name;
    
    -- Calculate frequency (orders per day)
    IF days_active > 0 THEN
        frequency := order_count::DECIMAL / days_active;
    ELSE
        frequency := 0;
    END IF;
    
    -- Simple LTV calculation: AOV * Frequency * Expected Lifetime (365 days)
    predicted_ltv := COALESCE(avg_order_value, 0) * COALESCE(frequency, 0) * 365;
    
    RETURN COALESCE(predicted_ltv, 0);
END;
$$ LANGUAGE plpgsql;

-- Function to create monthly sales transaction partitions
CREATE OR REPLACE FUNCTION create_monthly_partition(target_year INTEGER, target_month INTEGER)
RETURNS TEXT AS $$
DECLARE
    partition_name TEXT;
    start_date DATE;
    end_date DATE;
    sql_statement TEXT;
BEGIN
    -- Generate partition name
    partition_name := format('sales_transactions_y%sm%s', 
                           target_year, 
                           lpad(target_month::text, 2, '0'));
    
    -- Calculate date range
    start_date := make_date(target_year, target_month, 1);
    end_date := start_date + INTERVAL '1 month';
    
    -- Check if partition already exists
    IF EXISTS (
        SELECT 1 FROM pg_tables 
        WHERE tablename = partition_name
    ) THEN
        RETURN format('Partition %s already exists', partition_name);
    END IF;
    
    -- Create partition
    sql_statement := format(
        'CREATE TABLE %s PARTITION OF sales_transactions FOR VALUES FROM (%L) TO (%L)',
        partition_name,
        start_date,
        end_date
    );
    
    EXECUTE sql_statement;
    
    RETURN format('Created partition %s for period %s to %s', 
                  partition_name, start_date, end_date);
END;
$$ LANGUAGE plpgsql;

-- Function to auto-create future partitions
CREATE OR REPLACE FUNCTION maintain_sales_partitions()
RETURNS TEXT AS $$
DECLARE
    current_month INTEGER := EXTRACT(month FROM CURRENT_DATE);
    current_year INTEGER := EXTRACT(year FROM CURRENT_DATE);
    next_month INTEGER;
    next_year INTEGER;
    months_ahead INTEGER := 6; -- Create partitions 6 months ahead
    i INTEGER;
    result_text TEXT := '';
BEGIN
    FOR i IN 1..months_ahead LOOP
        next_month := current_month + i;
        next_year := current_year;
        
        -- Handle year rollover
        WHILE next_month > 12 LOOP
            next_month := next_month - 12;
            next_year := next_year + 1;
        END LOOP;
        
        -- Create partition
        SELECT create_monthly_partition(next_year, next_month) INTO result_text;
    END LOOP;
    
    RETURN 'Partition maintenance completed';
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- MATERIALIZED VIEWS FOR ANALYTICS PERFORMANCE
-- ============================================================================

-- Daily sales summary for dashboard performance
CREATE MATERIALIZED VIEW daily_sales_summary AS
SELECT 
    tenant_id,
    DATE(transaction_date) as sales_date,
    platform,
    COUNT(*) as transaction_count,
    SUM(quantity) as total_quantity,
    SUM(total_price) as total_revenue,
    AVG(total_price) as avg_order_value,
    COUNT(DISTINCT customer_id) as unique_customers,
    SUM(platform_fees) as total_platform_fees,
    SUM(tax_amount) as total_tax_amount
FROM sales_transactions
GROUP BY tenant_id, DATE(transaction_date), platform;

CREATE UNIQUE INDEX ON daily_sales_summary (tenant_id, sales_date, platform);

-- Monthly product performance summary
CREATE MATERIALIZED VIEW monthly_product_performance AS
SELECT 
    p.tenant_id,
    p.product_id,
    p.sku,
    p.title,
    p.category,
    DATE_TRUNC('month', st.transaction_date) as month,
    COUNT(st.*) as order_count,
    SUM(st.quantity) as units_sold,
    SUM(st.total_price) as total_revenue,
    AVG(st.unit_price) as avg_selling_price,
    SUM(st.platform_fees) as total_fees,
    COUNT(DISTINCT st.customer_id) as unique_customers
FROM products p
LEFT JOIN sales_transactions st ON p.product_id = st.product_id
WHERE st.transaction_date IS NOT NULL
GROUP BY p.tenant_id, p.product_id, p.sku, p.title, p.category, DATE_TRUNC('month', st.transaction_date);

CREATE UNIQUE INDEX ON monthly_product_performance (tenant_id, product_id, month);

-- Tenant KPI dashboard view
CREATE MATERIALIZED VIEW tenant_kpi_summary AS
SELECT 
    t.tenant_id,
    t.company_name,
    t.plan,
    t.status,
    
    -- Product metrics
    (SELECT COUNT(*) FROM products p WHERE p.tenant_id = t.tenant_id AND p.is_active = TRUE) as active_products,
    (SELECT COUNT(*) FROM users u WHERE u.tenant_id = t.tenant_id AND u.status = 'active') as active_users,
    
    -- Sales metrics (last 30 days)
    (SELECT COALESCE(SUM(total_price), 0) FROM sales_transactions st 
     WHERE st.tenant_id = t.tenant_id AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days') as revenue_30d,
    
    (SELECT COUNT(*) FROM sales_transactions st 
     WHERE st.tenant_id = t.tenant_id AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days') as orders_30d,
    
    -- Alert metrics
    (SELECT COUNT(*) FROM performance_alerts pa 
     WHERE pa.tenant_id = t.tenant_id AND pa.resolved_at IS NULL) as unresolved_alerts,
    
    -- Usage metrics
    (SELECT COALESCE(SUM(api_calls_count), 0) FROM tenant_usage tu 
     WHERE tu.tenant_id = t.tenant_id AND tu.usage_date >= CURRENT_DATE - INTERVAL '30 days') as api_calls_30d,
    
    NOW() as last_updated
FROM tenants t
WHERE t.status = 'active';

CREATE UNIQUE INDEX ON tenant_kpi_summary (tenant_id);

-- ============================================================================
-- REGULAR VIEWS FOR REAL-TIME DATA
-- ============================================================================

-- Real-time inventory alerts view
CREATE VIEW low_inventory_alerts AS
SELECT 
    il.tenant_id,
    p.sku,
    p.title,
    il.platform,
    il.location,
    il.quantity_available,
    il.reorder_point,
    il.quantity_available - il.reorder_point as shortage_amount,
    CASE 
        WHEN il.quantity_available <= 0 THEN 'out_of_stock'
        WHEN il.quantity_available <= il.reorder_point * 0.5 THEN 'critical'
        WHEN il.quantity_available <= il.reorder_point THEN 'low'
        ELSE 'normal'
    END as alert_level,
    il.last_updated_at
FROM inventory_levels il
JOIN products p ON il.product_id = p.product_id
WHERE il.quantity_available <= il.reorder_point
ORDER BY il.tenant_id, alert_level, il.quantity_available;

-- Product opportunity insights view
CREATE VIEW top_product_opportunities AS
SELECT 
    po.tenant_id,
    po.keyword,
    po.category,
    po.opportunity_score,
    po.market_potential,
    po.competition_level,
    po.priority,
    po.recommended_action,
    po.optimal_launch_timing,
    RANK() OVER (PARTITION BY po.tenant_id ORDER BY po.opportunity_score DESC) as opportunity_rank
FROM product_opportunities po
WHERE po.opportunity_score > 70
  AND po.expires_at > NOW()
ORDER BY po.tenant_id, po.opportunity_score DESC;

-- ============================================================================
-- PERFORMANCE INDEXES FOR AUDIT AND VIEWS
-- ============================================================================

-- Audit indexes
CREATE INDEX idx_audit_tenant_timestamp ON audit_logs(tenant_id, timestamp DESC);
CREATE INDEX idx_audit_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_user_action ON audit_logs(tenant_id, user_id, action);

-- Full-text search indexes
CREATE INDEX idx_products_search ON products USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE audit_logs IS 'Comprehensive audit trail for compliance and security monitoring';
COMMENT ON FUNCTION calculate_roi IS 'Calculate return on investment percentage with division by zero handling';
COMMENT ON FUNCTION calculate_customer_ltv IS 'Calculate customer lifetime value using frequency and AOV analysis';
COMMENT ON FUNCTION create_monthly_partition IS 'Create monthly partitions for sales_transactions table';
COMMENT ON FUNCTION maintain_sales_partitions IS 'Automatically maintain future partitions for sales data';

COMMENT ON MATERIALIZED VIEW daily_sales_summary IS 'Pre-aggregated daily sales metrics for dashboard performance';
COMMENT ON MATERIALIZED VIEW monthly_product_performance IS 'Monthly product performance metrics for reporting';
COMMENT ON MATERIALIZED VIEW tenant_kpi_summary IS 'Key performance indicators per tenant for executive dashboards';

COMMENT ON VIEW low_inventory_alerts IS 'Real-time view of products requiring inventory attention';
COMMENT ON VIEW top_product_opportunities IS 'Ranked product opportunities based on market analysis';