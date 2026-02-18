import uuid
import enum
from sqlalchemy import Column, String, Numeric, DateTime, Enum
from sqlalchemy.sql import func
from ..core.database import Base


class PaymentMethod(str, enum.Enum):
    PESAPAL = "pesapal"
    VISA = "visa"
    BANK = "bank"


class TransactionStatus(str, enum.Enum):
    PENDING = "PENDING"
    PROCESSING = "PROCESSING"
    COMPLETED = "COMPLETED"
    FAILED = "FAILED"
    CANCELLED = "CANCELLED"


class Transaction(Base):
    """Payment transaction record."""

    __tablename__ = "transactions"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), nullable=False, index=True)
    amount_kes = Column(Numeric(12, 2), nullable=False)
    recipient = Column(String(255), nullable=False)
    payment_method = Column(Enum(PaymentMethod), nullable=False)
    status = Column(
        Enum(TransactionStatus),
        default=TransactionStatus.PENDING,
        nullable=False,
    )
    pesapal_order_id = Column(String(255), nullable=True, index=True)
    bank_reference = Column(String(255), nullable=True)
    idempotency_key = Column(String(255), unique=True, nullable=False, index=True)
    failure_reason = Column(String(500), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now(), index=True)
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())
