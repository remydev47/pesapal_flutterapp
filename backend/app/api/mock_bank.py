import asyncio
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from ..core.database import get_db
from ..core.security import verify_token
from ..models.user import User
from ..models.transaction import Transaction, TransactionStatus

router = APIRouter()


@router.post("/bank-transfer")
async def mock_bank_transfer(
    transaction_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token),
):
    """Simulate a bank transfer with realistic processing delay.

    This mock endpoint waits 3 seconds (simulating bank processing),
    then marks the transaction as COMPLETED with a generated bank reference.
    """
    txn = (
        db.query(Transaction)
        .filter(
            Transaction.id == transaction_id,
            Transaction.user_id == current_user.id,
        )
        .first()
    )

    if not txn:
        raise HTTPException(status_code=404, detail="Transaction not found")

    if txn.status == TransactionStatus.COMPLETED:
        return {
            "status": "success",
            "reference": txn.bank_reference,
            "transaction_id": str(transaction_id),
            "message": "Transaction already completed",
            "processed_at": datetime.now(timezone.utc).isoformat(),
        }

    # Simulate realistic bank processing delay
    await asyncio.sleep(3)

    bank_ref = f"BANK-{uuid.uuid4().hex[:8].upper()}"
    txn.status = TransactionStatus.COMPLETED
    txn.bank_reference = bank_ref
    db.commit()

    return {
        "status": "success",
        "reference": bank_ref,
        "transaction_id": str(transaction_id),
        "message": "Bank transfer completed successfully",
        "processed_at": datetime.now(timezone.utc).isoformat(),
    }
