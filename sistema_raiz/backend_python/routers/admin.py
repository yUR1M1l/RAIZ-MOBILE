from datetime import datetime
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Header, Query
from sqlalchemy.orm import Session
from database import get_db
from models import (
    Usuario, Produto, Pedido, Corrida, Loja, VendaDiaria,
    EntregadorPerfil, Disputa, LogSeguranca
)
from schemas import (
    UserResponse, UsuarioAdminCreate, UsuarioAdminUpdate,
    ProdutoResponse, DisputaCreate, DisputaUpdate, DisputaResponse,
    LogSegurancaResponse, VendaDiariaResponse
)
from routers.auth import verificar_rbac_rota, registrar_log_seguranca, ROLE_ALIASES
from security import hash_password

router = APIRouter(prefix="/api/admin", tags=["Administrador (UA) — Dashboard & Governança"])

def check_admin_access(
    authorization: Optional[str] = Header(None),
    x_user_role: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    return verificar_rbac_rota(["admin"], "Painel Administrativo (UA)", authorization, x_user_role, db)

# ====================
# 1. DASHBOARD ADMINISTRATIVO COM DADOS PERSISTIDOS
# ====================
@router.get("/dashboard")
def get_admin_dashboard(
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    usuarios = db.query(Usuario).all()
    produtos = db.query(Produto).all()
    pedidos = db.query(Pedido).all()
    corridas = db.query(Corrida).all()
    disputas = db.query(Disputa).all()
    logs = db.query(LogSeguranca).order_by(LogSeguranca.id.desc()).limit(25).all()
    vendas = db.query(VendaDiaria).order_by(VendaDiaria.id.asc()).all()
    loja = db.query(Loja).first()
    entregador = db.query(EntregadorPerfil).first()

    soma_pedidos = sum(p.total for p in pedidos if p.status != "Cancelado")
    faturamento_base = loja.faturamento_mensal if loja else 1250.0
    gmv_total = round(faturamento_base + soma_pedidos, 2)

    avaliacoes = [p.avaliacao_nota for p in pedidos if p.avaliacao_nota is not None]
    nota_media = round(sum(avaliacoes) / len(avaliacoes), 2) if avaliacoes else 4.85

    perfis_count = {
        "cliente": sum(1 for u in usuarios if u.role == "cliente"),
        "vendedor": sum(1 for u in usuarios if u.role == "vendedor"),
        "entregador": sum(1 for u in usuarios if u.role == "entregador"),
        "admin": sum(1 for u in usuarios if u.role == "admin")
    }

    bloqueios_count = db.query(LogSeguranca).filter(LogSeguranca.status_http.in_([401, 403])).count()

    return {
        "kpis": {
            "gmv_total": gmv_total,
            "total_pedidos": len(pedidos),
            "pedidos_entregues": sum(1 for p in pedidos if p.status == "Entregue"),
            "pedidos_em_andamento": sum(1 for p in pedidos if p.status != "Entregue"),
            "total_produtos": len(produtos),
            "produtos_ativos": sum(1 for p in produtos if p.ativo),
            "produtos_pausados": sum(1 for p in produtos if not p.ativo),
            "total_usuarios": len(usuarios),
            "usuarios_por_perfil": perfis_count,
            "total_corridas": len(corridas),
            "corridas_concluidas": sum(1 for c in corridas if c.status == "Concluída"),
            "saldo_entregadores": entregador.saldo_carteira if entregador else 0.0,
            "total_disputas": len(disputas),
            "disputas_abertas": sum(1 for d in disputas if d.status in ["Aberta", "Em análise"]),
            "bloqueios_seguranca": bloqueios_count,
            "nota_media_plataforma": nota_media
        },
        "vendas_diarias": [VendaDiariaResponse.model_validate(v) for v in vendas],
        "ultimos_logs": [LogSegurancaResponse.model_validate(l) for l in logs]
    }

# ====================
# 2. CRUD DE USUÁRIOS E PARCEIROS (UC, UP, UE, UA)
# ====================
@router.get("/usuarios", response_model=List[UserResponse])
def listar_usuarios(
    role: Optional[str] = Query(None, description="Filtrar por cliente, vendedor, entregador, admin"),
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    query = db.query(Usuario)
    if role and role.lower() != "todos":
        role_norm = ROLE_ALIASES.get(role.lower().strip(), role.lower().strip())
        query = query.filter(Usuario.role == role_norm)
    return query.order_by(Usuario.created_at.desc()).all()

@router.post("/usuarios", response_model=UserResponse)
def criar_usuario_admin(
    user_in: UsuarioAdminCreate,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    email_clean = user_in.email.lower().strip()
    if db.query(Usuario).filter(Usuario.email == email_clean).first():
        raise HTTPException(status_code=400, detail="E-mail já cadastrado.")
    role_norm = ROLE_ALIASES.get(user_in.role.lower().strip(), "cliente")
    novo = Usuario(
        nome=user_in.nome,
        email=email_clean,
        senha_hash=hash_password(user_in.password or "123456"),
        role=role_norm,
        telefone=user_in.telefone,
        endereco=user_in.endereco
    )
    db.add(novo)
    db.commit()
    db.refresh(novo)
    registrar_log_seguranca(
        db, "ACAO_ADMIN", "admin@raizmarketplace.com", "admin",
        f"POST /api/admin/usuarios ({novo.email})", 200,
        f"Administrador cadastrou usuário '{novo.nome}' com perfil '{novo.role}'."
    )
    return novo

@router.put("/usuarios/{user_id}", response_model=UserResponse)
def atualizar_usuario_admin(
    user_id: str,
    user_in: UsuarioAdminUpdate,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    u = db.query(Usuario).filter(Usuario.id == user_id).first()
    if not u:
        raise HTTPException(status_code=404, detail="Usuário não encontrado.")
    dados = user_in.model_dump(exclude_unset=True)
    if "role" in dados and dados["role"]:
        dados["role"] = ROLE_ALIASES.get(dados["role"].lower().strip(), dados["role"].lower().strip())
    for k, v in dados.items():
        setattr(u, k, v)
    db.commit()
    db.refresh(u)
    registrar_log_seguranca(
        db, "ACAO_ADMIN", "admin@raizmarketplace.com", "admin",
        f"PUT /api/admin/usuarios/{user_id}", 200,
        f"Administrador atualizou cadastro/permissão de '{u.email}' para role='{u.role}'."
    )
    return u

@router.delete("/usuarios/{user_id}")
def remover_usuario_admin(
    user_id: str,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    u = db.query(Usuario).filter(Usuario.id == user_id).first()
    if not u:
        raise HTTPException(status_code=404, detail="Usuário não encontrado.")
    email_removido = u.email
    db.delete(u)
    db.commit()
    registrar_log_seguranca(
        db, "ACAO_ADMIN", "admin@raizmarketplace.com", "admin",
        f"DELETE /api/admin/usuarios/{user_id}", 200,
        f"Administrador removeu usuário '{email_removido}'."
    )
    return {"status": "deleted", "id": user_id, "email": email_removido}

# ====================
# 3. MODERAÇÃO DE ANÚNCIOS E CATÁLOGO
# ====================
@router.get("/produtos", response_model=List[ProdutoResponse])
def listar_produtos_moderacao(
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    return db.query(Produto).order_by(Produto.id.asc()).all()

@router.patch("/produtos/{prod_id}/moderar", response_model=ProdutoResponse)
def moderar_produto_status(
    prod_id: int,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    p = db.query(Produto).filter(Produto.id == prod_id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Produto não encontrado.")
    p.ativo = not p.ativo
    db.commit()
    db.refresh(p)
    registrar_log_seguranca(
        db, "ACAO_ADMIN", "admin@raizmarketplace.com", "admin",
        f"PATCH /api/admin/produtos/{prod_id}/moderar", 200,
        f"Anúncio '{p.nome}' {'aprovado/ativado' if p.ativo else 'pausado/moderado'} pelo Administrador."
    )
    return p

# ====================
# 4. CRUD DE DISPUTAS E MEDIAÇÃO (UA)
# ====================
@router.get("/disputas", response_model=List[DisputaResponse])
def listar_disputas(
    status: Optional[str] = Query(None),
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    query = db.query(Disputa)
    if status and status.lower() != "todas":
        query = query.filter(Disputa.status.ilike(status.strip()))
    return query.order_by(Disputa.id.desc()).all()

@router.post("/disputas", response_model=DisputaResponse)
def criar_disputa(
    disp_in: DisputaCreate,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    nova = Disputa(
        pedido_id=disp_in.pedido_id,
        titulo=disp_in.titulo,
        descricao=disp_in.descricao,
        solicitante_nome=disp_in.solicitante_nome,
        solicitante_perfil=disp_in.solicitante_perfil,
        status="Aberta",
        prioridade=disp_in.prioridade,
        resolucao_admin="Aguardando análise da administração.",
        data_formatada=datetime.now().strftime("%d/%m/%Y • %H:%M")
    )
    db.add(nova)
    db.commit()
    db.refresh(nova)
    return nova

@router.put("/disputas/{disputa_id}", response_model=DisputaResponse)
def atualizar_disputa(
    disputa_id: int,
    disp_in: DisputaUpdate,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    d = db.query(Disputa).filter(Disputa.id == disputa_id).first()
    if not d:
        raise HTTPException(status_code=404, detail="Disputa não encontrada.")
    for k, v in disp_in.model_dump(exclude_unset=True).items():
        setattr(d, k, v)
    db.commit()
    db.refresh(d)
    registrar_log_seguranca(
        db, "ACAO_ADMIN", "admin@raizmarketplace.com", "admin",
        f"PUT /api/admin/disputas/{disputa_id}", 200,
        f"Disputa #{disputa_id} atualizada para status '{d.status}'."
    )
    return d

@router.delete("/disputas/{disputa_id}")
def excluir_disputa(
    disputa_id: int,
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    d = db.query(Disputa).filter(Disputa.id == disputa_id).first()
    if not d:
        raise HTTPException(status_code=404, detail="Disputa não encontrada.")
    db.delete(d)
    db.commit()
    return {"status": "deleted", "id": disputa_id}

# ====================
# 5. AUDITORIA DE SEGURANÇA E LOGS DE BLOQUEIO (401 / 403)
# ====================
@router.get("/logs-seguranca", response_model=List[LogSegurancaResponse])
def listar_logs_seguranca(
    _: str = Depends(check_admin_access),
    db: Session = Depends(get_db)
):
    return db.query(LogSeguranca).order_by(LogSeguranca.id.desc()).limit(50).all()
