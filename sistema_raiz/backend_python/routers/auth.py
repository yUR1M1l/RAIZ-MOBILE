from datetime import datetime
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Header, Query, Request, status
from sqlalchemy.orm import Session
from database import get_db
from models import Usuario, LogSeguranca
from schemas import LoginRequest, RegisterRequest, UserResponse, TokenResponse
from security import hash_password, verify_password, issue_token, resolve_token

router = APIRouter(prefix="/api/auth", tags=["Autenticação, Segurança & RBAC"])

ROLE_ALIASES = {
    "uc": "cliente",
    "cliente": "cliente",
    "up": "vendedor",
    "vendedor": "vendedor",
    "ue": "entregador",
    "entregador": "entregador",
    "ua": "admin",
    "admin": "admin",
    "administrador": "admin"
}

RBAC_PERMISSIONS = {
    "cliente": ["catalogo", "carrinho", "favoritos", "checkout", "pedidos_cliente", "avaliacao", "cliente"],
    "vendedor": ["catalogo", "loja", "produtos_crud", "pedidos_vendedor", "estatisticas_loja", "vendedor"],
    "entregador": ["corridas", "checklist_botanico", "carteira_pix", "historico_entregas", "entregador"],
    "admin": [
        "catalogo", "carrinho", "favoritos", "checkout", "pedidos_cliente", "avaliacao", "cliente",
        "loja", "produtos_crud", "pedidos_vendedor", "estatisticas_loja", "vendedor",
        "corridas", "checklist_botanico", "carteira_pix", "historico_entregas", "entregador",
        "dashboard_admin", "usuarios_crud", "disputas_crud", "moderacao_catalogo", "logs_seguranca", "admin"
    ]
}

def registrar_log_seguranca(
    db: Session,
    evento: str,
    usuario_email: str,
    perfil_atual: str,
    recurso_alvo: str,
    status_http: int,
    detalhes: str
):
    novo_log = LogSeguranca(
        evento=evento,
        usuario_email=usuario_email or "anonimo",
        perfil_atual=perfil_atual or "visitante",
        recurso_alvo=recurso_alvo,
        status_http=status_http,
        detalhes=detalhes,
        data_formatada=datetime.now().strftime("%d/%m/%Y • %H:%M:%S")
    )
    db.add(novo_log)
    db.commit()

def extrair_usuario_por_token(authorization: Optional[str], db: Session) -> Optional[Usuario]:
    if not authorization:
        return None
    user_id = resolve_token(authorization)
    if not user_id:
        return None
    return db.query(Usuario).filter(Usuario.id == user_id).first()

def verificar_rbac_rota(
    perfis_permitidos: List[str],
    recurso_nome: str,
    authorization: Optional[str] = Header(None),
    x_user_role: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    """
    Valida permissões RBAC caso o cliente envie cabeçalho de autenticação (Authorization)
    ou cabeçalho explícito de papel (X-User-Role). Bloqueia com 401 ou 403 acessos indevidos.
    """
    role_detectada = None
    email_detectado = "anonimo"

    if authorization:
        user = extrair_usuario_por_token(authorization, db)
        if not user:
            registrar_log_seguranca(
                db, "BLOQUEIO_AUTH_401", "token_invalido", "desconhecido",
                recurso_nome, 401, "Token de autenticação inválido ou expirado."
            )
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Não autenticado: Token Bearer inválido ou expirado."
            )
        role_detectada = ROLE_ALIASES.get(user.role.lower(), user.role.lower())
        email_detectado = user.email

    # X-User-Role e informativo, nunca concede acesso: a funcao da conta
    # deve vir exclusivamente da sessao autenticada no servidor.
    if not role_detectada:
        raise HTTPException(status_code=401, detail="Autenticacao Bearer obrigatoria.")

    if role_detectada and role_detectada not in perfis_permitidos and "admin" not in [role_detectada]:
        registrar_log_seguranca(
            db, "BLOQUEIO_RBAC_403", email_detectado, role_detectada,
            recurso_nome, 403,
            f"Acesso negado: perfil '{role_detectada}' tentou acessar '{recurso_nome}' (requer: {perfis_permitidos})."
        )
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso bloqueado (RBAC): O perfil '{role_detectada}' não possui permissão para '{recurso_nome}'. Perfis autorizados: {', '.join(perfis_permitidos)}."
        )
    return role_detectada

@router.post("/register", response_model=UserResponse)
def register(req: RegisterRequest, db: Session = Depends(get_db)):
    email_clean = req.email.lower().strip()
    existente = db.query(Usuario).filter(Usuario.email == email_clean).first()
    if existente:
        raise HTTPException(status_code=400, detail="E-mail já cadastrado na plataforma.")
    
    role_norm = ROLE_ALIASES.get(req.role.lower().strip(), "cliente")
    if role_norm not in ("cliente", "vendedor", "entregador"):
        raise HTTPException(status_code=403, detail="Perfil administrativo nao pode ser autoatribuido.")
    if len(req.password) < 6:
        raise HTTPException(status_code=422, detail="Senha deve conter no minimo seis caracteres.")
    novo = Usuario(
        nome=req.nome,
        email=email_clean,
        senha_hash=hash_password(req.password),
        role=role_norm,
        telefone=req.telefone,
        endereco=req.endereco
    )
    db.add(novo)
    db.commit()
    db.refresh(novo)

    registrar_log_seguranca(
        db, "CADASTRO_USUARIO", novo.email, novo.role,
        "POST /api/auth/register", 200, f"Novo usuário cadastrado com perfil '{novo.role}'."
    )
    return novo

