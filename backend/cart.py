from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session
from auth import current_user
from models import CartItem, Product, User
from products import get_db

router = APIRouter(prefix="/cart", tags=["cart"])

class CartIn(BaseModel):
    quantity: int = Field(ge=1, le=100)
    custom_message: str | None = Field(default=None, max_length=200)

def find_item(db: Session, user_id: int, product_id: int):
    return db.scalar(select(CartItem).where(
        CartItem.user_id == user_id,
        CartItem.product_id == product_id))


@router.get("")
def view_cart(user: User = Depends(current_user),
              db: Session = Depends(get_db)):
    rows = db.execute(
        select(CartItem, Product)
        .join(Product, CartItem.product_id == Product.id)
        .where(CartItem.user_id == user.id)
        .order_by(CartItem.id)).all()
    items = [{"product_id": p.id, "name": p.name, "price": p.price,
              "image_url": p.image_url, "quantity": c.quantity,
              "custom_message": c.custom_message,
              "subtotal": p.price * c.quantity} for c, p in rows]
    total = sum((i["subtotal"] for i in items), Decimal("0"))
    return {"items": items, "total": total}

@router.put("/{product_id}")
def set_item(product_id: int, data: CartIn,
             user: User = Depends(current_user),
             db: Session = Depends(get_db)):
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(404, "Product not found")
    if data.quantity > product.stock:
        raise HTTPException(400, "Not enough stock")
    message = (data.custom_message or "").strip() or None
    if message and not product.customizable:
        raise HTTPException(400, "This gift can't be personalised")
    item = find_item(db, user.id, product_id)
    if item:
        item.quantity = data.quantity
        item.custom_message = message
    else:
        db.add(CartItem(user_id=user.id, product_id=product_id,
                        quantity=data.quantity, custom_message=message))
    db.commit()
    return {"message": "Cart updated"}

@router.delete("/{product_id}", status_code=204)
def remove_item(product_id: int, user: User = Depends(current_user),
                db: Session = Depends(get_db)):
    item = find_item(db, user.id, product_id)
    if not item:
        raise HTTPException(404, "Item not in cart")
    db.delete(item)
    db.commit()