from datetime import datetime
import uuid
from sqlalchemy import Column, Integer, BigInteger, String, Float, Boolean, Text, DateTime, ForeignKey
from sqlalchemy.orm import relationship
from database import Base

def generate_uuid():
    return str(uuid.uuid4())

class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(String(36), primary_key=True, default=generate_uuid)
    nome = Column(String(150), nullable=False)
    email = Column(String(150), unique=True, nullable=False)
    senha_hash = Column(String(255), nullable=True, default="123456")
    role = Column(String(30), nullable=False, default="cliente") # cliente, vendedor, entregador, admin
    telefone = Column(String(30), default="(65) 99654-3210")
    endereco = Column(Text, default="Rua das Flores, 123 • Cáceres - MT")
    bairro = Column(String(100), default="Jardim Primavera")
    cidade = Column(String(100), default="Cáceres")
    estado = Column(String(2), default="MT")
    cep = Column(String(20), default="78200-000")
    avatar_url = Column(String(255), default="")
    created_at = Column(DateTime, default=datetime.utcnow)

class Produto(Base):
    __tablename__ = "produtos"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    nome = Column(String(200), nullable=False)
    categoria = Column(String(50), nullable=False) # plantas, vasos, insumos, ferramentas
    vendedor_nome = Column(String(150), default="Flora Verde")
    preco = Column(Float, nullable=False, default=0.0)
    emoji = Column(String(20), default="🌿")
    tag = Column(String(100), default="")
    rating = Column(Float, default=4.8)
    reviews = Column(Integer, default=0)
    estoque = Column(Integer, nullable=False, default=10)
    ativo = Column(Boolean, nullable=False, default=True)
    descricao = Column(Text, default="")
    cuidados = Column(Text, default="")
    porte = Column(String(50), default="Médio porte")
    fragil = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)

class Favorito(Base):
    __tablename__ = "favoritos"

    id = Column(Integer, primary_key=True, autoincrement=True)
    cliente_id = Column(String(36), ForeignKey("usuarios.id", ondelete="CASCADE"))
    produto_id = Column(Integer, ForeignKey("produtos.id", ondelete="CASCADE"))

class CarrinhoItem(Base):
    __tablename__ = "carrinho"

    id = Column(Integer, primary_key=True, autoincrement=True)
    cliente_id = Column(String(36), ForeignKey("usuarios.id", ondelete="CASCADE"))
    produto_id = Column(Integer, ForeignKey("produtos.id", ondelete="CASCADE"))
    quantidade = Column(Integer, nullable=False, default=1)

    produto = relationship("Produto")

class Pedido(Base):
    __tablename__ = "pedidos"

    id = Column(BigInteger, primary_key=True, index=True)
    cliente_id = Column(String(36), ForeignKey("usuarios.id", ondelete="SET NULL"), nullable=True)
    cliente_nome = Column(String(150), nullable=False, default="Ana Beatriz")
    data_formatada = Column(String(60), nullable=False)
    status = Column(String(50), nullable=False, default="Confirmado") # Confirmado, Em preparação, Em transporte, Entregue, Cancelado
    timeline_step = Column(Integer, nullable=False, default=0) # 0, 1, 2, 3
    subtotal = Column(Float, nullable=False, default=0.0)
    frete = Column(Float, nullable=False, default=15.0)
    total = Column(Float, nullable=False, default=0.0)
    forma_pagamento = Column(String(50), default="Pix")
    endereco_entrega = Column(Text, nullable=False)
    avaliacao_nota = Column(Integer, nullable=True)
    avaliacao_comentario = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    itens = relationship("PedidoItem", back_populates="pedido", cascade="all, delete-orphan")

class PedidoItem(Base):
    __tablename__ = "itens_pedido"

    # No SQLite, apenas uma coluna do tipo INTEGER PRIMARY KEY gera IDs automaticamente.
    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    pedido_id = Column(BigInteger, ForeignKey("pedidos.id", ondelete="CASCADE"))
    produto_id = Column(Integer, ForeignKey("produtos.id", ondelete="SET NULL"), nullable=True)
    produto_nome = Column(String(200), nullable=False)
    quantidade = Column(Integer, nullable=False, default=1)
    preco_unitario = Column(Float, nullable=False, default=0.0)
    emoji = Column(String(20), default="🌿")

    pedido = relationship("Pedido", back_populates="itens")

class Loja(Base):
    __tablename__ = "lojas"

    id = Column(Integer, primary_key=True, autoincrement=True)
    nome = Column(String(150), nullable=False, default="Flora Verde")
    tagline = Column(String(255), default="Plantas que transformam espaços")
    descricao = Column(Text, default="Especializada em plantas de interior, vasos e insumos nobres em Cáceres - MT.")
    horario_funcionamento = Column(String(100), default="Seg–Sáb, 08:00–18:00")
    endereco = Column(Text, default="Av. São João, 310 • Cáceres - MT")
    cnpj = Column(String(30), default="12.345.678/0001-90")
    faturamento_mensal = Column(Float, default=1250.00)
    faturamento_crescimento_pct = Column(Float, default=12.0)
    visualizacoes_vitrine = Column(Integer, default=342)

