"""Tests for authentication endpoints."""


def test_register_success(client):
    """Registration with valid data returns 201 and tokens."""
    response = client.post(
        "/auth/register",
        json={"email": "new@example.com", "password": "StrongPass1!"},
    )
    assert response.status_code == 201
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data
    assert data["user"]["email"] == "new@example.com"


def test_register_duplicate_email(client, registered_user):
    """Registering with an existing email returns 409."""
    response = client.post(
        "/auth/register",
        json={"email": "test@example.com", "password": "AnotherPass1!"},
    )
    assert response.status_code == 409


def test_register_weak_password(client):
    """Registration with a weak password returns 422."""
    response = client.post(
        "/auth/register",
        json={"email": "weak@example.com", "password": "short"},
    )
    assert response.status_code == 422


def test_login_success(client, registered_user):
    """Login with correct credentials returns tokens."""
    response = client.post(
        "/auth/login",
        json={"email": "test@example.com", "password": "TestPass123!"},
    )
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data


def test_login_wrong_password(client, registered_user):
    """Login with wrong password returns 401."""
    response = client.post(
        "/auth/login",
        json={"email": "test@example.com", "password": "WrongPass1!"},
    )
    assert response.status_code == 401


def test_login_nonexistent_user(client):
    """Login with non-existent email returns 401."""
    response = client.post(
        "/auth/login",
        json={"email": "nobody@example.com", "password": "TestPass123!"},
    )
    assert response.status_code == 401


def test_protected_endpoint_without_token(client):
    """Accessing a protected endpoint without a token returns 401."""
    response = client.get("/transactions")
    assert response.status_code in (401, 403)  # depends on FastAPI/starlette version


def test_protected_endpoint_with_token(client, auth_headers):
    """Accessing a protected endpoint with a valid token returns 200."""
    response = client.get("/transactions", headers=auth_headers)
    assert response.status_code == 200


def test_refresh_token_flow(client, registered_user):
    """Refresh token returns new tokens successfully."""
    response = client.post(
        "/auth/refresh",
        json={"refresh_token": registered_user["refresh_token"]},
    )
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data
    assert data["user"]["email"] == "test@example.com"


def test_logout_revokes_refresh_token(client, registered_user):
    """Logout revokes the refresh token so it can't be reused."""
    headers = {"Authorization": f"Bearer {registered_user['access_token']}"}
    # Logout
    response = client.post(
        "/auth/logout",
        json={"refresh_token": registered_user["refresh_token"]},
        headers=headers,
    )
    assert response.status_code == 200

    # Try to use the revoked refresh token
    response = client.post(
        "/auth/refresh",
        json={"refresh_token": registered_user["refresh_token"]},
    )
    assert response.status_code == 401
