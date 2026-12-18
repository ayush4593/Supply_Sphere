# SupplySphere — Manufacturing & Supply Chain Operations

SupplySphere is a local-first manufacturing operations platform for supplier management, purchasing, goods receipt, inventory, BOM, production, quality, dispatch, planning and operational diagnostics.

**No Docker or Docker Compose is included or required.** The Windows bootstrap script installs project dependencies, creates the local configuration, migrates/seeds PostgreSQL, starts all three services and opens the website. You do not need to edit project source or `.env` manually.

## Start on Windows

### Install prerequisites once

- Node.js 20 LTS or newer: https://nodejs.org/
- Python 3.10 or newer: https://www.python.org/downloads/ (enable Add Python to PATH)
- PostgreSQL 14 or newer for Windows, including Command Line Tools: https://www.postgresql.org/download/windows/

Keep the PostgreSQL `postgres` user password available. The bootstrap script asks for it once and creates `apps/api/.env` locally with a generated JWT and webhook secret.

### One-command launch

1. Extract `SupplySphere.zip`.
2. Open the extracted `SupplySphere` folder in File Explorer.
3. Type `powershell` in the address bar and press Enter.
4. Run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\RUN-SUPPLYSPHERE.ps1
```

The script installs npm and Python packages, starts PostgreSQL if its Windows service is stopped, creates the `supplysphere` database if needed, runs migrations and demo seed, launches API + UI + FastAPI in separate terminals and opens the site.

If PostgreSQL is not installed, install it first. If the script cannot connect, check the `postgres` password and that PostgreSQL listens on `localhost:5432`. No project source file needs manual editing.

## Repair the local demo administrator role

If the demo administrator existed before the latest seed, the original seed used `ON CONFLICT DO NOTHING`, which could leave an old non-admin role in place. The seed now updates the demo account role, and a focused repair command is available without resetting demo inventory quantities:

```powershell
npm run fix:admin --prefix apps/api
```

After it completes, sign out of the website and sign in again so the new JWT contains the updated `admin` role.

## Local URLs

- Website: http://localhost:5173
- Express API health: http://localhost:4000/api/health
- Express Swagger UI: http://localhost:4000/api/docs
- FastAPI OpenAPI docs: http://localhost:8000/docs

## Demo administrator

- Email: `admin@supplysphere.local`
- Password: `Supply@12345`

This is synthetic demo data. Change the demo password before exposing the system to any network. Public registration always creates a least-privileged Procurement Officer account; administrators provision privileged roles through `POST /api/admin/users`.

## Architecture

- Web: React + Vite, responsive dashboard, authenticated account flow and operations modules.
- Business API: Node.js + Express, JWT, bcrypt, RBAC, Zod validation, rate limiting, request IDs and PostgreSQL transactions.
- Planning service: Python + FastAPI + Pydantic, MRP, moving-average forecast baseline, capacity calculation and operational analytics.
- Database: PostgreSQL with constraints, foreign keys, indexes, stock ledger, idempotency keys and audit events.
- CI: GitHub Actions for API checks, frontend production build and Python tests.

The UI uses React + Vite rather than the brief's Next.js App Router. Express remains the business API and FastAPI owns planning/analytics. This is a documented stack deviation, not a claim of exact stack compliance.

## Functional modules

- Authentication: Create Account, Login, session validation, Logout with JWT revocation.
- Procurement: suppliers, purchase orders, purchase order lines, submit/approve workflow.
- Receiving: goods receipts with idempotency and stock ledger updates in a transaction.
- Warehouse: warehouses, item master, inventory, stock adjustments and low-stock report.
- Manufacturing: BOM versions, work orders, material reservation, consumption and finished-goods receipt.
- Traceability: production batches, quality inspection, hold/pass/fail status and dispatch gate.
- Dispatch: dispatch records and shipment workflow.
- Planning: BOM-driven MRP shortage calculation, reorder flags, moving-average demand forecast endpoint and capacity calculator.
- Analytics: supplier performance, inventory aging proxy, production yield, order fulfillment and machine-event downtime.
- Integrations: signed supplier webhook sandbox with idempotency, barcode lookup, validated CSV import/export.
- Governance: role-based API access, supplier-only order view, configurable approval policies and audit trail.
- Incident Lab: read-only diagnostics for stock mismatch, failed work order, incorrect BOM, supplier delay, duplicate receipt and production backlog.

## Tests and build

```powershell
npm test
npm run build --prefix apps/web
```

Python planning tests:

```powershell
cd services/planning
.\.venv\Scripts\python.exe -m pytest
```

The bootstrap installs Python dependencies and creates the virtual environment automatically. The three commands above are for later verification.

## Assessment 15 mapping and delivery boundaries

See [`docs/assessment-mapping.md`](docs/assessment-mapping.md) for a per-assessment implementation/evidence matrix. The project implements substantial local workflows, but some assessment outcomes depend on third-party accounts, GitHub repository settings, a cloud host, and real infrastructure. These are explicitly marked rather than falsely claimed as complete.

## Security and responsible use

- Never commit `apps/api/.env` or real secrets.
- Use synthetic data and sandbox integrations only.
- Use HTTPS, private database networking, managed secret storage, backups and restore tests before any public deployment.
- Supplier webhooks require an HMAC SHA-256 signature using the local `WEBHOOK_SECRET`.
- Public signup cannot self-assign privileged roles.
- This is an educational project, not a certified production ERP or compliance assessment.
