# Service Mesh E-Commerce Project - Complete Guide

## What is a Service Mesh?

A **service mesh** is a dedicated infrastructure layer that handles service-to-service communication in a microservices architecture. Instead of embedding networking logic (retries, timeouts, encryption) in your application code, a service mesh handles it transparently.

### How It Works

```
┌─────────────────────────────────────────────────────────────┐
│                        Your Application                      │
│  ┌─────────────┐              ┌─────────────┐               │
│  │   Service A │              │   Service B │               │
│  │  (your code)│              │  (your code)│               │
│  └──────┬──────┘              └──────┬──────┘               │
│         │                            │                       │
│  ┌──────▼──────┐              ┌──────▼──────┐               │
│  │ Sidecar     │◄────────────►│ Sidecar     │               │
│  │ Proxy       │   encrypted  │ Proxy       │               │
│  │ (Envoy)     │    traffic   │ (Envoy)     │               │
│  └─────────────┘              └─────────────┘               │
│                                                              │
│  The sidecar proxies intercept ALL traffic automatically    │
└─────────────────────────────────────────────────────────────┘
```

**Istio** injects a sidecar proxy (Envoy) into each pod. This proxy:
- Intercepts all inbound/outbound traffic
- Encrypts communication (mTLS) automatically
- Collects metrics and traces
- Enforces traffic policies (retries, timeouts, circuit breakers)

### Why Use a Service Mesh?

| Without Service Mesh | With Service Mesh (Istio) |
|---------------------|---------------------------|
| Retry logic in every service | Automatic retries via config |
| Manual TLS certificate management | Automatic mTLS everywhere |
| Custom metrics instrumentation | Built-in observability |
| Circuit breaker libraries in code | Declarative circuit breakers |
| Load balancing logic in app | Intelligent load balancing |

### Key Concepts

| Term | Definition |
|------|------------|
| **Sidecar** | A proxy container that runs alongside your app container in the same pod |
| **VirtualService** | Defines how requests are routed to a service (traffic rules) |
| **DestinationRule** | Defines policies for traffic after routing (load balancing, connection pools) |
| **Gateway** | Manages inbound traffic to the mesh (like an ingress controller) |
| **mTLS** | Mutual TLS - both client and server verify each other's certificates |
| **Circuit Breaker** | Stops sending traffic to failing services to prevent cascade failures |

## Quick Start

### Prerequisites Installation

```bash
# Install KVM/libvirt (virtualization)
sudo dnf install -y @virtualization
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt $USER

# Install docker
sudo dnf install -y docker
sudo systemctl enable --now docker
sudo usermod -aG docker $USER

# Log out and back in for group changes to take effect, then continue:

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/

# Install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Install istioctl
curl -L https://istio.io/downloadIstio | sh -
cd istio-*/bin
sudo cp istioctl /usr/local/bin/
cd ../..
```

### Step 1: Start Minikube

```bash
# Start minikube with KVM driver
minikube start --driver=kvm2 --cpus=4 --memory=8192

# Verify cluster is running
kubectl get nodes

# Enable minikube tunnel (keep this running in a separate terminal)
minikube tunnel
```

### Step 2: Install Istio

```bash
# Install Istio with demo profile
istioctl install --set profile=demo -y

# Verify installation
kubectl get pods -n istio-system

# Enable automatic sidecar injection for default namespace
kubectl label namespace default istio-injection=enabled

# Install observability addons
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/prometheus.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/grafana.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/kiali.yaml
kubectl apply -f https://raw.githubusercontent.com/istio/istio/release-1.20/samples/addons/jaeger.yaml

# Wait for addons to be ready
kubectl rollout status deployment/kiali -n istio-system
```

### Step 3: Build Container Images

```bash
# Make build script executable
chmod +x build.sh

# Build all service images
./build.sh

# Verify images were built (inside minikube's docker)
eval $(minikube docker-env)
docker images | grep -E "service:v1"
```

### Step 4: Deploy Services

