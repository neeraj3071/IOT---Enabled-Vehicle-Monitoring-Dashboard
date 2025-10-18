/**
 * Telemetry Model
 * Mongoose schema for vehicle telemetry data
 */

const mongoose = require('mongoose');

// Define a schema for GPS coordinates
const gpsLocationSchema = new mongoose.Schema({
  latitude: {
    type: Number,
    required: true,
    min: -90,
    max: 90
  },
  longitude: {
    type: Number,
    required: true,
    min: -180,
    max: 180
  }
}, { _id: false });

// Define the main telemetry schema
const telemetrySchema = new mongoose.Schema({
  vehicle_id: {
    type: String,
    required: true,
    index: true
  },
  timestamp: {
    type: Date,
    default: Date.now,
    index: true
  },
  speed: {
    type: Number,
    required: true,
    min: 0,
    max: 300  // Assume max speed is 300 km/h for most vehicles
  },
  fuel_level: {
    type: Number,
    required: true,
    min: 0,
    max: 100  // Percentage
  },
  engine_temperature: {
    type: Number,
    required: true
  },
  gps_location: {
    type: gpsLocationSchema,
    required: true
  },
  alerts: [{
    type: {
      type: String,
      enum: ['LOW_FUEL', 'ENGINE_OVERHEATING', 'OTHER'],
      required: true
    },
    message: {
      type: String,
      required: true
    },
    timestamp: {
      type: Date,
      default: Date.now
    }
  }]
});

// Create indexes for query optimization
telemetrySchema.index({ vehicle_id: 1, timestamp: -1 });
telemetrySchema.index({ 'alerts.type': 1 });

// Add a method to check for alerts based on thresholds
telemetrySchema.methods.checkAlerts = function(thresholds) {
  const alerts = [];
  
  // Check fuel level
  if (this.fuel_level < thresholds.fuelThreshold) {
    alerts.push({
      type: 'LOW_FUEL',
      message: `Low fuel alert: ${this.fuel_level}% remaining`,
      timestamp: new Date()
    });
  }
  
  // Check engine temperature
  if (this.engine_temperature > thresholds.temperatureThreshold) {
    alerts.push({
      type: 'ENGINE_OVERHEATING',
      message: `Engine overheating alert: ${this.engine_temperature}°C`,
      timestamp: new Date()
    });
  }
  
  // Add alerts to the document
  if (alerts.length > 0) {
    this.alerts = alerts;
  }
  
  return alerts;
};

const Telemetry = mongoose.model('Telemetry', telemetrySchema);

module.exports = Telemetry;