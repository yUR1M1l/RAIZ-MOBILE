from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from database import engine, Base, SessionLocal
from seed import seed_database
from routers import auth, cliente, vendedor, entregador, admin

# Cria as tabelas no banco de dados se não existirem
Base.metadata.create_all(bind=engine)

# Popula o banco com dados botânicos semente
with SessionLocal() as db:
    seed_database(db)

app = FastAPI(
    title="🌿 RAIZ Marketplace — Backend API Consolidada (v5.0)",
    description="Backend oficial completo e funcional do marketplace botânico RAIZ (v5.0). "
                "Cobre 100% dos fluxos de Cliente (UC), Vendedor/Produtor (UP), Entregador (UE) e Administrador (UA) com RBAC e sincronização em tempo real.",
    version="5.0.0",
    docs_url="/docs",
    redoc_url="/redoc"
)

# Configuração de CORS para permitir acesso dos PWAs e apps frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://127.0.0.1:3000", "http://localhost:3000"],
    allow_origin_regex=r"^http://(?:192\.168\.\d{1,3}\.\d{1,3}|10\.\d{1,3}\.\d{1,3}\.\d{1,3}):3000$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Registro dos roteadores por persona (UC, UP, UE e UA)
app.include_router(auth.router)
app.include_router(cliente.router)
app.include_router(vendedor.router)
app.include_router(entregador.router)
app.include_router(admin.router)

@app.get("/", tags=["Status"])
def root():
    return {
        "status": "online",
        "sistema": "RAIZ — Marketplace de Plantas e Jardinagem (v5.0)",
        "versao": "5.0.0",
        "docs_swagger": "/docs",
        "docs_redoc": "/redoc",
        "perfis_suportados": ["UC (cliente)", "UP (vendedor)", "UE (entregador)", "UA (admin)"],
        "modulos": {
            "auth": "/api/auth",
            "cliente": "/api/cliente",
            "vendedor": "/api/vendedor",
            "entregador": "/api/entregador",
            "admin": "/api/admin"
        }
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
