from decimal import Decimal
from typing import Annotated

from fastapi import Depends, FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db import session
from app.models import Product

app = FastAPI(title="product-service")

Db = Annotated[Session, Depends(session)]


class ProductOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    price: Decimal


# Only says the process is up: a database outage must not make Kubernetes restart the app.
@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/products")
def list_products(db: Db) -> list[ProductOut]:
    return db.scalars(select(Product).order_by(Product.id)).all()


@app.get("/products/{product_id}")
def get_product(product_id: int, db: Db) -> ProductOut:
    product = db.get(Product, product_id)
    if product is None:
        raise HTTPException(status_code=404, detail="product not found")
    return product
