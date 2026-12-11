import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from typing import Callable

from fastapi import Depends, Header, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import User

_RUNTIME_FALLBACK_SECRET = secrets.token_hex(32)
TOKEN_TTL_SECONDS = 7 * 24 * 60 * 60
PBKDF2_ITERATIONS = 210_000


def _get_session_secret() -> bytes:
    configured = os.getenv("SESSION_SECRET", "").strip()
    if configured and "REPLACE_WITH" not in configured:
        return configured.encode("utf-8")
    return _RUNTIME_FALLBACK_SECRET.encode("utf-8")


def hash_password(password: str) -> str:
    salt = secrets.token_hex(16)
    if hasattr(hashlib, "scrypt"):
        derived = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt.encode("utf-8"),
            n=16384,
            r=8,
            p=1,
            dklen=64,
        )
        return f"scrypt:{salt}:{derived.hex()}"
    # Portable fallback for macOS LibreSSL / minimal OpenSSL builds without hashlib.scrypt
    derived = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), salt.encode("utf-8"), PBKDF2_ITERATIONS, dklen=64
    )
    return f"pbkdf2:{salt}:{derived.hex()}"


def verify_password(password: str, stored_hash: str) -> bool:
    parts = stored_hash.split(":")
    if len(parts) == 3:
        algo, salt, expected_hex = parts
        if algo == "scrypt" and hasattr(hashlib, "scrypt"):
            derived = hashlib.scrypt(
                password.encode("utf-8"),
                salt=salt.encode("utf-8"),
                n=16384,
                r=8,
                p=1,
                dklen=64,
            )
            return hmac.compare_digest(derived.hex(), expected_hex)
        if algo == "pbkdf2":
            derived = hashlib.pbkdf2_hmac(
                "sha256", password.encode("utf-8"), salt.encode("utf-8"), PBKDF2_ITERATIONS, dklen=64
            )
            return hmac.compare_digest(derived.hex(), expected_hex)
        return False

    # Backward compatibility with legacy salt:hex scrypt hashes from Node backend
    if len(parts) == 2 and hasattr(hashlib, "scrypt"):
        salt, expected_hex = parts
        if not salt or not expected_hex:
            return False
        derived = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt.encode("utf-8"),
            n=16384,
            r=8,
            p=1,
            dklen=64,
        )
        return hmac.compare_digest(derived.hex(), expected_hex)
    return False


def hash_otp(otp: str) -> str:
    return hmac.new(_get_session_secret(), otp.encode("utf-8"), hashlib.sha256).hexdigest()


def sign_session_token(user: User) -> str:
    payload = {
        "userId": user.id,
        "uid": user.uid,
        "role": user.role,
        "loginId": user.login_id,
        "exp": int(time.time()) + TOKEN_TTL_SECONDS,
    }
    encoded = base64.urlsafe_b64encode(
        json.dumps(payload, separators=(",", ":")).encode("utf-8")
    ).decode("ascii")
    sig = hmac.new(_get_session_secret(), encoded.encode("ascii"), hashlib.sha256).hexdigest()
    return f"{encoded}.{sig}"


def verify_session_token(token: str) -> dict | None:
    if "." not in token:
        return None
    encoded, provided_sig = token.split(".", 1)
    expected_sig = hmac.new(_get_session_secret(), encoded.encode("ascii"), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(provided_sig, expected_sig):
        return None
    try:
        padded = encoded + "=" * (-len(encoded) % 4)
        payload = json.loads(base64.urlsafe_b64decode(padded.encode("ascii")).decode("utf-8"))
        if int(payload.get("exp", 0)) < int(time.time()):
            return None
        return payload
    except Exception:
        return None


def resolve_user_from_token(token: str, db: Session) -> User | None:
    payload = verify_session_token(token)
    if not payload or not isinstance(payload.get("userId"), int):
        return None
    user = db.query(User).filter(User.id == payload["userId"]).first()
    if not user or user.status != "Active":
        return None
    return user


def get_current_user(
    authorization: str | None = Header(default=None),
    db: Session = Depends(get_db),
) -> User:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Unauthorized: Missing authentication token.")
    token = authorization[7:].strip()
    user = resolve_user_from_token(token, db)
    if not user:
        raise HTTPException(status_code=401, detail="Unauthorized: Invalid or expired session token.")
    return user


def require_roles(*allowed_roles: str) -> Callable:
    def _dep(user: User = Depends(get_current_user)) -> User:
        if user.role not in allowed_roles:
            raise HTTPException(status_code=403, detail="Forbidden: Insufficient role permissions.")
        return user

    return _dep
