# Service Mesh E-Commerce Project Structure

```
service-mesh-project/
│
├── README.md                           # Complete guide and documentation
├── service_mesh_project_guide.md      # High-level project overview
├── setup.sh                            # Automated setup script
├── build.sh                            # Build all container images
├── test.sh                             # Test suite for validation
│
├── services/                           # Microservices source code
│   ├── requirements.txt                # Python dependencies (shared)
│   ├── Dockerfile                      # Container image definition (shared)
│   │
│   ├── frontend/                       # Frontend aggregation service
│   │   └── main.py                     # FastAPI app - port 8000
│   │
│   ├── products/                       # Products catalog service
│   │   └── main.py                     # FastAPI app - port 8001
│   │
│   ├── inventory/                      # Inventory management service
│   │   └── main.py                     # FastAPI app - port 8002
│   │
│   └── orders/                         # Order processing service
│       └── main.py                     # FastAPI app - port 8003
│
├── k8s/                                # Kubernetes manifests
│   ├── frontend-deployment.yaml        # Frontend + Istio Gateway
│   ├── products-deployment.yaml        # Products service
│   ├── inventory-deployment.yaml       # Inventory service
│   └── orders-deployment.yaml          # Orders service
│
└── istio/                              # Istio configurations
    └── traffic-management.yaml         # Advanced features:
                                        # - Canary deployments
                                        # - Circuit breakers
                                        # - Retry policies
                                        # - Fault injection
                                        # - mTLS
                                        # - Authorization

```

## Service Architecture

```
                    ┌─────────────────────────────────┐
                    │   Istio Ingress Gateway         │
                    │   (Load Balancer)               │
                    └────────────┬────────────────────┘
                                 │
                                 ▼
                    ┌─────────────────────────────────┐
                    │   Frontend Service (8000)       │
                    │   - Aggregates data             │
                    │   - REST API                    │
                    └──┬────────────┬─────────────┬───┘
                       │            │             │
           ┌───────────▼──┐    ┌───▼──────┐     │
           │ Products (8001)   │ Orders   │     │
           │ - Catalog    │    │ (8003)   │     │
           │ - Details    │    │ - Process│     │
           └──────────────┘    └─┬────────┘     │
                                 │              │
                            ┌────▼──────────────▼──┐
                            │ Inventory (8002)     │
                            │ - Stock levels       │
                            │ - Availability       │
                            └─────────────────────┘

         All communication secured with mTLS via Istio
```

## Features Demonstrated

### 1. Traffic Management
- **Canary Deployments**: Gradual rollout of new versions (90/10, 80/20 splits)
- **A/B Testing**: Route traffic based on headers
- **Traffic Splitting**: Weighted routing between service versions
- **Request Routing**: Path-based and header-based routing

### 2. Observability
- **Distributed Tracing**: Request path through all services (Jaeger)
- **Metrics**: Real-time performance metrics (Prometheus + Grafana)
- **Service Graph**: Visual representation of service mesh (Kiali)
- **Logging**: Centralized logging with correlation IDs

### 3. Resilience
- **Circuit Breakers**: Prevent cascade failures
- **Retries**: Automatic retry with exponential backoff
- **Timeouts**: Request timeout configuration
- **Fault Injection**: Test resilience with delays and errors
- **Outlier Detection**: Remove unhealthy instances

### 4. Security
- **mTLS**: Automatic mutual TLS between services
- **Authorization**: Service-to-service access control
- **Network Policies**: Fine-grained traffic control

## Quick Start Commands

```bash
# Setup everything (one command)
./setup.sh

# Or manual steps:
minikube start --driver=kvm2 --cpus=4 --memory=8192
istioctl install --set profile=demo -y
kubectl label namespace default istio-injection=enabled
./build.sh
kubectl apply -f k8s/

# Run tests
./test.sh all

# Access dashboards
istioctl dashboard kiali      # Service mesh visualization
istioctl dashboard jaeger     # Distributed tracing
istioctl dashboard grafana    # Metrics and dashboards
```

## Learning Path

1. **Beginner** (Day 1-2)
   - Deploy services
   - Understand service mesh concept
   - Explore Kiali dashboard
   - Basic traffic routing

2. **Intermediate** (Day 3-4)
   - Canary deployments
   - Circuit breakers
   - Distributed tracing
   - Metrics analysis

3. **Advanced** (Day 5+)
   - Multi-version deployments
   - Complex traffic rules
   - Security policies
   - Performance optimization

## Technologies Used

- **Virtualization**: KVM/libvirt
- **Container Runtime**: Docker (inside minikube VM)
- **Orchestration**: Kubernetes (minikube with kvm2 driver)
- **Service Mesh**: Istio
- **Application**: Python + FastAPI
- **Observability**:
  - Kiali (Service mesh dashboard)
  - Jaeger (Distributed tracing)
  - Grafana (Metrics visualization)
  - Prometheus (Metrics collection)

## Key Learnings

This project teaches you:

1. How service mesh works without changing application code
2. Traffic management in microservices
3. Observability in distributed systems
4. Resilience patterns (circuit breakers, retries)
5. Security in microservices (mTLS, authorization)
6. Production-ready deployment patterns

## Next Steps

After completing this project, you can:

- Add a database layer
- Implement JWT authentication
- Deploy to cloud (AWS, GCP, Azure)
- Set up multi-cluster mesh
- Implement GitOps with ArgoCD
- Add external API integrations
- Implement rate limiting
- Configure egress traffic control
