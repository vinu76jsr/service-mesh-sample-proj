#!/bin/bash

# Build script for all microservices
# This builds container images using docker inside minikube KVM

set -e

echo "Starting build process..."

# Set minikube docker env (for KVM driver)
eval $(minikube -p minikube docker-env)

SERVICES=("frontend" "products" "inventory" "orders")

for service in "${SERVICES[@]}"; do
    echo "Building $service service..."
    cd services/$service
    docker build -t $service-service:v1 -f ../Dockerfile .
    cd ../..
    echo "✓ $service-service:v1 built successfully"
done

echo ""
echo "All services built successfully!"
echo ""
echo "Images:"
docker images | grep -E "frontend-service|products-service|inventory-service|orders-service"
