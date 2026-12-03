from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session
from auth import current_user
from models import CartItem, Order, OrderItem, Product, User
from products import get_db

router = APIRouter(prefix="/orders", tags=["orders"])
GIFT_WRAP_FEE = Decimal("49")  # keep in sync with the app

class OrderIn(BaseModel):
    address: str = Field(min_length=10, max_length=500)
    gift_wrap: bool = False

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

    subtotal = sum((p.price * c.quantity for c, p in rows), Decimal("0"))
    fee = GIFT_WRAP_FEE if data.gift_wrap else Decimal("0")
    total = subtotal + fee
    order = Order(user_id=user.id, total=total, address=data.address,
                  gift_wrap=data.gift_wrap, gift_wrap_fee=fee)
    db.add(order)
    db.flush()  # gets order.id
    for item, product in rows:
        db.add(OrderItem(
            order_id=order.id, product_id=product.id,
            quantity=item.quantity, price=product.price,
            custom_message=item.custom_message))
        product.stock -= item.quantity
        db.delete(item)
    order_id = order.id
    db.commit()
    return {"order_id": order_id, "total": total,
            "gift_wrap": data.gift_wrap, "status": "pending"}

@router.get("")
def my_orders(user: User = Depends(current_user),
              db: Session = Depends(get_db)):
    orders = db.scalars(select(Order)
                        .where(Order.user_id == user.id)
                        .order_by(Order.id.desc())).all()
    return [{"order_id": o.id, "total": o.total, "status": o.status,
             "address": o.address, "gift_wrap": o.gift_wrap,
             "created_at": o.created_at} for o in orders]

@router.get("/{order_id}")
def order_detail(order_id: int, user: User = Depends(current_user),
                 db: Session = Depends(get_db)):
    order = db.get(Order, order_id)
    if not order or order.user_id != user.id:
        raise HTTPException(404, "Order not found")
    rows = db.execute(
        select(OrderItem, Product)
        .join(Product, OrderItem.product_id == Product.id)
        .where(OrderItem.order_id == order.id)
        .order_by(OrderItem.id)).all()
    items = [{"product_id": p.id, "name": p.name,
              "quantity": i.quantity, "price": i.price,
              "custom_message": i.custom_message,
              "subtotal": i.price * i.quantity} for i, p in rows]
    return {"order_id": order.id, "status": order.status,
            "address": order.address, "gift_wrap": order.gift_wrap,
            "gift_wrap_fee": order.gift_wrap_fee, "total": order.total,
            "created_at": order.created_at, "items": items}