from fastapi import FastAPI

app = FastAPI(title="Gift Shop API")
from fastapi.middleware.cors import CORSMiddleware

from admin import router as admin_router
app.include_router(admin_router)

app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1):\d+",
    allow_methods=["*"],
    allow_headers=["*"],
)

from chat import router as chat_router
app.include_router(chat_router)
from orders import router as orders_router
app.include_router(orders_router)

from cart import router as cart_router
app.include_router(cart_router)
from auth import router as auth_router
app.include_router(auth_router)

from products import router as products_router
app.include_router(products_router)

from sqlalchemy import text
from database import engine

@app.get("/health/db")
def health_db():
    with engine.connect() as conn:
        conn.execute(text("SELECT 1"))
    return {"database": "ok"}

@app.get("/health")
def health():
    return {"status": "ok"} 