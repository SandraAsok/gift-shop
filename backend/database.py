from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str

engine = create_engine(Settings().database_url)
SessionLocal = sessionmaker(bind=engine)

class Base(DeclarativeBase):
    pass