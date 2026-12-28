import os
from collections.abc import Iterator
from decimal import Decimal
from typing import Annotated

import httpx2
from fastapi import Depends, FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.orm import Session

from app.db import session
from app.models import Order

PRODUCT_URL = os.environ.get("PRODUCT_URL", "http://product-service")
PAYMENT_URL = os.environ.get("PAYMENT_URL", "http://payment-service")

app = FastAPI(title="order-service")


def http() -> Iterator[httpx2.Client]:
    with httpx2.Client(timeout=10) as client:
        yield client


Db = Annotated[Session, Depends(session)]
Http = Annotated[httpx2.Client, Depends(http)]


class OrderIn(BaseModel):
    product_id: int
    quantity: int = Field(gt=0)


class OrderOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    product_id: int
    quantity: int
    total: Decimal
    status: str


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


# Priced by product-service, saved as pending, charged by payment-service, saved as paid or failed.
@app.post("/orders", status_code=201)
def place_order(order_in: OrderIn, db: Db, http: Http) -> OrderOut:
    product = http.get(f"{PRODUCT_URL}/products/{order_in.product_id}")
    if product.status_code == 404:
        raise HTTPException(status_code=404, detail="product not found")
    product.raise_for_status()

    total = Decimal(product.json()["price"]) * order_in.quantity
    order = Order(**order_in.model_dump(), total=total, status="pending")
    db.add(order)
    db.commit()

    payment = http.post(
        f"{PAYMENT_URL}/payments", json={"order_id": order.id, "amount": str(total)}
    )
    payment.raise_for_status()
    order.status = payment.json()["status"]
    db.commit()
    return order


@app.get("/orders/{order_id}")
def get_order(order_id: int, db: Db) -> OrderOut:
    order = db.get(Order, order_id)
    if order is None:
        raise HTTPException(status_code=404, detail="order not found")
    return order
