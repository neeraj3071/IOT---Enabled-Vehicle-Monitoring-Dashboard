/**
 * Logger Utility
 * Configures Winston for application logging
 */

const winston = require('winston');
const path = require('path');

// Define log format
const logFormat = winston.format.combine(
  winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss' }),
  winston.format.errors({ stack: true }),
  winston.format.splat(),
  winston.format.json()
);

// Configure logger
const logger = winston.createLogger({
  level: process.env.NODE_ENV === 'production' ? 'info' : 'debug',
  format: logFormat,
  defaultMeta: { service: 'vehicle-monitoring-backend' },
  transports: [
    // Console transport for all logs with better formatting
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.colorize(),
        winston.format.printf(
          info => {
            const { timestamp, level, message, ...rest } = info;
            const meta = Object.keys(rest).length ? JSON.stringify(rest) : '';
            return `${timestamp} ${level}: ${message} ${meta}`;
          }
        )
      )
    })
  ],
  // Handle uncaught exceptions
  exceptionHandlers: [
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.colorize(),
        winston.format.printf(
          info => `${info.timestamp} EXCEPTION: ${info.message}\n${info.stack}`
        )
      )
    })
  ],
  // Exit on uncaught exceptions after logging
  exitOnError: false
});

// Create a stream object for Morgan integration
logger.stream = {
  write: (message) => {
    logger.info(message.trim());
  }
};

module.exports = logger;