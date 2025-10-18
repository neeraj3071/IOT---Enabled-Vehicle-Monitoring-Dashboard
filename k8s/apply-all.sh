#!/bin/bash

# Apply Kubernetes manifests in order
echo "Creating namespace and config resources..."
kubectl apply -f namespace-and-config.yaml

echo "Deploying MongoDB..."
kubectl apply -f mongodb.yaml

echo "Deploying MQTT broker..."
kubectl apply -f mqtt.yaml

echo "Waiting for MongoDB and MQTT to be ready..."
kubectl wait --namespace=vehicle-monitoring --for=condition=ready pod -l app=mongodb --timeout=120s
kubectl wait --namespace=vehicle-monitoring --for=condition=ready pod -l app=mqtt --timeout=120s

echo "Deploying backend service..."
kubectl apply -f backend.yaml

echo "Deploying ML service..."
kubectl apply -f ml-service.yaml

echo "Waiting for backend and ML service to be ready..."
kubectl wait --namespace=vehicle-monitoring --for=condition=ready pod -l app=backend --timeout=120s
kubectl wait --namespace=vehicle-monitoring --for=condition=ready pod -l app=ml-service --timeout=120s

echo "Deploying frontend service..."
kubectl apply -f frontend.yaml

echo "Deploying vehicle simulator..."
kubectl apply -f simulator.yaml

echo "Deployment complete!"
echo "Access the dashboard using the following URL:"
echo "http://localhost:80 (If using port-forward or NodePort)"
echo "or through your Ingress controller's domain"

echo "Use the following command to port-forward the frontend service:"
echo "kubectl port-forward -n vehicle-monitoring service/frontend 8080:80"