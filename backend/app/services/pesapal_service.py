import asyncio
import uuid
from datetime import datetime, timezone

import httpx

from ..core.config import settings


class PesapalService:
    """Client for the Pesapal v3 API with demo mode fallback.

    When PESAPAL_CONSUMER_KEY is not configured, all methods return
    realistic mock responses so the app is fully functional without
    real Pesapal sandbox credentials.
    """

    _auth_token: str | None = None
    _token_expiry: datetime | None = None

    @property
    def is_demo_mode(self) -> bool:
        return not settings.pesapal_consumer_key

    async def get_auth_token(self) -> str:
        """Get a Pesapal API authentication token.

        Caches the token for 4 minutes (Pesapal tokens expire after 5 min).
        In demo mode, returns a fake token.
        """
        if self.is_demo_mode:
            return "DEMO-TOKEN"

        # Return cached token if still valid
        if self._auth_token and self._token_expiry and datetime.now(timezone.utc) < self._token_expiry:
            return self._auth_token

        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{settings.pesapal_base_url}/api/Auth/RequestToken",
                json={
                    "consumer_key": settings.pesapal_consumer_key,
                    "consumer_secret": settings.pesapal_consumer_secret,
                },
                headers={"Content-Type": "application/json", "Accept": "application/json"},
            )
            response.raise_for_status()
            data = response.json()

            self._auth_token = data.get("token")
            # Cache for 4 minutes
            from datetime import timedelta
            self._token_expiry = datetime.now(timezone.utc) + timedelta(minutes=4)
            return self._auth_token

    async def initiate_order(
        self,
        transaction_id: str,
        amount: float,
        recipient: str,
        callback_url: str,
    ) -> dict:
        """Submit an order to Pesapal and get a redirect URL for hosted checkout.

        In demo mode: returns mock data with a fake redirect URL.
        """
        if self.is_demo_mode:
            await asyncio.sleep(1)  # Simulate network latency
            order_id = f"DEMO-{uuid.uuid4().hex[:12].upper()}"
            return {
                "order_tracking_id": order_id,
                "redirect_url": f"https://demo.pesapal.com/checkout/{uuid.uuid4().hex}",
                "status": "Pending",
            }

        token = await self.get_auth_token()
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{settings.pesapal_base_url}/api/Transactions/SubmitOrderRequest",
                json={
                    "id": transaction_id,
                    "currency": "KES",
                    "amount": amount,
                    "description": f"Payment to {recipient}",
                    "callback_url": callback_url,
                    "notification_id": settings.pesapal_ipn_url,
                    "billing_address": {
                        "email_address": "",
                        "phone_number": "",
                        "country_code": "KE",
                    },
                },
                headers={
                    "Authorization": f"Bearer {token}",
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                },
            )
            response.raise_for_status()
            data = response.json()
            return {
                "order_tracking_id": data.get("order_tracking_id"),
                "redirect_url": data.get("redirect_url"),
                "status": "Pending",
            }

    async def charge_card(
        self,
        transaction_id: str,
        card_token: str,
        amount: float,
    ) -> dict:
        """Charge a tokenized card via Pesapal.

        SECURITY: card data stays client-side. Only the token is used here.
        In demo mode: simulates completion after 2 seconds.
        """
        if self.is_demo_mode:
            await asyncio.sleep(2)  # Simulate card processing
            return {
                "order_tracking_id": f"DEMO-CARD-{uuid.uuid4().hex[:8].upper()}",
                "status": "Completed",
            }

        token = await self.get_auth_token()
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{settings.pesapal_base_url}/api/Transactions/SubmitOrderRequest",
                json={
                    "id": transaction_id,
                    "currency": "KES",
                    "amount": amount,
                    "description": f"Card payment {transaction_id}",
                    "payment_method": "card",
                    "card_token": card_token,
                },
                headers={
                    "Authorization": f"Bearer {token}",
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                },
            )
            response.raise_for_status()
            data = response.json()
            return {
                "order_tracking_id": data.get("order_tracking_id"),
                "status": data.get("payment_status_description", "Pending"),
            }

    async def get_transaction_status(self, order_tracking_id: str) -> str:
        """Query Pesapal for the current status of an order.

        Returns: 'Completed', 'Failed', or 'Pending'.
        In demo mode: always returns 'Completed'.
        """
        if self.is_demo_mode:
            await asyncio.sleep(0.5)
            return "Completed"

        token = await self.get_auth_token()
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{settings.pesapal_base_url}/api/Transactions/GetTransactionStatus",
                params={"orderTrackingId": order_tracking_id},
                headers={
                    "Authorization": f"Bearer {token}",
                    "Accept": "application/json",
                },
            )
            response.raise_for_status()
            data = response.json()
            return data.get("payment_status_description", "Pending")
