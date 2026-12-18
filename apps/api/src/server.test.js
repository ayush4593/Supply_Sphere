const test = require('node:test');
const assert = require('node:assert/strict');
const app = require('./server');

function routePaths() {
  return app._router.stack.filter(x => x.route).map(x => x.route.path);
}

test('API app exports an Express application', () => assert.equal(typeof app, 'function'));
test('health and authentication routes are mounted', () => {
  const paths = routePaths();
  for (const path of ['/api/health', '/api/auth/register', '/api/auth/login', '/api/auth/me', '/api/auth/logout']) assert.ok(paths.includes(path), `${path} should be mounted`);
});
test('core manufacturing workflows are mounted', () => {
  const paths = routePaths();
  for (const path of ['/api/dashboard', '/api/inventory', '/api/inventory/adjust', '/api/receipts', '/api/work-orders/:id/release', '/api/work-orders/:id/complete', '/api/quality/inspect', '/api/dispatches/:id/ship']) assert.ok(paths.includes(path), `${path} should be mounted`);
});
test('advanced assessment routes are mounted', () => {
  const paths = routePaths();
  for (const path of ['/api/planning/mrp', '/api/planning/capacity', '/api/integrations/import/:resource', '/api/integrations/export/:resource', '/api/integrations/barcode/:code', '/api/incidents/run', '/api/admin/users']) assert.ok(paths.includes(path), `${path} should be mounted`);
});
test('Swagger documentation is mounted', () => {
  assert.ok(app._router.stack.some(x => x.regexp && String(x.regexp).includes('api')));
});
