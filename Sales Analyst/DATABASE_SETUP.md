# 🚀 Database Setup Guide

## Quick Start

### Prerequisites
- PostgreSQL 14+ with extensions support
- Database user with CREATE, ALTER privileges
- At least 2GB RAM for development environment

### 1. Create Database
```bash
# Create database
createdb sales_analytics_dev

# Or via SQL
psql -c "CREATE DATABASE sales_analytics_dev;"
```

### 2. Apply Schema
```bash
# Apply the complete schema
psql -d sales_analytics_dev -f DATABASE_SCHEMA.sql
```

### 3. Verify Installation
```sql
-- Check table creation
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;

-- Verify RLS is enabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' 
AND rowsecurity = true;
```

---

## 🔑 Multi-Tenant Usage

### Setting Tenant Context
```sql
-- Set current tenant for session (required for RLS)
SET app.current_tenant_id = '123e4567-e89b-12d3-a456-426614174000';
SET app.current_user_id = '123e4567-e89b-12d3-a456-426614174001';
```

### Creating a New Tenant
```sql
-- Insert new tenant
INSERT INTO tenants (subdomain, company_name, plan, status)
VALUES ('acme-corp', 'Acme Corporation', 'professional', 'active')
RETURNING tenant_id;

-- Create first admin user
INSERT INTO users (tenant_id, email, password_hash, first_name, last_name, role, status)
VALUES (
    '123e4567-e89b-12d3-a456-426614174000',
    'admin@acme-corp.com',
    '$2b$12$hash...',
    'John',
    'Doe',
    'tenant_admin',
    'active'
);
```

---

## 📦 Sample Data Insertion

### Adding Products
```sql
-- Add a product
INSERT INTO products (tenant_id, sku, title, category, brand, base_cost, base_price)
VALUES (
    current_setting('app.current_tenant_id')::UUID,
    'LAPTOP-001',
    'Professional Laptop 15"',
    'Electronics',
    'TechBrand',
    800.00,
    1200.00
);

-- Add platform mappings
INSERT INTO product_platform_mappings (tenant_id, product_id, platform, platform_product_id, platform_sku)
VALUES (
    current_setting('app.current_tenant_id')::UUID,
    (SELECT product_id FROM products WHERE sku = 'LAPTOP-001' LIMIT 1),
    'amazon',
    'B08N5WRWNW',
    'LAPTOP-001-AMZ'
);
```

### Adding Sales Data
```sql
-- Insert sales transaction
INSERT INTO sales_transactions (
    tenant_id, product_id, platform, platform_order_id,
    customer_id, quantity, unit_price, total_price,
    transaction_date
)
VALUES (
    current_setting('app.current_tenant_id')::UUID,
    (SELECT product_id FROM products WHERE sku = 'LAPTOP-001' LIMIT 1),
    'amazon',
    'AMZ-123456789',
    'customer_001',
    1,
    1150.00,
    1150.00,
    NOW() - INTERVAL '1 day'
);
```

### Adding Marketing Data
```sql
-- Insert marketing campaign
INSERT INTO marketing_campaigns (
    tenant_id, platform, platform_campaign_id, campaign_name,
    start_date, daily_budget, status
)
VALUES (
    current_setting('app.current_tenant_id')::UUID,
    'google_ads',
    'GADS-12345',
    'Laptop Holiday Campaign',
    CURRENT_DATE,
    50.00,
    'active'
);

-- Insert performance data
INSERT INTO marketing_performance (
    tenant_id, campaign_id, date, impressions, clicks, conversions, cost, revenue
)
VALUES (
    current_setting('app.current_tenant_id')::UUID,
    (SELECT campaign_id FROM marketing_campaigns WHERE platform_campaign_id = 'GADS-12345' LIMIT 1),
    CURRENT_DATE,
    1000,
    25,
    2,
    45.00,
    2300.00
);
```

---

## 📊 Common Queries

### Dashboard Metrics
```sql
-- Get tenant dashboard summary
SELECT 
    t.company_name,
    COUNT(DISTINCT p.product_id) as total_products,
    COUNT(DISTINCT u.user_id) as total_users,
    COALESCE(SUM(st.total_price), 0) as revenue_30d,
    COUNT(DISTINCT pa.alert_id) as unresolved_alerts
FROM tenants t
LEFT JOIN products p ON p.tenant_id = t.tenant_id AND p.is_active = TRUE
LEFT JOIN users u ON u.tenant_id = t.tenant_id AND u.status = 'active'
LEFT JOIN sales_transactions st ON st.tenant_id = t.tenant_id 
    AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
LEFT JOIN performance_alerts pa ON pa.tenant_id = t.tenant_id 
    AND pa.resolved_at IS NULL
WHERE t.tenant_id = current_setting('app.current_tenant_id')::UUID
GROUP BY t.tenant_id, t.company_name;
```

### ROI Analysis
```sql
-- Calculate ROI by platform (last 30 days)
SELECT 
    platform,
    COUNT(*) as transaction_count,
    SUM(total_price) as total_revenue,
    SUM(platform_fees + payment_processing_fees) as total_fees,
    calculate_roi(
        SUM(total_price), 
        SUM(platform_fees + payment_processing_fees)
    ) as roi_percentage
FROM sales_transactions
WHERE tenant_id = current_setting('app.current_tenant_id')::UUID
AND transaction_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY platform;
```

