CREATE TABLE IF NOT EXISTS users (
 id BIGSERIAL PRIMARY KEY, name VARCHAR(120) NOT NULL, email VARCHAR(180) UNIQUE NOT NULL,
 password_hash TEXT NOT NULL, role VARCHAR(40) NOT NULL DEFAULT 'procurement_officer',
 is_active BOOLEAN NOT NULL DEFAULT TRUE, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS suppliers (id BIGSERIAL PRIMARY KEY, code VARCHAR(40) UNIQUE NOT NULL, name VARCHAR(180) NOT NULL, contact_name VARCHAR(120), email VARCHAR(180), phone VARCHAR(50), status VARCHAR(30) NOT NULL DEFAULT 'active', rating NUMERIC(3,2) DEFAULT 0, lead_time_days INTEGER DEFAULT 7, created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS warehouses (id BIGSERIAL PRIMARY KEY, code VARCHAR(40) UNIQUE NOT NULL, name VARCHAR(140) NOT NULL, location VARCHAR(180), capacity INTEGER DEFAULT 0, created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS items (id BIGSERIAL PRIMARY KEY, sku VARCHAR(60) UNIQUE NOT NULL, name VARCHAR(180) NOT NULL, category VARCHAR(60) NOT NULL DEFAULT 'raw_material', unit VARCHAR(20) NOT NULL DEFAULT 'pcs', reorder_level NUMERIC(14,3) NOT NULL DEFAULT 0, created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS stock (id BIGSERIAL PRIMARY KEY, item_id BIGINT REFERENCES items(id), warehouse_id BIGINT REFERENCES warehouses(id), quantity NUMERIC(14,3) NOT NULL DEFAULT 0, reserved NUMERIC(14,3) NOT NULL DEFAULT 0, UNIQUE(item_id,warehouse_id), CHECK(quantity>=0), CHECK(reserved>=0 AND reserved<=quantity));
CREATE TABLE IF NOT EXISTS inventory_ledger (id BIGSERIAL PRIMARY KEY, item_id BIGINT REFERENCES items(id), warehouse_id BIGINT REFERENCES warehouses(id), movement_type VARCHAR(40) NOT NULL, quantity NUMERIC(14,3) NOT NULL, reference_type VARCHAR(50), reference_id BIGINT, notes TEXT, created_by BIGINT REFERENCES users(id), created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS purchase_orders (id BIGSERIAL PRIMARY KEY, po_number VARCHAR(50) UNIQUE NOT NULL, supplier_id BIGINT REFERENCES suppliers(id), status VARCHAR(30) NOT NULL DEFAULT 'draft', expected_date DATE, total_amount NUMERIC(14,2) DEFAULT 0, created_by BIGINT REFERENCES users(id), created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS purchase_order_lines (id BIGSERIAL PRIMARY KEY, purchase_order_id BIGINT REFERENCES purchase_orders(id) ON DELETE CASCADE, item_id BIGINT REFERENCES items(id), quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), unit_price NUMERIC(14,2) NOT NULL DEFAULT 0, received_quantity NUMERIC(14,3) NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS goods_receipts (id BIGSERIAL PRIMARY KEY, receipt_number VARCHAR(50) UNIQUE NOT NULL, purchase_order_id BIGINT REFERENCES purchase_orders(id), warehouse_id BIGINT REFERENCES warehouses(id), status VARCHAR(30) NOT NULL DEFAULT 'posted', idempotency_key VARCHAR(120) UNIQUE, received_by BIGINT REFERENCES users(id), created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS goods_receipt_lines (id BIGSERIAL PRIMARY KEY, receipt_id BIGINT REFERENCES goods_receipts(id) ON DELETE CASCADE, item_id BIGINT REFERENCES items(id), quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0));
CREATE TABLE IF NOT EXISTS bom (id BIGSERIAL PRIMARY KEY, product_item_id BIGINT REFERENCES items(id), component_item_id BIGINT REFERENCES items(id), quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), version INTEGER NOT NULL DEFAULT 1, UNIQUE(product_item_id,component_item_id,version));
CREATE TABLE IF NOT EXISTS work_orders (id BIGSERIAL PRIMARY KEY, wo_number VARCHAR(50) UNIQUE NOT NULL, product_item_id BIGINT REFERENCES items(id), warehouse_id BIGINT REFERENCES warehouses(id), planned_quantity NUMERIC(14,3) NOT NULL CHECK(planned_quantity>0), produced_quantity NUMERIC(14,3) NOT NULL DEFAULT 0, status VARCHAR(30) NOT NULL DEFAULT 'draft', due_date DATE, created_by BIGINT REFERENCES users(id), created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS material_reservations (id BIGSERIAL PRIMARY KEY, work_order_id BIGINT REFERENCES work_orders(id), item_id BIGINT REFERENCES items(id), warehouse_id BIGINT REFERENCES warehouses(id), quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), status VARCHAR(30) NOT NULL DEFAULT 'reserved', created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS production_batches (id BIGSERIAL PRIMARY KEY, batch_number VARCHAR(60) UNIQUE NOT NULL, work_order_id BIGINT REFERENCES work_orders(id), quantity NUMERIC(14,3) NOT NULL, status VARCHAR(30) NOT NULL DEFAULT 'pending_quality', created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS quality_inspections (id BIGSERIAL PRIMARY KEY, batch_id BIGINT REFERENCES production_batches(id), inspector_id BIGINT REFERENCES users(id), result VARCHAR(20) NOT NULL CHECK(result IN ('pass','fail','hold')), notes TEXT, inspected_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS dispatches (id BIGSERIAL PRIMARY KEY, dispatch_number VARCHAR(50) UNIQUE NOT NULL, batch_id BIGINT REFERENCES production_batches(id), quantity NUMERIC(14,3) NOT NULL, destination VARCHAR(180) NOT NULL, status VARCHAR(30) NOT NULL DEFAULT 'ready', tracking_number VARCHAR(100), created_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE IF NOT EXISTS audit_logs (id BIGSERIAL PRIMARY KEY, user_id BIGINT REFERENCES users(id), action VARCHAR(100) NOT NULL, entity VARCHAR(80), entity_id BIGINT, details JSONB DEFAULT '{}'::jsonb, created_at TIMESTAMPTZ DEFAULT NOW());
CREATE INDEX IF NOT EXISTS idx_ledger_item_date ON inventory_ledger(item_id,created_at DESC);
CREATE INDEX IF NOT EXISTS idx_po_status ON purchase_orders(status);
CREATE INDEX IF NOT EXISTS idx_work_status ON work_orders(status);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs(created_at DESC);

CREATE TABLE IF NOT EXISTS revoked_tokens (token_hash CHAR(64) PRIMARY KEY, expires_at TIMESTAMPTZ NOT NULL, revoked_at TIMESTAMPTZ DEFAULT NOW());
CREATE INDEX IF NOT EXISTS idx_revoked_expiry ON revoked_tokens(expires_at);


-- Extended assessment tables: approvals, traceability, integrations and machine events.
CREATE TABLE IF NOT EXISTS approval_policies (
 id BIGSERIAL PRIMARY KEY, role VARCHAR(40) NOT NULL, max_amount NUMERIC(14,2) NOT NULL CHECK(max_amount>=0), requires_second_approval BOOLEAN NOT NULL DEFAULT FALSE, UNIQUE(role)
);
CREATE TABLE IF NOT EXISTS machine_events (
 id BIGSERIAL PRIMARY KEY, machine_code VARCHAR(60) NOT NULL, event_type VARCHAR(30) NOT NULL CHECK(event_type IN ('running','downtime_start','downtime_end','maintenance')),
 started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), ended_at TIMESTAMPTZ, notes TEXT, created_by BIGINT REFERENCES users(id), CHECK(ended_at IS NULL OR ended_at>=started_at)
);
CREATE TABLE IF NOT EXISTS integration_events (
 id BIGSERIAL PRIMARY KEY, provider VARCHAR(80) NOT NULL, event_type VARCHAR(80) NOT NULL, idempotency_key VARCHAR(140) UNIQUE NOT NULL,
 status VARCHAR(30) NOT NULL DEFAULT 'accepted', payload JSONB NOT NULL DEFAULT '{}'::jsonb, response JSONB NOT NULL DEFAULT '{}'::jsonb, created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS item_barcodes (
 id BIGSERIAL PRIMARY KEY, item_id BIGINT NOT NULL REFERENCES items(id) ON DELETE CASCADE, barcode VARCHAR(120) UNIQUE NOT NULL, created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS batch_genealogy (
 id BIGSERIAL PRIMARY KEY, batch_id BIGINT NOT NULL REFERENCES production_batches(id) ON DELETE CASCADE,
 component_item_id BIGINT NOT NULL REFERENCES items(id), quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), source_ledger_id BIGINT REFERENCES inventory_ledger(id), created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS incident_runs (
 id BIGSERIAL PRIMARY KEY, scenario VARCHAR(80) NOT NULL, severity VARCHAR(20) NOT NULL, findings JSONB NOT NULL DEFAULT '[]'::jsonb,
 resolution TEXT, run_by BIGINT REFERENCES users(id), created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_machine_events_started ON machine_events(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_integration_events_created ON integration_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_genealogy_batch ON batch_genealogy(batch_id);

CREATE TABLE IF NOT EXISTS purchase_order_approvals (
 id BIGSERIAL PRIMARY KEY, purchase_order_id BIGINT NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
 approver_id BIGINT NOT NULL REFERENCES users(id), approved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 UNIQUE(purchase_order_id,approver_id)
);

CREATE TABLE IF NOT EXISTS unit_conversions (
 id BIGSERIAL PRIMARY KEY, from_unit VARCHAR(20) NOT NULL, to_unit VARCHAR(20) NOT NULL, factor NUMERIC(20,10) NOT NULL CHECK(factor>0), UNIQUE(from_unit,to_unit)
);
