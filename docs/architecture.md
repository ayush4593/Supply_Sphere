# Architecture & data flow

```mermaid
flowchart LR
  Browser[React + Vite UI] -->|JWT REST| API[Node.js / Express]
  API --> DB[(PostgreSQL)]
  API -->|HTTP analytics| PY[FastAPI Planning & Analytics]
  PY --> DB
  API --> Auth[JWT + bcrypt + RBAC]
```

Express is the owner of transactional business workflows and authoritative operational records. FastAPI is a bounded planning/analytics service; it reads PostgreSQL data for reports and computes stateless MRP scenarios. PostgreSQL is the system of record.

## Transaction and concurrency choices

- Goods receipt uses a database transaction, locks the purchase order and relevant purchase lines, updates stock and writes ledger rows together. A unique idempotency key prevents duplicate posting.
- Work order release locks the work order and stock rows before checking available quantities and reserving each BOM component. This prevents competing orders from reserving the same available stock.
- Work order completion locks the order and reservations, consumes reserved material, posts ledger movements and adds finished goods in one transaction.
- Dispatch shipment locks the dispatch, batch and stock row and requires a passed quality result.
- Passwords are bcrypt-hashed. JWT sessions are revoked on logout using a SHA-256 token hash stored until token expiry.

## ER overview

Core relationships: suppliers → purchase_orders → purchase_order_lines → items; goods_receipts → goods_receipt_lines → inventory_ledger; items ↔ warehouses through stock; finished items → BOM component items; work_orders → material_reservations → stock; work_orders → production_batches → quality_inspections → dispatches. Audit logs reference the actor and affected entity.
