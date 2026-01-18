from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import uvicorn
import httpx
import os
import logging
import time
from typing import List

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Orders Service")

VERSION = os.getenv("SERVICE_VERSION", "v1")
PRODUCTS_URL = os.getenv("PRODUCTS_SERVICE_URL", "http://products-service:8001")
INVENTORY_URL = os.getenv("INVENTORY_SERVICE_URL", "http://inventory-service:8002")

class OrderItem(BaseModel):
    product_id: str
    quantity: int

class Order(BaseModel):
    items: List[OrderItem]

# Simulated orders database
orders_db = {}
order_counter = 1

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "orders", "version": VERSION}

@app.post("/orders")
async def create_order(order: Order):
    global order_counter
    
    logger.info(f"Creating order with {len(order.items)} items (version: {VERSION})")
    order_id = str(order_counter)
    order_counter += 1
    
    order_details = []
    
    async with httpx.AsyncClient(timeout=5.0) as client:
        for item in order.items:
            try:
                # Fetch product details
                logger.info(f"Fetching product {item.product_id} from products service")
                product_response = await client.get(f"{PRODUCTS_URL}/products/{item.product_id}")
                product_response.raise_for_status()
                product_data = product_response.json()
                
                # Check inventory
                logger.info(f"Checking inventory for product {item.product_id}")
                inventory_response = await client.get(f"{INVENTORY_URL}/inventory/{item.product_id}")
                inventory_response.raise_for_status()
                inventory_data = inventory_response.json()
                
                if not inventory_data["available"] or inventory_data["quantity"] < item.quantity:
                    raise HTTPException(
                        status_code=400,
                        detail=f"Insufficient inventory for product {item.product_id}"
                    )
                
                order_details.append({
                    "product_id": item.product_id,
                    "product_name": product_data["product"]["name"],
                    "quantity": item.quantity,
                    "price": product_data["product"]["price"],
                    "total": product_data["product"]["price"] * item.quantity
                })
                
            except httpx.TimeoutException:
                logger.error(f"Timeout while processing product {item.product_id}")
                raise HTTPException(status_code=504, detail="Service timeout")
            except httpx.HTTPError as e:
                logger.error(f"HTTP error while processing product {item.product_id}: {e}")
                raise HTTPException(status_code=500, detail="Failed to process order")
    
    total_amount = sum(item["total"] for item in order_details)
    
    order_record = {
        "order_id": order_id,
        "items": order_details,
        "total_amount": total_amount,
        "status": "created",
        "version": VERSION
    }
    
    orders_db[order_id] = order_record
    logger.info(f"Order {order_id} created successfully")
    
    return order_record

@app.get("/orders/{order_id}")
def get_order(order_id: str):
    logger.info(f"Fetching order: {order_id}")
    
    if order_id not in orders_db:
        raise HTTPException(status_code=404, detail="Order not found")
    
    return orders_db[order_id]

@app.get("/orders")
def list_orders():
    logger.info("Listing all orders")
    return {"orders": list(orders_db.values()), "count": len(orders_db)}

if __name__ == "__main__":
    port = int(os.getenv("PORT", "8003"))
    uvicorn.run(app, host="0.0.0.0", port=port)
