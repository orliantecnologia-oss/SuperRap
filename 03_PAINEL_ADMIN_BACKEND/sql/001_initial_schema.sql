-- ============================================================================
-- SuperRap Smart Market v3.0 — PostgreSQL Multi-Tenant Schema (Idempotent DDL)
-- Arquitetura: Monolito Modular Multi-Tenant com RLS, Ledger, IA & LGPD
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. TENANTS (Redes Supermercadistas White-Label + Configuracao de IA)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug VARCHAR(64) UNIQUE NOT NULL,
    brand_name VARCHAR(120) NOT NULL,
    tagline VARCHAR(200) NOT NULL DEFAULT 'Seu supermercado entende o que você precisa.',
    logo_url TEXT,
    primary_color CHAR(7) NOT NULL DEFAULT '#19A957',
    deep_color CHAR(7) NOT NULL DEFAULT '#126B3A',
    soft_color CHAR(7) NOT NULL DEFAULT '#EAF7EE',
    -- Motor de Inteligencia & OpenRouter Config (gerenciado no Painel Admin)
    ai_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    openrouter_model VARCHAR(120) NOT NULL DEFAULT 'google/gemini-3.8-flash',
    openrouter_image_model VARCHAR(120) NOT NULL DEFAULT 'google/gemini-nano-banana-2.1',
    ai_temperature NUMERIC(3, 2) NOT NULL DEFAULT 0.25,
    ai_max_tokens INTEGER NOT NULL DEFAULT 800,
    ai_system_guardrails TEXT NOT NULL DEFAULT 'Nunca inventar precos, estoque ou promocoes; nunca adicionar itens sem confirmacao; sinalizar estimativas.',
    replenishment_min_purchases INTEGER NOT NULL DEFAULT 3,
    replenishment_confidence_threshold NUMERIC(3, 2) NOT NULL DEFAULT 0.65,
    weekly_notification_cap INTEGER NOT NULL DEFAULT 3,
    control_group_ratio NUMERIC(3, 2) NOT NULL DEFAULT 0.10,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 2. STORES (Lojas da Rede, Capacidade Operacional e SLA)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS stores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    code VARCHAR(32) NOT NULL,
    name VARCHAR(120) NOT NULL,
    address_line VARCHAR(240) NOT NULL,
    city VARCHAR(80) NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    facade_image_url TEXT,
    supports_pickup BOOLEAN NOT NULL DEFAULT TRUE,
    supports_delivery BOOLEAN NOT NULL DEFAULT TRUE,
    supports_online_payment BOOLEAN NOT NULL DEFAULT TRUE,
    supports_pay_on_pickup BOOLEAN NOT NULL DEFAULT TRUE,
    sla_prep_minutes INTEGER NOT NULL DEFAULT 45,
    active_rupture_rate NUMERIC(5, 4) NOT NULL DEFAULT 0.0200,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, code)
);

CREATE INDEX IF NOT EXISTS idx_stores_tenant_active ON stores (tenant_id, is_active);

-- ----------------------------------------------------------------------------
-- 3. USERS (Consumidores) & STAFF (Operadores / RBAC)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    full_name VARCHAR(140) NOT NULL,
    phone_e164 VARCHAR(20),
    email VARCHAR(160),
    cpf_hmac VARCHAR(128), -- Hash HMAC-SHA256 para unificacao PDV sem expor CPF puro
    password_hash TEXT,
    preferred_store_id UUID REFERENCES stores(id) ON DELETE SET NULL,
    is_control_group BOOLEAN NOT NULL DEFAULT FALSE, -- 10% holdout sem personalizacao
    dietary_restrictions TEXT[] NOT NULL DEFAULT '{}',
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_tenant_email ON users (tenant_id, email) WHERE email IS NOT NULL AND deleted_at IS NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_tenant_phone ON users (tenant_id, phone_e164) WHERE phone_e164 IS NOT NULL AND deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS staff_users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    store_id UUID REFERENCES stores(id) ON DELETE SET NULL,
    full_name VARCHAR(140) NOT NULL,
    email VARCHAR(160) NOT NULL,
    role VARCHAR(32) NOT NULL CHECK (role IN ('owner', 'admin', 'store_manager', 'marketing', 'finance', 'picker')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, email)
);

