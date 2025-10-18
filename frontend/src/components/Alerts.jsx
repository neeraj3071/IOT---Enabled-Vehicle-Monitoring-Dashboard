import React from 'react';

/**
 * Alerts Component
 * Displays a list of active alerts
 * 
 * @param {Object} props - Component props
 * @param {Array} props.alerts - Array of alert objects
 */
const Alerts = ({ alerts = [] }) => {
  // Check if there are any alerts
  if (!alerts || alerts.length === 0) {
    return (
      <div className="chart-container alerts-container">
        <h3>Active Alerts</h3>
        <p>No active alerts at this time.</p>
      </div>
    );
  }

  return (
    <div className="chart-container alerts-container">
      <h3>Active Alerts</h3>
      <div className="alerts-list">
        {alerts.map((alert, index) => (
          <div 
            key={index} 
            className={`alert-item ${alert.type === 'ENGINE_OVERHEATING' ? 'critical' : ''}`}
          >
            <span>{alert.message}</span>
            <span>{new Date(alert.timestamp).toLocaleString()}</span>
          </div>
        ))}
      </div>
    </div>
  );
};

export default Alerts;