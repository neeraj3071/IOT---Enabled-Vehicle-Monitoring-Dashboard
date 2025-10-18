# Deployment Guide for IoT-Enabled Vehicle Monitoring Dashboard

This guide provides comprehensive instructions for deploying the IoT-Enabled Vehicle Monitoring Dashboard in different environments, from development to production.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Local Deployment with Docker Compose](#local-deployment-with-docker-compose)
3. [Cloud Deployment Options](#cloud-deployment-options)
   - [AWS Deployment](#aws-deployment)
   - [Azure Deployment](#azure-deployment)
   - [Google Cloud Platform Deployment](#google-cloud-platform-deployment)
4. [Scaling Considerations](#scaling-considerations)
5. [Security Considerations](#security-considerations)
6. [Monitoring and Maintenance](#monitoring-and-maintenance)

## Prerequisites

Before deploying the application, ensure you have the following:

- Docker and Docker Compose installed
- Git client
- API keys and secrets configuration
- For cloud deployments: appropriate cloud provider CLI tools or console access

## Local Deployment with Docker Compose

### Step 1: Clone the repository

```bash
git clone <repository-url>
cd IoT-Enabled\ Vehicle\ Monitoring\ Dashboard
```

### Step 2: Configure environment variables

Create production environment files for each service:

**Backend (.env.production)**
```
NODE_ENV=production
PORT=3000
MONGODB_URI=mongodb://mongo:27017/vehicle_monitoring
MQTT_BROKER=mqtt://mqtt:1883
API_KEY=secure-api-key-for-production
LOG_LEVEL=info
```

**Frontend (.env.production)**
```
VITE_API_URL=http://your-backend-domain/api
VITE_ML_SERVICE_URL=http://your-ml-service-domain
VITE_UPDATE_INTERVAL=5000
VITE_API_KEY=secure-api-key-for-production
```

**ML Service (.env.production)**
```
MONGODB_URI=mongodb://mongo:27017/vehicle_monitoring
BACKEND_API_URL=http://backend:3000/api
API_KEY=secure-api-key-for-production
DEBUG=False
```

**Simulator (.env)**
```
MQTT_BROKER=your-mqtt-broker-domain
MQTT_PORT=1883
REST_API_URL=http://your-backend-domain/api/telemetry
API_KEY=secure-api-key-for-production
TELEMETRY_INTERVAL=5
```

Replace domains with your actual production domains.

### Step 3: Build and start the services

```bash
docker compose -f docker-compose.yml up -d
```

### Step 4: Verify the deployment

Check if all services are running correctly:

```bash
docker compose ps
```

Verify API functionality:

```bash
curl -H "X-API-Key: secure-api-key-for-production" http://localhost:3000/api/telemetry/latest
```

Access the frontend application at `http://localhost:5173`

### Step 5: Run the simulator

For the simulator, create a virtual environment and install dependencies:

```bash
cd simulator
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
python vehicle_simulator.py --api-key secure-api-key-for-production
```

## Cloud Deployment Options

### AWS Deployment

#### Option 1: Amazon ECS with Docker Compose

1. Install the AWS CLI and Docker Compose CLI integration:

```bash
curl -Lo docker-compose-plugin.tar.gz https://github.com/docker/compose-cli/releases/latest/download/docker-compose-linux-amd64.tar.gz
tar xzf docker-compose-plugin.tar.gz
mkdir -p ~/.docker/cli-plugins
mv docker-compose ~/.docker/cli-plugins/
```

2. Configure AWS credentials:

```bash
aws configure
```

3. Create an ECS context:

```bash
docker context create ecs myecscontext
docker context use myecscontext
```

4. Deploy with Docker Compose:

```bash
docker compose -f docker-compose.yml up
```

#### Option 2: Kubernetes on Amazon EKS

1. Create Kubernetes manifests for each service (example for backend):

```yaml
# backend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: vehicle-monitoring-backend
spec:
  replicas: 3
  selector:
    matchLabels:
      app: vehicle-monitoring-backend
  template:
    metadata:
      labels:
        app: vehicle-monitoring-backend
    spec:
      containers:
      - name: backend
        image: your-docker-registry/iot-enabledvehiclemonitoringdashboard-backend:latest
        ports:
        - containerPort: 3000
        envFrom:
        - secretRef:
            name: backend-secrets
```

2. Create Kubernetes services for each component:

```yaml
# backend-service.yaml
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  selector:
    app: vehicle-monitoring-backend
  ports:
  - port: 3000
    targetPort: 3000
  type: ClusterIP
```

3. Deploy to your EKS cluster:

```bash
kubectl apply -f k8s/
```

### Azure Deployment

#### Option 1: Azure Container Apps

1. Create an Azure Container Apps environment:

```bash
az containerapp env create \
  --name vehicle-monitoring-env \
  --resource-group your-resource-group \
  --location eastus
```

2. Deploy each container:

```bash
# Example for the backend service
az containerapp create \
  --name vehicle-monitoring-backend \
  --resource-group your-resource-group \
  --environment vehicle-monitoring-env \
  --image your-registry/iot-enabledvehiclemonitoringdashboard-backend:latest \
  --target-port 3000 \
  --ingress external \
  --env-vars "MONGODB_URI=mongodb://your-cosmos-db-connection-string" "API_KEY=secure-api-key-for-production"
```

#### Option 2: Azure Kubernetes Service (AKS)

1. Create an AKS cluster:

```bash
az aks create --resource-group your-resource-group --name your-aks-cluster --node-count 3 --enable-addons monitoring
```

2. Get AKS credentials:

```bash
az aks get-credentials --resource-group your-resource-group --name your-aks-cluster
```

3. Deploy with Kubernetes manifests:

```bash
kubectl apply -f k8s/
```

### Google Cloud Platform Deployment

#### Option 1: Google Cloud Run

1. Push your images to Google Container Registry:

```bash
docker tag iot-enabledvehiclemonitoringdashboard-backend:latest gcr.io/your-project-id/vehicle-monitoring-backend:latest
docker push gcr.io/your-project-id/vehicle-monitoring-backend:latest
```

2. Deploy each service to Cloud Run:

```bash
gcloud run deploy vehicle-monitoring-backend \
  --image gcr.io/your-project-id/vehicle-monitoring-backend:latest \
  --platform managed \
  --region us-central1 \
  --set-env-vars "MONGODB_URI=mongodb://your-mongodb-uri,API_KEY=secure-api-key-for-production" \
  --allow-unauthenticated
```

#### Option 2: Google Kubernetes Engine (GKE)

1. Create a GKE cluster:

```bash
gcloud container clusters create vehicle-monitoring-cluster --num-nodes=3
```

2. Get credentials for the cluster:

```bash
gcloud container clusters get-credentials vehicle-monitoring-cluster
```

3. Deploy with Kubernetes manifests:

```bash
kubectl apply -f k8s/
```

## Scaling Considerations

### MongoDB Scaling

For production, consider using a managed MongoDB service like MongoDB Atlas, Azure Cosmos DB, or Amazon DocumentDB. These services provide:

- Automatic scaling
- Backups
- High availability
- Security features

### MQTT Broker Scaling

For production MQTT deployment, consider:

- HiveMQ Cloud
- AWS IoT Core
- Azure IoT Hub
- CloudMQTT

These managed services provide robust scaling and reliability for IoT messaging.

### Horizontal Scaling

The application is designed to scale horizontally:

- Backend and ML services can be scaled by increasing the number of containers
- Consider using auto-scaling based on CPU/memory metrics
- Use a load balancer to distribute traffic

## Security Considerations

### API Security

- Ensure all API endpoints use API key authentication
- Rotate API keys periodically
- Consider implementing JWT authentication for user access
- Use HTTPS for all communications

### Docker Security

- Keep base images updated
- Scan Docker images for vulnerabilities using tools like Snyk or Trivy
- Use non-root users in containers
- Implement resource limits

### Network Security

- Use network policies to restrict communication between services
- Implement proper firewalls
- Consider using a service mesh for advanced network security

### Environment Variables

- Store secrets in a secure secrets manager like:
  - AWS Secrets Manager
  - Azure Key Vault
  - Google Secret Manager
  - HashiCorp Vault

## Monitoring and Maintenance

### Logging

Implement centralized logging with:

- ELK Stack (Elasticsearch, Logstash, Kibana)
- Graylog
- Splunk
- Cloud provider logging solutions

### Monitoring

Set up monitoring for:

- Container health
- API response times
- Database performance
- MQTT broker performance

Recommended tools:
- Prometheus and Grafana
- Datadog
- New Relic
- Cloudwatch (AWS)

### Backup Strategy

- Schedule regular database backups
- Implement a backup retention policy
- Test restoration procedures

### Update Strategy

- Implement CI/CD for automated deployments
- Use semantic versioning for your images
- Create a rollback plan for failed deployments

### Health Checks

All services have built-in health check endpoints. Ensure your infrastructure monitors these endpoints regularly.

---

## Deployment Scripts

For automated deployment, scripts are provided in the `/deploy` directory:

- `deploy-aws.sh` - Deployment script for AWS
- `deploy-azure.sh` - Deployment script for Azure
- `deploy-gcp.sh` - Deployment script for Google Cloud Platform

Execute the appropriate script based on your cloud provider:

```bash
chmod +x deploy/deploy-aws.sh
./deploy/deploy-aws.sh
```

## Support and Troubleshooting

For common issues and their solutions, refer to the troubleshooting guide in the project's wiki.