```bash
# Deploy all services
kubectl apply -f k8s/products-deployment.yaml
kubectl apply -f k8s/inventory-deployment.yaml
kubectl apply -f k8s/orders-deployment.yaml
kubectl apply -f k8s/frontend-deployment.yaml

# Wait for all pods to be ready
kubectl wait --for=condition=ready pod -l app=frontend --timeout=300s
kubectl wait --for=condition=ready pod -l app=products --timeout=300s
kubectl wait --for=condition=ready pod -l app=inventory --timeout=300s
kubectl wait --for=condition=ready pod -l app=orders --timeout=300s

# Check pod status
kubectl get pods

# Verify Istio sidecars are injected (should see 2/2 READY)
kubectl get pods -o wide
```

### Step 5: Access the Application

```bash
# Get the ingress gateway URL
export GATEWAY_URL=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# If minikube tunnel is running, use:
export GATEWAY_URL=$(minikube ip)

# Test the frontend
curl http://$GATEWAY_URL/

# Get all products
curl http://$GATEWAY_URL/api/products

# Get specific product
curl http://$GATEWAY_URL/api/products/1

# Check inventory
curl http://$GATEWAY_URL/api/inventory/1
```

### Step 6: Create a Test Order

```bash
# Create an order
curl -X POST http://$GATEWAY_URL/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {"product_id": "1", "quantity": 2},
      {"product_id": "2", "quantity": 1}
    ]
  }'

# List all orders
curl http://$GATEWAY_URL/api/orders

# Get specific order
curl http://$GATEWAY_URL/api/orders/1
```

## Observability Tools

### 1. Kiali (Service Mesh Dashboard)

```bash
# Open Kiali dashboard
istioctl dashboard kiali

# Or use port-forward
kubectl port-forward -n istio-system svc/kiali 20001:20001

# Access at: http://localhost:20001
# Username: admin, Password: admin (for demo profile)
```

**What to explore in Kiali:**
- Graph view of service interactions
- Traffic flow visualization
- Service health metrics
- Configuration validation

### 2. Jaeger (Distributed Tracing)

```bash
# Open Jaeger dashboard
istioctl dashboard jaeger

# Or use port-forward
kubectl port-forward -n istio-system svc/tracing 16686:16686

# Access at: http://localhost:16686
```

**What to explore:**
- End-to-end request traces
- Latency analysis
- Service dependencies
- Error tracking

### 3. Grafana (Metrics Dashboard)

```bash
# Open Grafana dashboard
istioctl dashboard grafana

# Or use port-forward
kubectl port-forward -n istio-system svc/grafana 3000:3000

# Access at: http://localhost:3000
```

**Pre-built Istio dashboards:**
- Istio Service Dashboard
- Istio Workload Dashboard
- Istio Mesh Dashboard
- Istio Control Plane Dashboard

### 4. Prometheus (Metrics)

```bash
# Open Prometheus
istioctl dashboard prometheus

# Access at: http://localhost:9090
```

## Advanced Features

### 1. Canary Deployment

Deploy v2 of products service with new features:

```bash
# Create v2 deployment (modify the version label)
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: products-v2
  labels:
    app: products
    version: v2
spec:
  replicas: 1
  selector:
    matchLabels:
      app: products
      version: v2
  template:
    metadata:
      labels:
        app: products
        version: v2
    spec:
      containers:
      - name: products
        image: products-service:v1
        imagePullPolicy: Never
        ports:
        - containerPort: 8001
        env:
        - name: PORT
          value: "8001"
        - name: SERVICE_VERSION
          value: "v2"
EOF

# Apply traffic split (90% v1, 10% v2)
kubectl apply -f istio/traffic-management.yaml

# Test the canary - make multiple requests and check version
for i in {1..20}; do
  curl -s http://$GATEWAY_URL/api/products | jq .version
  sleep 0.5
done
```

### 2. Circuit Breaker Testing

