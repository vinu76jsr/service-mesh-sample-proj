#!/bin/bash

# Test Scripts for Service Mesh E-Commerce Project

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Get gateway URL
GATEWAY_IP=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -z "$GATEWAY_IP" ]; then
    GATEWAY_IP=$(minikube ip)
fi
GATEWAY_URL="http://$GATEWAY_IP"

echo -e "${BLUE}=== Service Mesh Test Suite ===${NC}"
echo -e "Gateway URL: ${GATEWAY_URL}"
echo ""

# Test 1: Basic Connectivity
test_connectivity() {
    echo -e "${YELLOW}[Test 1] Testing basic connectivity...${NC}"
    
    echo "Testing frontend..."
    if curl -s -f "$GATEWAY_URL/health" > /dev/null; then
        echo -e "${GREEN}✓ Frontend health check passed${NC}"
    else
        echo -e "${RED}✗ Frontend health check failed${NC}"
    fi
    
    echo "Fetching products..."
    RESPONSE=$(curl -s "$GATEWAY_URL/api/products")
    if [ ! -z "$RESPONSE" ]; then
        echo -e "${GREEN}✓ Products API working${NC}"
        echo "$RESPONSE" | jq '.count' | xargs echo "  Found products:"
    else
        echo -e "${RED}✗ Products API failed${NC}"
    fi
    
    echo ""
}

# Test 2: End-to-End Order Flow
test_order_flow() {
    echo -e "${YELLOW}[Test 2] Testing end-to-end order flow...${NC}"
    
    # Create an order
    ORDER_RESPONSE=$(curl -s -X POST "$GATEWAY_URL/api/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "items": [
                {"product_id": "1", "quantity": 2},
                {"product_id": "2", "quantity": 1}
            ]
        }')
    
    if [ ! -z "$ORDER_RESPONSE" ]; then
        echo -e "${GREEN}✓ Order created successfully${NC}"
        ORDER_ID=$(echo "$ORDER_RESPONSE" | jq -r '.order_id')
        echo "  Order ID: $ORDER_ID"
        TOTAL=$(echo "$ORDER_RESPONSE" | jq -r '.total_amount')
        echo "  Total: \$$TOTAL"
        
        # Fetch the order
        sleep 1
        ORDER_FETCH=$(curl -s "$GATEWAY_URL/api/orders/$ORDER_ID")
        if [ ! -z "$ORDER_FETCH" ]; then
            echo -e "${GREEN}✓ Order fetch successful${NC}"
        fi
    else
        echo -e "${RED}✗ Order creation failed${NC}"
    fi
    
    echo ""
}

# Test 3: Load Testing
test_load() {
    echo -e "${YELLOW}[Test 3] Running load test (30 seconds)...${NC}"
    echo "Generating requests to products service..."
    
    SUCCESS=0
    FAILED=0
    
    for i in {1..100}; do
        if curl -s -f "$GATEWAY_URL/api/products" > /dev/null 2>&1; then
            ((SUCCESS++))
        else
            ((FAILED++))
        fi
        sleep 0.3
    done
    
    echo -e "${GREEN}✓ Load test complete${NC}"
    echo "  Successful: $SUCCESS"
    echo "  Failed: $FAILED"
    echo "  Success rate: $(echo "scale=2; $SUCCESS * 100 / ($SUCCESS + $FAILED)" | bc)%"
    echo ""
}

# Test 4: Service-to-Service Communication
test_service_mesh() {
    echo -e "${YELLOW}[Test 4] Testing service mesh features...${NC}"
    
    # Check if Istio sidecars are injected
    PODS_WITH_SIDECAR=$(kubectl get pods -l app=products -o jsonpath='{.items[*].status.containerStatuses[*].name}' | grep -o 'istio-proxy' | wc -l)
    
    if [ $PODS_WITH_SIDECAR -gt 0 ]; then
        echo -e "${GREEN}✓ Istio sidecars injected${NC}"
        echo "  Sidecars found: $PODS_WITH_SIDECAR"
    else
        echo -e "${RED}✗ No Istio sidecars found${NC}"
    fi
    
    # Check virtual services
    VS_COUNT=$(kubectl get virtualservices --no-headers 2>/dev/null | wc -l)
    echo "  VirtualServices: $VS_COUNT"
    
    # Check destination rules
    DR_COUNT=$(kubectl get destinationrules --no-headers 2>/dev/null | wc -l)
    echo "  DestinationRules: $DR_COUNT"
    
    echo ""
}

# Test 5: Distributed Tracing
test_tracing() {
    echo -e "${YELLOW}[Test 5] Generating traces...${NC}"
    echo "Making requests to generate distributed traces..."
    
    for i in {1..10}; do
        curl -s "$GATEWAY_URL/api/products/1" > /dev/null
        sleep 0.2
    done
    
    echo -e "${GREEN}✓ Traces generated${NC}"
    echo "  View traces in Jaeger: istioctl dashboard jaeger"
    echo ""
}

# Test 6: Version Detection
test_versions() {
    echo -e "${YELLOW}[Test 6] Checking service versions...${NC}"
    
    VERSIONS=$(curl -s "$GATEWAY_URL/api/products" | jq -r '.version')
    echo "  Products service version: $VERSIONS"
    
    # Check if multiple versions are deployed
    V1_PODS=$(kubectl get pods -l app=products,version=v1 --no-headers 2>/dev/null | wc -l)
    V2_PODS=$(kubectl get pods -l app=products,version=v2 --no-headers 2>/dev/null | wc -l)
    
    echo "  v1 pods: $V1_PODS"
    echo "  v2 pods: $V2_PODS"
    
    if [ $V2_PODS -gt 0 ]; then
        echo -e "${BLUE}  Canary deployment detected!${NC}"
    fi
    
    echo ""
}

# Run all tests
run_all_tests() {
    test_connectivity
    test_order_flow
    test_load
    test_service_mesh
    test_tracing
    test_versions
    
    echo -e "${BLUE}=== All Tests Complete ===${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Open Kiali: istioctl dashboard kiali"
    echo "2. Open Jaeger: istioctl dashboard jaeger"
    echo "3. Open Grafana: istioctl dashboard grafana"
    echo "4. Try advanced features from README.md"
}

# Menu
case "${1:-all}" in
    connectivity)
        test_connectivity
        ;;
    order)
        test_order_flow
        ;;
    load)
        test_load
        ;;
    mesh)
        test_service_mesh
        ;;
    tracing)
        test_tracing
        ;;
    versions)
        test_versions
        ;;
    all)
        run_all_tests
        ;;
    *)
        echo "Usage: $0 {connectivity|order|load|mesh|tracing|versions|all}"
        exit 1
        ;;
esac
