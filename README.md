# IoT-Enabled Vehicle Monitoring Dashboard

A production-ready, cloud-native full-stack application that simulates vehicle IoT sensor data, streams it via MQTT, stores it in MongoDB, and displays real-time analytics in a React.js dashboard with ML-powered predictions.

## 🎯 Project Overview

This comprehensive IoT monitoring system consists of six main microservices designed for scalable, containerized deployment:

1. **Vehicle Data Simulator**: Python service that generates realistic IoT sensor data (speed, fuel level, engine temperature, GPS coordinates) and publishes via MQTT
2. **Backend API Service**: Node.js Express server with MongoDB integration, providing RESTful APIs with authentication
3. **Frontend Dashboard**: React.js SPA built with Vite, featuring real-time charts, interactive maps, and alert management
4. **ML Prediction Service**: Python Flask service with Gunicorn WSGI server for fuel consumption predictions using regression models
5. **MQTT Broker**: Mosquitto message broker for IoT device communication
6. **MongoDB Database**: Document store for telemetry data persistence with indexing and aggregation

## 🏗️ Architecture

```
┌─────────────────┐    MQTT     ┌──────────────┐    HTTP/REST    ┌──────────────────┐
│ Vehicle         │────────────►│ MQTT Broker  │◄───────────────┤ Backend API      │
│ Simulator       │             │ (Mosquitto)  │                 │ (Node.js/Express)│
│ (Python)        │             │ Port: 1883   │                 │ Port: 3000       │
└─────────────────┘             └──────────────┘                 └──────────┬───────┘
                                                                            │
┌─────────────────┐             ┌──────────────┐                 ┌──────────▼───────┐
│ Frontend        │◄──HTTP/REST─┤ ML Service   │◄──HTTP/REST────┤ MongoDB          │
│ Dashboard       │             │ (Flask)      │                 │ Database         │
│ (React/Vite)    │             │ Port: 5001   │                 │ Port: 27017      │
│ Port: 80        │             └──────────────┘                 └──────────────────┘
└─────────────────┘

Kubernetes Deployment:
┌─────────────────────────────────────────────────────────────────────────┐
│ vehicle-monitoring namespace                                            │
│ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐         │
│ │   Backend   │ │  Frontend   │ │ ML Service  │ │  Simulator  │         │
│ │ (2 replicas)│ │ (1 replica) │ │ (1 replica) │ │ (1 replica) │         │
│ └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘         │
│ ┌─────────────┐ ┌─────────────┐                                         │
│ │   MongoDB   │ │ MQTT Broker │                                         │
│ │ (1 replica) │ │ (1 replica) │                                         │
│ └─────────────┘ └─────────────┘                                         │
└─────────────────────────────────────────────────────────────────────────┘
```

## 🚀 Deployment Options

### Production Deployment (Recommended)

#### Kubernetes (Minikube/EKS/AKS/GKE)
- **Scalable**: Horizontal pod autoscaling
- **Resilient**: Self-healing with health checks
- **Secure**: API key authentication and network policies
- **Configurable**: Environment-based configuration

#### Docker Compose
- **Simple**: Single-command deployment
- **Development**: Quick local testing
- **Lightweight**: Minimal resource requirements

#### Cloud Services
- **AWS**: ECS/EKS deployment scripts
- **Azure**: AKS deployment with Azure Service Bus
- **GCP**: GKE deployment with Cloud Pub/Sub

## 📋 Prerequisites

