import React, { useState, useEffect } from 'react';
import SpeedChart from './components/SpeedChart';
import FuelChart from './components/FuelChart';
import TemperatureChart from './components/TemperatureChart';
import VehicleMap from './components/VehicleMap';
import Alerts from './components/Alerts';
import FuelPrediction from './components/FuelPrediction';
import { fetchLatestTelemetry, fetchTelemetryHistory, fetchFuelPrediction } from './services/api';

function App() {
  // State for telemetry data and loading status
  const [latestTelemetry, setLatestTelemetry] = useState(null);
  const [telemetryHistory, setTelemetryHistory] = useState([]);
  const [fuelPrediction, setFuelPrediction] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // Use effect to fetch data on component mount and then at intervals
  useEffect(() => {
    // Function to fetch all data
    const fetchData = async () => {
      try {
        // Fetch latest telemetry
        const latestData = await fetchLatestTelemetry();
        if (latestData.data && latestData.data.length > 0) {
          setLatestTelemetry(latestData.data[0]);
          
          // Fetch history for the same vehicle
          const vehicleId = latestData.data[0].vehicle_id;
          const historyData = await fetchTelemetryHistory(vehicleId, 10);
          setTelemetryHistory(historyData.data);
          
          // Try to fetch ML prediction (if available)
          try {
            const predictionData = await fetchFuelPrediction(vehicleId);
            setFuelPrediction(predictionData);
          } catch (predictionError) {
            console.log('ML prediction not available:', predictionError);
            setFuelPrediction(null);
          }
        }
        
        setLoading(false);
      } catch (err) {
        console.error('Error fetching data:', err);
        setError('Failed to fetch vehicle data. Please check server connection.');
        setLoading(false);
      }
    };

    // Fetch data immediately
    fetchData();

    // Set up interval to fetch data
    const interval = setInterval(
      fetchData, 
      parseInt(import.meta.env.VITE_UPDATE_INTERVAL) || 5000
    );

    // Clean up on unmount
    return () => clearInterval(interval);
  }, []);

  // Show loading state
  if (loading) {
    return <div className="loading">Loading vehicle data...</div>;
  }

  // Show error state
  if (error) {
    return <div className="error">{error}</div>;
  }

  // Show empty state if no data
  if (!latestTelemetry) {
    return <div className="loading">No vehicle data available</div>;
  }

  // Determine if there are any active alerts
  const alerts = latestTelemetry.alerts || [];

  return (
    <>
      <div className="header">
        <h1>Vehicle Monitoring Dashboard</h1>
        <div className="vehicle-info">
          Vehicle: {latestTelemetry.vehicle_id} | 
          Last Update: {new Date(latestTelemetry.timestamp).toLocaleString()}
        </div>
      </div>
      
      <div className="dashboard">
        <SpeedChart 
          data={telemetryHistory} 
          title="Vehicle Speed" 
        />
        
        <FuelChart 
          data={telemetryHistory} 
          title="Fuel Level" 
        />
        
        <TemperatureChart 
          data={telemetryHistory} 
          title="Engine Temperature" 
        />
        
        <VehicleMap 
          location={latestTelemetry.gps_location} 
          title="Vehicle Location" 
        />
        
        <Alerts alerts={alerts} />
        
        {fuelPrediction && <FuelPrediction prediction={fuelPrediction} />}
      </div>
    </>
  );
}

export default App;