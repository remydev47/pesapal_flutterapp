"""Server-side PDF receipt generation service.

Note: The Flutter app has its own client-side PDF generator.
This module can be used for server-generated receipts if needed.
"""

from io import BytesIO
from datetime import datetime


def generate_receipt_text(
    transaction_id: str,
    amount: float,
    recipient: str,
    payment_method: str,
    status: str,
    bank_reference: str | None = None,
    created_at: datetime | None = None,
) -> str:
    """Generate a plain-text receipt for a transaction."""
    date_str = created_at.strftime("%B %d, %Y · %H:%M") if created_at else "N/A"

    lines = [
        "=" * 40,
        "       PAYMENT RECEIPT",
        "=" * 40,
        "",
        f"  Transaction ID: {transaction_id[:8]}...",
        f"  Amount:         KES {amount:,.2f}",
        f"  Recipient:      {recipient}",
        f"  Method:         {payment_method.upper()}",
        f"  Status:         {status}",
        f"  Date:           {date_str}",
    ]

    if bank_reference:
        lines.append(f"  Bank Ref:       {bank_reference}")

    lines.extend([
        "",
        "-" * 40,
        "  Thank you for using our payment service.",
        "  Powered by Pesapal Demo App",
        "=" * 40,
    ])

    return "\n".join(lines)
