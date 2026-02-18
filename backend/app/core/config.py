from pydantic_settings import BaseSettings
from functools import lru_cache


class Settings(BaseSettings):
    """Application settings loaded from .env file."""

    database_url: str = "sqlite:///./payapp.db"
    jwt_secret: str = "change-me-in-production"
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = 7
    pesapal_consumer_key: str = ""
    pesapal_consumer_secret: str = ""
    pesapal_base_url: str = "https://cybqa.pesapal.com/pesapalv3"
    pesapal_ipn_url: str = "http://localhost:8000/ipn/pesapal"
    app_env: str = "development"

    model_config = {"env_file": ".env", "extra": "ignore"}


@lru_cache()
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
