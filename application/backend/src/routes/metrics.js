const express = require('express');
const router = express.Router();
const client = require('prom-client');
const { pool } = require('../config/db');

// Create a custom Prometheus Registry
const register = new client.Registry();

// Add default recommended metrics (CPU, Memory, Event Loop, GC)
client.collectDefaultMetrics({
  app: 'cloudops-backend',
  prefix: 'cloudops_',
  timeout: 5000,
  register
});

// Custom Prometheus Metrics for RED Method (Rate, Errors, Duration)
const httpRequestCounter = new client.Counter({
  name: 'cloudops_http_requests_total',
  help: 'Total number of HTTP requests received',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register]
});

const httpRequestDuration = new client.Histogram({
  name: 'cloudops_http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status_code'],
  buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
  registers: [register]
});

const dbPoolGauge = new client.Gauge({
  name: 'cloudops_db_pool_connections',
  help: 'PostgreSQL connection pool status',
  labelNames: ['state'],
  registers: [register]
});

// Middleware to record metrics for all incoming requests
const metricsMiddleware = (req, res, next) => {
  const startTime = process.hrtime();

  res.on('finish', () => {
    const elapsed = process.hrtime(startTime);
    const durationInSeconds = elapsed[0] + elapsed[1] / 1e9;
    const route = req.route ? req.baseUrl + req.route.path : req.path;

    // Filter out /metrics itself to avoid recursion
    if (req.path !== '/metrics') {
      httpRequestCounter.inc({
        method: req.method,
        route,
        status_code: res.statusCode
      });

      httpRequestDuration.observe(
        {
          method: req.method,
          route,
          status_code: res.statusCode
        },
        durationInSeconds
      );
    }
  });

  next();
};

// Prometheus Scrape Endpoint: /metrics
router.get('/metrics', async (req, res) => {
  try {
    // Update DB pool stats before serving metrics
    dbPoolGauge.set({ state: 'total' }, pool.totalCount || 0);
    dbPoolGauge.set({ state: 'idle' }, pool.idleCount || 0);
    dbPoolGauge.set({ state: 'waiting' }, pool.waitingCount || 0);

    res.set('Content-Type', register.contentType);
    res.end(await register.metrics());
  } catch (err) {
    res.status(500).end(err);
  }
});

module.exports = {
  metricsRouter: router,
  metricsMiddleware,
  register
};
