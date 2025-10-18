#!/bin/bash
#
# Azure Deployment Script for IoT-Enabled Vehicle Monitoring Dashboard
# This script automates the deployment of the application to Azure.
#

set -e

echo "=================== Azure Deployment Script ==================="
echo "This script will deploy the IoT-Enabled Vehicle Monitoring Dashboard to Azure."
echo "Prerequisites: Azure CLI, Docker, and jq should be installed."
echo "============================================================="

# Check for required tools
if ! command -v az &> /dev/null; then
    echo "Error: Azure CLI is not installed. Please install it first."
    exit 1
fi

if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed. Please install it first."
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "Error: jq is not installed. Please install it first."
    exit 1
fi

# Configuration
PROJECT_NAME="vehicle-monitoring"
LOCATION="eastus"  # Change this to your preferred Azure region
RESOURCE_GROUP="${PROJECT_NAME}-rg"
ACR_NAME="${PROJECT_NAME}registry"  # Must be globally unique
ACA_ENV_NAME="${PROJECT_NAME}-env"
COSMOS_DB_ACCOUNT="${PROJECT_NAME}-cosmos"
COSMOS_DB_NAME="vehicle_monitoring"
IOT_HUB_NAME="${PROJECT_NAME}-iothub"
API_KEY="secure-api-key-for-production"

# Log in to Azure
echo "Please log in to your Azure account..."
az login

# Create a resource group
echo "Creating resource group: $RESOURCE_GROUP"
az group create --name $RESOURCE_GROUP --location $LOCATION

# Create Azure Container Registry (ACR)
echo "Creating Azure Container Registry: $ACR_NAME"
az acr create --resource-group $RESOURCE_GROUP --name $ACR_NAME --sku Basic

# Log in to ACR
echo "Logging in to ACR..."
az acr login --name $ACR_NAME

# Build and push the images to ACR
echo "Building and pushing Docker images to ACR..."
for service in backend frontend ml-service; do
    echo "Processing $service..."
    image_name="${ACR_NAME}.azurecr.io/${PROJECT_NAME}-${service}:latest"
    
    # Tag the existing Docker image
    docker tag iot-enabledvehiclemonitoringdashboard-$service:latest $image_name
    
    # Push to ACR
    docker push $image_name
    
    echo "$service image pushed to ACR: $image_name"
done

# Create Cosmos DB for MongoDB API
echo "Creating Cosmos DB account for MongoDB API..."
az cosmosdb create \
    --name $COSMOS_DB_ACCOUNT \
    --resource-group $RESOURCE_GROUP \
    --kind MongoDB \
    --capabilities EnableMongo \
    --default-consistency-level Eventual \
    --locations regionName=$LOCATION

# Create MongoDB database
echo "Creating MongoDB database: $COSMOS_DB_NAME"
az cosmosdb mongodb database create \
    --account-name $COSMOS_DB_ACCOUNT \
    --resource-group $RESOURCE_GROUP \
    --name $COSMOS_DB_NAME

# Create collection for telemetry data
az cosmosdb mongodb collection create \
    --account-name $COSMOS_DB_ACCOUNT \
    --resource-group $RESOURCE_GROUP \
    --database-name $COSMOS_DB_NAME \
    --name telemetries \
    --throughput 400

# Get MongoDB connection string
MONGODB_CONNECTION_STRING=$(az cosmosdb keys list \
    --name $COSMOS_DB_ACCOUNT \
    --resource-group $RESOURCE_GROUP \
    --type connection-strings \
    --query connectionStrings[0].connectionString \
    --output tsv)

# Create Azure IoT Hub for MQTT broker
echo "Creating Azure IoT Hub..."
az iot hub create \
    --name $IOT_HUB_NAME \
    --resource-group $RESOURCE_GROUP \
    --sku S1

# Get IoT Hub connection string
IOT_HUB_CONNECTION_STRING=$(az iot hub connection-string show \
    --hub-name $IOT_HUB_NAME \
    --resource-group $RESOURCE_GROUP \
    --query connectionString \
    --output tsv)

