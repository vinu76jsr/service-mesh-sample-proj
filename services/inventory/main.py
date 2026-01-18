from fastapi import FastAPI, HTTPException
import uvicorn
import os
import logging
import time
import random

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Inventory Service")

# Simulated inventory database
INVENTORY = {
    "1": {"product_id": "1", "quantity": 15, "warehouse": "East"},
    "2": {"product_id": "2", "quantity": 42, "warehouse": "West"},
    "3": {"product_id": "3", "quantity": 8, "warehouse": "East"},
    "4": {"product_id": "4", "quantity": 3, "warehouse": "Central"},
    "5": {"product_id": "5", "quantity": 25, "warehouse": "West"},
}

VERSION = os.getenv("SERVICE_VERSION", "v1")

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "inventory", "version": VERSION}

@app.get("/inventory/{product_id}")
def get_inventory(product_id: str):
    logger.info(f"Checking inventory for product: {product_id} (version: {VERSION})")
    
    # Simulate occasional slow responses for testing timeouts
    if random.random() < 0.1:  # 10% slow responses
        delay = random.uniform(2, 4)
        logger.warning(f"Simulating slow response: {delay}s")
        time.sleep(delay)
    else:
        time.sleep(random.uniform(0.01, 0.1))
    
    if product_id not in INVENTORY:
        raise HTTPException(status_code=404, detail="Product not found in inventory")
    
    inventory = INVENTORY[product_id]
    return {
        "product_id": product_id,
        "available": inventory["quantity"] > 0,
        "quantity": inventory["quantity"],
        "warehouse": inventory["warehouse"],
        "version": VERSION
    }

@app.post("/inventory/{product_id}/reserve")
def reserve_inventory(product_id: str, quantity: int):
    logger.info(f"Reserving {quantity} units of product: {product_id}")
    
    if product_id not in INVENTORY:
        raise HTTPException(status_code=404, detail="Product not found")
    
    if INVENTORY[product_id]["quantity"] < quantity:
        raise HTTPException(status_code=400, detail="Insufficient inventory")
    
    # Simulate reservation
    INVENTORY[product_id]["quantity"] -= quantity
    
    return {
        "product_id": product_id,
        "reserved": quantity,
        "remaining": INVENTORY[product_id]["quantity"],
        "version": VERSION
    }

if __name__ == "__main__":
    port = int(os.getenv("PORT", "8002"))
    uvicorn.run(app, host="0.0.0.0", port=port)
