# pyrefly: ignore[missing-import]
from fastapi import FastAPI
# pyrefly: ignore[missing-import]
from fastapi.middleware.cors import CORSMiddleware
# pyrefly: ignore[missing-import]
from sqlalchemy import text
from .database import engine
from .models import Base
from .routers import auth, users, patients, devices, configs

# Create database tables
Base.metadata.create_all(bind=engine)


def _ensure_schema_migrations():
    """Garante que colunas adicionadas no Módulo 2026 existam mesmo em bancos já inicializados."""
    statements = [
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS role VARCHAR DEFAULT 'MEDICO' NOT NULL",
        "ALTER TABLE patients ADD COLUMN IF NOT EXISTS clinical_profile VARCHAR DEFAULT 'ADULTO' NOT NULL",
        "ALTER TABLE alarm_configurations ADD COLUMN IF NOT EXISTS priority VARCHAR DEFAULT 'HIGH' NOT NULL",
        "ALTER TABLE alarm_configurations ADD COLUMN IF NOT EXISTS delay_seconds INTEGER DEFAULT 0 NOT NULL",
        "ALTER TABLE audit_logs ADD COLUMN IF NOT EXISTS patient_id INTEGER REFERENCES patients(id)",
        "ALTER TABLE vital_sign_logs ADD COLUMN IF NOT EXISTS acknowledged_by_user_id INTEGER REFERENCES users(id)",
        "ALTER TABLE vital_sign_logs ADD COLUMN IF NOT EXISTS acknowledged_at TIMESTAMPTZ",
    ]
    try:
        with engine.begin() as conn:
            for stmt in statements:
                conn.execute(text(stmt))
    except Exception as exc:
        print(f"[Schema Migration Notice] {exc}")


_ensure_schema_migrations()


def _auto_seed_if_empty():
    """Popula automaticamente o banco no primeiro boot (quando a tabela users está vazia)."""
    try:
        import sys
        import os
        sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        from seed_db import seed_data
        seed_data(reset=False)
    except Exception as exc:
        print(f"[Auto-Seed Notice] {exc}")


_auto_seed_if_empty()

app = FastAPI(
    title="Alarm Care Pro API",
    description="JWT Authentication & Clinical Alarm Configuration API for Alarm Care Pro (Módulo 2026)",
    version="2.1.0"
)

# Configure CORS (supports any localhost port for flutter run -d chrome)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(patients.router)
app.include_router(devices.router)
app.include_router(configs.router)


@app.get("/")
def read_root():
    return {
        "message": "Welcome to Alarm Care Pro API",
        "docs": "/docs",
        "redoc": "/redoc"
    }


@app.get("/health")
def health_check():
    return {"status": "healthy"}


if __name__ == "__main__":
    # pyrefly: ignore[missing-import]
    import uvicorn
    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=8000,
        reload=True
    )
