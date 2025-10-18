#!/bin/bash
#
# AWS Deployment Script for IoT-Enabled Vehicle Monitoring Dashboard
# This script automates the deployment of the application to AWS.
#

set -e

echo "=================== AWS Deployment Script ==================="
echo "This script will deploy the IoT-Enabled Vehicle Monitoring Dashboard to AWS."
echo "Prerequisites: AWS CLI, Docker, and jq should be installed."
echo "============================================================="

# Check for required tools
if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed. Please install it first."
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
AWS_REGION="us-east-1"  # Change this to your preferred AWS region
ECR_REPOSITORY_PREFIX="vehicle-monitoring"
ECS_CLUSTER_NAME="vehicle-monitoring-cluster"
VPC_CIDR="10.0.0.0/16"
SUBNET1_CIDR="10.0.1.0/24"
SUBNET2_CIDR="10.0.2.0/24"

# Prompt for AWS profile
read -p "Enter AWS profile name (or leave empty for default): " AWS_PROFILE
if [ -n "$AWS_PROFILE" ]; then
    export AWS_PROFILE
    echo "Using AWS profile: $AWS_PROFILE"
else
    echo "Using default AWS profile"
fi

# Log in to AWS ECR
echo "Logging in to Amazon ECR..."
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com

# Create ECR repositories if they don't exist
for service in backend frontend ml-service; do
    repo_name="$ECR_REPOSITORY_PREFIX-$service"
    
    if ! aws ecr describe-repositories --repository-names $repo_name --region $AWS_REGION &> /dev/null; then
        echo "Creating ECR repository: $repo_name"
        aws ecr create-repository --repository-name $repo_name --region $AWS_REGION
    else
        echo "ECR repository $repo_name already exists"
    fi
    
    # Tag and push images to ECR
    echo "Tagging and pushing $service image to ECR..."
    aws_account_id=$(aws sts get-caller-identity --query Account --output text)
    ecr_repo_uri="$aws_account_id.dkr.ecr.$AWS_REGION.amazonaws.com/$repo_name"
    
    docker tag iot-enabledvehiclemonitoringdashboard-$service:latest $ecr_repo_uri:latest
    docker push $ecr_repo_uri:latest
    
    echo "$service image pushed to ECR: $ecr_repo_uri:latest"
done

# Create an ECS cluster if it doesn't exist
if ! aws ecs describe-clusters --clusters $ECS_CLUSTER_NAME --region $AWS_REGION | jq -e '.clusters[] | select(.clusterName=="'$ECS_CLUSTER_NAME'")' &> /dev/null; then
    echo "Creating ECS cluster: $ECS_CLUSTER_NAME"
    aws ecs create-cluster --cluster-name $ECS_CLUSTER_NAME --region $AWS_REGION
else
    echo "ECS cluster $ECS_CLUSTER_NAME already exists"
fi

# Create VPC, subnets, and security groups for the application
echo "Setting up VPC and networking..."
vpc_id=$(aws ec2 create-vpc --cidr-block $VPC_CIDR --query 'Vpc.VpcId' --output text --region $AWS_REGION)
aws ec2 create-tags --resources $vpc_id --tags Key=Name,Value=$PROJECT_NAME-vpc --region $AWS_REGION
aws ec2 modify-vpc-attribute --vpc-id $vpc_id --enable-dns-hostnames --region $AWS_REGION

# Create Internet Gateway
igw_id=$(aws ec2 create-internet-gateway --query 'InternetGateway.InternetGatewayId' --output text --region $AWS_REGION)
aws ec2 create-tags --resources $igw_id --tags Key=Name,Value=$PROJECT_NAME-igw --region $AWS_REGION
aws ec2 attach-internet-gateway --vpc-id $vpc_id --internet-gateway-id $igw_id --region $AWS_REGION

# Create subnets
subnet1_id=$(aws ec2 create-subnet --vpc-id $vpc_id --cidr-block $SUBNET1_CIDR --availability-zone ${AWS_REGION}a --query 'Subnet.SubnetId' --output text --region $AWS_REGION)
subnet2_id=$(aws ec2 create-subnet --vpc-id $vpc_id --cidr-block $SUBNET2_CIDR --availability-zone ${AWS_REGION}b --query 'Subnet.SubnetId' --output text --region $AWS_REGION)

aws ec2 create-tags --resources $subnet1_id --tags Key=Name,Value=$PROJECT_NAME-subnet-1 --region $AWS_REGION
aws ec2 create-tags --resources $subnet2_id --tags Key=Name,Value=$PROJECT_NAME-subnet-2 --region $AWS_REGION

# Create a route table and add routes
rtb_id=$(aws ec2 create-route-table --vpc-id $vpc_id --query 'RouteTable.RouteTableId' --output text --region $AWS_REGION)
aws ec2 create-tags --resources $rtb_id --tags Key=Name,Value=$PROJECT_NAME-rtb --region $AWS_REGION
aws ec2 create-route --route-table-id $rtb_id --destination-cidr-block 0.0.0.0/0 --gateway-id $igw_id --region $AWS_REGION
aws ec2 associate-route-table --subnet-id $subnet1_id --route-table-id $rtb_id --region $AWS_REGION
aws ec2 associate-route-table --subnet-id $subnet2_id --route-table-id $rtb_id --region $AWS_REGION

