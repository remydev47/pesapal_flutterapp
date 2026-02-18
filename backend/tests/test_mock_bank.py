"""Tests for the mock bank transfer endpoint."""

import uuid


def test_mock_bank_completes_transaction(client, auth_headers):
    """Mock bank transfer completes and returns a bank reference."""
    # Create a bank transaction first
    create_resp = client.post(
        "/payments/initiate",
        json={
            "amount": 1000,
            "recipient": "Bank Test Merchant",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    txn_id = create_resp.json()["transaction_id"]

    # Process bank transfer (takes ~3 seconds)
    bank_resp = client.post(
        f"/mock/bank-transfer?transaction_id={txn_id}",
        headers=auth_headers,
    )
    assert bank_resp.status_code == 200
    data = bank_resp.json()
    assert data["status"] == "success"
    assert data["reference"].startswith("BANK-")
    assert data["transaction_id"] == txn_id


def test_mock_bank_reference_format(client, auth_headers):
    """Bank reference follows the expected BANK-XXXXXXXX format."""
    create_resp = client.post(
        "/payments/initiate",
        json={
            "amount": 250,
            "recipient": "Ref Test",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    txn_id = create_resp.json()["transaction_id"]

    bank_resp = client.post(
        f"/mock/bank-transfer?transaction_id={txn_id}",
        headers=auth_headers,
    )
    ref = bank_resp.json()["reference"]
    assert ref.startswith("BANK-")
    assert len(ref) == 13  # "BANK-" + 8 hex chars


def test_mock_bank_updates_status(client, auth_headers):
    """After bank transfer, transaction status should be COMPLETED."""
    create_resp = client.post(
        "/payments/initiate",
        json={
            "amount": 750,
            "recipient": "Status Check Merchant",
            "method": "bank",
            "idempotency_key": str(uuid.uuid4()),
        },
        headers=auth_headers,
    )
    txn_id = create_resp.json()["transaction_id"]

    # Process bank transfer
    client.post(f"/mock/bank-transfer?transaction_id={txn_id}", headers=auth_headers)

    # Check final status
    status_resp = client.get(f"/transactions/{txn_id}/status", headers=auth_headers)
    assert status_resp.status_code == 200
    assert status_resp.json()["status"] == "COMPLETED"
