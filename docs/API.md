# SupplySphere API reference

Base URL: `http://localhost:4000/api`. Interactive Express API docs: `http://localhost:4000/api/docs`. Protected endpoints require `Authorization: Bearer <access-token>`. JSON error responses include a request ID.

## Authentication

| Method | Path | Purpose |
|---|---|---|
| POST | `/auth/register` | Create a non-admin account |
| POST | `/auth/login` | Verify credentials and issue JWT |
| GET | `/auth/me` | Current user |
| POST | `/auth/logout` | Revoke current access token |
| GET | `/health` | API/database health |

## Operational endpoints

| Method | Path | Purpose |
|---|---|---|
| GET/POST/PATCH/DELETE | `/suppliers` | Supplier records |
| GET/POST/PATCH/DELETE | `/purchase_orders` | Purchase orders |
| POST | `/purchase_orders/:id/lines` | Add PO line (item, quantity, unit_price) |
| POST | `/receipts` | Post idempotent goods receipt with lines |
| GET/POST/PATCH/DELETE | `/items` | Item master |
| GET/POST/PATCH/DELETE | `/warehouses` | Warehouse master |
| GET | `/inventory` | Current stock by warehouse |
| GET | `/inventory/ledger` | Stock movement ledger |
| POST | `/inventory/adjust` | Transactional stock adjustment |
| GET/POST/PATCH/DELETE | `/bom` | BOM component rows |
| GET/POST/PATCH/DELETE | `/work_orders` | Work order master |
| POST | `/work-orders/:id/release` | Validate BOM and reserve components atomically |
| POST | `/work-orders/:id/complete` | Consume reserved material and receive finished output |
| GET/POST/PATCH/DELETE | `/production_batches` | Batch master |
| POST | `/quality/inspect` | Pass/fail/hold inspection |
| GET | `/quality` | Inspection history |
| GET/POST/PATCH/DELETE | `/dispatches` | Dispatch master |
| POST | `/dispatches/:id/ship` | Ship quality-approved batch and decrement finished stock |
| GET | `/reports/low-stock` | Reorder report |
| GET | `/dashboard` | KPI summary and recent audit events |
| GET | `/audit` | Audit history (admin/finance) |
| GET | `/analytics/:report` | Proxy to FastAPI analytics |

## Example goods receipt

```json
{
  "receipt_number": "GR-2026-0001",
  "purchase_order_id": 1,
  "warehouse_id": 1,
  "idempotency_key": "gr-2026-0001-once",
  "lines": [{"item_id": 1, "quantity": 25}]
}
```

A receipt must match an eligible purchase order line and cannot exceed the outstanding ordered quantity. Repeating the same idempotency key does not add stock twice.

## Example inventory adjustment

```json
{"item_id":1,"warehouse_id":1,"quantity":5,"movement_type":"adjustment_out","notes":"Cycle count correction"}
```

The API prevents adjustments that would reduce stock below reserved quantity.


## Advanced planning, governance and integrations

| Method | Path | Purpose |
|---|---|---|
| POST | `/planning/mrp` | Calculate BOM component requirements and shortages |
| GET | `/planning/capacity` | Recorded machine downtime summary |
| POST | `/machines/events` | Record machine running/downtime/maintenance events |
| GET/PUT | `/governance/approval-policies` | Read or configure role approval thresholds (admin write) |
| POST | `/purchase_orders/:id/submit` | Submit draft PO |
| POST | `/purchase_orders/:id/approve` | Finance approval with configured amount and second-approver policy |
| POST | `/admin/users` | Admin-only role provisioning |
| GET | `/supplier/portal/orders` | Supplier-owned purchase orders only |
| GET | `/integrations/barcode/:code` | Barcode lookup |
| POST | `/integrations/barcodes` | Register item barcode |
| POST | `/integrations/import/items` | Validated item batch import |
| POST | `/integrations/import/suppliers` | Validated supplier batch import |
| GET | `/integrations/export/:resource` | CSV export of items, suppliers or warehouses |
| POST | `/integrations/supplier-sandbox` | Authenticated local supplier sandbox event |
| POST | `/integrations/webhooks/supplier` | HMAC-verified external supplier webhook endpoint |
| POST | `/incidents/run` | Read-only incident diagnostic |
| GET | `/incidents/history` | Diagnostic run history |

For external webhook verification, calculate HMAC-SHA256 over the exact raw JSON request bytes using `WEBHOOK_SECRET` and send `X-SupplySphere-Signature: sha256=<hex>`. The browser-facing sandbox route is authenticated and does not expose the webhook secret.
| POST | `/units/convert` | Convert quantities using configured unit factors | 
| GET | `/batches/:id/genealogy` | Read batch-to-component consumption traceability |
| POST | `/planning/forecast` | Four-week moving-average forecast baseline via FastAPI |
| POST | `/planning/capacity-calc` | Stateless planned-vs-available machine capacity calculation |
