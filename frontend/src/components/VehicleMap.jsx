import React, { useEffect, useRef } from 'react';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';

/**
 * VehicleMap Component
 * Displays a map with the vehicle's current location
 * 
 * @param {Object} props - Component props
 * @param {Object} props.location - GPS location object with latitude and longitude
 * @param {string} props.title - Map title
 */
const VehicleMap = ({ location, title }) => {
  const mapRef = useRef(null);
  const mapInstanceRef = useRef(null);
  const markerRef = useRef(null);

  useEffect(() => {
    // Initialize map if not already initialized
    if (!mapInstanceRef.current) {
      mapInstanceRef.current = L.map(mapRef.current).setView(
        [location?.latitude || 37.7749, location?.longitude || -122.4194], 
        13
      );

      // Add the OpenStreetMap tile layer
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
      }).addTo(mapInstanceRef.current);

      // Create a vehicle icon
      const vehicleIcon = L.icon({
        iconUrl: 'https://cdn0.iconfinder.com/data/icons/small-n-flat/24/678111-map-marker-512.png',
        iconSize: [30, 30],
        iconAnchor: [15, 30],
        popupAnchor: [0, -30]
      });

      // Add a marker for the vehicle
      markerRef.current = L.marker(
        [location?.latitude || 37.7749, location?.longitude || -122.4194],
        { icon: vehicleIcon }
      ).addTo(mapInstanceRef.current);

      // Add a popup to the marker
      markerRef.current.bindPopup('Vehicle Location');
    }

    // Update marker position if location changes
    if (location && markerRef.current) {
      const newLatLng = [location.latitude, location.longitude];
      markerRef.current.setLatLng(newLatLng);
      mapInstanceRef.current.setView(newLatLng, mapInstanceRef.current.getZoom());
    }

    // Cleanup function
    return () => {
      if (mapInstanceRef.current) {
        mapInstanceRef.current.remove();
        mapInstanceRef.current = null;
      }
    };
  }, [location]);

  return (
    <div className="chart-container">
      <h3>{title}</h3>
      <div ref={mapRef} className="map-container"></div>
    </div>
  );
};

export default VehicleMap;