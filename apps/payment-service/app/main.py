import os
import random
import time
from decimal import Decimal
from typing import Literal

from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(title="payment-service")


class PaymentIn(BaseModel):
    order_id: int
    amount: Decimal


class PaymentOut(BaseModel):
    order_id: int
    status: Literal["paid", "failed"]


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


# A fake provider: FAILURE_RATE (0 to 1) of the payments fail, and each takes LATENCY_MS.
@app.post("/payments")
def pay(payment: PaymentIn) -> PaymentOut:
    time.sleep(int(os.environ.get("LATENCY_MS", "0")) / 1000)
    failed = random.random() < float(os.environ.get("FAILURE_RATE", "0"))
    return PaymentOut(order_id=payment.order_id, status="failed" if failed else "paid")
