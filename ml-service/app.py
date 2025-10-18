#!/usr/bin/env python3
"""
ML Service for Fuel Prediction
Provides fuel prediction endpoint based on telemetry data.
"""

import os
import logging
import pickle
from datetime import datetime, timedelta

from dotenv import load_dotenv
from flask import Flask, request, jsonify
from flask_cors import CORS
import numpy as np
import pandas as pd
from pymongo import MongoClient
import requests
from sklearn.linear_model import LinearRegression

from auth import require_api_key

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Initialize Flask application
app = Flask(__name__)
CORS(app)

# Configuration
MONGODB_URI = os.getenv("MONGODB_URI", "mongodb://localhost:27017/vehicle_monitoring")
BACKEND_API_URL = os.getenv("BACKEND_API_URL", "http://localhost:3000/api")
API_KEY = os.getenv("API_KEY", "default-dev-api-key")
MODEL_DIR = os.path.join(os.path.dirname(__file__), "models")

# Ensure model directory exists
os.makedirs(MODEL_DIR, exist_ok=True)

# Connect to MongoDB
try:
    mongo_client = MongoClient(MONGODB_URI)
    db = mongo_client.get_database()
    telemetry_collection = db.telemetries
    logger.info("Connected to MongoDB")
except Exception as e:
    logger.error(f"Failed to connect to MongoDB: {e}")
    mongo_client = None
    db = None
    telemetry_collection = None


def fetch_telemetry_data(vehicle_id, limit=50):
    """
    Fetch telemetry data for a specific vehicle from MongoDB.
    
    Args:
        vehicle_id (str): Vehicle ID to fetch data for
        limit (int): Maximum number of records to fetch
        
    Returns:
        pandas.DataFrame: DataFrame with telemetry data
    """
    try:
        if telemetry_collection is not None:
            # Try to get data from MongoDB directly
            cursor = telemetry_collection.find(
                {"vehicle_id": vehicle_id}, 
                {"timestamp": 1, "fuel_level": 1, "speed": 1}
            ).sort("timestamp", -1).limit(limit)
            
            data = list(cursor)
            if data:
                df = pd.DataFrame(data)
                return df
        
        # Fallback to REST API if MongoDB is not available or no data found
        headers = {"X-API-Key": API_KEY}
        response = requests.get(
            f"{BACKEND_API_URL}/telemetry/history",
            params={"vehicle_id": vehicle_id, "limit": limit},
            headers=headers
        )
        
        if response.status_code == 200:
            data = response.json().get("data", [])
            if data:
                df = pd.DataFrame(data)
                return df
        
        logger.warning(f"No telemetry data found for vehicle {vehicle_id}")
        return None
    
    except Exception as e:
        logger.error(f"Error fetching telemetry data: {e}")
        return None


def train_fuel_model(vehicle_id):
    """
    Train a regression model to predict fuel consumption.
    
    Args:
        vehicle_id (str): Vehicle ID to train model for
        
    Returns:
        sklearn.linear_model.LinearRegression: Trained model
    """
    # Fetch historical data
    df = fetch_telemetry_data(vehicle_id, limit=100)
    
    if df is None or len(df) < 10:
        logger.warning(f"Not enough data to train model for vehicle {vehicle_id}")
        return None
    
    try:
        # Convert timestamp to datetime if it's a string
        if isinstance(df['timestamp'][0], str):
            df['timestamp'] = pd.to_datetime(df['timestamp'])
        
        # Sort by timestamp
        df = df.sort_values('timestamp')
        
        # Calculate time difference in hours
        df['time_hours'] = (df['timestamp'] - df['timestamp'].iloc[0]).dt.total_seconds() / 3600
        
        # Check if we have decreasing fuel levels (otherwise prediction doesn't make sense)
        if df['fuel_level'].iloc[0] <= df['fuel_level'].iloc[-1]:
            logger.warning("Fuel level is not decreasing, cannot train model")
            return None
        
        # Create simple linear regression model
        model = LinearRegression()
        model.fit(df[['time_hours']], df['fuel_level'])
        
        # Save the model
        model_path = os.path.join(MODEL_DIR, f"{vehicle_id}_fuel_model.pkl")
        with open(model_path, 'wb') as f:
            pickle.dump(model, f)
        
        logger.info(f"Trained and saved fuel model for vehicle {vehicle_id}")
        return model
    
    except Exception as e:
        logger.error(f"Error training fuel model: {e}")
        return None


