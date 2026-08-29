const request = require('supertest');
const { app, server } = require('../src/server');
const { pool } = require('../src/config/db');

describe('CloudOps Backend API - Health and Core Endpoints', () => {
  afterAll(async () => {
    // Clean up server and database connections after tests
    if (server && server.close) {
      await new Promise((resolve) => server.close(resolve));
    }
    await pool.end();
  });

  describe('GET /health (Liveness Probe)', () => {
    it('should return 200 OK with healthy status and system uptime', async () => {
      const res = await request(app).get('/health');
      expect(res.statusCode).toEqual(200);
      expect(res.body).toHaveProperty('status', 'healthy');
      expect(res.body).toHaveProperty('uptimeSeconds');
      expect(res.body).toHaveProperty('memoryUsage');
    });
  });

  describe('GET /version', () => {
    it('should return service metadata and version', async () => {
      const res = await request(app).get('/version');
      expect(res.statusCode).toEqual(200);
      expect(res.body).toHaveProperty('service', 'cloudops-backend');
      expect(res.body).toHaveProperty('version');
    });
  });

  describe('GET /metrics (Prometheus Endpoint)', () => {
    it('should export prometheus formatted metrics with 200 OK', async () => {
      const res = await request(app).get('/metrics');
      expect(res.statusCode).toEqual(200);
      expect(res.text).toContain('cloudops_http_requests_total');
      expect(res.text).toContain('cloudops_http_request_duration_seconds');
    });
  });

  describe('GET /non-existent-route', () => {
    it('should return structured 404 JSON for unknown routes', async () => {
      const res = await request(app).get('/non-existent-route');
      expect(res.statusCode).toEqual(404);
      expect(res.body).toHaveProperty('status', 'fail');
      expect(res.body).toHaveProperty('message');
    });
  });
});