-- ----------------------------------------------------------------------------
-- 4. LGPD CONSENTS & NOTIFICATION PREFERENCES (Consentimentos Separados)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS lgpd_consents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    personalization_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    promotional_comms_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    location_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    pdv_history_linking_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    replenishment_alerts BOOLEAN NOT NULL DEFAULT TRUE,
    order_updates BOOLEAN NOT NULL DEFAULT TRUE,
    scheduled_reminders BOOLEAN NOT NULL DEFAULT TRUE,
    store_news BOOLEAN NOT NULL DEFAULT FALSE,
    max_weekly_notifications INTEGER NOT NULL DEFAULT 2,
    policy_version VARCHAR(16) NOT NULL DEFAULT '3.0',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, user_id)
);

-- ----------------------------------------------------------------------------
-- 5. CATALOG, EQUIVALENCE GROUPS & STORE INVENTORY
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    slug VARCHAR(64) NOT NULL,
    name VARCHAR(80) NOT NULL,
    image_url TEXT,
    sort_order INTEGER NOT NULL DEFAULT 0,
    UNIQUE (tenant_id, slug)
);

CREATE TABLE IF NOT EXISTS equivalence_groups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    label VARCHAR(140) NOT NULL,
    unit_measure VARCHAR(16) NOT NULL, -- 'kg', 'L', 'g', 'ml', 'un'
    unit_quantity NUMERIC(10, 3) NOT NULL
);

CREATE TABLE IF NOT EXISTS products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    category_id UUID NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    equivalence_group_id UUID REFERENCES equivalence_groups(id) ON DELETE SET NULL,
    ean_barcode VARCHAR(32),
    sku VARCHAR(48) NOT NULL,
    name VARCHAR(160) NOT NULL,
    brand VARCHAR(80) NOT NULL,
    size_label VARCHAR(40) NOT NULL,
    unit_measure VARCHAR(16) NOT NULL,
    unit_quantity NUMERIC(10, 3) NOT NULL,
    image_url TEXT,
    is_high_regularity BOOLEAN NOT NULL DEFAULT FALSE,
    is_restricted_category BOOLEAN NOT NULL DEFAULT FALSE,
    sales_rank INTEGER NOT NULL DEFAULT 999,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, sku)
);

CREATE TABLE IF NOT EXISTS store_inventory (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    store_id UUID NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    price NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    promo_price NUMERIC(12, 2) CHECK (promo_price IS NULL OR promo_price >= 0),
    promo_starts_at TIMESTAMPTZ,
    promo_ends_at TIMESTAMPTZ,
    stock_qty NUMERIC(10, 3) NOT NULL DEFAULT 0,
    safety_min_qty NUMERIC(10, 3) NOT NULL DEFAULT 3,
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    last_synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (store_id, product_id)
);

CREATE INDEX IF NOT EXISTS idx_inv_store_avail ON store_inventory (tenant_id, store_id, is_available);

-- ----------------------------------------------------------------------------
-- 6. UNIFIED PURCHASE HISTORY (PDV + APP) & REPLENISHMENT ENGINE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS purchase_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    store_id UUID NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    channel VARCHAR(16) NOT NULL CHECK (channel IN ('app', 'pdv')),
    quantity NUMERIC(10, 3) NOT NULL,
    unit_price NUMERIC(12, 2) NOT NULL,
    purchased_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_purchase_events_user_prod ON purchase_events (tenant_id, user_id, product_id, purchased_at DESC);

CREATE TABLE IF NOT EXISTS replenishment_predictions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    purchase_count INTEGER NOT NULL,
    median_interval_days NUMERIC(6, 2) NOT NULL,
    mad_dispersion_days NUMERIC(6, 2) NOT NULL,
    confidence_score NUMERIC(4, 3) NOT NULL,
    next_expected_at TIMESTAMPTZ NOT NULL,
    reason_text VARCHAR(240) NOT NULL,
    user_feedback_status VARCHAR(24) NOT NULL DEFAULT 'active' CHECK (user_feedback_status IN ('active', 'still_have', 'postponed', 'muted')),
    postponed_until TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, user_id, product_id)
);

