const { logger } = require('./logger');

// Centralized error handling middleware
const errorHandler = (err, req, res, next) => {
  const statusCode = err.statusCode || 500;
  const requestId = req.requestId || 'N/A';

  logger.error('Unhandled Application Exception', {
    requestId,
    error: err.message,
    stack: process.env.NODE_ENV === 'production' ? undefined : err.stack,
    path: req.originalUrl,
    method: req.method
  });

  res.status(statusCode).json({
    status: 'error',
    statusCode,
    requestId,
    message: statusCode === 500 && process.env.NODE_ENV === 'production' 
      ? 'Internal Server Error' 
      : err.message,
    timestamp: new Date().toISOString()
  });
};

// 404 Not Found handler
const notFoundHandler = (req, res) => {
  res.status(404).json({
    status: 'fail',
    statusCode: 404,
    message: `Resource not found: ${req.method} ${req.originalUrl}`,
    timestamp: new Date().toISOString()
  });
};

module.exports = { errorHandler, notFoundHandler };