# Create security group
sg_id=$(aws ec2 create-security-group --group-name $PROJECT_NAME-sg --description "$PROJECT_NAME security group" --vpc-id $vpc_id --query 'GroupId' --output text --region $AWS_REGION)
aws ec2 create-tags --resources $sg_id --tags Key=Name,Value=$PROJECT_NAME-sg --region $AWS_REGION

# Allow HTTP/HTTPS traffic
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 80 --cidr 0.0.0.0/0 --region $AWS_REGION
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 443 --cidr 0.0.0.0/0 --region $AWS_REGION
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 1883 --cidr 0.0.0.0/0 --region $AWS_REGION  # MQTT port
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 3000 --cidr 0.0.0.0/0 --region $AWS_REGION  # Backend API port
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 5001 --cidr 0.0.0.0/0 --region $AWS_REGION  # ML Service port
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 5173 --cidr 0.0.0.0/0 --region $AWS_REGION  # Frontend port
aws ec2 authorize-security-group-ingress --group-id $sg_id --protocol tcp --port 27017 --cidr 0.0.0.0/0 --region $AWS_REGION  # MongoDB port

# Create MongoDB DocumentDB cluster
echo "Creating MongoDB DocumentDB cluster..."
db_subnet_group_name="$PROJECT_NAME-db-subnet-group"
db_cluster_id="$PROJECT_NAME-docdb"

aws docdb create-db-subnet-group \
    --db-subnet-group-name $db_subnet_group_name \
    --db-subnet-group-description "$PROJECT_NAME DocumentDB Subnet Group" \
    --subnet-ids $subnet1_id $subnet2_id \
    --region $AWS_REGION || true  # Ignore if it already exists

aws docdb create-db-cluster \
    --db-cluster-identifier $db_cluster_id \
    --engine docdb \
    --master-username dbadmin \
    --master-user-password "Password123!" \
    --vpc-security-group-ids $sg_id \
    --db-subnet-group-name $db_subnet_group_name \
    --region $AWS_REGION || true  # Ignore if it already exists

# Create task definitions for ECS
echo "Creating ECS task definitions..."
aws_account_id=$(aws sts get-caller-identity --query Account --output text)

# Generate task definitions JSON for each service
cat > backend-task-def.json <<EOL
{
  "family": "${PROJECT_NAME}-backend",
  "networkMode": "awsvpc",
  "executionRoleArn": "arn:aws:iam::${aws_account_id}:role/ecsTaskExecutionRole",
  "containerDefinitions": [
    {
      "name": "backend",
      "image": "${aws_account_id}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY_PREFIX}-backend:latest",
      "essential": true,
      "portMappings": [
        {
          "containerPort": 3000,
          "hostPort": 3000,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {
          "name": "NODE_ENV",
          "value": "production"
        },
        {
          "name": "PORT",
          "value": "3000"
        },
        {
          "name": "MONGODB_URI",
          "value": "mongodb://dbadmin:Password123!@${db_cluster_id}.cluster-xxxxxxxxxxxx.${AWS_REGION}.docdb.amazonaws.com:27017/vehicle_monitoring?retryWrites=false"
        },
        {
          "name": "API_KEY",
          "value": "secure-api-key-for-production"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/${PROJECT_NAME}-backend",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ],
  "requiresCompatibilities": [
    "FARGATE"
  ],
  "cpu": "256",
  "memory": "512"
}
EOL

# Register the task definition
echo "Registering ECS task definitions..."
aws ecs register-task-definition --cli-input-json file://backend-task-def.json --region $AWS_REGION

# Create ECS services
echo "Creating ECS services..."
aws ecs create-service \
    --cluster $ECS_CLUSTER_NAME \
    --service-name "${PROJECT_NAME}-backend" \
    --task-definition "${PROJECT_NAME}-backend" \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[$subnet1_id,$subnet2_id],securityGroups=[$sg_id],assignPublicIp=ENABLED}" \
    --region $AWS_REGION || true  # Ignore if it already exists

echo "==================================================================="
echo "Deployment Completed!"
echo "==================================================================="
echo "The application is now being deployed to AWS."
echo "It may take a few minutes for all services to start."
echo ""
echo "MongoDB DocumentDB Endpoint: $db_cluster_id.cluster-xxxxxxxxxxxx.${AWS_REGION}.docdb.amazonaws.com:27017"
echo "Check ECS service status: aws ecs describe-services --cluster $ECS_CLUSTER_NAME --services ${PROJECT_NAME}-backend --region $AWS_REGION"
echo ""
echo "Note: You will need to create a load balancer and configure DNS for public access."
echo "See the DEPLOYMENT.md file for more information."
echo "==================================================================="