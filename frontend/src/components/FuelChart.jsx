import React from 'react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';

/**
 * FuelChart Component
 * Displays a bar chart showing fuel levels over time
 * 
 * @param {Object} props - Component props
 * @param {Array} props.data - Array of telemetry data points
 * @param {string} props.title - Chart title
 */
const FuelChart = ({ data, title }) => {
  // Format the data for the chart
  const chartData = data.map((item) => ({
    time: new Date(item.timestamp).toLocaleTimeString(),
    fuel: item.fuel_level,
  })).reverse();

  // Determine bar colors based on fuel level
  const getBarColor = (entry) => {
    if (entry.fuel <= 10) return '#dc3545'; // Danger/red
    if (entry.fuel <= 20) return '#ffc107'; // Warning/yellow
    return '#28a745'; // Success/green
  };

  return (
    <div className="chart-container">
      <h3>{title}</h3>
      <ResponsiveContainer width="100%" height={250}>
        <BarChart data={chartData} margin={{ top: 5, right: 30, left: 20, bottom: 5 }}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="time" 
            label={{ value: 'Time', position: 'insideBottomRight', offset: -10 }}
          />
          <YAxis 
            label={{ value: '%', angle: -90, position: 'insideLeft' }}
            domain={[0, 100]}
          />
          <Tooltip />
          <Bar 
            dataKey="fuel" 
            fill="#8884d8" 
            name="Fuel Level"
            stroke="#8884d8" 
            strokeWidth={1} 
            radius={[5, 5, 0, 0]}
            isAnimationActive={true}
          />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
};

export default FuelChart;