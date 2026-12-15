from datetime import datetime, timedelta
import bcrypt
from fastapi import Depends, HTTPException
from fastapi.security import OAuth2PasswordBearer
from jose import jwt, JWTError
from sqlalchemy.orm import Session
from .config import settings
from .database import get_db
from . import models

oauth2 = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")

def hash_password(p: str) -> str:
    return bcrypt.hashpw(p.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

def verify_password(p: str, h: str) -> bool:
    return bcrypt.checkpw(p.encode("utf-8"), h.encode("utf-8"))

def create_token(user_id: int):
    exp = datetime.utcnow() + timedelta(minutes=settings.access_token_minutes)
    return jwt.encode({"sub": str(user_id), "exp": exp}, settings.jwt_secret, settings.jwt_algorithm)

def user_from_token(token: str, db: Session) -> models.User:
    try:
        uid = int(jwt.decode(token, settings.jwt_secret, [settings.jwt_algorithm])["sub"])
    except (JWTError, KeyError, ValueError):
        raise HTTPException(401, "Invalid token")
    user = db.get(models.User, uid)
    if not user:
        raise HTTPException(401, "User not found")
    return user

def current_user(token: str = Depends(oauth2), db: Session = Depends(get_db)):
    return user_from_token(token, db)
