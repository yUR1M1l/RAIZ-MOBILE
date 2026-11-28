from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime

# ====================
# AUTENTICAÇÃO
# ====================
class LoginRequest(BaseModel):
    email: str
    password: str

class RegisterRequest(BaseModel):
    nome: str
    email: str
    password: str
    role: str = "cliente" # cliente, vendedor, entregador
    telefone: Optional[str] = "(65) 99654-3210"
    endereco: Optional[str] = "Rua das Flores, 123 • Cáceres - MT"

class UserResponse(BaseModel):
    id: str
    nome: str
    email: str
    role: str
    telefone: Optional[str] = None
    endereco: Optional[str] = None
    avatar_url: Optional[str] = None

    class Config:
        from_attributes = True

class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserResponse

# ====================
# PRODUTOS
# ====================
class ProdutoBase(BaseModel):
    nome: str
    categoria: str
    vendedor_nome: Optional[str] = "Flora Verde"
    preco: float
    emoji: Optional[str] = "🌿"
    tag: Optional[str] = ""
    rating: Optional[float] = 4.8
    reviews: Optional[int] = 0
    estoque: int = 10
    ativo: bool = True
    descricao: Optional[str] = ""
    cuidados: Optional[str] = ""
    porte: Optional[str] = "Médio porte"
    fragil: bool = True

class ProdutoCreate(ProdutoBase):
    pass

class ProdutoUpdate(BaseModel):
    nome: Optional[str] = None
    categoria: Optional[str] = None
    preco: Optional[float] = None
    emoji: Optional[str] = None
    tag: Optional[str] = None
    estoque: Optional[int] = None
    ativo: Optional[bool] = None
    descricao: Optional[str] = None
    cuidados: Optional[str] = None
    porte: Optional[str] = None
    fragil: Optional[bool] = None

class ProdutoResponse(ProdutoBase):
    id: int
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True

# ====================
# CARRINHO & FAVORITOS
# ====================
class CarrinhoItemCreate(BaseModel):
    produto_id: int
    quantidade: int = 1

class CarrinhoItemUpdate(BaseModel):
    quantidade: int

class CarrinhoItemResponse(BaseModel):
    id: int
    produto_id: int
    quantidade: int
    produto: Optional[ProdutoResponse] = None

    class Config:
        from_attributes = True

# ====================
# PEDIDOS (CLIENTE & VENDEDOR)
# ====================
class PedidoItemInput(BaseModel):
    produto_id: Optional[int] = None
    produto_nome: str
    quantidade: int = 1
    preco_unitario: float
    emoji: Optional[str] = "🌿"

class PedidoItemResponse(BaseModel):
    id: int
    pedido_id: int
    produto_id: Optional[int] = None
    produto_nome: str
    quantidade: int
    preco_unitario: float
    emoji: Optional[str] = "🌿"

    class Config:
        from_attributes = True

class PedidoCreate(BaseModel):
    id: Optional[int] = None # Se frontend passar id customizado tipo timestamp ou aleatório
    cliente_nome: Optional[str] = "Ana Beatriz"
    data_formatada: Optional[str] = None
    subtotal: float
    frete: float = 15.0
    total: float
    forma_pagamento: str = "Pix"
    endereco_entrega: str
    itens: List[PedidoItemInput]

class PedidoResponse(BaseModel):
    id: int
    cliente_id: Optional[str] = None
    cliente_nome: str
    data_formatada: str
    status: str
    timeline_step: int
    subtotal: float
    frete: float
    total: float
    forma_pagamento: str
    endereco_entrega: str
    avaliacao_nota: Optional[int] = None
    avaliacao_comentario: Optional[str] = None
    itens: List[PedidoItemResponse] = []
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True

class StatusUpdate(BaseModel):
    status: str # Pendente, Em preparo / Em preparação, Enviado / Em transporte, Entregue, Cancelado

class AvaliacaoCreate(BaseModel):
    nota: int = Field(..., ge=1, le=5)
    comentario: Optional[str] = ""

