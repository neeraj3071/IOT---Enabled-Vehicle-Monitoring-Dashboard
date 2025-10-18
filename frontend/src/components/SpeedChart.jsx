import React from 'react';
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';

/**
 * SpeedChart Component
 * Displays a line chart showing speed over time
 * 
 * @param {Object} props - Component props
 * @param {Array} props.data - Array of telemetry data points
 * @param {string} props.title - Chart title
 */
const SpeedChart = ({ data, title }) => {
  // Format the data for the chart
  const chartData = data.map((item) => ({
    time: new Date(item.timestamp).toLocaleTimeString(),
    speed: item.speed,
  })).reverse();

  return (
    <div className="chart-container">
      <h3>{title}</h3>
      <ResponsiveContainer width="100%" height={250}>
        <LineChart data={chartData} margin={{ top: 5, right: 30, left: 20, bottom: 5 }}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="time" 
            label={{ value: 'Time', position: 'insideBottomRight', offset: -10 }}
          />
          <YAxis 
            label={{ value: 'km/h', angle: -90, position: 'insideLeft' }}
            domain={[0, 'dataMax + 20']}
          />
          <Tooltip />
          <Line 
            type="monotone" 
            dataKey="speed" 
            stroke="#8884d8" 
            strokeWidth={2} 
            activeDot={{ r: 8 }} 
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
};

export default SpeedChart;