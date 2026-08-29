const winston = require('winston');

// Structured JSON logger configuration for production log aggregation (Fluent Bit / ELK)
const logger = winston.createLogger({
  level: process.env.LOG_LEVEL || 'info',
  format: winston.format.combine(
    winston.format.timestamp({ format: 'YYYY-MM-DDTHH:mm:ss.SSSZ' }),
    winston.format.errors({ stack: true }),
    winston.format.json()
  ),
  defaultMeta: {
    service: 'cloudops-backend',
    environment: process.env.NODE_ENV || 'development'
  },
  transports: [
    new winston.transports.Console()
  ]
});

// Middleware for request tracing and structured HTTP logging
const requestLogger = (req, res, next) => {
  const startTime = Date.now();
  const requestId = req.headers['x-request-id'] || require('uuid').v4();
  
  // Attach requestId to request and response headers for distributed tracing
  req.requestId = requestId;
  res.setHeader('X-Request-ID', requestId);

  res.on('finish', () => {
    const duration = Date.now() - startTime;
    const logData = {
      timestamp: new Date().toISOString(),
      requestId,
      method: req.method,
      url: req.originalUrl,
      status: res.statusCode,
      durationMs: duration,
      ip: req.ip || req.connection.remoteAddress,
      userAgent: req.get('user-agent') || 'unknown'
    };

    if (res.statusCode >= 500) {
      logger.error('HTTP Server Error Response', logData);
    } else if (res.statusCode >= 400) {
      logger.warn('HTTP Client Error Response', logData);
    } else {
      logger.info('HTTP Request Handled', logData);
    }
  });

  next();
};

module.exports = { logger, requestLogger };
