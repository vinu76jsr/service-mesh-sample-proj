from fastapi import FastAPI, HTTPException
import uvicorn
import httpx
import os
import logging
from typing import Optional

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Frontend Service")

VERSION = os.getenv("SERVICE_VERSION", "v1")
PRODUCTS_URL = os.getenv("PRODUCTS_SERVICE_URL", "http://products-service:8001")
INVENTORY_URL = os.getenv("INVENTORY_SERVICE_URL", "http://inventory-service:8002")
ORDERS_URL = os.getenv("ORDERS_SERVICE_URL", "http://orders-service:8003")

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "frontend", "version": VERSION}

@app.get("/")
async def home():
    return {
        "message": "E-Commerce API with Istio Service Mesh",
        "version": VERSION,
        "endpoints": {
            "products": "/api/products",
            "product_details": "/api/products/{id}",
            "inventory": "/api/inventory/{id}",
            "orders": "/api/orders",
            "create_order": "POST /api/orders"
        }
    }

@app.get("/api/products")
async def get_products(category: Optional[str] = None):
    logger.info(f"Frontend: Fetching products (category: {category})")
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        try:
            if category:
                response = await client.get(f"{PRODUCTS_URL}/products/category/{category}")
            else:
                response = await client.get(f"{PRODUCTS_URL}/products")
            
            response.raise_for_status()
            return response.json()
            
        except httpx.TimeoutException:
            logger.error("Timeout fetching products")
            raise HTTPException(status_code=504, detail="Products service timeout")
        except httpx.HTTPError as e:
            logger.error(f"Error fetching products: {e}")
            raise HTTPException(status_code=500, detail="Failed to fetch products")

@app.get("/api/products/{product_id}")
async def get_product_details(product_id: str):
    logger.info(f"Frontend: Fetching details for product {product_id}")
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        try:
            # Fetch product and inventory concurrently
            product_task = client.get(f"{PRODUCTS_URL}/products/{product_id}")
            inventory_task = client.get(f"{INVENTORY_URL}/inventory/{product_id}")
            
            product_response, inventory_response = await asyncio.gather(
                product_task, inventory_task, return_exceptions=True
            )
            
            if isinstance(product_response, Exception):
                raise HTTPException(status_code=500, detail="Failed to fetch product")
            if isinstance(inventory_response, Exception):
                logger.warning(f"Failed to fetch inventory for {product_id}")
                inventory_data = None
            else:
                inventory_response.raise_for_status()
                inventory_data = inventory_response.json()
            
            product_response.raise_for_status()
            product_data = product_response.json()
            
            result = {
                **product_data,
                "inventory": inventory_data
            }
            
            return result
            
        except httpx.HTTPError as e:
            logger.error(f"Error fetching product details: {e}")
            raise HTTPException(status_code=500, detail="Failed to fetch product details")

@app.get("/api/inventory/{product_id}")
async def get_inventory(product_id: str):
    logger.info(f"Frontend: Checking inventory for product {product_id}")
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        try:
            response = await client.get(f"{INVENTORY_URL}/inventory/{product_id}")
            response.raise_for_status()
            return response.json()
            
        except httpx.TimeoutException:
            logger.error(f"Timeout checking inventory for {product_id}")
            raise HTTPException(status_code=504, detail="Inventory service timeout")
        except httpx.HTTPError as e:
            logger.error(f"Error checking inventory: {e}")
            raise HTTPException(status_code=500, detail="Failed to check inventory")

@app.post("/api/orders")
async def create_order(order_data: dict):
    logger.info(f"Frontend: Creating new order")
    
    async with httpx.AsyncClient(timeout=10.0) as client:
        try:
            response = await client.post(f"{ORDERS_URL}/orders", json=order_data)
            response.raise_for_status()
            return response.json()
            
        except httpx.TimeoutException:
            logger.error("Timeout creating order")
            raise HTTPException(status_code=504, detail="Order service timeout")
        except httpx.HTTPError as e:
            logger.error(f"Error creating order: {e}")
            raise HTTPException(status_code=500, detail="Failed to create order")

@app.get("/api/orders")
async def list_orders():
    logger.info("Frontend: Listing all orders")
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        try:
            response = await client.get(f"{ORDERS_URL}/orders")
            response.raise_for_status()
            return response.json()
            
        except httpx.HTTPError as e:
            logger.error(f"Error listing orders: {e}")
            raise HTTPException(status_code=500, detail="Failed to list orders")

@app.get("/api/orders/{order_id}")
async def get_order(order_id: str):
    logger.info(f"Frontend: Fetching order {order_id}")
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        try:
            response = await client.get(f"{ORDERS_URL}/orders/{order_id}")
            response.raise_for_status()
            return response.json()
            
        except httpx.HTTPError as e:
            logger.error(f"Error fetching order: {e}")
            raise HTTPException(status_code=404 if e.response.status_code == 404 else 500, 
                              detail="Order not found" if e.response.status_code == 404 else "Failed to fetch order")

if __name__ == "__main__":
    import asyncio
    port = int(os.getenv("PORT", "8000"))
    uvicorn.run(app, host="0.0.0.0", port=port)
