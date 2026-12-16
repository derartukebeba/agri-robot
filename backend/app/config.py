from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    database_url: str = "sqlite:///./dev.db"
    mqtt_host: str = "localhost"
    mqtt_port: int = 1883
    influx_url: str = "http://localhost:8086"
    influx_token: str = ""
    influx_org: str = "agri"
    influx_bucket: str = "sensors"
    jwt_secret: str = "dev-secret"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 60
    fcm_credentials_file: str = ""
    max_drive_speed: float = 1.0

    class Config:
        env_file = ".env"

settings = Settings()
