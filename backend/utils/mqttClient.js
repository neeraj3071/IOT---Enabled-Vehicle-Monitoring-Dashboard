/**
 * MQTT Client
 * Connects to MQTT broker and subscribes to telemetry topic
 */

const mqtt = require('mqtt');
const Telemetry = require('../models/Telemetry');
const logger = require('./logger');

// Constants for alert thresholds
const FUEL_ALERT_THRESHOLD = parseFloat(process.env.FUEL_ALERT_THRESHOLD || '20');
const TEMPERATURE_ALERT_THRESHOLD = parseFloat(process.env.TEMPERATURE_ALERT_THRESHOLD || '100');

class MqttClient {
  constructor() {
    this.client = null;
    this.broker = process.env.MQTT_BROKER || 'localhost';
    this.port = parseInt(process.env.MQTT_PORT || '1883');
    this.clientId = process.env.MQTT_CLIENT_ID || 'backend_service';
    this.username = process.env.MQTT_USERNAME || '';
    this.password = process.env.MQTT_PASSWORD || '';
    this.topic = process.env.MQTT_TOPIC || 'vehicle/telemetry';
  }

  connect() {
    try {
      const connectUrl = `mqtt://${this.broker}:${this.port}`;
      
      logger.info(`Connecting to MQTT broker at ${connectUrl}...`);
      
      // Connect to MQTT broker
      this.client = mqtt.connect(connectUrl, {
        clientId: this.clientId,
        clean: true,
        connectTimeout: 5000,
        username: this.username || undefined,
        password: this.password || undefined,
        reconnectPeriod: 5000,
      });

      // Set up event handlers
      this.client.on('connect', this.onConnect.bind(this));
      this.client.on('error', this.onError.bind(this));
      this.client.on('message', this.onMessage.bind(this));
      
      return true;
    } catch (error) {
      logger.error(`Failed to connect to MQTT broker: ${error.message}`);
      return false;
    }
  }

  onConnect() {
    logger.info(`Connected to MQTT broker at ${this.broker}:${this.port}`);
    
    // Subscribe to telemetry topic
    this.client.subscribe(this.topic, (err) => {
      if (err) {
        logger.error(`Failed to subscribe to topic ${this.topic}: ${err.message}`);
      } else {
        logger.info(`Subscribed to topic: ${this.topic}`);
      }
    });
  }

  onError(error) {
    logger.error(`MQTT client error: ${error.message}`);
  }

  async onMessage(topic, message) {
    try {
      // Ignore messages from other topics
      if (topic !== this.topic) return;

      logger.debug(`Received message on topic ${topic}`);
      
      // Parse the message
      const telemetryData = JSON.parse(message.toString());
      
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
    } catch (error) {
      logger.error(`Error processing MQTT message: ${error.message}`);
    }
  }

  disconnect() {
    if (this.client) {
      this.client.end();
      logger.info('Disconnected from MQTT broker');
    }
  }
}

module.exports = new MqttClient();