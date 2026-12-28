"""The smoke test the platform runs after each deploy: one real order through the gateway."""

import os

import httpx2

response = httpx2.post(
    f"{os.environ.get('GATEWAY_URL', 'http://api-gateway')}/api/orders",
    json={"product_id": 1, "quantity": 1},
    headers={"Authorization": f"Bearer {os.environ['DEMO_TOKEN']}"},
    timeout=30,
)
print(response.status_code, response.text)
response.raise_for_status()  # not 2xx: exits with an error, so the deploy is marked failed
