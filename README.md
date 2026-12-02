# Gift Shop with AI Gift Assistant

A mobile e-commerce app for a gift shop. Customers can browse gifts, build a cart, place orders, and ask an AI assistant for gift ideas within their budget.

## Features
- Signup and login with JWT
- Product list, details, cart and checkout
- Checkout saves the order, reduces stock and clears the cart in one transaction
- AI gift chat that suggests only products from the shop's catalogue

## Tech
Flutter, FastAPI, PostgreSQL, SQLAlchemy, Alembic, JWT, Gemini API

## How the AI chat works
1. The backend filters in-stock products by the customer's budget.
2. It sends only those products and the customer's message to the model.
3. The model returns a reply and product IDs, and the backend returns only IDs that exist in the filtered list.

## Run the backend
1. Create a PostgreSQL database named `gift_shop`.
2. Copy `backend/.env.example` to `backend/.env` and fill in your values.
3. In `backend`: create a venv, install the packages, run `alembic upgrade head`, then `fastapi dev main.py`.

## Run the app
In `app`: `flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8000`

## Status
[Screenshots to be added] · Payments and deployment in progress