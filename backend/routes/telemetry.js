/**
 * Telemetry Routes
 * API endpoints for vehicle telemetry data
 */

const express = require('express');
const router = express.Router();
const Telemetry = require('../models/Telemetry');
const logger = require('../utils/logger');

// Constants for alert thresholds
const FUEL_ALERT_THRESHOLD = parseFloat(process.env.FUEL_ALERT_THRESHOLD || '20');
const TEMPERATURE_ALERT_THRESHOLD = parseFloat(process.env.TEMPERATURE_ALERT_THRESHOLD || '100');

/**
 * POST /api/telemetry
 * Receive and store new telemetry data
 */
router.post('/', async (req, res) => {
  try {
    const telemetryData = req.body;
    
    // Create a new telemetry document
    const telemetry = new Telemetry({
      vehicle_id: telemetryData.vehicle_id,
      timestamp: telemetryData.timestamp ? new Date(telemetryData.timestamp) : new Date(),
      speed: telemetryData.speed,
      fuel_level: telemetryData.fuel_level,
      engine_temperature: telemetryData.engine_temperature,
      gps_location: telemetryData.gps_location
    });
    
    // Check for alerts based on thresholds
    telemetry.checkAlerts({
      fuelThreshold: FUEL_ALERT_THRESHOLD,
      temperatureThreshold: TEMPERATURE_ALERT_THRESHOLD
    });
    
    // Save to database
    await telemetry.save();
    
    // Log any alerts that were generated
    if (telemetry.alerts && telemetry.alerts.length > 0) {
      telemetry.alerts.forEach(alert => {
        logger.warn(`Alert for vehicle ${telemetry.vehicle_id}: ${alert.message}`);
      });
    }
    
    return res.status(201).json({
      success: true,
      data: telemetry,
      message: 'Telemetry data stored successfully'
    });
  } catch (error) {
    logger.error(`Error storing telemetry: ${error.message}`);
    return res.status(500).json({
      success: false,
      message: 'Failed to store telemetry data',
      error: error.message
    });
  }
});

/**
 * GET /api/telemetry/latest
 * Get latest telemetry for all vehicles or a specific vehicle
 */
router.get('/latest', async (req, res) => {
  try {
    const { vehicle_id } = req.query;
    let query = {};
    
    if (vehicle_id) {
      query = { vehicle_id };
    }
    
    // Find the latest record for each vehicle
    const latestTelemetry = await Telemetry.aggregate([
      { $match: query },
      { 
        $sort: { 
          vehicle_id: 1, 
          timestamp: -1 
        } 
      },
      {
        $group: {
          _id: "$vehicle_id",
          doc: { $first: "$$ROOT" }
        }
      },
      { $replaceRoot: { newRoot: "$doc" } }
    ]);
    
    return res.status(200).json({
      success: true,
      count: latestTelemetry.length,
      data: latestTelemetry
    });
  } catch (error) {
    logger.error(`Error fetching latest telemetry: ${error.message}`);
    return res.status(500).json({
      success: false,
      message: 'Failed to fetch latest telemetry',
      error: error.message
    });
  }
});

/**
 * GET /api/telemetry/history
 * Get historical telemetry data
 */
router.get('/history', async (req, res) => {
  try {
    const { vehicle_id, limit = 100, offset = 0 } = req.query;
    
    let query = {};
    if (vehicle_id) {
      query = { vehicle_id };
    }
    
    // Find historical data with pagination
    const telemetryHistory = await Telemetry
      .find(query)
      .sort({ timestamp: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));
    
    // Get total count for pagination
    const totalCount = await Telemetry.countDocuments(query);
    
    return res.status(200).json({
      success: true,
      count: telemetryHistory.length,
      total: totalCount,
      data: telemetryHistory
    });
  } catch (error) {
    logger.error(`Error fetching telemetry history: ${error.message}`);
    return res.status(500).json({
      success: false,
      message: 'Failed to fetch telemetry history',
      error: error.message
    });
  }
});

/**
 * GET /api/telemetry/alerts
 * Get active alerts
 */
router.get('/alerts', async (req, res) => {
  try {
    const { vehicle_id, type, limit = 50, offset = 0 } = req.query;
    
    // Build query
    let query = { 'alerts.0': { $exists: true } }; // Has at least one alert
    
    if (vehicle_id) {
      query.vehicle_id = vehicle_id;
    }
    
    if (type) {
      query['alerts.type'] = type;
    }
    
    // Find telemetry records with alerts
    const alertData = await Telemetry
      .find(query)
      .sort({ timestamp: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));
    
    // Get total count
    const totalCount = await Telemetry.countDocuments(query);
    
    return res.status(200).json({
      success: true,
      count: alertData.length,
      total: totalCount,
      data: alertData
    });
  } catch (error) {
    logger.error(`Error fetching alerts: ${error.message}`);
    return res.status(500).json({
      success: false,
      message: 'Failed to fetch alerts',
      error: error.message
    });
  }
});

module.exports = router;