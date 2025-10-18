#!/bin/bash
#
# GCP Deployment Script for IoT-Enabled Vehicle Monitoring Dashboard
# This script automates the deployment of the application to Google Cloud Platform.
#

set -e

echo "=================== GCP Deployment Script ==================="
echo "This script will deploy the IoT-Enabled Vehicle Monitoring Dashboard to Google Cloud Platform."
echo "Prerequisites: gcloud CLI, Docker, and jq should be installed."
echo "============================================================"

# Check for required tools
if ! command -v gcloud &> /dev/null; then
    echo "Error: gcloud CLI is not installed. Please install it first."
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
REGION="us-central1"  # Change this to your preferred GCP region
API_KEY="secure-api-key-for-production"

# Prompt for GCP project ID
read -p "Enter your GCP project ID: " PROJECT_ID

# Check if the user is already logged in, if not, login
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q "@"; then
    echo "Please log in to your Google Cloud account..."
    gcloud auth login
fi

# Set the GCP project
echo "Setting GCP project: $PROJECT_ID"
gcloud config set project $PROJECT_ID

# Enable required APIs
echo "Enabling required GCP APIs..."
gcloud services enable container.googleapis.com \
                       cloudbuild.googleapis.com \
                       artifactregistry.googleapis.com \
                       run.googleapis.com \
                       mongodb.googleapis.com \
                       pubsub.googleapis.com \
                       cloudiot.googleapis.com

# Create Artifact Registry repository
echo "Creating Artifact Registry repository..."
gcloud artifacts repositories create ${PROJECT_NAME}-repo \
    --repository-format=docker \
    --location=$REGION \
    --description="Docker repository for Vehicle Monitoring Dashboard"

# Configure Docker to use the gcloud command-line tool as a credential helper
echo "Configuring Docker authentication..."
gcloud auth configure-docker ${REGION}-docker.pkg.dev

# Build and push Docker images to Artifact Registry
echo "Building and pushing Docker images..."
for service in backend frontend ml-service; do
    echo "Processing $service..."
    image_uri="${REGION}-docker.pkg.dev/${PROJECT_ID}/${PROJECT_NAME}-repo/${PROJECT_NAME}-${service}:latest"
    
    # Tag the existing Docker image
    docker tag iot-enabledvehiclemonitoringdashboard-$service:latest $image_uri
    
    # Push to Artifact Registry
    docker push $image_uri
    
    echo "$service image pushed to Artifact Registry: $image_uri"
done

# Create MongoDB Atlas cluster using gcloud beta services
echo "Creating MongoDB Atlas cluster..."
echo "Note: This requires a MongoDB Atlas account linked to GCP. As a fallback, we'll use a VM with MongoDB."

# Create a GCE VM for MongoDB (as a fallback option)
MONGODB_VM_NAME="${PROJECT_NAME}-mongodb"
echo "Creating a VM for MongoDB: $MONGODB_VM_NAME"
gcloud compute instances create $MONGODB_VM_NAME \
    --zone=${REGION}-a \
    --machine-type=e2-medium \
    --image-family=ubuntu-2004-lts \
    --image-project=ubuntu-os-cloud \
    --metadata=startup-script='#! /bin/bash
apt-get update
apt-get install -y gnupg curl
curl -fsSL https://pgp.mongodb.com/server-6.0.asc | gpg -o /usr/share/keyrings/mongodb-server-6.0.gpg --dearmor
echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-6.0.gpg ] https://repo.mongodb.org/apt/ubuntu focal/mongodb-org/6.0 multiverse" | tee /etc/apt/sources.list.d/mongodb-org-6.0.list
apt-get update
apt-get install -y mongodb-org
systemctl start mongod
systemctl enable mongod
sed -i "s/bindIp: 127.0.0.1/bindIp: 0.0.0.0/" /etc/mongod.conf
systemctl restart mongod
'

# Wait for MongoDB to be ready
echo "Waiting for MongoDB to be ready..."
sleep 30

# Get MongoDB VM's external IP
MONGODB_IP=$(gcloud compute instances describe $MONGODB_VM_NAME --zone=${REGION}-a --format="get(networkInterfaces[0].accessConfigs[0].natIP)")
MONGODB_URI="mongodb://${MONGODB_IP}:27017/vehicle_monitoring"

# Create a GCE VM for MQTT broker
MQTT_VM_NAME="${PROJECT_NAME}-mqtt"
echo "Creating a VM for MQTT broker: $MQTT_VM_NAME"
gcloud compute instances create $MQTT_VM_NAME \
    --zone=${REGION}-a \
    --machine-type=e2-micro \
    --image-family=ubuntu-2004-lts \
    --image-project=ubuntu-os-cloud \
    --metadata=startup-script='#! /bin/bash
