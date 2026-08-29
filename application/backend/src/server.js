require('dotenv').config();
const express = require('express');
const cors = require('cors');
const { logger, requestLogger } = require('./middleware/logger');
const { errorHandler, notFoundHandler } = require('./middleware/errorHandler');
const { metricsRouter, metricsMiddleware } = require('./routes/metrics');
const healthRoutes = require('./routes/health');
const userRoutes = require('./routes/users');
const { pool } = require('./config/db');

const app = express();
const PORT = parseInt(process.env.PORT || '5000', 10);
const HOST = process.env.HOST || '0.0.0.0';

// Global Middlewares
app.use(cors());
app.use(express.json());
app.use(requestLogger);
app.use(metricsMiddleware);

// Routes Registration
app.use('/', healthRoutes);
app.use('/', metricsRouter);
app.use('/api/users', userRoutes);

// Centralized Error Handling
app.use(notFoundHandler);
app.use(errorHandler);

// Start HTTP Server (Only start if not running in test mode)
let server = null;
if (process.env.NODE_ENV !== 'test') {
  server = app.listen(PORT, HOST, () => {
    logger.info(`CloudOps Backend Microservice running at http://${HOST}:${PORT}`, {
      port: PORT,
      environment: process.env.NODE_ENV || 'development',
      pid: process.pid
    });
  });
}

// =========================================================================
// Graceful Shutdown Logic (Crucial for Kubernetes Rolling Updates & Zero Downtime)
// =========================================================================
const handleGracefulShutdown = (signal) => {
  logger.info(`Received ${signal}. Initiating graceful shutdown sequence...`);

  // Stop accepting new incoming requests
  server.close(async () => {
    logger.info('HTTP server closed. No longer accepting new connections.');

    try {
      // Drain and close database connection pool
      await pool.end();
      logger.info('PostgreSQL connection pool drained and terminated cleanly.');
      process.exit(0);
    } catch (err) {
      logger.error('Error occurred while draining database pool during shutdown', { error: err.message });
      process.exit(1);
    }
  });

  // Force close process if connections do not close within timeout
  const SHUTDOWN_TIMEOUT_MS = parseInt(process.env.SHUTDOWN_TIMEOUT_MS || '10000', 10);
  setTimeout(() => {
    logger.error(`Graceful shutdown timed out after ${SHUTDOWN_TIMEOUT_MS}ms. Forcing exit.`);
    process.exit(1);
  }, SHUTDOWN_TIMEOUT_MS).unref();
};

process.on('SIGTERM', () => handleGracefulShutdown('SIGTERM'));
process.on('SIGINT', () => handleGracefulShutdown('SIGINT'));

module.exports = { app, server };
