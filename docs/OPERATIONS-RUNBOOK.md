# Operations runbook

## Health checks

- API: `GET http://localhost:4000/api/health`
- Planning: `GET http://localhost:8000/health`
- Web: `http://localhost:5173`

## Common recovery

- API cannot connect: verify PostgreSQL service is running and `.env` contains a valid `DATABASE_URL`.
- Port conflict: close the process using 4000, 5173 or 8000 before relaunching.
- Dependency install failed: confirm internet access, then run `npm install --prefix apps/api`, `npm install --prefix apps/web`, and Python `pip install -r requirements.txt` from `services/planning`.
- Schema mismatch: run `npm run migrate --prefix apps/api` from the project root.
- Demo data missing: run `npm run seed --prefix apps/api`.

## Incident drill guidance

Use Incident Lab to run read-only checks. Capture the scenario, finding count, related request IDs, database evidence and corrective action. Never run destructive stock or order changes as part of a diagnostic drill. Add a regression test for every confirmed defect.

## Backup reminder

For local PostgreSQL, use `pg_dump -Fc -d supplysphere -f supplysphere.dump`. Restore into a separate test database first using `pg_restore`; never test restore over the only working database.
