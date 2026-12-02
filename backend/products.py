import secrets
from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import APIKeyHeader
from pydantic import BaseModel, ConfigDict, Field
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import select
from sqlalchemy.orm import Session
from database import SessionLocal
from models import Product

class AdminSettings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    admin_key: str

admin_key = AdminSettings().admin_key
key_header = APIKeyHeader(name="X-Admin-Key")
router = APIRouter(prefix="/products", tags=["products"])

def get_db():
    with SessionLocal() as db:
        yield db

def require_admin(key: str = Depends(key_header)):
    if not secrets.compare_digest(key.encode(), admin_key.encode()):
        raise HTTPException(403, "Not allowed")

class ProductIn(BaseModel):
    name: str = Field(max_length=150)
    description: str
    price: Decimal = Field(gt=0, max_digits=10, decimal_places=2)
    stock: int = Field(ge=0)
    image_url: str | None = None
    category: str = Field(max_length=50)
    occasion: str = Field(max_length=50)
    recipient: str = Field(max_length=50)
    customizable: bool = False

class ProductOut(ProductIn):
    model_config = ConfigDict(from_attributes=True)
    id: int

@router.post("", response_model=ProductOut, status_code=201,
             dependencies=[Depends(require_admin)])
def create_product(data: ProductIn, db: Session = Depends(get_db)):
    product = Product(**data.model_dump())
    db.add(product)
    db.commit()
    db.refresh(product)
    return product

@router.get("", response_model=list[ProductOut])
def list_products(category: str | None = None,
                  max_price: Decimal | None = None,
                  db: Session = Depends(get_db)):
    query = select(Product).order_by(Product.id)
    if category:
        query = query.where(Product.category == category)
    if max_price is not None:
        query = query.where(Product.price <= max_price)
    return db.scalars(query).all()

@router.get("/{product_id}", response_model=ProductOut)
def get_product(product_id: int, db: Session = Depends(get_db)):
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(404, "Product not found")
    return product