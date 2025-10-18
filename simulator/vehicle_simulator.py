#!/usr/bin/env python3
"""
Vehicle Data Simulator

This script simulates IoT sensor data from a vehicle and publishes it
via MQTT with a REST API fallback option.
"""

import json
import os
import random
import time
from datetime import datetime
from typing import Dict, Tuple, Any, Optional
import logging

import paho.mqtt.client as mqtt
import requests
from dotenv import load_dotenv

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Load environment variables
load_dotenv()

# Configuration
MQTT_BROKER = os.getenv("MQTT_BROKER", "localhost")
MQTT_PORT = int(os.getenv("MQTT_PORT", "1883"))
MQTT_TOPIC = os.getenv("MQTT_TOPIC", "vehicle/telemetry")
MQTT_CLIENT_ID = os.getenv("MQTT_CLIENT_ID", "vehicle_simulator")
MQTT_USERNAME = os.getenv("MQTT_USERNAME", "")
MQTT_PASSWORD = os.getenv("MQTT_PASSWORD", "")

REST_API_URL = os.getenv("REST_API_URL", "http://localhost:3000/api/telemetry")
API_KEY = os.getenv("API_KEY", "secure-api-key-for-production")

# Simulation parameters
VEHICLE_ID = os.getenv("VEHICLE_ID", "VEH-001")
TELEMETRY_INTERVAL = int(os.getenv("TELEMETRY_INTERVAL", "5"))  # seconds


