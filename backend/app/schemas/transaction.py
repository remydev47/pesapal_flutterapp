from datetime import datetime
from decimal import Decimal
from typing import Optional, List
from pydantic import BaseModel, ConfigDict, field_validator


class PaymentInitiateRequest(BaseModel):
    """Request body to initiate a payment."""

    amount: Decimal
    recipient: str
    method: str  # "pesapal", "visa", "bank"
    idempotency_key: str
    card_token: Optional[str] = None  # Only for visa payments

    @field_validator("amount")
    @classmethod
    def validate_amount(cls, v: Decimal) -> Decimal:
        if v < 1:
            raise ValueError("Amount must be at least KES 1")
        if v > 999999:
            raise ValueError("Amount cannot exceed KES 999,999")
        return v

    @field_validator("recipient")
    @classmethod
    def validate_recipient(cls, v: str) -> str:
        if len(v.strip()) < 2:
            raise ValueError("Recipient must be at least 2 characters")
        return v.strip()

    @field_validator("method")
    @classmethod
    def validate_method(cls, v: str) -> str:
        allowed = {"pesapal", "visa", "bank"}
        if v.lower() not in allowed:
            raise ValueError(f"Payment method must be one of: {', '.join(allowed)}")
        return v.lower()


class PaymentInitiateResponse(BaseModel):
    """Response after payment initiation."""

    transaction_id: str
    redirect_url: Optional[str] = None
    status: str


class TransactionResponse(BaseModel):
    """Full transaction details."""

    id: str
    user_id: str
    amount_kes: Decimal
    recipient: str
    payment_method: str
    status: str
    pesapal_order_id: Optional[str] = None
    bank_reference: Optional[str] = None
    failure_reason: Optional[str] = None
    created_at: datetime
    updated_at: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)


class TransactionListResponse(BaseModel):
    """Paginated list of transactions."""

    items: List[TransactionResponse]
    total: int
    page: int
    per_page: int


class StatusResponse(BaseModel):
    """Current status of a transaction."""

    transaction_id: str
    status: str
    updated_at: Optional[datetime] = None
