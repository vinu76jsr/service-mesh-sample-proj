from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import uvicorn
import os
import logging
import time
import random

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Products Service")

# Simulated product database
PRODUCTS = {
    "1": {"id": "1", "name": "Laptop", "price": 999.99, "category": "Electronics"},
    "2": {"id": "2", "name": "Headphones", "price": 149.99, "category": "Electronics"},
    "3": {"id": "3", "name": "Coffee Maker", "price": 79.99, "category": "Home"},
    "4": {"id": "4", "name": "Desk Chair", "price": 299.99, "category": "Furniture"},
    "5": {"id": "5", "name": "Monitor", "price": 449.99, "category": "Electronics"},
}

VERSION = os.getenv("SERVICE_VERSION", "v1")

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "products", "version": VERSION}

@app.get("/products")
def list_products():
    logger.info(f"Listing all products (version: {VERSION})")
    # Simulate some processing time
    time.sleep(random.uniform(0.01, 0.05))
    return {
        "products": list(PRODUCTS.values()),
        "version": VERSION,
        "count": len(PRODUCTS)
    }

@app.get("/products/{product_id}")
def get_product(product_id: str):
    logger.info(f"Fetching product: {product_id} (version: {VERSION})")
    
    # Simulate occasional errors for testing circuit breakers
    if random.random() < 0.05:  # 5% error rate
        logger.error(f"Simulated error for product: {product_id}")
        raise HTTPException(status_code=500, detail="Internal server error")
    
    if product_id not in PRODUCTS:
        raise HTTPException(status_code=404, detail="Product not found")
    
    # Simulate some processing time
    time.sleep(random.uniform(0.01, 0.1))
    
    return {
        "product": PRODUCTS[product_id],
        "version": VERSION
    }

@app.get("/products/category/{category}")
def get_products_by_category(category: str):
    logger.info(f"Fetching products in category: {category} (version: {VERSION})")
    filtered = [p for p in PRODUCTS.values() if p["category"].lower() == category.lower()]
    return {
        "products": filtered,
        "category": category,
        "version": VERSION,
        "count": len(filtered)
    }

if __name__ == "__main__":
    port = int(os.getenv("PORT", "8001"))
    uvicorn.run(app, host="0.0.0.0", port=port)
