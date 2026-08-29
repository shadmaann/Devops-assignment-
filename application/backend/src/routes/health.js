const express = require('express');
const router = express.Router();
const { checkDatabaseHealth } = require('../config/db');

// Liveness Probe Endpoint: /health
// Indicates if the application process is running. Kubernetes restarts pod if this fails.
router.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptimeSeconds: Math.floor(process.uptime()),
    memoryUsage: process.memoryUsage(),
    environment: process.env.NODE_ENV || 'development'
  });
});

// Readiness Probe Endpoint: /ready
// Indicates if the pod can accept client traffic (e.g. DB connection is alive).
// Kubernetes removes pod from Service endpoints if this fails, avoiding 502/503 errors.
router.get('/ready', async (req, res) => {
  const dbHealth = await checkDatabaseHealth();
  
  const isReady = dbHealth.status === 'UP';
  const statusCode = isReady ? 200 : 503;

  res.status(statusCode).json({
    status: isReady ? 'ready' : 'not_ready',
    timestamp: new Date().toISOString(),
    checks: {
      api: { status: 'UP' },
      database: dbHealth
    }
  });
});

// System metadata / Version endpoint
router.get('/version', (req, res) => {
  res.status(200).json({
    service: 'cloudops-backend',
    version: process.env.APP_VERSION || '1.0.0',
    commitSha: process.env.GIT_COMMIT_SHA || 'local-dev',
    nodeVersion: process.version,
    platform: process.platform,
    arch: process.arch
  });
});

module.exports = router;
