"""Tests for payment and transaction endpoints."""

import uuid


def test_initiate_payment_bank(client, auth_headers):
    """Initiating a bank payment returns a transaction ID."""
    response = client.post(
        "/payments/initiate",
        json={
            "amount": 500,
            "recipient": "Test Merchant",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    assert response.status_code == 200
    data = response.json()
    assert "transaction_id" in data
    assert data["status"] in ("PROCESSING", "PENDING")


def test_idempotency_key_prevents_duplicate(client, auth_headers):
    """Same idempotency key returns the same transaction (no duplicate)."""
    key = str(uuid.uuid4())
    payload = {
        "amount": 200,
        "recipient": "Idempotent Merchant",
        "method": "bank",
        "idempotency_key": key,
    }

    resp1 = client.post("/payments/initiate", json=payload, headers=auth_headers)
    resp2 = client.post("/payments/initiate", json=payload, headers=auth_headers)

    assert resp1.status_code == 200
    assert resp2.status_code == 200
    assert resp1.json()["transaction_id"] == resp2.json()["transaction_id"]


def test_invalid_amount_zero(client, auth_headers):
    """Amount of 0 returns 422 validation error."""
    response = client.post(
        "/payments/initiate",
        json={
            "amount": 0,
            "recipient": "Test",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    assert response.status_code == 422


def test_invalid_amount_negative(client, auth_headers):
    """Negative amount returns 422 validation error."""
    response = client.post(
        "/payments/initiate",
        json={
            "amount": -100,
            "recipient": "Test",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    assert response.status_code == 422


def test_transaction_status_endpoint(client, auth_headers):
    """Transaction status endpoint returns correct status."""
    # Create a transaction first
    create_resp = client.post(
        "/payments/initiate",
        json={
            "amount": 100,
            "recipient": "Status Test",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    txn_id = create_resp.json()["transaction_id"]

    # Check status
    status_resp = client.get(f"/transactions/{txn_id}/status", headers=auth_headers)
    assert status_resp.status_code == 200
    assert status_resp.json()["transaction_id"] == txn_id


def test_transaction_history_paginated(client, auth_headers):
    """Transaction history returns paginated results."""
    # Create several transactions
    for i in range(3):
        client.post(
            "/payments/initiate",
            json={
                "amount": 100 + i,
                "recipient": f"Merchant {i}",
                "method": "bank",
                "idempotency_key": str(uuid.uuid4()),
            },
            headers=auth_headers,
        )

    # Fetch history
    response = client.get("/transactions?page=1&per_page=2", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["total"] == 3
    assert len(data["items"]) == 2
    assert data["page"] == 1


def test_cannot_access_other_users_transaction(client):
    """User cannot access another user's transaction."""
    # Register user 1 and create a transaction
    reg1 = client.post(
        "/auth/register",
        json={"email": "user1@test.com", "password": "TestPass123!"},
    ).json()
    headers1 = {"Authorization": f"Bearer {reg1['access_token']}"}

    create_resp = client.post(
        "/payments/initiate",
        json={
            "amount": 500,
            "recipient": "Private Merchant",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=headers1,
    )
    txn_id = create_resp.json()["transaction_id"]

    # Register user 2 and try to access user 1's transaction
    reg2 = client.post(
        "/auth/register",
        json={"email": "user2@test.com", "password": "TestPass123!"},
    ).json()
    headers2 = {"Authorization": f"Bearer {reg2['access_token']}"}

    status_resp = client.get(f"/transactions/{txn_id}/status", headers=headers2)
    assert status_resp.status_code == 403
