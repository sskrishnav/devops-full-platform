import os
from collections.abc import Iterator
from pathlib import Path
from typing import Annotated

import httpx2
from fastapi import Depends, FastAPI, Form, HTTPException, Request
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

app = FastAPI(title="frontend")
templates = Jinja2Templates(directory=Path(__file__).parent / "templates")


def gateway() -> Iterator[httpx2.Client]:
    with httpx2.Client(
        base_url=os.environ.get("GATEWAY_URL", "http://api-gateway"),
        headers={"Authorization": f"Bearer {os.environ['DEMO_TOKEN']}"},
        timeout=10,
    ) as client:
        yield client


Gateway = Annotated[httpx2.Client, Depends(gateway)]


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/")
def shop(request: Request, gateway: Gateway) -> HTMLResponse:
    products = gateway.get("/api/products").raise_for_status().json()
    return templates.TemplateResponse(request, "shop.html", {"products": products})


@app.post("/orders")
def place_order(product_id: Annotated[int, Form()], gateway: Gateway) -> RedirectResponse:
    order = gateway.post("/api/orders", json={"product_id": product_id, "quantity": 1})
    # To the order's own page, so reloading it doesn't place the order again.
    return RedirectResponse(f"/orders/{order.raise_for_status().json()['id']}", status_code=303)


@app.get("/orders/{order_id}")
def show_order(request: Request, order_id: int, gateway: Gateway) -> HTMLResponse:
    order = gateway.get(f"/api/orders/{order_id}")
    if order.status_code == 404:
        raise HTTPException(status_code=404, detail="order not found")
    return templates.TemplateResponse(
        request, "order.html", {"order": order.raise_for_status().json()}
    )
