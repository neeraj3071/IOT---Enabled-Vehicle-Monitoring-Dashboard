# Kubernetes Deployment for IoT-Enabled Vehicle Monitoring Dashboard

This directory contains Kubernetes manifests for deploying the IoT-Enabled Vehicle Monitoring Dashboard to a Kubernetes cluster.

## Prerequisites

- A Kubernetes cluster (local like Minikube, or cloud-based)
- kubectl CLI configured to connect to your cluster
- Docker images for all services (you may need to build these first using the project's docker-compose.yml)

## Directory Contents

- `namespace-and-config.yaml`: Creates the namespace and shared configuration
- `mongodb.yaml`: Deployment and Service for MongoDB
- `mqtt.yaml`: Deployment and Service for MQTT broker
- `backend.yaml`: Deployment and Service for the backend API
- `ml-service.yaml`: Deployment and Service for the ML prediction service
- `frontend.yaml`: Deployment, Service, and Ingress for the frontend application
- `simulator.yaml`: Deployment for the vehicle simulator
- `apply-all.sh`: Script to deploy all components in the correct order

## Before Deployment

1. Make sure your Kubernetes cluster is running and accessible via kubectl
2. Build and tag the Docker images for all services:

```bash
# From the root directory of the project
docker-compose build
```

3. If using a remote Kubernetes cluster, push the images to a container registry:

```bash
# Tag images for your registry (example with Docker Hub)
docker tag iot-enabledvehiclemonitoringdashboard-backend:latest yourusername/vehicle-backend:latest
docker tag iot-enabledvehiclemonitoringdashboard-frontend:latest yourusername/vehicle-frontend:latest
docker tag iot-enabledvehiclemonitoringdashboard-ml-service:latest yourusername/vehicle-ml-service:latest
docker tag iot-enabledvehiclemonitoringdashboard-simulator:latest yourusername/vehicle-simulator:latest

# Push to registry
docker push yourusername/vehicle-backend:latest
docker push yourusername/vehicle-frontend:latest
docker push yourusername/vehicle-ml-service:latest
docker push yourusername/vehicle-simulator:latest
```

4. Update the image names in the YAML files if you're using a registry

5. Update the API key in `namespace-and-config.yaml`

## Deployment

You can deploy all components using the provided script:

```bash
cd k8s
./apply-all.sh
```

Or manually apply each manifest in the following order:

```bash
kubectl apply -f namespace-and-config.yaml
kubectl apply -f mongodb.yaml
kubectl apply -f mqtt.yaml
# Wait for MongoDB and MQTT to be ready
kubectl apply -f backend.yaml
kubectl apply -f ml-service.yaml
# Wait for backend and ML service to be ready
kubectl apply -f frontend.yaml
kubectl apply -f simulator.yaml
```

## Accessing the Dashboard

If you're using Minikube or a local cluster, you can port-forward the frontend service:

```bash
kubectl port-forward -n vehicle-monitoring service/frontend 8080:80
```

Then access the dashboard at http://localhost:8080

If you're using an Ingress controller, the dashboard will be available at the host specified in the Ingress resource.

## Monitoring the Deployment

```bash
# Get all resources in the namespace
kubectl get all -n vehicle-monitoring

# Check logs of a specific pod
kubectl logs -n vehicle-monitoring deployment/backend

# Check logs of the simulator
kubectl logs -n vehicle-monitoring deployment/simulator
```

## Scaling

You can scale any component as needed:

```bash
# Scale the backend to 3 replicas
kubectl scale deployment -n vehicle-monitoring backend --replicas=3
```

## Cleanup

To remove all deployed resources:

```bash
kubectl delete namespace vehicle-monitoring
```