@router.post("/login", response_model=TokenResponse)
def login(req: LoginRequest, db: Session = Depends(get_db)):
    email_clean = req.email.lower().strip()
    user = db.query(Usuario).filter(Usuario.email == email_clean).first()
    if not user or not verify_password(req.password, user.senha_hash):
        registrar_log_seguranca(
            db, "LOGIN_FALHA", email_clean, "desconhecido",
            "POST /api/auth/login", 401, "Tentativa de login com senha incorreta ou usuário inexistente."
        )
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Credenciais inválidas.")
    
    if not user.senha_hash.startswith('pbkdf2_sha256$'):
        user.senha_hash = hash_password(req.password)
        db.commit()
    token = issue_token(user.id)
    registrar_log_seguranca(
        db, "LOGIN_SUCESSO", user.email, user.role,
        "POST /api/auth/login", 200, f"Login autenticado com sucesso para perfil '{user.role}'."
    )
    return TokenResponse(
        access_token=token,
        user=UserResponse.model_validate(user)
    )

@router.get("/protegido")
def rota_protegida_autenticacao(
    authorization: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    """Endpoint estrito para validação de autenticação (retorna 401 se não houver Bearer token válido)."""
    user = extrair_usuario_por_token(authorization, db)
    if not user:
        registrar_log_seguranca(
            db, "BLOQUEIO_AUTH_401", "anonimo", "visitante",
            "GET /api/auth/protegido", 401, "Acesso negado: cabeçalho Authorization Bearer ausente ou inválido."
        )
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Acesso negado: Autenticação obrigatória (Token Bearer ausente ou inválido)."
        )
    return {
        "autenticado": True,
        "usuario": UserResponse.model_validate(user),
        "permissoes": RBAC_PERMISSIONS.get(user.role, [])
    }

@router.get("/verificar-permissao")
def verificar_permissao_rbac(
    recurso: str = Query(..., description="Módulo ou ação: cliente, vendedor, entregador, admin, produtos_crud, usuarios_crud"),
    role: Optional[str] = Query(None, description="Papel do usuário caso testado via query"),
    authorization: Optional[str] = Header(None),
    x_user_role: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    """Valida se o usuário/perfil possui permissão de acesso ao recurso solicitado (RBAC)."""
    user = extrair_usuario_por_token(authorization, db)
    perfil_efetivo = None
    email_efetivo = "anonimo"

    if user:
        perfil_efetivo = ROLE_ALIASES.get(user.role.lower(), user.role.lower())
        email_efetivo = user.email

    if not perfil_efetivo:
        registrar_log_seguranca(
            db, "BLOQUEIO_AUTH_401", "anonimo", "visitante",
            f"GET /api/auth/verificar-permissao?recurso={recurso}", 401,
            "Tentativa de verificação de permissão sem identificação de sessão."
        )
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Usuário não autenticado.")

    permissoes = RBAC_PERMISSIONS.get(perfil_efetivo, [])
    recurso_norm = recurso.lower().strip()

    if recurso_norm not in permissoes:
        registrar_log_seguranca(
            db, "BLOQUEIO_RBAC_403", email_efetivo, perfil_efetivo,
            f"RECURSO:{recurso_norm}", 403,
            f"Bloqueio RBAC: Perfil '{perfil_efetivo}' tentou acessar recurso restrito '{recurso_norm}'."
        )
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso Bloqueado (HTTP 403): O perfil '{perfil_efetivo.upper()}' não possui autorização para acessar '{recurso_norm}'."
        )

    return {
        "autorizado": True,
        "perfil": perfil_efetivo,
        "recurso": recurso_norm,
        "mensagem": f"Acesso permitido ao recurso '{recurso_norm}' para o perfil '{perfil_efetivo}'."
    }

@router.get("/matriz-rbac")
def obter_matriz_rbac():
    """Retorna a matriz oficial de controle de acesso baseado em papéis (UC, UP, UE, UA)."""
    return {
        "perfis": {
            "UC (Cliente)": {"role": "cliente", "permissoes": RBAC_PERMISSIONS["cliente"]},
            "UP (Produtor/Vendedor)": {"role": "vendedor", "permissoes": RBAC_PERMISSIONS["vendedor"]},
            "UE (Entregador)": {"role": "entregador", "permissoes": RBAC_PERMISSIONS["entregador"]},
            "UA (Administrador)": {"role": "admin", "permissoes": RBAC_PERMISSIONS["admin"]}
        }
    }

@router.get("/me", response_model=UserResponse)
def get_current_user(user_id: str = "a0000000-0000-0000-0000-000000000001", db: Session = Depends(get_db)):
    user = db.query(Usuario).filter(Usuario.id == user_id).first()
    if not user:
        user = db.query(Usuario).first()
    if not user:
        raise HTTPException(status_code=404, detail="Usuário não encontrado.")
    return user

@router.get("/demo/{role}", response_model=UserResponse)
def get_demo_user(role: str, db: Session = Depends(get_db)):
    role_norm = ROLE_ALIASES.get(role.lower().strip(), role.lower().strip())
    user = db.query(Usuario).filter(Usuario.role == role_norm).first()
    if not user:
        raise HTTPException(status_code=404, detail=f"Usuário demo para a persona '{role}' não encontrado.")
    return user
