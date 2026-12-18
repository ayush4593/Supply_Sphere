const { Pool } = require('pg');
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 12, idleTimeoutMillis: 30000, connectionTimeoutMillis: 5000, ssl: process.env.PGSSL === 'true' ? { rejectUnauthorized: true } : false });
pool.on('error', err => console.error('Unexpected PostgreSQL pool error:', err.message));
module.exports = { pool, query: (text, params) => pool.query(text, params) };
