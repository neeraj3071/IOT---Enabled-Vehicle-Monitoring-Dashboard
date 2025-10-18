import React from 'react';

/**
 * FuelPrediction Component
 * Displays fuel prediction information from the ML service
 * 
 * @param {Object} props - Component props
 * @param {Object} props.prediction - Prediction data from ML service
 */
const FuelPrediction = ({ prediction }) => {
  // If no prediction available, show nothing or a message
  if (!prediction) return null;

  return (
    <div className="fuel-prediction">
      <h3>Fuel Prediction</h3>
      <div className="prediction-details">
        <p>
          <strong>Estimated time until fuel runs out:</strong>{' '}
          {prediction.timeUntilEmpty ? `${prediction.timeUntilEmpty.toFixed(1)} hours` : 'N/A'}
        </p>
        <p>
          <strong>Estimated remaining distance:</strong>{' '}
          {prediction.estimatedDistance ? `${prediction.estimatedDistance.toFixed(1)} km` : 'N/A'}
        </p>
        <p className="prediction-note">
          <small>Based on ML model prediction with current consumption rate</small>
        </p>
      </div>
    </div>
  );
};

export default FuelPrediction;