### Product Performance
```sql
-- Top performing products
SELECT 
    p.sku,
    p.title,
    COUNT(st.transaction_id) as sales_count,
    SUM(st.quantity) as units_sold,
    SUM(st.total_price) as total_revenue,
    AVG(st.total_price / st.quantity) as avg_selling_price
FROM products p
LEFT JOIN sales_transactions st ON st.product_id = p.product_id
    AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
WHERE p.tenant_id = current_setting('app.current_tenant_id')::UUID
AND p.is_active = TRUE
GROUP BY p.product_id, p.sku, p.title
ORDER BY total_revenue DESC NULLS LAST
LIMIT 10;
```

### Inventory Alerts
```sql
-- Products with low inventory
SELECT 
    p.sku,
    p.title,
    il.platform,
    il.quantity_available,
    il.reorder_point,
    (il.reorder_point - il.quantity_available) as shortage
FROM products p
JOIN inventory_levels il ON il.product_id = p.product_id
WHERE p.tenant_id = current_setting('app.current_tenant_id')::UUID
AND il.quantity_available <= il.reorder_point
AND p.is_active = TRUE
ORDER BY shortage DESC;
```

---

## 🔍 Performance Monitoring

### Table Sizes
```sql
-- Monitor table growth
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size,
    pg_total_relation_size(schemaname||'.'||tablename) as size_bytes
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY size_bytes DESC;
```

### Query Performance
```sql
-- Slow queries (requires pg_stat_statements)
SELECT 
    query,
    calls,
    total_time,
    mean_time,
    rows
FROM pg_stat_statements 
WHERE query LIKE '%sales_transactions%'
ORDER BY total_time DESC
LIMIT 10;
```

### Index Usage
```sql
-- Check index utilization
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY idx_scan DESC;
```

---

## 🛠️ Maintenance Tasks

### Daily Maintenance
```sql
-- Update table statistics
ANALYZE;

-- Refresh materialized views
REFRESH MATERIALIZED VIEW daily_sales_summary;

-- Clean up old audit logs (keep 90 days)
DELETE FROM audit_logs 
WHERE timestamp < NOW() - INTERVAL '90 days';
```

### Weekly Maintenance
```sql
-- Vacuum tables to reclaim space
VACUUM ANALYZE sales_transactions;
VACUUM ANALYZE google_trends_data;
VACUUM ANALYZE marketing_performance;

-- Check for unused indexes
SELECT * FROM pg_stat_user_indexes 
WHERE idx_scan = 0;
```

### Backup and Recovery
```bash
# Backup specific tenant data
pg_dump -t tenants -t users -t products -t sales_transactions \
        --where="tenant_id='123e4567-e89b-12d3-a456-426614174000'" \
        sales_analytics_dev > tenant_backup.sql

# Full database backup
pg_dump sales_analytics_dev > full_backup.sql

# Restore
psql sales_analytics_dev < full_backup.sql
```

---

## 🔧 Troubleshooting

### RLS Issues
```sql
-- Check if RLS is properly enabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public';

-- Verify current tenant setting
SELECT current_setting('app.current_tenant_id', true);

-- Bypass RLS for debugging (as superuser)
SET row_security = off;
SELECT * FROM products LIMIT 5;
SET row_security = on;
```

### Performance Issues
```sql
-- Check for missing indexes
SELECT * FROM pg_stat_user_tables 
WHERE seq_scan > 1000 AND seq_tup_read / seq_scan > 100;

-- Check for table bloat
SELECT 
    tablename,
    n_tup_ins,
    n_tup_upd,
    n_tup_del,
    n_dead_tup
FROM pg_stat_user_tables
WHERE n_dead_tup > 1000;
```

### Connection Issues
```sql
-- Check active connections
SELECT count(*) FROM pg_stat_activity;

-- Check connections by database
SELECT datname, count(*) 
FROM pg_stat_activity 
GROUP BY datname;
```

---

## 📈 Scaling Considerations

### Read Replicas
```sql
-- Create read-only user for analytics
CREATE USER analytics_reader WITH PASSWORD 'secure_password';
GRANT CONNECT ON DATABASE sales_analytics_dev TO analytics_reader;
GRANT USAGE ON SCHEMA public TO analytics_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_reader;
```

### Partitioning Management
```sql
-- Create new monthly partition
CREATE TABLE sales_transactions_y2024m12 PARTITION OF sales_transactions
    FOR VALUES FROM ('2024-12-01') TO ('2025-01-01');

-- Drop old partitions (after archival)
DROP TABLE sales_transactions_y2023m01;
```

### Connection Pooling
```bash
# Example pgbouncer configuration
[databases]
sales_analytics_dev = host=localhost port=5432 dbname=sales_analytics_dev

[pgbouncer]
pool_mode = transaction
max_client_conn = 1000
default_pool_size = 25
```

This setup guide provides everything needed to get the database running and handling multi-tenant data effectively!