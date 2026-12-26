from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    database_url: str = "mysql+pymysql://root:password@localhost:3306/nutriwise"
    jwt_secret: str = "dev-only-secret-change-me-in-your-env-file"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 60 * 8
    app_timezone: str = "Asia/Singapore"
    # Comma-separated allowed frontend origins (production HTTPS origins).
    # Localhost and 127.0.0.1 are allowed separately for development.
    cors_origins: str = ""
    allow_localhost_cors: bool = True
    # Password reset SMTP (retained for local development).
    smtp_host: str = ''
    smtp_port: int = 587
    smtp_username: str = ''
    smtp_password: str = ''
    smtp_from_email: str = ''
    # Mailtrap HTTPS Email Sandbox API (preferred over SMTP when configured).
    # Never expose the API token to Flutter or commit it to GitHub.
    mailtrap_api_token: str = ''
    mailtrap_sandbox_id: str = ''
    mailtrap_from_email: str = ''
    mailtrap_api_base_url: str = 'https://sandbox.api.mailtrap.io'
    # OAuth 2.0 Web client ID (public identifier, configured in Google Cloud).
    google_client_id: str = ''

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
