# Project 15 — Assessment coverage and evidence

This matrix separates working local features from items that need external infrastructure or repository/hosting permissions. Do not claim external integrations are live when they are not.

| # | Assessment | Local implementation | Remaining evidence / boundary |
|---|---|---|---|
| 01 | Manufacturing frontend | Responsive React dashboard; suppliers, purchasing, receipts, inventory, warehouses, items/BOM, work orders, batches, quality, dispatch, analytics, supplier portal, planning, integrations, governance and incident screens | Frontend is React + Vite, not Next.js App Router. Browser accessibility and cross-device review still required. |
| 02 | Manufacturing backend APIs | Express REST APIs for auth, master data, receipts, stock, BOM, work orders, quality, dispatch, planning, integrations and diagnostics | API tests are included; full DB-backed end-to-end coverage must be run against a configured PostgreSQL instance. |
| 03 | Supply chain database | PostgreSQL schema with FKs, checks, unique keys, stock ledger, approvals, machine events, integration events, barcode and incident tables | Production migration review and load testing remain necessary. |
| 04 | Industrial authorization | JWT, bcrypt, role middleware, public least-privilege signup, admin user provisioning, supplier-owned order view, approval policies and audit events | Plant/department-level scope and complete approval delegation matrix are not implemented. |
| 05 | Python MRP and planning | FastAPI BOM MRP, shortage/reorder output, moving-average forecast baseline, capacity calculation and assumptions | Forecast is an explainable baseline, not a trained forecasting model. Real production capacity calendars need plant data. |
| 06 | FastAPI operations analytics | Supplier performance, inventory movement aging proxy, batch yield, PO fulfillment, work-order queue and machine event downtime | Aging is not expiry/lot aging; downtime quality depends on recorded machine events. |
| 07 | Production workflow engine | BOM-based stock reservation with row locks, work-order completion/consumption, finished-goods receipt, quality gate and dispatch gate | Advanced scrap, rework, alternate routing and partial operation execution need extension. |
| 08 | Supply chain integrations | Signed/idempotent supplier webhook sandbox, barcode registry/lookup, validated item/supplier CSV import and CSV export | No external supplier credentials, shipping carrier account, physical scanner or EDI partner endpoint was provided; integrations remain sandbox/local. |
| 09 | Docker manufacturing stack | Intentionally omitted at user request; native Windows setup launches UI, API, FastAPI and PostgreSQL | This assessment cannot be marked Docker-complete because Docker was explicitly prohibited. |
| 10 | Git domain governance | `.gitignore`, CI workflow, architecture notes and release/branch guidance | Branch protection, required reviewers, CODEOWNERS enforcement and release tags must be enabled in the target GitHub repository by its owner. |
| 11 | Manufacturing CI/CD | GitHub Actions API checks, frontend build and Python tests | Cloud staging/production deployment and approval gates require repository secrets and a selected hosting account. |
| 12 | Inventory and production testing | Transaction boundaries, row locks, unique idempotency, constraints, and MRP unit tests | Dedicated multi-process concurrency/load tests and DB-backed failure-injection suite still need execution and captured evidence. |
| 13 | API documentation | OpenAPI JSON + Swagger UI, FastAPI docs and Postman collection | Keep contracts synchronized as new routes are added; Postman collection is a starter collection. |
| 14 | Manufacturing deployment | Native setup script, generated local secrets, health endpoints and runbook | No live cloud URL, DNS, HTTPS, remote backup/restore or monitoring evidence can be produced without target infrastructure and credentials. |
| 15 | Manufacturing incident simulation | Read-only incident diagnostics and persisted incident history for six required scenarios | Evaluator-led fault injection, root-cause presentation and recorded regression evidence remain to be captured. |

## Local acceptance walkthrough

1. Create account, log in, refresh the page, then log out. Confirm revoked token cannot be reused.
2. Create a supplier and purchase order; add a line, submit it and approve with a finance-role account.
3. Post a goods receipt with a unique idempotency key twice; confirm stock increments only once.
4. Create a BOM-backed work order and release it; verify reservations prevent over-allocation.
5. Complete the work order; verify component consumption and finished-goods ledger movements.
6. Create a batch, inspect pass/fail/hold, and verify only a passed batch can be dispatched.
7. Run MRP and review shortages; run analytics and incident diagnostics.
8. Import/export CSV, test barcode lookup and submit a signed supplier sandbox event.
9. Run API, frontend and Python test suites and retain the terminal output as evidence.

Additional data-integrity support: unit conversion factors are seeded for kg/g, l/ml and m/cm. Work-order material consumption writes source inventory-ledger references into batch genealogy when a batch has been created for that work order before completion. The API exposes the resulting trace through `GET /api/batches/:id/genealogy`.
