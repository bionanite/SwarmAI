-- ============================================================================
-- Sales Analytics Platform - Sales and Transactions Tables
-- Migration V2: Sales Transactions with Partitioning
-- Task 1.2.2: Schema Implementation (Part 2)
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
) PARTITION BY RANGE (transaction_date);

-- Create partitions for sales_transactions (current and future months)
CREATE TABLE sales_transactions_y2024m01 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE sales_transactions_y2024m02 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
CREATE TABLE sales_transactions_y2024m03 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-03-01') TO ('2024-04-01');
CREATE TABLE sales_transactions_y2024m04 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-04-01') TO ('2024-05-01');
CREATE TABLE sales_transactions_y2024m05 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-05-01') TO ('2024-06-01');
CREATE TABLE sales_transactions_y2024m06 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-06-01') TO ('2024-07-01');
CREATE TABLE sales_transactions_y2024m07 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-07-01') TO ('2024-08-01');
CREATE TABLE sales_transactions_y2024m08 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-08-01') TO ('2024-09-01');
CREATE TABLE sales_transactions_y2024m09 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-09-01') TO ('2024-10-01');
CREATE TABLE sales_transactions_y2024m10 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-10-01') TO ('2024-11-01');
CREATE TABLE sales_transactions_y2024m11 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-11-01') TO ('2024-12-01');
CREATE TABLE sales_transactions_y2024m12 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-12-01') TO ('2025-01-01');

-- Create 2025 partitions
CREATE TABLE sales_transactions_y2025m01 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
CREATE TABLE sales_transactions_y2025m02 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-02-01') TO ('2025-03-01');
CREATE TABLE sales_transactions_y2025m03 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-03-01') TO ('2025-04-01');
CREATE TABLE sales_transactions_y2025m04 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-04-01') TO ('2025-05-01');
CREATE TABLE sales_transactions_y2025m05 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-05-01') TO ('2025-06-01');
CREATE TABLE sales_transactions_y2025m06 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-06-01') TO ('2025-07-01');
CREATE TABLE sales_transactions_y2025m07 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-07-01') TO ('2025-08-01');
CREATE TABLE sales_transactions_y2025m08 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-08-01') TO ('2025-09-01');
CREATE TABLE sales_transactions_y2025m09 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-09-01') TO ('2025-10-01');
CREATE TABLE sales_transactions_y2025m10 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-10-01') TO ('2025-11-01');
CREATE TABLE sales_transactions_y2025m11 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-11-01') TO ('2025-12-01');
CREATE TABLE sales_transactions_y2025m12 PARTITION OF sales_transactions
    FOR VALUES FROM ('2025-12-01') TO ('2026-01-01');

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
-- PERFORMANCE INDEXES FOR SALES DATA
-- ============================================================================

-- Sales transaction indexes
CREATE INDEX idx_sales_tenant_date ON sales_transactions(tenant_id, transaction_date DESC);
CREATE INDEX idx_sales_tenant_product ON sales_transactions(tenant_id, product_id);
CREATE INDEX idx_sales_tenant_platform ON sales_transactions(tenant_id, platform);
CREATE INDEX idx_sales_platform_order ON sales_transactions(platform, platform_order_id);
CREATE INDEX idx_sales_customer ON sales_transactions(tenant_id, customer_id) WHERE customer_id IS NOT NULL;

-- Customer analytics indexes
CREATE INDEX idx_customer_analytics_tenant_platform ON customer_analytics(tenant_id, platform);
CREATE INDEX idx_customer_analytics_segment ON customer_analytics(tenant_id, customer_segment);
CREATE INDEX idx_customer_analytics_clv ON customer_analytics(tenant_id, customer_lifetime_value DESC);

-- ============================================================================
-- COMMENTS AND DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE sales_transactions IS 'All sales transactions across platforms with partitioning by month for performance';
COMMENT ON TABLE customer_analytics IS 'Aggregated customer metrics for segmentation and analysis';

COMMENT ON COLUMN sales_transactions.platform_order_id IS 'Platform-specific order identifier for reconciliation';
COMMENT ON COLUMN sales_transactions.transaction_date IS 'Date used for partitioning - ensure proper timezone handling';
COMMENT ON COLUMN customer_analytics.customer_segment IS 'Customer lifecycle segment for targeted marketing';