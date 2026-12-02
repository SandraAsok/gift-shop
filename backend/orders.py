from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session
from auth import current_user
from models import CartItem, Order, OrderItem, Product, User
from products import get_db

router = APIRouter(prefix="/orders", tags=["orders"])

class OrderIn(BaseModel):
    address: str = Field(min_length=10, max_length=500)
    custom_messages: dict[int, str] = {}  # product_id: message

@router.post("", status_code=201)
def place_order(data: OrderIn, user: User = Depends(current_user),
                db: Session = Depends(get_db)):
    # Locks rows so two checkouts can't sell the same stock
    rows = db.execute(
        select(CartItem, Product)
        .join(Product, CartItem.product_id == Product.id)
        .where(CartItem.user_id == user.id)
        .order_by(Product.id)
        .with_for_update()).all()
    if not rows:
        raise HTTPException(400, "Cart is empty")
    for item, product in rows:
        if item.quantity > product.stock:
            raise HTTPException(400, f"Not enough stock: {product.name}")

    total = sum(p.price * c.quantity for c, p in rows)
    order = Order(user_id=user.id, total=total, address=data.address)
    db.add(order)
    db.flush()  # gets order.id
    for item, product in rows:
        db.add(OrderItem(
            order_id=order.id, product_id=product.id,
            quantity=item.quantity, price=product.price,
            custom_message=data.custom_messages.get(product.id)))
        product.stock -= item.quantity
        db.delete(item)
    db.commit()
    return {"order_id": order.id, "total": total, "status": order.status}

@router.get("")
def my_orders(user: User = Depends(current_user),
              db: Session = Depends(get_db)):
    orders = db.scalars(select(Order)
                        .where(Order.user_id == user.id)
                        .order_by(Order.id.desc())).all()
    return [{"order_id": o.id, "total": o.total, "status": o.status,
             "address": o.address, "created_at": o.created_at}
            for o in orders]