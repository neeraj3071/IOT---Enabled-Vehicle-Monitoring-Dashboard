/**
 * API Service
 * Handles all API calls to the backend
 */

import axios from 'axios';

// Create API client with base URL from environment
const apiClient = axios.create({
  baseURL: import.meta.env.VITE_API_URL,
  headers: {
    'Content-Type': 'application/json',
    'X-API-Key': import.meta.env.VITE_API_KEY || 'default-dev-api-key'
  }
});

/**
 * Fetch latest telemetry data for a specific vehicle or all vehicles
 * @param {string} vehicleId - Optional vehicle ID to filter by
 * @returns {Promise} - Promise with the telemetry data
 */
export const fetchLatestTelemetry = async (vehicleId = null) => {
  try {
    const params = vehicleId ? { vehicle_id: vehicleId } : {};
    const response = await apiClient.get('/telemetry/latest', { params });
    return response.data;
  } catch (error) {
    console.error('Error fetching latest telemetry:', error);
    throw error;
  }
};

/**
 * Fetch historical telemetry data
 * @param {string} vehicleId - Optional vehicle ID to filter by
 * @param {number} limit - Number of records to fetch
 * @returns {Promise} - Promise with the historical data
 */
export const fetchTelemetryHistory = async (vehicleId = null, limit = 10) => {
  try {
    const params = { limit };
    if (vehicleId) {
      params.vehicle_id = vehicleId;
    }
    
    const response = await apiClient.get('/telemetry/history', { params });
    return response.data;
  } catch (error) {
    console.error('Error fetching telemetry history:', error);
    throw error;
  }
};

/**
 * Fetch active alerts
 * @param {string} vehicleId - Optional vehicle ID to filter by
 * @param {string} type - Optional alert type to filter by
 * @returns {Promise} - Promise with the alerts
 */
export const fetchAlerts = async (vehicleId = null, type = null) => {
  try {
    const params = {};
    if (vehicleId) {
      params.vehicle_id = vehicleId;
    }
    if (type) {
      params.type = type;
    }
    
    const response = await apiClient.get('/telemetry/alerts', { params });
    return response.data;
  } catch (error) {
    console.error('Error fetching alerts:', error);
    throw error;
  }
};

/**
 * Fetch fuel prediction from ML service
 * @param {string} vehicleId - Vehicle ID to get prediction for
 * @returns {Promise} - Promise with the prediction data
 */
export const fetchFuelPrediction = async (vehicleId) => {
  try {
    const mlServiceUrl = import.meta.env.VITE_ML_SERVICE_URL;
    const apiKey = import.meta.env.VITE_API_KEY || 'default-dev-api-key';
    const response = await axios.get(`${mlServiceUrl}/predict-fuel`, {
      params: { vehicle_id: vehicleId },
      headers: {
        'X-API-Key': apiKey
      }
    });
    return response.data;
  } catch (error) {
    console.error('Error fetching fuel prediction:', error);
    return null; // Return null instead of throwing, as ML service is optional
  }
};