# Create Azure Container Apps environment
echo "Creating Container Apps environment..."
az containerapp env create \
    --name $ACA_ENV_NAME \
    --resource-group $RESOURCE_GROUP \
    --location $LOCATION

# Deploy each service to Azure Container Apps
echo "Deploying services to Azure Container Apps..."

# Deploy MongoDB service first
echo "Deploying backend service..."
az containerapp create \
    --name "${PROJECT_NAME}-backend" \
    --resource-group $RESOURCE_GROUP \
    --environment $ACA_ENV_NAME \
    --image "${ACR_NAME}.azurecr.io/${PROJECT_NAME}-backend:latest" \
    --registry-server "${ACR_NAME}.azurecr.io" \
    --env-vars "NODE_ENV=production" "PORT=3000" "MONGODB_URI=$MONGODB_CONNECTION_STRING" "MQTT_BROKER=$IOT_HUB_CONNECTION_STRING" "API_KEY=$API_KEY" \
    --target-port 3000 \
    --ingress external \
    --min-replicas 1 \
    --max-replicas 3

# Get the backend FQDN
BACKEND_FQDN=$(az containerapp show \
    --name "${PROJECT_NAME}-backend" \
    --resource-group $RESOURCE_GROUP \
    --query properties.configuration.ingress.fqdn \
    --output tsv)

echo "Deploying ML service..."
az containerapp create \
    --name "${PROJECT_NAME}-ml-service" \
    --resource-group $RESOURCE_GROUP \
    --environment $ACA_ENV_NAME \
    --image "${ACR_NAME}.azurecr.io/${PROJECT_NAME}-ml-service:latest" \
    --registry-server "${ACR_NAME}.azurecr.io" \
    --env-vars "MONGODB_URI=$MONGODB_CONNECTION_STRING" "BACKEND_API_URL=https://${BACKEND_FQDN}/api" "API_KEY=$API_KEY" "DEBUG=False" \
    --target-port 5001 \
    --ingress external \
    --min-replicas 1 \
    --max-replicas 3

# Get the ML service FQDN
ML_SERVICE_FQDN=$(az containerapp show \
    --name "${PROJECT_NAME}-ml-service" \
    --resource-group $RESOURCE_GROUP \
    --query properties.configuration.ingress.fqdn \
    --output tsv)

echo "Deploying frontend service..."
az containerapp create \
    --name "${PROJECT_NAME}-frontend" \
    --resource-group $RESOURCE_GROUP \
    --environment $ACA_ENV_NAME \
    --image "${ACR_NAME}.azurecr.io/${PROJECT_NAME}-frontend:latest" \
    --registry-server "${ACR_NAME}.azurecr.io" \
    --env-vars "VITE_API_URL=https://${BACKEND_FQDN}/api" "VITE_ML_SERVICE_URL=https://${ML_SERVICE_FQDN}" "VITE_UPDATE_INTERVAL=5000" "VITE_API_KEY=$API_KEY" \
    --target-port 80 \
    --ingress external \
    --min-replicas 1 \
    --max-replicas 3

# Get the frontend FQDN
FRONTEND_FQDN=$(az containerapp show \
    --name "${PROJECT_NAME}-frontend" \
    --resource-group $RESOURCE_GROUP \
    --query properties.configuration.ingress.fqdn \
    --output tsv)

echo "==================================================================="
echo "Deployment Completed!"
echo "==================================================================="
echo "The application is now deployed to Azure."
echo ""
echo "Frontend URL: https://$FRONTEND_FQDN"
echo "Backend API URL: https://$BACKEND_FQDN/api"
echo "ML Service URL: https://$ML_SERVICE_FQDN"
echo ""
echo "MongoDB Connection String: $MONGODB_CONNECTION_STRING"
echo "IoT Hub Connection String: $IOT_HUB_CONNECTION_STRING"
echo ""
echo "For the vehicle simulator, update your .env file with:"
echo "MQTT_BROKER=<IoT Hub hostname>"
echo "MQTT_PORT=8883"
echo "REST_API_URL=https://$BACKEND_FQDN/api/telemetry"
echo "API_KEY=$API_KEY"
echo "==================================================================="