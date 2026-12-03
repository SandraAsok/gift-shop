from typing import Literal
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.orm import Session
from auth import current_user
from models import Order, OrderItem, Product, User
from products import ProductIn, ProductOut, get_db

def require_admin_user(user: User = Depends(current_user)):
    if not user.is_admin:
        raise HTTPException(403, "Admins only")
    return user

router = APIRouter(prefix="/admin", tags=["admin"],
                   dependencies=[Depends(require_admin_user)])

@router.post("/products", response_model=ProductOut, status_code=201)
def create_product(data: ProductIn, db: Session = Depends(get_db)):
    product = Product(**data.model_dump())
    db.add(product)
    db.commit()
    db.refresh(product)
    return product

@router.put("/products/{product_id}", response_model=ProductOut)
def update_product(product_id: int, data: ProductIn,
                   db: Session = Depends(get_db)):
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(404, "Product not found")
    for key, value in data.model_dump().items():
        setattr(product, key, value)
    db.commit()
    db.refresh(product)
    return product

@router.get("/orders")
def all_orders(db: Session = Depends(get_db)):
    rows = db.execute(
        select(Order, User)
        .join(User, Order.user_id == User.id)
        .order_by(Order.id.desc())).all()
    return [{"order_id": o.id, "customer": u.name, "email": u.email,
             "total": o.total, "status": o.status, "address": o.address,
             "gift_wrap": o.gift_wrap, "created_at": o.created_at}
            for o, u in rows]

@router.get("/orders/{order_id}")
def admin_order_detail(order_id: int, db: Session = Depends(get_db)):
    order = db.get(Order, order_id)
    if not order:
        raise HTTPException(404, "Order not found")
    customer = db.get(User, order.user_id)
    rows = db.execute(
        select(OrderItem, Product)
        .join(Product, OrderItem.product_id == Product.id)
        .where(OrderItem.order_id == order.id)
        .order_by(OrderItem.id)).all()
    items = [{"name": p.name, "quantity": i.quantity, "price": i.price,
              "custom_message": i.custom_message,
              "subtotal": i.price * i.quantity} for i, p in rows]
    return {"order_id": order.id, "status": order.status,
            "customer": customer.name, "email": customer.email,
            "address": order.address, "gift_wrap": order.gift_wrap,
            "gift_wrap_fee": order.gift_wrap_fee, "total": order.total,
            "created_at": order.created_at, "items": items}

class StatusIn(BaseModel):
    status: Literal["pending", "confirmed", "packed", "shipped",
                    "delivered", "cancelled"]

@router.patch("/orders/{order_id}/status")
def set_status(order_id: int, data: StatusIn,
               db: Session = Depends(get_db)):
    order = db.scalar(select(Order).where(Order.id == order_id)
                      .with_for_update())
    if not order:
        raise HTTPException(404, "Order not found")
    if order.status == data.status:
        return {"status": order.status}
    if order.status == "cancelled":
        raise HTTPException(400, "Cancelled orders can't be changed")
    if data.status == "cancelled":
        if order.status == "delivered":
            raise HTTPException(400, "Delivered orders can't be cancelled")
        rows = db.execute(
            select(OrderItem, Product)
            .join(Product, OrderItem.product_id == Product.id)
            .where(OrderItem.order_id == order.id)
            .with_for_update()).all()
        for item, product in rows:
            product.stock += item.quantity  # put stock back
    order.status = data.status
    db.commit()
    return {"status": data.status}