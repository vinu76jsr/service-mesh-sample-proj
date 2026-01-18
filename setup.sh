#!/bin/bash

# Service Mesh E-Commerce Project - Automated Setup
# This script automates the entire setup process

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Service Mesh E-Commerce Project Setup ===${NC}"
echo ""

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${YELLOW}[1/8] Checking prerequisites...${NC}"
MISSING_DEPS=0

if ! command_exists virsh; then
    echo -e "${RED}✗ libvirt not found (required for KVM)${NC}"
    echo "  Install with: sudo dnf install -y @virtualization"
    MISSING_DEPS=1
fi

if ! command_exists docker; then
    echo -e "${RED}✗ docker not found${NC}"
    echo "  Install with: sudo dnf install -y docker && sudo systemctl enable --now docker"
    MISSING_DEPS=1
fi

if ! command_exists kubectl; then
    echo -e "${RED}✗ kubectl not found${NC}"
    echo "  Install with: curl -LO https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl && sudo install kubectl /usr/local/bin/"
    MISSING_DEPS=1
fi

if ! command_exists minikube; then
    echo -e "${RED}✗ minikube not found${NC}"
    echo "  Install with: curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64 && sudo install minikube-linux-amd64 /usr/local/bin/minikube"
    MISSING_DEPS=1
fi

if ! command_exists istioctl; then
    echo -e "${RED}✗ istioctl not found${NC}"
    echo "  Install with: curl -L https://istio.io/downloadIstio | sh - && sudo cp istio-*/bin/istioctl /usr/local/bin/"
    MISSING_DEPS=1
fi

if [ $MISSING_DEPS -eq 1 ]; then
    echo -e "${RED}Please install missing dependencies and run again${NC}"
    exit 1
fi

echo -e "${GREEN}✓ All prerequisites installed${NC}"
echo ""

# Start minikube
echo -e "${YELLOW}[2/8] Starting Minikube cluster...${NC}"
if minikube status &>/dev/null; then
    echo -e "${GREEN}✓ Minikube already running${NC}"
else
    minikube start --driver=kvm2 --cpus=4 --memory=8192
    echo -e "${GREEN}✓ Minikube started${NC}"
fi
echo ""

# Install Istio
echo -e "${YELLOW}[3/8] Installing Istio...${NC}"
if kubectl get namespace istio-system &>/dev/null; then
    echo -e "${GREEN}✓ Istio already installed${NC}"
else
    istioctl install --set profile=demo -y
    echo -e "${GREEN}✓ Istio installed${NC}"
fi

# Enable sidecar injection
kubectl label namespace default istio-injection=enabled --overwrite
echo -e "${GREEN}✓ Sidecar injection enabled${NC}"
echo ""

# Install observability addons
echo -e "${YELLOW}[4/8] Installing observability addons...${NC}"
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/prometheus.yaml 2>/dev/null || true
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/grafana.yaml 2>/dev/null || true
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/kiali.yaml 2>/dev/null || true
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/jaeger.yaml 2>/dev/null || true
echo -e "${GREEN}✓ Observability addons installed${NC}"
echo ""

# Wait for Istio to be ready
echo -e "${YELLOW}[5/8] Waiting for Istio to be ready...${NC}"
kubectl wait --for=condition=available --timeout=300s deployment/istiod -n istio-system
kubectl wait --for=condition=available --timeout=300s deployment/kiali -n istio-system 2>/dev/null || true
echo -e "${GREEN}✓ Istio is ready${NC}"
echo ""

# Build container images
echo -e "${YELLOW}[6/8] Building container images...${NC}"
eval $(minikube -p minikube docker-env)

SERVICES=("frontend" "products" "inventory" "orders")
for service in "${SERVICES[@]}"; do
    echo "  Building $service-service..."
    cd services/$service
    docker build -t $service-service:v1 -f ../Dockerfile . -q
    cd ../..
done
echo -e "${GREEN}✓ All images built${NC}"
echo ""

# Deploy services
echo -e "${YELLOW}[7/8] Deploying services to Kubernetes...${NC}"
kubectl apply -f k8s/products-deployment.yaml
kubectl apply -f k8s/inventory-deployment.yaml
kubectl apply -f k8s/orders-deployment.yaml
kubectl apply -f k8s/frontend-deployment.yaml
echo -e "${GREEN}✓ Services deployed${NC}"
echo ""

# Wait for deployments
echo -e "${YELLOW}[8/8] Waiting for all pods to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=frontend --timeout=300s
kubectl wait --for=condition=ready pod -l app=products --timeout=300s
kubectl wait --for=condition=ready pod -l app=inventory --timeout=300s
kubectl wait --for=condition=ready pod -l app=orders --timeout=300s
echo -e "${GREEN}✓ All pods are ready${NC}"
echo ""

# Get status
echo -e "${GREEN}=== Setup Complete! ===${NC}"
echo ""
echo "Pod Status:"
kubectl get pods
echo ""

# Get ingress URL
GATEWAY_IP=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -z "$GATEWAY_IP" ]; then
    GATEWAY_IP=$(minikube ip)
fi

echo -e "${GREEN}Application URL: http://$GATEWAY_IP${NC}"
echo ""
echo "Test the application:"
echo "  curl http://$GATEWAY_IP/"
echo "  curl http://$GATEWAY_IP/api/products"
echo ""
echo "Access observability tools:"
echo "  Kiali:      istioctl dashboard kiali (http://localhost:20001)"
echo "  Jaeger:     istioctl dashboard jaeger (http://localhost:16686)"
echo "  Grafana:    istioctl dashboard grafana (http://localhost:3000)"
echo "  Prometheus: istioctl dashboard prometheus (http://localhost:9090)"
echo ""
echo "In another terminal, run 'minikube tunnel' to enable LoadBalancer access"
echo ""
echo -e "${YELLOW}Check README.md for advanced features and examples${NC}"
