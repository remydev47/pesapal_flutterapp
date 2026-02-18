from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..core.database import get_db
from ..core.security import (
    hash_password,
    verify_password,
    create_access_token,
    create_refresh_token,
    verify_token,
    pwd_context,
)
from ..models.user import User, RefreshToken
from ..schemas.user import (
    UserRegister,
    UserLogin,
    UserResponse,
    TokenResponse,
    RefreshTokenRequest,
)
from ..core.config import settings

router = APIRouter()


def _create_tokens_for_user(user: User, db: Session) -> TokenResponse:
    """Helper to create access + refresh tokens and store the refresh token hash."""
    access_token = create_access_token(data={"sub": user.id})
    refresh_token = create_refresh_token(data={"sub": user.id})

    # Store hashed refresh token for revocation support
    token_hash = pwd_context.hash(refresh_token)
    db_refresh = RefreshToken(
        user_id=user.id,
        token_hash=token_hash,
        expires_at=datetime.now(timezone.utc)
        + timedelta(days=settings.refresh_token_expire_days),
    )
    db.add(db_refresh)
    db.commit()

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=UserResponse.model_validate(user),
    )


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def register(body: UserRegister, db: Session = Depends(get_db)):
    """Register a new user account and return authentication tokens."""
    # Check for existing email
    existing = db.query(User).filter(User.email == body.email).first()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists",
        )

    # Create user
    user = User(
        email=body.email,
        phone=body.phone,
        password_hash=hash_password(body.password),
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    return _create_tokens_for_user(user, db)


@router.post("/login", response_model=TokenResponse)
def login(body: UserLogin, db: Session = Depends(get_db)):
    """Authenticate a user and return tokens."""
    user = db.query(User).filter(User.email == body.email).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    if not verify_password(body.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    return _create_tokens_for_user(user, db)


@router.post("/refresh", response_model=TokenResponse)
def refresh_token(body: RefreshTokenRequest, db: Session = Depends(get_db)):
    """Exchange a valid refresh token for new access + refresh tokens (rotation)."""
    from jose import jwt, JWTError

    # Decode the refresh token
    try:
        payload = jwt.decode(
            body.refresh_token,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
        )
        user_id = payload.get("sub")
        token_type = payload.get("type")
        if not user_id or token_type != "refresh":
            raise HTTPException(status_code=401, detail="Invalid refresh token")
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid or expired refresh token")

    # Find a matching, non-revoked stored token
    stored_tokens = (
        db.query(RefreshToken)
        .filter(RefreshToken.user_id == user_id, RefreshToken.revoked == False)
        .all()
    )

    matched_token = None
    for stored in stored_tokens:
        if pwd_context.verify(body.refresh_token, stored.token_hash):
            matched_token = stored
            break

    if not matched_token:
        raise HTTPException(status_code=401, detail="Refresh token not found or revoked")

    # Revoke the old token (rotation)
    matched_token.revoked = True
    db.commit()

    # Get the user and issue new tokens
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=401, detail="User not found")

    return _create_tokens_for_user(user, db)


@router.post("/logout", status_code=status.HTTP_200_OK)
def logout(
    body: RefreshTokenRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token),
):
    """Revoke the provided refresh token (logout)."""
    stored_tokens = (
        db.query(RefreshToken)
        .filter(
            RefreshToken.user_id == current_user.id,
            RefreshToken.revoked == False,
        )
        .all()
    )

    for stored in stored_tokens:
        if pwd_context.verify(body.refresh_token, stored.token_hash):
            stored.revoked = True
            db.commit()
            return {"detail": "Successfully logged out"}

    # Even if token not found, return success (don't leak info)
    return {"detail": "Successfully logged out"}
