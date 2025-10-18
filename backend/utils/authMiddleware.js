/**
 * Authentication Middleware for API
 * Provides API key validation for protected endpoints
 */

const logger = require('./logger');

// Get API key from environment variable
const API_KEY = process.env.API_KEY || 'default-dev-api-key';

/**
 * Middleware to validate API key
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 * @param {Function} next - Express next function
 */
const apiKeyAuth = (req, res, next) => {
  // Skip auth for health check and OPTIONS requests
  if (req.path === '/health' || req.method === 'OPTIONS') {
    return next();
  }
  
  const apiKey = req.headers['x-api-key'] || req.query.apiKey;
  
  if (!apiKey) {
    logger.warn(`Authentication failed: No API key provided - ${req.method} ${req.originalUrl}`);
    return res.status(401).json({
      success: false,
      message: 'API key is required'
    });
  }

  if (apiKey !== API_KEY) {
    logger.warn(`Authentication failed: Invalid API key - ${req.method} ${req.originalUrl}`);
    return res.status(403).json({
      success: false,
      message: 'Invalid API key'
    });
  }
  
  // API key is valid
  next();
};

module.exports = apiKeyAuth;