class VehicleSimulator:
    """
    Simulates vehicle sensor data and publishes it via MQTT or REST API.
    """

    def __init__(self, vehicle_id: str):
        """
        Initialize the vehicle simulator.
        
        Args:
            vehicle_id: Unique identifier for the vehicle
        """
        self.vehicle_id = vehicle_id
        self.mqtt_client: Optional[mqtt.Client] = None
        self.is_mqtt_connected = False
        
        # Initial state
        self.speed = 0.0
        self.fuel_level = 100.0
        self.engine_temperature = 85.0
        self.gps_location = {
            "latitude": 37.7749,  # San Francisco as starting point
            "longitude": -122.4194
        }
        
        # Connect to MQTT broker if possible
        self.setup_mqtt()

    def setup_mqtt(self) -> None:
        """
        Set up the MQTT client and attempt to connect to the broker.
        """
        try:
            # Use MQTT v3.1.1 protocol version for better compatibility
            self.mqtt_client = mqtt.Client(client_id=MQTT_CLIENT_ID, clean_session=False, protocol=mqtt.MQTTv311)
            
            # Set up authentication if provided
            if MQTT_USERNAME and MQTT_PASSWORD:
                self.mqtt_client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
            
            # Set up callbacks
            self.mqtt_client.on_connect = self.on_connect
            self.mqtt_client.on_disconnect = self.on_disconnect
            
            # Configure connection parameters
            self.mqtt_client.reconnect_delay_set(min_delay=1, max_delay=30)  # Exponential backoff from 1 to 30 seconds
            self.mqtt_client.max_inflight_messages_set(20)  # Limit in-flight messages
            # Note: message_retry_set is removed as it's not available in this paho-mqtt version
            
            # Connect to the broker with keep-alive of 60 seconds
            logger.info(f"Connecting to MQTT broker at {MQTT_BROKER}:{MQTT_PORT}...")
            self.mqtt_client.connect_async(MQTT_BROKER, MQTT_PORT, keepalive=60)
            self.mqtt_client.loop_start()
        except Exception as e:
            logger.error(f"Failed to setup MQTT: {e}")
            self.mqtt_client = None

    def on_connect(self, client: mqtt.Client, userdata: Any, flags: Dict, rc: int) -> None:
        """
        Callback when the client connects to the MQTT broker.
        """
        if rc == 0:
            logger.info("Connected to MQTT broker successfully")
            self.is_mqtt_connected = True
        else:
            error_messages = {
                1: "Incorrect protocol version",
                2: "Invalid client identifier",
                3: "Server unavailable",
                4: "Bad username or password",
                5: "Not authorized"
            }
            error_msg = error_messages.get(rc, "Unknown error")
            logger.error(f"Failed to connect to MQTT broker: {error_msg} (code: {rc})")
            self.is_mqtt_connected = False

    def on_disconnect(self, client: mqtt.Client, userdata: Any, rc: int) -> None:
        """
        Callback when the client disconnects from the MQTT broker.
        """
        self.is_mqtt_connected = False
        if rc == 0:
            logger.info("Disconnected cleanly from MQTT broker")
        else:
            logger.warning(f"Unexpected disconnect from MQTT broker with code: {rc}")
            # The client will automatically attempt to reconnect due to our configuration

    def generate_telemetry(self) -> Dict[str, Any]:
        """
        Generate simulated vehicle telemetry data.
        
        Returns:
            Dict containing the simulated telemetry data.
        """
        # Update speed (0-120 km/h)
        if random.random() < 0.1:
            # Occasionally make bigger changes to simulate starting/stopping
            self.speed = max(0, min(120, self.speed + random.uniform(-20, 20)))
        else:
            # Usually make smaller changes
            self.speed = max(0, min(120, self.speed + random.uniform(-5, 5)))
            
        # Update fuel level (decrease slowly, 0-100%)
        self.fuel_level = max(0, self.fuel_level - random.uniform(0.1, 0.5))
            
        # Update engine temperature (80-115°C)
        # Higher speeds increase temperature
        temp_change = random.uniform(-0.5, 0.5)
        if self.speed > 80:
            temp_change += 0.5  # Increase temperature if driving fast
        self.engine_temperature = max(80, min(115, self.engine_temperature + temp_change))
            
        # Update GPS (simulate movement in a realistic pattern)
        # Using approximate conversion: 0.001° ≈ 111 meters
        speed_factor = self.speed / 3600  # km/h to km/s
        distance = speed_factor * TELEMETRY_INTERVAL  # Distance in km
        direction = random.uniform(0, 2 * 3.14159)  # Random direction in radians
            
        # Convert distance to approximate lat/long changes
        lat_change = distance * 0.009 * math.cos(direction)
        long_change = distance * 0.009 * math.sin(direction)
            
        self.gps_location["latitude"] += lat_change
        self.gps_location["longitude"] += long_change
            
        # Round values to sensible precision
        self.speed = round(self.speed, 1)
        self.fuel_level = round(self.fuel_level, 1)
        self.engine_temperature = round(self.engine_temperature, 1)
        self.gps_location["latitude"] = round(self.gps_location["latitude"], 6)
        self.gps_location["longitude"] = round(self.gps_location["longitude"], 6)
            
        # Create telemetry payload
        telemetry = {
            "vehicle_id": self.vehicle_id,
            "timestamp": datetime.now().isoformat(),
            "speed": self.speed,
            "fuel_level": self.fuel_level,
            "engine_temperature": self.engine_temperature,
            "gps_location": self.gps_location
        }
            
        return telemetry

    def publish_mqtt(self, telemetry: Dict[str, Any]) -> bool:
        """
        Publish telemetry data via MQTT.
        
        Args:
            telemetry: The telemetry data to publish
            
        Returns:
            True if published successfully, False otherwise
        """
        if not self.is_mqtt_connected or not self.mqtt_client:
            return False
            
        try:
            payload = json.dumps(telemetry)
            result = self.mqtt_client.publish(MQTT_TOPIC, payload, qos=1)
            if result.rc == mqtt.MQTT_ERR_SUCCESS:
                logger.info(f"Published to MQTT topic {MQTT_TOPIC}")
                return True
            else:
                logger.error(f"Failed to publish to MQTT: {result.rc}")
                return False
        except Exception as e:
            logger.error(f"Error publishing to MQTT: {e}")
            return False

    def publish_rest(self, telemetry: Dict[str, Any]) -> bool:
        """
        Publish telemetry data via REST API (fallback).
        
        Args:
            telemetry: The telemetry data to publish
            
        Returns:
            True if published successfully, False otherwise
        """
        try:
            # Include API key in headers for authentication
            headers = {"X-API-Key": API_KEY}
            response = requests.post(REST_API_URL, json=telemetry, headers=headers, timeout=5)
            if response.status_code == 200 or response.status_code == 201:
                logger.info(f"Published to REST API: {response.status_code}")
                return True
            else:
                logger.error(f"Failed to publish to REST API: {response.status_code} - {response.text}")
                return False
        except requests.RequestException as e:
            logger.error(f"Error publishing to REST API: {e}")
            return False

    def run(self) -> None:
        """
        Main simulation loop. Generates and publishes telemetry data at
        regular intervals.
        """
        logger.info(f"Starting vehicle simulator for vehicle: {self.vehicle_id}")
        
        try:
            while True:
                # Generate telemetry
                telemetry = self.generate_telemetry()
                logger.debug(f"Generated telemetry: {telemetry}")
                
                # Try MQTT first, fall back to REST
                if not self.publish_mqtt(telemetry):
                    logger.warning("MQTT publishing failed, trying REST API...")
                    self.publish_rest(telemetry)
                
                # Wait for the next interval
                time.sleep(TELEMETRY_INTERVAL)
        except KeyboardInterrupt:
            logger.info("Simulation stopped by user")
        finally:
            if self.mqtt_client:
                self.mqtt_client.loop_stop()
                self.mqtt_client.disconnect()
            logger.info("Simulator stopped")


if __name__ == "__main__":
    import math  # Import needed for GPS calculation
    
    try:
        simulator = VehicleSimulator(VEHICLE_ID)
        simulator.run()
    except Exception as e:
        logger.critical(f"Fatal error: {e}")
        raise