# ====================
# VENDEDOR (LOJA & ESTATÍSTICAS)
# ====================
class LojaUpdate(BaseModel):
    nome: Optional[str] = None
    tagline: Optional[str] = None
    descricao: Optional[str] = None
    horario_funcionamento: Optional[str] = None
    endereco: Optional[str] = None

class LojaResponse(BaseModel):
    id: int
    nome: str
    tagline: str
    descricao: str
    horario_funcionamento: str
    endereco: str
    cnpj: str
    faturamento_mensal: float
    faturamento_crescimento_pct: float
    visualizacoes_vitrine: int

    class Config:
        from_attributes = True

class VendaDiariaResponse(BaseModel):
    id: int
    dia_semana: str
    valor: float

    class Config:
        from_attributes = True

# ====================
# ENTREGADOR (CORRIDAS & CARTEIRA)
# ====================
class PerfilResponse(BaseModel):
    id: int
    nome: str
    telefone: str
    veiculo: str
    online: bool
    saldo_carteira: float
    chave_pix: str
    total_corridas_hoje: int
    ganhos_hoje: float

    class Config:
        from_attributes = True

class PerfilStatusUpdate(BaseModel):
    online: bool

class CorridaResponse(BaseModel):
    id: int
    distancia: str
    valor: float
    coleta_loja: str
    coleta_endereco: str
    entrega_destino: str
    entrega_endereco: str
    item_descricao: str
    produto_id: Optional[int] = None
    fragil: bool
    porte: str
    nota_instrucao: Optional[str] = None
    status: str
    etapa_atual: int
    checklist_vaso_ok: bool
    checklist_folhagem_ok: bool
    checklist_entrega_ok: bool
    entregador_id: Optional[int] = None

    class Config:
        from_attributes = True

class EtapaUpdate(BaseModel):
    etapa_atual: int # 0 a 3
    status: Optional[str] = None
    checklist_vaso_ok: Optional[bool] = None
    checklist_folhagem_ok: Optional[bool] = None
    checklist_entrega_ok: Optional[bool] = None

class SaquePixRequest(BaseModel):
    valor: float
    chave_pix: Optional[str] = None

class ExtratoResponse(BaseModel):
    id: int
    tipo: str
    descricao: str
    valor: float
    status: str
    data_formatada: str

    class Config:
        from_attributes = True

class HistoricoCorridaResponse(BaseModel):
    id: int
    corrida_id: int
    valor: float
    status: str
    data_formatada: str

    class Config:
        from_attributes = True

# ====================
# ADMINISTRADOR (UA - DASHBOARD, USUÁRIOS, DISPUTAS & SEGURANÇA)
# ====================
class UsuarioAdminCreate(BaseModel):
    nome: str
    email: str
    password: Optional[str] = "123456"
    role: str = "cliente" # cliente (UC), vendedor (UP), entregador (UE), admin (UA)
    telefone: Optional[str] = "(65) 99654-3210"
    endereco: Optional[str] = "Cáceres - MT"

class UsuarioAdminUpdate(BaseModel):
    nome: Optional[str] = None
    email: Optional[str] = None
    role: Optional[str] = None
    telefone: Optional[str] = None
    endereco: Optional[str] = None

class DisputaCreate(BaseModel):
    pedido_id: Optional[int] = None
    titulo: str
    descricao: str
    solicitante_nome: str
    solicitante_perfil: str = "cliente"
    prioridade: str = "Alta"

class DisputaUpdate(BaseModel):
    titulo: Optional[str] = None
    descricao: Optional[str] = None
    status: Optional[str] = None # Aberta, Em análise, Resolvida, Reembolsada
    prioridade: Optional[str] = None
    resolucao_admin: Optional[str] = None

class DisputaResponse(BaseModel):
    id: int
    pedido_id: Optional[int] = None
    titulo: str
    descricao: str
    solicitante_nome: str
    solicitante_perfil: str
    status: str
    prioridade: str
    resolucao_admin: Optional[str] = ""
    data_formatada: str

    class Config:
        from_attributes = True

class LogSegurancaResponse(BaseModel):
    id: int
    evento: str
    usuario_email: str
    perfil_atual: str
    recurso_alvo: str
    status_http: int
    detalhes: str
    data_formatada: str

    class Config:
        from_attributes = True