-- ----------------------------------------------------------------------------
-- 7. LISTS, SCHEDULED ROUTINES (SEM COBRANCA AUTOMATICA) & ORDERS FSM
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS shopping_lists (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(100) NOT NULL,
    share_token VARCHAR(64) UNIQUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS shopping_list_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    list_id UUID NOT NULL REFERENCES shopping_lists(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL DEFAULT 1,
    is_checked BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS scheduled_routines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    store_id UUID NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
    title VARCHAR(100) NOT NULL DEFAULT 'Cesta Programada',
    frequency VARCHAR(24) NOT NULL CHECK (frequency IN ('weekly', 'biweekly', 'monthly', 'custom')),
    custom_days INTEGER,
    preferred_weekday INTEGER CHECK (preferred_weekday BETWEEN 1 AND 7),
    next_reminder_at TIMESTAMPTZ NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'cancelled')),
    auto_charge_allowed BOOLEAN NOT NULL DEFAULT FALSE CHECK (auto_charge_allowed = FALSE), -- Regra inegociavel MVP
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    order_number VARCHAR(24) NOT NULL,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    store_id UUID NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
    fulfillment_type VARCHAR(16) NOT NULL CHECK (fulfillment_type IN ('pickup', 'delivery')),
    delivery_address TEXT,
    scheduled_window VARCHAR(80) NOT NULL,
    substitution_policy VARCHAR(32) NOT NULL CHECK (substitution_policy IN ('authorize_substitute', 'ask_case_by_case', 'remove_unavailable')),
    payment_method VARCHAR(24) NOT NULL CHECK (payment_method IN ('pix', 'card', 'pay_on_pickup')),
    status VARCHAR(40) NOT NULL CHECK (status IN (
        'received', 'payment_pending', 'payment_approved', 'picking',
        'awaiting_substitution_approval', 'ready_for_pickup', 'out_for_delivery',
        'delivered', 'cancelled'
    )),
    subtotal NUMERIC(12, 2) NOT NULL,
    discount_total NUMERIC(12, 2) NOT NULL DEFAULT 0,
    total_amount NUMERIC(12, 2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (tenant_id, order_number)
);

CREATE TABLE IF NOT EXISTS order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    quantity NUMERIC(10, 3) NOT NULL,
    unit_price NUMERIC(12, 2) NOT NULL,
    picking_status VARCHAR(24) NOT NULL DEFAULT 'pending' CHECK (picking_status IN ('pending', 'picked', 'unavailable', 'substituted', 'removed'))
);

CREATE TABLE IF NOT EXISTS order_substitutions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    original_item_id UUID NOT NULL REFERENCES order_items(id) ON DELETE CASCADE,
    suggested_product_id UUID REFERENCES products(id) ON DELETE SET NULL,
    selected_product_id UUID REFERENCES products(id) ON DELETE SET NULL,
    price_delta NUMERIC(12, 2) NOT NULL DEFAULT 0,
    customer_decision VARCHAR(24) NOT NULL DEFAULT 'pending' CHECK (customer_decision IN ('pending', 'accepted_suggested', 'chose_other', 'removed')),
    expires_at TIMESTAMPTZ NOT NULL,
    decided_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 8. AUDIT LOGS & RECOMMENDATION ATTRIBUTION TELEMETRY
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS recommendations_telemetry (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    recommendation_type VARCHAR(32) NOT NULL,
    reason_text VARCHAR(240) NOT NULL,
    is_control_group BOOLEAN NOT NULL DEFAULT FALSE,
    event_type VARCHAR(24) NOT NULL CHECK (event_type IN ('impression', 'click', 'add_to_cart', 'purchase', 'dismiss')),
    attributed_revenue NUMERIC(12, 2) DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    actor_type VARCHAR(16) NOT NULL CHECK (actor_type IN ('customer', 'staff', 'system', 'ai_assistant')),
    actor_id UUID,
    action VARCHAR(80) NOT NULL,
    entity_type VARCHAR(48) NOT NULL,
    entity_id UUID,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 9. ROW LEVEL SECURITY (Isolamento Estrito por Tenant)
-- ----------------------------------------------------------------------------
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE store_inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Exemplo de policy usando app.current_tenant_id por sessao
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'tenant_isolation_orders') THEN
        CREATE POLICY tenant_isolation_orders ON orders
            USING (tenant_id::text = current_setting('app.current_tenant_id', true));
    END IF;
END $$;
