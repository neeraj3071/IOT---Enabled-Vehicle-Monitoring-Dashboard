import React from 'react';
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ReferenceLine, ResponsiveContainer } from 'recharts';

/**
 * TemperatureChart Component
 * Displays a line chart showing engine temperature over time
 * 
 * @param {Object} props - Component props
 * @param {Array} props.data - Array of telemetry data points
 * @param {string} props.title - Chart title
 */
const TemperatureChart = ({ data, title }) => {
  // Format the data for the chart
  const chartData = data.map((item) => ({
    time: new Date(item.timestamp).toLocaleTimeString(),
    temperature: item.engine_temperature,
  })).reverse();

  // Reference temperature for overheating alert (usually 100°C)
  const overheatingThreshold = 100;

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
            label={{ value: '°C', angle: -90, position: 'insideLeft' }}
            domain={['dataMin - 10', 'dataMax + 10']}
          />
          <Tooltip />
          <ReferenceLine 
            y={overheatingThreshold} 
            label="Overheating" 
            stroke="red" 
            strokeDasharray="3 3" 
          />
          <Line 
            type="monotone" 
            dataKey="temperature" 
            stroke="#ff7300" 
            strokeWidth={2}
            activeDot={{ r: 8 }} 
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
};

export default TemperatureChart;