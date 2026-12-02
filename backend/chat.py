import json
from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException
from google import genai
from pydantic import BaseModel, Field
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import select
from sqlalchemy.orm import Session
from auth import current_user
from models import Product, User
from products import ProductOut, get_db

class AISettings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    gemini_api_key: str
    gemini_model: str

settings = AISettings()
client = genai.Client(api_key=settings.gemini_api_key)
router = APIRouter(prefix="/chat", tags=["chat"])

class ChatIn(BaseModel):
    message: str = Field(min_length=3, max_length=500)
    max_price: Decimal | None = Field(default=None, gt=0)

class Suggestion(BaseModel):
    reply: str
    product_ids: list[int]

@router.post("")
def gift_chat(data: ChatIn, user: User = Depends(current_user),
              db: Session = Depends(get_db)):
    query = select(Product).where(Product.stock > 0)
    if data.max_price is not None:
        query = query.where(Product.price <= data.max_price)
    products = db.scalars(query.limit(50)).all()
    if not products:
        return {"reply": "No gifts found in this budget.", "products": []}

    catalog = [ProductOut.model_validate(p).model_dump(
        mode="json", exclude={"image_url", "stock"}) for p in products]
    prompt = (
        "You are a gift shop assistant. Suggest up to 3 gifts using only "
        "the catalog. For customizable items, suggest a personal touch. "
        "If nothing fits or details are missing, ask a short question.\n"
        f"Catalog: {json.dumps(catalog)}\n"
        f"Customer: {data.message}")
    try:
        response = client.models.generate_content(
            model=settings.gemini_model,
            contents=prompt,
            config={"response_mime_type": "application/json",
                    "response_json_schema": Suggestion.model_json_schema()})
        result = Suggestion.model_validate_json(response.text or "")
    except Exception as e:
        print("AI error:", e)
        raise HTTPException(502, "AI is unavailable. Try again.")

    by_id = {p.id: p for p in products}
    picks = [ProductOut.model_validate(by_id[i])
             for i in result.product_ids if i in by_id][:3]
    return {"reply": result.reply, "products": picks}