def get_or_train_model(vehicle_id):
    """
    Get an existing model or train a new one.
    
    Args:
        vehicle_id (str): Vehicle ID
        
    Returns:
        sklearn.linear_model.LinearRegression: Model
    """
    # Check if model exists
    model_path = os.path.join(MODEL_DIR, f"{vehicle_id}_fuel_model.pkl")
    
    if os.path.exists(model_path):
        try:
            # Load existing model
            with open(model_path, 'rb') as f:
                model = pickle.load(f)
            logger.info(f"Loaded existing model for vehicle {vehicle_id}")
            return model
        except Exception as e:
            logger.error(f"Error loading model: {e}")
    
    # Train new model if not exists or loading failed
    return train_fuel_model(vehicle_id)


@app.route('/predict-fuel', methods=['GET'])
@require_api_key
def predict_fuel():
    """
    Endpoint to predict time until fuel is empty.
    
    Query Parameters:
        vehicle_id (str): Vehicle ID to predict for
        
    Returns:
        JSON: Prediction results
    """
    vehicle_id = request.args.get('vehicle_id')
    
    if not vehicle_id:
        return jsonify({"error": "Vehicle ID is required"}), 400
    
    try:
        # Get the latest telemetry data
        latest_data = fetch_telemetry_data(vehicle_id, limit=1)
        
        if latest_data is None or len(latest_data) == 0:
            return jsonify({"error": "No telemetry data available"}), 404
        
        # Get current fuel level and speed
        current_fuel = latest_data['fuel_level'].iloc[0]
        current_speed = latest_data['speed'].iloc[0]
        
        # Get or train the model
        model = get_or_train_model(vehicle_id)
        
        if model is None:
            return jsonify({"error": "Could not create prediction model"}), 500
        
        # Calculate fuel consumption rate (% per hour)
        df = fetch_telemetry_data(vehicle_id, limit=20)
        
        if df is None or len(df) < 2:
            return jsonify({"error": "Insufficient data for prediction"}), 400
        
        # Convert timestamp to datetime if it's a string
        if isinstance(df['timestamp'][0], str):
            df['timestamp'] = pd.to_datetime(df['timestamp'])
            
        # Sort by timestamp
        df = df.sort_values('timestamp')
        
        # Calculate time difference in hours
        time_diff = (df['timestamp'].iloc[-1] - df['timestamp'].iloc[0]).total_seconds() / 3600
        
        if time_diff <= 0:
            return jsonify({"error": "Invalid time difference"}), 400
        
        # Calculate consumption rate
        fuel_diff = df['fuel_level'].iloc[0] - df['fuel_level'].iloc[-1]
        
        # Only predict if fuel is decreasing
        if fuel_diff <= 0:
            return jsonify({
                "error": "Fuel level is not decreasing, cannot predict",
                "currentFuel": current_fuel
            }), 400
        
        consumption_rate = fuel_diff / time_diff  # % per hour
        
        # Predict time until empty
        time_until_empty = current_fuel / consumption_rate if consumption_rate > 0 else float('inf')
        
        # Estimate distance based on current speed
        estimated_distance = time_until_empty * current_speed
        
        # Convert NumPy values to native Python types for JSON serialization
        return jsonify({
            "vehicleId": vehicle_id,
            "currentFuel": float(current_fuel),
            "consumptionRate": float(consumption_rate),
            "timeUntilEmpty": float(time_until_empty),
            "estimatedDistance": float(estimated_distance),
            "timestamp": datetime.now().isoformat()
        })
    
    except Exception as e:
        logger.error(f"Error predicting fuel: {e}")
        return jsonify({"error": f"Prediction error: {str(e)}"}), 500


@app.route('/health', methods=['GET'])
def health_check():
    """
    Health check endpoint with database connectivity check.
    
    Returns:
        JSON: Service status
    """
    status = "ok"
    db_status = "connected"
    message = "Service running normally"
    
    # Check database connectivity
    try:
        if mongo_client:
            # Use a safer ping command that doesn't rely on boolean evaluation of collections
            mongo_client.admin.command('ping')
            # Also verify our specific database can be accessed
            _ = db.list_collection_names()
        else:
            db_status = "disconnected"
            status = "degraded"
            message = "MongoDB connection unavailable"
    except Exception as e:
        db_status = "error"
        status = "degraded"
        message = f"MongoDB error: {str(e)}"
    
    return jsonify({
        "status": status,
        "service": "ml-fuel-prediction",
        "database": db_status,
        "message": message,
        "timestamp": datetime.now().isoformat()
    })


# Configure the app for Gunicorn
port = int(os.getenv("PORT", 5001))  # Default to port 5001
debug = os.getenv("DEBUG", "False").lower() in ("true", "1", "t")

if __name__ == '__main__':
    logger.info(f"Starting ML service on port {port}")
    app.run(host='0.0.0.0', port=port, debug=debug)