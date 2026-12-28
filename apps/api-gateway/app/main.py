import os
import secrets
from collections.abc import AsyncIterator
from typing import Annotated

import httpx2
from fastapi import Depends, FastAPI, Header, HTTPException, Request, Response

# Which service answers /api/<resource>.
SERVICES = {
    "products": os.environ.get("PRODUCT_URL", "http://product-service"),
    "orders": os.environ.get("ORDER_URL", "http://order-service"),
}

app = FastAPI(title="api-gateway")


async def http() -> AsyncIterator[httpx2.AsyncClient]:
    async with httpx2.AsyncClient(timeout=10) as client:
        yield client


# shortcut: one shared token for every caller, real logins (OIDC) when there are users
def check_token(authorization: Annotated[str, Header()] = "") -> None:
    expected = f"Bearer {os.environ['DEMO_TOKEN']}"
    if not secrets.compare_digest(authorization.encode(), expected.encode()):
        raise HTTPException(status_code=401, detail="missing or wrong token")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


# /api/products/2 goes to http://product-service/products/2, and the answer comes back as is.
@app.api_route(
    "/api/{resource}{rest:path}", methods=["GET", "POST"], dependencies=[Depends(check_token)]
)
async def forward(
    resource: str,
    rest: str,
    request: Request,
    http: Annotated[httpx2.AsyncClient, Depends(http)],
) -> Response:
    if resource not in SERVICES:
        raise HTTPException(status_code=404, detail="unknown resource")
    answer = await http.request(
        request.method,
        f"{SERVICES[resource]}/{resource}{rest}",
        params=request.query_params,
        content=await request.body(),
        headers={"content-type": request.headers.get("content-type", "application/json")},
    )
    content_type = answer.headers.get("content-type")
    return Response(answer.content, answer.status_code, media_type=content_type)