class VendaDiaria(Base):
    __tablename__ = "vendas_diarias"

    id = Column(Integer, primary_key=True, autoincrement=True)
    loja_id = Column(Integer, ForeignKey("lojas.id", ondelete="CASCADE"), default=1)
    dia_semana = Column(String(20), nullable=False) # Seg, Ter, Qua, Qui, Sex, Sáb, Dom
    valor = Column(Float, default=0.0)

class EntregadorPerfil(Base):
    __tablename__ = "entregador_perfil"

    id = Column(Integer, primary_key=True, autoincrement=True)
    nome = Column(String(150), nullable=False, default="Lucas Motoboy")
    telefone = Column(String(30), default="(65) 99876-5432")
    veiculo = Column(String(100), default="Honda CG 160 Fan - Placa QRA-4210")
    online = Column(Boolean, nullable=False, default=True)
    saldo_carteira = Column(Float, nullable=False, default=245.30)
    chave_pix = Column(String(150), default="lucas.motoboy@email.com")
    total_corridas_hoje = Column(Integer, default=3)
    ganhos_hoje = Column(Float, default=46.40)

class Corrida(Base):
    __tablename__ = "corridas"

    id = Column(BigInteger, primary_key=True) # Mesmo ID do Pedido
    distancia = Column(String(30), default="2,5 km")
    valor = Column(Float, nullable=False, default=15.00)
    coleta_loja = Column(String(150), default="Flora Verde")
    coleta_endereco = Column(Text, default="Av. São João, 310 • Cáceres - MT")
    entrega_destino = Column(String(150), default="Centro")
    entrega_endereco = Column(Text, nullable=False)
    item_descricao = Column(String(200), nullable=False)
    produto_id = Column(Integer, nullable=True)
    fragil = Column(Boolean, default=True)
    porte = Column(String(50), default="Médio porte")
    nota_instrucao = Column(Text, default="Manter o vaso em pé e evitar exposição direta ao sol.")
    status = Column(String(50), default="Disponível") # Disponível, Em andamento, Concluída, Cancelada
    etapa_atual = Column(Integer, default=0) # 0: Nova, 1: Coletada, 2: Em rota, 3: Entregue
    checklist_vaso_ok = Column(Boolean, default=False)
    checklist_folhagem_ok = Column(Boolean, default=False)
    checklist_entrega_ok = Column(Boolean, default=False)
    entregador_id = Column(Integer, ForeignKey("entregador_perfil.id", ondelete="SET NULL"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

class HistoricoCorrida(Base):
    __tablename__ = "historico_corridas"

    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    corrida_id = Column(BigInteger, nullable=False)
    entregador_id = Column(Integer, ForeignKey("entregador_perfil.id", ondelete="CASCADE"), default=1)
    valor = Column(Float, nullable=False)
    status = Column(String(50), default="Concluída")
    data_formatada = Column(String(50), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class ExtratoCarteira(Base):
    __tablename__ = "extrato_carteira"

    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    entregador_id = Column(Integer, ForeignKey("entregador_perfil.id", ondelete="CASCADE"), default=1)
    tipo = Column(String(50), nullable=False) # ganho_corrida, saque_pix
    descricao = Column(String(255), nullable=False)
    valor = Column(Float, nullable=False)
    status = Column(String(50), default="Concluído")
    data_formatada = Column(String(50), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class Disputa(Base):
    __tablename__ = "disputas"

    id = Column(Integer, primary_key=True, autoincrement=True)
    pedido_id = Column(BigInteger, nullable=True)
    titulo = Column(String(200), nullable=False)
    descricao = Column(Text, nullable=False)
    solicitante_nome = Column(String(150), nullable=False)
    solicitante_perfil = Column(String(30), default="cliente") # UC, UP, UE
    status = Column(String(50), default="Aberta") # Aberta, Em análise, Resolvida, Reembolsada
    prioridade = Column(String(30), default="Alta") # Baixa, Média, Alta, Crítica
    resolucao_admin = Column(Text, default="")
    data_formatada = Column(String(60), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class LogSeguranca(Base):
    __tablename__ = "logs_seguranca"

    id = Column(Integer, primary_key=True, autoincrement=True)
    evento = Column(String(100), nullable=False) # LOGIN_SUCESSO, LOGIN_FALHA, BLOQUEIO_RBAC_403, BLOQUEIO_AUTH_401, ACAO_ADMIN
    usuario_email = Column(String(150), default="anonimo")
    perfil_atual = Column(String(50), default="visitante")
    recurso_alvo = Column(String(200), nullable=False)
    status_http = Column(Integer, nullable=False, default=200)
    detalhes = Column(Text, default="")
    data_formatada = Column(String(60), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