```bash
# Apply circuit breaker configuration
kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1beta1
kind: DestinationRule
metadata:
  name: inventory-circuit-breaker
spec:
  host: inventory-service
  trafficPolicy:
    connectionPool:
      tcp:
        maxConnections: 1
      http:
        http1MaxPendingRequests: 1
        maxRequestsPerConnection: 1
    outlierDetection:
      consecutiveErrors: 1
      interval: 1s
      baseEjectionTime: 3m
      maxEjectionPercent: 100
EOF

# Generate load to trigger circuit breaker
for i in {1..100}; do
  curl -s http://$GATEWAY_URL/api/inventory/1 &
done

# Check Kiali to see circuit breaker in action
```

### 3. Fault Injection

```bash
# Inject 5s delay for 50% of requests
kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: products-fault
spec:
  hosts:
  - products-service
  http:
  - fault:
      delay:
        percentage:
          value: 50.0
        fixedDelay: 5s
    route:
    - destination:
        host: products-service
EOF

# Test the delay
time curl http://$GATEWAY_URL/api/products

# Remove fault injection
kubectl delete virtualservice products-fault
```

### 4. Enable mTLS

```bash
# Enable strict mTLS for all services
kubectl apply -f - <<EOF
apiVersion: security.istio.io/v1beta1
kind: PeerAuthentication
metadata:
  name: default
  namespace: default
spec:
  mtls:
    mode: STRICT
EOF

# Verify mTLS is enabled
istioctl proxy-config secret -n default <pod-name> | grep ROOTCA
```

## Generate Load for Testing

```bash
# Install hey (HTTP load generator)
sudo dnf install -y golang
go install github.com/rakyll/hey@latest

# Generate load
~/go/bin/hey -z 30s -c 10 http://$GATEWAY_URL/api/products

# Or use simple bash loop
while true; do
  curl -s http://$GATEWAY_URL/api/products > /dev/null
  curl -s http://$GATEWAY_URL/api/inventory/1 > /dev/null
  sleep 0.1
done
```

## Monitoring and Troubleshooting

### Check Service Mesh Status

```bash
# Check Istio installation
istioctl verify-install

# Check proxy status
istioctl proxy-status

# Get envoy configuration
istioctl proxy-config cluster <pod-name> -n default

# Check logs
kubectl logs -l app=products -c products
kubectl logs -l app=products -c istio-proxy
```

### Common Issues

1. **Pods stuck in Pending**: Check resources with `kubectl describe pod <pod-name>`
2. **503 errors**: Check if services are ready `kubectl get pods`
3. **No traffic in Kiali**: Generate some traffic first
4. **mTLS errors**: Ensure all pods have Istio sidecar injected

## Cleanup

```bash
# Delete all services
kubectl delete -f k8s/

# Uninstall Istio
istioctl uninstall --purge -y
kubectl delete namespace istio-system

# Delete namespace label
kubectl label namespace default istio-injection-

# Stop minikube
minikube stop

# Delete minikube cluster (optional)
minikube delete
```

## Learning Path

1. **Day 1**: Setup and basic deployment
   - Install tools
   - Deploy services
   - Access application
   - Explore Kiali

2. **Day 2**: Traffic management
   - Canary deployments
   - Traffic splitting
   - Retry policies
   - Timeouts

3. **Day 3**: Observability
   - Distributed tracing in Jaeger
   - Metrics in Grafana
   - Service graph in Kiali
   - Request logs

4. **Day 4**: Resilience
   - Circuit breakers
   - Fault injection
   - Rate limiting
   - Outlier detection

5. **Day 5**: Security
   - mTLS configuration
   - Authorization policies
   - Request authentication

## Next Steps

- Add a database (PostgreSQL with Istio egress)
- Implement JWT authentication
- Add external API integration
- Deploy to multi-cluster setup
- Implement GitOps with ArgoCD

## Resources

- [Istio Documentation](https://istio.io/latest/docs/)
- [Kiali Documentation](https://kiali.io/docs/)
- [Jaeger Documentation](https://www.jaegertracing.io/docs/)
- [Service Mesh Patterns](https://www.oreilly.com/library/view/istio-up-and/9781492043775/)
