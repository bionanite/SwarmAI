-- ============================================================================
-- Sales Analytics Platform - Initial Database Schema
-- Migration V1: Complete Multi-Tenant Schema with RLS
-- Task 1.2.2: Schema Implementation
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

-- Continue with rest of schema...
-- (This file will be broken into multiple migration files for better management)