apt-get update
apt-get install -y mosquitto mosquitto-clients
echo "listener 1883" >> /etc/mosquitto/mosquitto.conf
echo "allow_anonymous true" >> /etc/mosquitto/mosquitto.conf
systemctl restart mosquitto
'

# Get MQTT broker VM's external IP
MQTT_IP=$(gcloud compute instances describe $MQTT_VM_NAME --zone=${REGION}-a --format="get(networkInterfaces[0].accessConfigs[0].natIP)")
MQTT_BROKER="mqtt://${MQTT_IP}:1883"

# Deploy to Cloud Run
echo "Deploying services to Cloud Run..."

# Deploy backend service
echo "Deploying backend service..."
gcloud run deploy ${PROJECT_NAME}-backend \
    --image=${REGION}-docker.pkg.dev/${PROJECT_ID}/${PROJECT_NAME}-repo/${PROJECT_NAME}-backend:latest \
    --region=$REGION \
    --platform=managed \
    --allow-unauthenticated \
    --set-env-vars="NODE_ENV=production,PORT=3000,MONGODB_URI=${MONGODB_URI},MQTT_BROKER=${MQTT_BROKER},API_KEY=${API_KEY}"

# Get the backend URL
BACKEND_URL=$(gcloud run services describe ${PROJECT_NAME}-backend --platform=managed --region=$REGION --format="value(status.url)")

# Deploy ML service
echo "Deploying ML service..."
gcloud run deploy ${PROJECT_NAME}-ml-service \
    --image=${REGION}-docker.pkg.dev/${PROJECT_ID}/${PROJECT_NAME}-repo/${PROJECT_NAME}-ml-service:latest \
    --region=$REGION \
    --platform=managed \
    --allow-unauthenticated \
    --set-env-vars="MONGODB_URI=${MONGODB_URI},BACKEND_API_URL=${BACKEND_URL}/api,API_KEY=${API_KEY},DEBUG=False"

# Get the ML service URL
ML_SERVICE_URL=$(gcloud run services describe ${PROJECT_NAME}-ml-service --platform=managed --region=$REGION --format="value(status.url)")

# Deploy frontend service
echo "Deploying frontend service..."
gcloud run deploy ${PROJECT_NAME}-frontend \
    --image=${REGION}-docker.pkg.dev/${PROJECT_ID}/${PROJECT_NAME}-repo/${PROJECT_NAME}-frontend:latest \
    --region=$REGION \
    --platform=managed \
    --allow-unauthenticated \
    --set-env-vars="VITE_API_URL=${BACKEND_URL}/api,VITE_ML_SERVICE_URL=${ML_SERVICE_URL},VITE_UPDATE_INTERVAL=5000,VITE_API_KEY=${API_KEY}"

# Get the frontend URL
FRONTEND_URL=$(gcloud run services describe ${PROJECT_NAME}-frontend --platform=managed --region=$REGION --format="value(status.url)")

# Configure firewall rules for MongoDB and MQTT
echo "Configuring firewall rules..."
gcloud compute firewall-rules create ${PROJECT_NAME}-mongodb-rule \
    --allow=tcp:27017 \
    --description="Allow MongoDB traffic" \
    --direction=INGRESS \
    --target-tags=http-server

gcloud compute firewall-rules create ${PROJECT_NAME}-mqtt-rule \
    --allow=tcp:1883 \
    --description="Allow MQTT traffic" \
    --direction=INGRESS \
    --target-tags=http-server

# Tag the VMs to apply firewall rules
gcloud compute instances add-tags $MONGODB_VM_NAME --tags=http-server --zone=${REGION}-a
gcloud compute instances add-tags $MQTT_VM_NAME --tags=http-server --zone=${REGION}-a

echo "==================================================================="
echo "Deployment Completed!"
echo "==================================================================="
echo "The application is now deployed to Google Cloud Platform."
echo ""
echo "Frontend URL: $FRONTEND_URL"
echo "Backend API URL: $BACKEND_URL/api"
echo "ML Service URL: $ML_SERVICE_URL"
echo ""
echo "MongoDB VM IP: $MONGODB_IP"
echo "MongoDB URI: $MONGODB_URI"
echo ""
echo "MQTT Broker VM IP: $MQTT_IP"
echo "MQTT Broker URI: $MQTT_BROKER"
echo ""
echo "For the vehicle simulator, update your .env file with:"
echo "MQTT_BROKER=$MQTT_IP"
echo "MQTT_PORT=1883"
echo "REST_API_URL=$BACKEND_URL/api/telemetry"
echo "API_KEY=$API_KEY"
echo "==================================================================="