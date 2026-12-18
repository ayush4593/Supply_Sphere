# Security notes

- Public signup always provisions `procurement_officer`; a caller cannot self-select admin, finance, warehouse or supplier permissions.
- Privileged accounts are created by an authenticated admin using `POST /api/admin/users`.
- Passwords use bcrypt cost 12. JWTs expire and logout stores a SHA-256 token hash until expiry.
- API input is validated with Zod; requests are rate-limited and responses carry request IDs.
- Stock-changing operations use PostgreSQL transactions and row locks. Goods receipt idempotency keys prevent duplicate stock postings.
- Supplier portal reads only purchase orders whose supplier email matches the authenticated supplier account.
- Supplier sandbox webhooks require `X-SupplySphere-Signature: sha256=<hex>` where the signature is HMAC-SHA256 of the exact JSON body using the locally generated `WEBHOOK_SECRET`.
- Keep `.env` private. The generated local demo secret is not a production secrets-management solution.
- Before internet exposure, use HTTPS, secure cookies or a hardened token storage design, refresh-token rotation, CSRF/XSS review, audit retention, backups, restore drills and a penetration/security review.
