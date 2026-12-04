from datetime import datetime, timedelta, timezone
import jwt
from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token as google_id_token
from pwdlib import PasswordHash
from pydantic import BaseModel, EmailStr, Field
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from models import User
from products import get_db

class AuthSettings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    secret_key: str
    firebase_project_id: str = ""

settings = AuthSettings()
secret_key = settings.secret_key
firebase_project_id = settings.firebase_project_id
firebase_request = google_requests.Request()
password_hash = PasswordHash.recommended()
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="auth/login")
router = APIRouter(prefix="/auth", tags=["auth"])

class SignupIn(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)

class UserOut(BaseModel):
    id: int
    name: str
    email: str | None = None
    phone: str | None = None
    is_admin: bool = False

def make_token(user_id: int) -> str:
    expires = datetime.now(timezone.utc) + timedelta(days=1)
    return jwt.encode({"sub": str(user_id), "exp": expires},
                      secret_key, algorithm="HS256")

@router.post("/signup", response_model=UserOut, status_code=201)
def signup(data: SignupIn, db: Session = Depends(get_db)):
    user = User(name=data.name, email=data.email.lower(),
                password_hash=password_hash.hash(data.password))
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        raise HTTPException(409, "Email already registered")
    db.refresh(user)
    return user

@router.post("/login")
def login(form: OAuth2PasswordRequestForm = Depends(),
          db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == form.username.lower()))
    if (not user or not user.password_hash
            or not password_hash.verify(form.password, user.password_hash)):
        raise HTTPException(401, "Wrong email or password")
    return {"access_token": make_token(user.id), "token_type": "bearer"}

class FirebaseIn(BaseModel):
    id_token: str = Field(min_length=20, max_length=4096)
    name: str | None = Field(default=None, max_length=100)

@router.post("/firebase")
def firebase_login(data: FirebaseIn, db: Session = Depends(get_db)):
    if not firebase_project_id:
        raise HTTPException(503, "Firebase login is not configured")
    try:
        claims = google_id_token.verify_firebase_token(
            data.id_token, firebase_request, audience=firebase_project_id)
    except ValueError:
        raise HTTPException(401, "Invalid sign-in")
    except Exception as e:
        print("Firebase verify error:", e)
        raise HTTPException(502, "Could not verify sign-in. Try again.")
    if not claims:
        raise HTTPException(401, "Invalid sign-in")

    uid = claims.get("sub")
    email = (claims.get("email") or "").lower() or None
    email_ok = bool(email and claims.get("email_verified"))
    phone = claims.get("phone_number")
    name = (claims.get("name") or data.name or "").strip()[:100]

    user = db.scalar(select(User).where(User.firebase_uid == uid))
    if not user and email_ok:
        user = db.scalar(select(User).where(User.email == email))
    if not user and phone:
        user = db.scalar(select(User).where(User.phone == phone))

    if user:
        if user.firebase_uid and user.firebase_uid != uid:
            raise HTTPException(409, "Account conflict")
        user.firebase_uid = uid
        if phone and not user.phone:
            user.phone = phone
        if email_ok and not user.email:
            user.email = email
    else:
        user = User(name=name or phone or email or "Customer",
                    email=email if email_ok else None, phone=phone,
                    firebase_uid=uid, password_hash=None)
        db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(409, "Account conflict")
    db.refresh(user)
    return {"access_token": make_token(user.id), "token_type": "bearer"}

def current_user(token: str = Depends(oauth2_scheme),
                 db: Session = Depends(get_db)):
    error = HTTPException(401, "Please log in again",
                          headers={"WWW-Authenticate": "Bearer"})
    try:
        data = jwt.decode(token, secret_key, algorithms=["HS256"],
                          options={"require": ["sub", "exp"]})
        user = db.get(User, int(data["sub"]))
    except (jwt.InvalidTokenError, ValueError):
        raise error
    if not user:
        raise error
    return user

@router.get("/me", response_model=UserOut)
def me(user: User = Depends(current_user)):
    return user