from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    AZURE_TENANT_ID: str
    AZURE_CLIENT_ID: str
    AZURE_CLIENT_SECRET: str
    REDIRECT_URI: str = "http://localhost:8000/auth/callback"
    SESSION_SECRET: str = "change-me-in-production"

    class Config:
        env_file = ".env"


settings = Settings()
