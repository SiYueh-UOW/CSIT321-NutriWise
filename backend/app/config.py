from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str = "mysql+pymysql://root:password@localhost:3306/nutriwise"
    jwt_secret: str = "dev-only-secret-change-me-in-your-env-file"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 60 * 8
    app_timezone: str = "Asia/Singapore"

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
