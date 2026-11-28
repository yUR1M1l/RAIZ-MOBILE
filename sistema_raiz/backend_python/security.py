"""Senha PBKDF2 e tokens de sessão aleatórios (somente ambiente local)."""
import hashlib
import hmac
import secrets
import time

ITERATIONS = 260_000
_sessions: dict[str, tuple[str, float]] = {}
TOKEN_TTL_SECONDS = 8 * 60 * 60

def hash_password(password: str) -> str:
    if len(password) < 6:
        raise ValueError('A senha precisa ter pelo menos 6 caracteres.')
    salt = secrets.token_bytes(16)
    digest = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), salt, ITERATIONS)
    return f'pbkdf2_sha256${ITERATIONS}${salt.hex()}${digest.hex()}'

def verify_password(password: str, stored: str | None) -> bool:
    if not stored:
        return False
    if stored.startswith('pbkdf2_sha256$'):
        try:
            _, rounds, salt, digest = stored.split('$')
            computed = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), bytes.fromhex(salt), int(rounds))
            return hmac.compare_digest(computed, bytes.fromhex(digest))
        except (ValueError, TypeError):
            return False
    # Compatibilidade com contas antigas em claro; migra no primeiro login.
    return hmac.compare_digest(password, stored)

def issue_token(user_id: str) -> str:
    token = 'raiz_token_' + secrets.token_urlsafe(32)
    _sessions[token] = (user_id, time.time() + TOKEN_TTL_SECONDS)
    return token

def resolve_token(authorization: str | None) -> str | None:
    if not authorization:
        return None
    prefix = 'Bearer '
    if not authorization.startswith(prefix):
        return None
    token = authorization[len(prefix):].strip()
    record = _sessions.get(token)
    if not record:
        return None
    uid, expires = record
    if time.time() > expires:
        _sessions.pop(token, None)
        return None
    return uid
