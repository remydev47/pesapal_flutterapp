from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session
from sqlalchemy import desc

from ..core.database import get_db
from ..core.security import verify_token
from ..models.user import User
from ..models.transaction import Transaction, TransactionStatus
from ..schemas.transaction import (
    TransactionResponse,
    TransactionListResponse,
    StatusResponse,
)

router = APIRouter()


@router.get("", response_model=TransactionListResponse)
def list_transactions(
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    status_filter: str = Query("all", alias="status"),
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token),
):
    """List the current user's transactions with pagination and optional status filter."""
    query = db.query(Transaction).filter(Transaction.user_id == current_user.id)

    # Apply status filter
    if status_filter != "all":
        try:
            ts = TransactionStatus(status_filter.upper())
            query = query.filter(Transaction.status == ts)
        except ValueError:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid status filter: {status_filter}. Use: all, pending, processing, completed, failed, cancelled",
            )

    total = query.count()
    items = (
        query.order_by(desc(Transaction.created_at))
        .offset((page - 1) * per_page)
        .limit(per_page)
        .all()
    )

    return TransactionListResponse(
        items=[
            TransactionResponse(
                id=t.id,
                user_id=t.user_id,
                amount_kes=t.amount_kes,
                recipient=t.recipient,
                payment_method=t.payment_method.value if hasattr(t.payment_method, 'value') else str(t.payment_method),
                status=t.status.value if hasattr(t.status, 'value') else str(t.status),
                pesapal_order_id=t.pesapal_order_id,
                bank_reference=t.bank_reference,
                failure_reason=t.failure_reason,
                created_at=t.created_at,
                updated_at=t.updated_at,
            )
            for t in items
        ],
        total=total,
        page=page,
        per_page=per_page,
    )


@router.get("/{transaction_id}/status", response_model=StatusResponse)
def get_transaction_status(
    transaction_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token),
):
    """Get the current status of a specific transaction. Only the owner can access."""
    txn = db.query(Transaction).filter(Transaction.id == transaction_id).first()

    if not txn:
        raise HTTPException(status_code=404, detail="Transaction not found")

    if txn.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have access to this transaction",
        )

    return StatusResponse(
        transaction_id=txn.id,
        status=txn.status.value if hasattr(txn.status, 'value') else str(txn.status),
        updated_at=txn.updated_at,
    )