### For Kubernetes Deployment
- [Docker](https://www.docker.com/get-started) (v20.10+)
- [Minikube](https://minikube.sigs.k8s.io/docs/start/) or cloud Kubernetes cluster
- [kubectl](https://kubernetes.io/docs/tasks/tools/) configured for your cluster

### For Docker Compose Deployment
- [Docker](https://www.docker.com/get-started) and [Docker Compose](https://docs.docker.com/compose/install/)

### For Local Development
- [Node.js](https://nodejs.org/) (v18+)
- [Python](https://www.python.org/) (v3.9+)
- [MongoDB](https://www.mongodb.com/)

## 🎯 Quick Start - Kubernetes Deployment

### 1. Start Minikube
```bash
minikube start --driver=docker --memory=4096 --cpus=4
```

### 2. Build Docker Images
```bash
# Build all images
docker build -t iot-enabledvehiclemonitoringdashboard-backend:v2 ./backend
docker build -t iot-enabledvehiclemonitoringdashboard-frontend:v2 ./frontend
docker build -t iot-enabledvehiclemonitoringdashboard-simulator:v2 ./simulator
docker build -t iot-enabledvehiclemonitoringdashboard-ml-service:v2 ./ml-service

# Load images into Minikube
minikube image load iot-enabledvehiclemonitoringdashboard-backend:v2
minikube image load iot-enabledvehiclemonitoringdashboard-frontend:v2
minikube image load iot-enabledvehiclemonitoringdashboard-simulator:v2
minikube image load iot-enabledvehiclemonitoringdashboard-ml-service:v2
```

### 3. Deploy to Kubernetes
```bash
# Apply all Kubernetes manifests
kubectl apply -f k8s/

# Wait for pods to be ready
kubectl wait --for=condition=ready pod --all -n vehicle-monitoring --timeout=300s
```

### 4. Set Up Port Forwarding
```bash
# Forward frontend (dashboard)
kubectl port-forward -n vehicle-monitoring service/frontend 8083:80 &

# Forward backend (API)
kubectl port-forward -n vehicle-monitoring service/backend 3000:3000 &
```

### 5. Access the Application
- **Dashboard**: [http://localhost:8083](http://localhost:8083)
- **Backend API**: [http://localhost:3000](http://localhost:3000)
- **API Key**: `secure-api-key-for-production`

## 🎯 Quick Start - Docker Compose

### 1. Configure Environment
```bash
# Generate secure API key
API_KEY=$(openssl rand -base64 32)

# Update all .env.production files
find . -name ".env.production" -exec sed -i '' "s/secure-api-key-for-production/$API_KEY/g" {} \;
```

### 2. Deploy with Docker Compose
```bash
# Build and start all services
docker compose up -d

# Check service status
docker compose ps

# View logs
docker compose logs -f
```

### 3. Access the Application
- **Dashboard**: [http://localhost:5173](http://localhost:5173)
- **Backend API**: [http://localhost:3000](http://localhost:3000)

## 🔍 Monitoring and Health Checks

### Health Check Endpoints
```bash
# Backend health
curl http://localhost:3000/health

# ML Service health
curl http://localhost:5001/health
```

### Kubernetes Monitoring
```bash
# Check pod status
kubectl get pods -n vehicle-monitoring

# View logs
kubectl logs -n vehicle-monitoring deployment/backend
kubectl logs -n vehicle-monitoring deployment/frontend
kubectl logs -n vehicle-monitoring deployment/simulator

# Monitor resource usage
kubectl top pods -n vehicle-monitoring
```

### Application Logs
```bash
# Real-time logs for all services
kubectl logs -f -n vehicle-monitoring -l app=backend
kubectl logs -f -n vehicle-monitoring -l app=simulator
```

## 📊 API Documentation

### Backend Service (Port 3000)
| Endpoint | Method | Description | Authentication |
|----------|--------|-------------|----------------|
| `/health` | GET | Health check | None |
| `/api/telemetry` | POST | Submit telemetry data | API Key |
| `/api/telemetry/latest` | GET | Get latest readings | API Key |
| `/api/telemetry/history` | GET | Get historical data | API Key |
| `/api/telemetry/alerts` | GET | Get active alerts | API Key |

### ML Service (Port 5001)
| Endpoint | Method | Description | Authentication |
|----------|--------|-------------|----------------|
| `/health` | GET | Health check | None |
| `/predict-fuel` | POST | Fuel consumption prediction | API Key |

### Example API Usage
```bash
# Get latest telemetry with authentication
curl -H "X-API-Key: secure-api-key-for-production" \
     http://localhost:3000/api/telemetry/latest

# Submit new telemetry data
curl -X POST \
     -H "Content-Type: application/json" \
     -H "X-API-Key: secure-api-key-for-production" \
     -d '{"vehicleId":"V001","speed":65,"fuelLevel":45,"engineTemp":85,"location":{"lat":37.7749,"lng":-122.4194}}' \
     http://localhost:3000/api/telemetry
```

## 🛠️ Development Setup

### Local Development
```bash
# Backend
cd backend && npm install && npm run dev

# Frontend  
cd frontend && npm install && npm run dev

# ML Service
cd ml-service && python -m venv venv && source venv/bin/activate
pip install -r requirements.txt && python app.py

# Simulator
cd simulator && python -m venv venv && source venv/bin/activate
pip install -r requirements.txt && python vehicle_simulator.py
```
## 🏗️ Project Structure

```
IoT-Enabled Vehicle Monitoring Dashboard/
├── 📁 backend/                    # Node.js Express API
│   ├── 📁 models/                 # Mongoose schemas
│   ├── 📁 routes/                 # API endpoints
│   ├── 📁 utils/                  # Helper functions
│   ├── 📄 server.js               # Server entry point
│   ├── 📄 Dockerfile              # Container definition
│   └── 📄 .env.production         # Production config
│
├── 📁 frontend/                   # React.js Dashboard
│   ├── 📁 src/
│   │   ├── 📁 components/         # React components
│   │   ├── 📁 services/           # API client
│   │   └── 📄 App.jsx             # Main app component
│   ├── 📄 Dockerfile              # Container definition
│   ├── 📄 nginx.conf              # Web server config
│   └── 📄 .env.production         # Build-time config
│
├── 📁 simulator/                  # Python IoT Simulator
│   ├── 📄 vehicle_simulator.py    # Data generation
│   ├── 📄 Dockerfile              # Container definition
│   └── 📄 requirements.txt        # Dependencies
│
├── 📁 ml-service/                 # Python ML API
│   ├── 📁 models/                 # Trained models
│   ├── 📄 app.py                  # Flask application
│   ├── 📄 Dockerfile              # Container definition
│   └── 📄 requirements.txt        # Dependencies
│
├── 📁 k8s/                        # Kubernetes Manifests
│   ├── 📄 namespace-and-config.yaml  # Namespace & ConfigMap
│   ├── 📄 mongodb.yaml            # Database deployment
│   ├── 📄 mqtt.yaml               # Message broker
│   ├── 📄 backend.yaml            # API service
│   ├── 📄 frontend.yaml           # Web dashboard
│   ├── 📄 ml-service.yaml         # ML predictions
│   └── 📄 simulator.yaml          # Data generator
│
├── 📄 docker-compose.yml          # Multi-container setup
└── 📄 README.md                   # This file
```

## ✨ Key Features

### Real-time Dashboard
- 📊 **Live Charts**: Speed, fuel level, engine temperature tracking
- 🗺️ **Interactive Map**: GPS location visualization with route history
- 🚨 **Smart Alerts**: Configurable thresholds for fuel and temperature
- 📱 **Responsive Design**: Mobile-friendly interface

### Robust Backend
- 🔒 **API Authentication**: Secure API key-based access
- 📈 **Scalable Architecture**: Horizontal scaling support
- 🗄️ **Data Persistence**: MongoDB with indexing and aggregation
- 🔄 **Real-time Streaming**: MQTT pub/sub with fallback to REST

### ML-Powered Insights
- 🧠 **Predictive Analytics**: Fuel consumption forecasting
- 📊 **Historical Analysis**: Trend analysis and pattern recognition
- ⚡ **Real-time Inference**: Low-latency prediction API

### Production-Ready
- 🐳 **Containerized**: Docker images for all services
- ☸️ **Kubernetes Native**: Deployments, services, and health checks
- 📊 **Monitoring**: Comprehensive logging and metrics
- 🔄 **CI/CD Ready**: Automated build and deployment pipelines

## 🔧 Configuration

### Environment Variables

#### Backend Service
```bash
NODE_ENV=production
PORT=3000
MONGODB_URI=mongodb://mongodb:27017/vehicle_monitoring
MQTT_BROKER_URL=mqtt://mqtt-broker:1883
API_KEY=secure-api-key-for-production
CORS_ORIGIN=http://localhost:8083
```

#### Frontend Service
```bash
VITE_API_BASE_URL=http://localhost:3000/api
VITE_API_KEY=secure-api-key-for-production
```

### Alert Thresholds
- **Low Fuel Alert**: < 20% (configurable)
- **Engine Overheating**: > 100°C (configurable)
- **High Speed Warning**: > 80 mph (configurable)

## 🔒 Security Features

- **🔐 API Key Authentication**: All endpoints secured with API keys
- **🌐 CORS Protection**: Configurable cross-origin resource sharing
- **🔍 Input Validation**: Comprehensive request validation
- **📝 Audit Logging**: Request/response logging with sanitization
- **🛡️ Health Check Isolation**: Unauthenticated health endpoints
- **🔒 Environment Isolation**: Sensitive configuration in secrets

## 🚨 Troubleshooting

### Common Issues

#### Pods Not Starting
```bash
# Check pod status and events
kubectl describe pod -n vehicle-monitoring <pod-name>
kubectl get events -n vehicle-monitoring --sort-by='.lastTimestamp'
```

#### Port Forwarding Issues
```bash
# Kill existing port forwards
pkill -f "kubectl port-forward"

# Restart port forwarding
kubectl port-forward -n vehicle-monitoring service/frontend 8083:80 &
kubectl port-forward -n vehicle-monitoring service/backend 3000:3000 &
```

#### MQTT Connection Problems
```bash
# Check MQTT broker logs
kubectl logs -n vehicle-monitoring deployment/mqtt-broker

# Test MQTT connectivity
kubectl exec -n vehicle-monitoring deployment/simulator -- \
  mosquitto_pub -h mqtt-broker -t test -m "connection test"
```

#### Database Connection Issues
```bash
# Check MongoDB status
kubectl logs -n vehicle-monitoring deployment/mongodb

# Test database connectivity
kubectl exec -n vehicle-monitoring deployment/backend -- \
  node -e "console.log('Testing DB connection...')"
```

## 📈 Performance Optimization

### Scaling Guidelines
- **Backend**: 2-4 replicas for high availability
- **Frontend**: 1 replica (stateless, can scale horizontally)
- **ML Service**: Scale based on prediction request volume
- **MongoDB**: Consider replica sets for production
- **MQTT Broker**: Single instance sufficient for moderate load

### Resource Requirements
```yaml
# Minimum resources per service
Backend: 200m CPU, 256Mi Memory
Frontend: 100m CPU, 128Mi Memory
ML Service: 500m CPU, 512Mi Memory
MongoDB: 500m CPU, 1Gi Memory
MQTT Broker: 100m CPU, 128Mi Memory
Simulator: 100m CPU, 128Mi Memory
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit changes: `git commit -m 'Add amazing feature'`
4. Push to branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Frontend**: [React.js](https://reactjs.org/), [Recharts](https://recharts.org/), [Leaflet](https://leafletjs.com/)
- **Backend**: [Express.js](https://expressjs.com/), [Mongoose](https://mongoosejs.com/)
- **Messaging**: [MQTT.js](https://github.com/mqttjs/MQTT.js), [Mosquitto](https://mosquitto.org/)
- **ML**: [Flask](https://flask.palletsprojects.com/), [scikit-learn](https://scikit-learn.org/)
- **Infrastructure**: [Docker](https://docker.com/), [Kubernetes](https://kubernetes.io/)

---

## 🚀 Current Deployment Status

✅ **Successfully Deployed on Kubernetes**
- All 6 microservices running in `vehicle-monitoring` namespace
- Frontend accessible at: http://localhost:8083
- Backend API accessible at: http://localhost:3000
- Real-time vehicle telemetry data flowing
- ML predictions operational
- Health checks passing

For support or questions, please open an issue in the repository.