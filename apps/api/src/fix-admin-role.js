require('dotenv').config();
const { pool } = require('./db');

(async () => {
  try {
    const result = await pool.query(
      `UPDATE users
       SET role = 'admin', is_active = true
       WHERE lower(email) = lower($1)
       RETURNING email, role, is_active`,
      ['admin@supplysphere.local']
    );
    if (!result.rowCount) {
      console.error('Demo admin account was not found. Run the setup seed first.');
      process.exitCode = 1;
      return;
    }
    console.table(result.rows);
    console.log('Admin role repaired. Sign out and sign in again to refresh the JWT role.');
  } catch (error) {
    console.error('Could not repair admin role:', error.message);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
})();
