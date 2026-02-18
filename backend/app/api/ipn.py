from fastapi import APIRouter, Depends, HTTPException, Request
from sqlalchemy.orm import Session

from ..core.database import get_db
from ..core.security import verify_hmac_signature
from ..core.config import settings
from ..models.transaction import Transaction, TransactionStatus

router = APIRouter()


@router.post("/pesapal")
async def pesapal_ipn(request: Request, db: Session = Depends(get_db)):
    """Handle Pesapal Instant Payment Notification (IPN) callbacks.

    Pesapal sends POST requests here when a payment status changes.
    In demo mode (no consumer secret), signature verification is skipped.
    """
    raw_body = await request.body()
    signature = request.headers.get("x-pesapal-signature", "")

    # Verify HMAC signature if Pesapal credentials are configured
    if settings.pesapal_consumer_secret:
        if not verify_hmac_signature(raw_body, signature, settings.pesapal_consumer_secret):
            raise HTTPException(status_code=401, detail="Invalid IPN signature")

    body = await request.json()
    order_tracking_id = body.get("OrderTrackingId")
    payment_status = body.get("PaymentStatusDescription")  # "Completed", "Failed", "Invalid"

    if not order_tracking_id:
        raise HTTPException(status_code=400, detail="Missing OrderTrackingId")

    # Find and update the transaction
    txn = (
        db.query(Transaction)
        .filter(Transaction.pesapal_order_id == order_tracking_id)
        .first()
    )

    if txn:
        if payment_status == "Completed":
            txn.status = TransactionStatus.COMPLETED
        elif payment_status in ("Failed", "Invalid"):
            txn.status = TransactionStatus.FAILED
            txn.failure_reason = payment_status
        db.commit()

    # Pesapal requires this exact response format
    return {
        "orderNotificationType": "IPNCHANGE",
        "orderTrackingId": order_tracking_id,
        "orderMerchantReference": body.get("OrderMerchantReference"),
        "status": 200,
    }
