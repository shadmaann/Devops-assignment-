const { Pool } = require('pg');
const { logger } = require('../middleware/logger');

const dbConfig = {
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT || '5432', 10),
  database: process.env.DB_NAME || 'cloudops_db',
  user: process.env.DB_USER || 'cloudops_user',
  password: process.env.DB_PASSWORD || 'cloudops_secure_pass_123',
  max: parseInt(process.env.DB_POOL_MAX || '20', 10), // Maximum pool size
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
  ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false
};

const pool = new Pool(dbConfig);

pool.on('connect', () => {
  logger.debug('New client connected to PostgreSQL pool');
});

pool.on('error', (err) => {
  logger.error('Unexpected error on idle PostgreSQL client', { error: err.message, stack: err.stack });
});

// Database health check method for Kubernetes Readiness Probes
const checkDatabaseHealth = async () => {
  try {
    const start = Date.now();
    const res = await pool.query('SELECT 1 AS healthy, NOW() as current_time;');
    const latency = Date.now() - start;
    return {
      status: 'UP',
      latencyMs: latency,
      timestamp: res.rows[0].current_time
    };
  } catch (error) {
    logger.error('Database health check failed', { error: error.message });
    return {
      status: 'DOWN',
      error: error.message
    };
  }
};

// Generic query helper
const query = (text, params) => pool.query(text, params);

module.exports = {
  pool,
  query,
  checkDatabaseHealth
};
