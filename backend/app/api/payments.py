import asyncio
import uuid

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from ..core.database import get_db
from ..core.security import verify_token
from ..models.user import User
from ..models.transaction import Transaction, PaymentMethod, TransactionStatus
from ..schemas.transaction import PaymentInitiateRequest, PaymentInitiateResponse
from ..services.pesapal_service import PesapalService

router = APIRouter()
pesapal_service = PesapalService()


@router.post("/initiate", response_model=PaymentInitiateResponse)
async def initiate_payment(
    body: PaymentInitiateRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token),
):
    """Initiate a payment transaction.

    Supports three payment methods:
    - pesapal: redirect to Pesapal hosted checkout
    - visa: tokenized card charge via Pesapal
    - bank: simulated bank transfer (mock)
    """
    # Check idempotency — return existing transaction if key already used
    existing = (
        db.query(Transaction)
        .filter(Transaction.idempotency_key == body.idempotency_key)
        .first()
    )
    if existing:
        return PaymentInitiateResponse(
            transaction_id=existing.id,
            redirect_url=None,
            status=existing.status.value if hasattr(existing.status, 'value') else str(existing.status),
        )

    # Map string method to enum
    method_map = {
        "pesapal": PaymentMethod.PESAPAL,
        "visa": PaymentMethod.VISA,
        "bank": PaymentMethod.BANK,
    }
    payment_method = method_map[body.method]

    # Create transaction record
    txn = Transaction(
        user_id=current_user.id,
        amount_kes=body.amount,
        recipient=body.recipient,
        payment_method=payment_method,
        status=TransactionStatus.PENDING,
        idempotency_key=body.idempotency_key,
    )
    db.add(txn)
    db.commit()
    db.refresh(txn)

    redirect_url = None

    try:
        if payment_method == PaymentMethod.PESAPAL:
            # Initiate Pesapal order — returns redirect URL for hosted checkout
            result = await pesapal_service.initiate_order(
                transaction_id=txn.id,
                amount=float(body.amount),
                recipient=body.recipient,
                callback_url="http://localhost:8000/ipn/pesapal",
            )
            txn.pesapal_order_id = result.get("order_tracking_id")
            redirect_url = result.get("redirect_url")
            txn.status = TransactionStatus.PROCESSING
            db.commit()

        elif payment_method == PaymentMethod.VISA:
            # SECURITY: card data stays client-side — only token sent to server
            if not body.card_token:
                raise HTTPException(
                    status_code=422,
                    detail="Card token is required for Visa payments",
                )
            result = await pesapal_service.charge_card(
                transaction_id=txn.id,
                card_token=body.card_token,
                amount=float(body.amount),
            )
            txn.pesapal_order_id = result.get("order_tracking_id")
            status_str = result.get("status", "Pending")
            if status_str == "Completed":
                txn.status = TransactionStatus.COMPLETED
            else:
                txn.status = TransactionStatus.PROCESSING
            db.commit()

        elif payment_method == PaymentMethod.BANK:
            # Bank transfer is processed asynchronously via mock endpoint
            txn.status = TransactionStatus.PROCESSING
            db.commit()
            # The client will call /mock/bank-transfer to complete

    except HTTPException:
        raise
    except Exception as e:
        txn.status = TransactionStatus.FAILED
        txn.failure_reason = str(e)
        db.commit()
        raise HTTPException(status_code=500, detail=f"Payment processing error: {str(e)}")

    return PaymentInitiateResponse(
        transaction_id=txn.id,
        redirect_url=redirect_url,
        status=txn.status.value if hasattr(txn.status, 'value') else str(txn.status),
    )
