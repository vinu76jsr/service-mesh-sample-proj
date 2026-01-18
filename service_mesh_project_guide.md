# Service Mesh Project: E-Commerce Microservices with Istio

## Project Overview
Build a simple e-commerce backend with 4 microservices running on Kubernetes (minikube) with Istio service mesh to demonstrate:
- Traffic management (canary deployments, A/B testing)
- Observability (distributed tracing, metrics)
- Service-to-service security (mTLS)
- Circuit breaking and fault injection

## Architecture

```
┌─────────────────────────────────────────────────┐
│                 Istio Service Mesh              │
│                                                 │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐ │
│  │ Frontend │───▶│ Products │───▶│ Inventory│ │
│  │ Service  │    │ Service  │    │ Service  │ │
│  └──────────┘    └──────────┘    └──────────┘ │
│       │                                        │
│       ▼                                        │
│  ┌──────────┐                                 │
│  │  Orders  │                                 │
│  │ Service  │                                 │
│  └──────────┘                                 │
└─────────────────────────────────────────────────┘
```

## Services

### 1. Frontend Service (Python/FastAPI)
- Aggregates data from other services
- Exposes REST API

### 2. Products Service (Python/FastAPI)
- Manages product catalog
- Returns product details

### 3. Inventory Service (Python/FastAPI)
- Manages stock levels
- Checks availability

### 4. Orders Service (Python/FastAPI)
- Processes orders
- Calls products and inventory services

## Prerequisites

```bash
# Install KVM/libvirt for virtualization
sudo dnf install -y @virtualization curl git
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt $USER

# Install Docker (used inside minikube VM)
sudo dnf install -y docker
sudo systemctl enable --now docker
sudo usermod -aG docker $USER

# Log out and back in for group changes, then continue:

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Install istioctl
curl -L https://istio.io/downloadIstio | sh -
cd istio-*
sudo cp bin/istioctl /usr/local/bin/
```

## Step-by-Step Implementation

### Step 1: Setup Kubernetes Cluster

```bash
# Start minikube with KVM driver
minikube start --driver=kvm2 --memory=8192 --cpus=4

# Verify cluster
kubectl get nodes
```

### Step 2: Install Istio

```bash
# Install Istio with demo profile
istioctl install --set profile=demo -y

# Enable automatic sidecar injection
kubectl label namespace default istio-injection=enabled

# Install Istio addons (Prometheus, Grafana, Kiali, Jaeger)
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/prometheus.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/grafana.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/kiali.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/jaeger.yaml
```

### Step 3: Build Microservices

I'll provide Python code for each service below.

## Service Mesh Features to Implement

### Feature 1: Traffic Management
- **Canary Deployment**: Deploy v2 of products service, route 10% traffic to it
- **A/B Testing**: Route traffic based on user headers

### Feature 2: Observability
- **Distributed Tracing**: Use Jaeger to trace requests across services
- **Metrics**: View service metrics in Grafana
- **Service Graph**: Visualize service dependencies in Kiali

### Feature 3: Resilience
- **Circuit Breaking**: Configure circuit breaker for inventory service
- **Retry Logic**: Auto-retry failed requests
- **Timeout Management**: Set request timeouts

### Feature 4: Security
- **mTLS**: Enable mutual TLS between services
- **Authorization**: Implement service-to-service authorization policies

## Learning Outcomes

1. Understanding service mesh architecture
2. Traffic management without changing application code
3. Observability in distributed systems
4. Security best practices in microservices
5. Resilience patterns (circuit breaking, retries)

## Estimated Time
- Setup: 1-2 hours
- Service development: 3-4 hours
- Istio configuration: 2-3 hours
- Testing and exploration: 2-3 hours

**Total: 8-12 hours** (perfect weekend project!)

## Alternative: Linkerd (Lightweight Option)

If you want something lighter than Istio:

```bash
# Install Linkerd CLI
curl --proto '=https' --tlsv1.2 -sSfL https://run.linkerd.io/install | sh
export PATH=$PATH:~/.linkerd2/bin

# Install Linkerd
linkerd install --crds | kubectl apply -f -
linkerd install | kubectl apply -f -
linkerd check

# Enable auto-injection
kubectl annotate namespace default linkerd.io/inject=enabled
```

Linkerd is simpler and uses fewer resources, making it ideal for local development.

## Next Steps

Would you like me to:
1. Generate the complete Python microservices code?
2. Create Kubernetes deployment manifests?
3. Provide Istio configuration examples (VirtualServices, DestinationRules)?
4. Build a step-by-step tutorial with specific commands?

Let me know what you'd like to start with!
