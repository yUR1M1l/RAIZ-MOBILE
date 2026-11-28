from fastapi import APIRouter, Depends, HTTPException, Header, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from database import get_db
from models import Loja, Produto, Pedido, Corrida, VendaDiaria
from schemas import (
    LojaResponse, LojaUpdate, ProdutoResponse, ProdutoCreate, ProdutoUpdate,
    PedidoResponse, StatusUpdate, VendaDiariaResponse
)
from routers.auth import verificar_rbac_rota

def check_vendedor_access(
    authorization: Optional[str] = Header(None),
    x_user_role: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    return verificar_rbac_rota(["vendedor", "admin"], "Módulo Vendedor (UP)", authorization, x_user_role, db)

router = APIRouter(prefix="/api/vendedor", tags=["Vendedor / Produtor (UP)"], dependencies=[Depends(check_vendedor_access)])

# ====================
# PERFIL DA LOJA
# ====================
@router.get("/loja", response_model=LojaResponse)
def get_loja(db: Session = Depends(get_db)):
    loja = db.query(Loja).filter(Loja.id == 1).first()
    if not loja:
        loja = db.query(Loja).first()
    if not loja:
        raise HTTPException(status_code=404, detail="Dados da loja não encontrados.")
    return loja

@router.put("/loja", response_model=LojaResponse)
def update_loja(loja_in: LojaUpdate, db: Session = Depends(get_db)):
    loja = db.query(Loja).filter(Loja.id == 1).first()
    if not loja:
        raise HTTPException(status_code=404, detail="Loja não encontrada.")
    for field, val in loja_in.model_dump(exclude_unset=True).items():
        setattr(loja, field, val)
    db.commit()
    db.refresh(loja)
    return loja

# ====================
# GESTÃO DE PRODUTOS & ESTOQUE
# ====================
@router.get("/produtos", response_model=List[ProdutoResponse])
def get_produtos_loja(db: Session = Depends(get_db)):
    return db.query(Produto).order_by(Produto.id.asc()).all()

@router.post("/produtos", response_model=ProdutoResponse)
def create_produto(prod_in: ProdutoCreate, db: Session = Depends(get_db)):
    novo = Produto(**prod_in.model_dump())
    db.add(novo)
    db.commit()
    db.refresh(novo)
    return novo

@router.put("/produtos/{id}", response_model=ProdutoResponse)
def update_produto(id: int, prod_in: ProdutoUpdate, db: Session = Depends(get_db)):
    p = db.query(Produto).filter(Produto.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Produto não encontrado.")
    for field, val in prod_in.model_dump(exclude_unset=True).items():
        setattr(p, field, val)
    db.commit()
    db.refresh(p)
    return p

@router.patch("/produtos/{id}/status", response_model=ProdutoResponse)
def toggle_status_produto(id: int, db: Session = Depends(get_db)):
    p = db.query(Produto).filter(Produto.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Produto não encontrado.")
    p.ativo = not p.ativo
    db.commit()
    db.refresh(p)
    return p

@router.delete("/produtos/{id}")
def delete_produto(id: int, db: Session = Depends(get_db)):
    p = db.query(Produto).filter(Produto.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Produto não encontrado.")
    db.delete(p)
    db.commit()
    return {"status": "deleted", "id": id}

# ====================
# GESTÃO DE PEDIDOS RECEBIDOS
# ====================
@router.get("/pedidos", response_model=List[PedidoResponse])
def get_pedidos_vendedor(
    status: Optional[str] = Query(None, description="Pendente, Em preparo, Enviado, Entregue"),
    db: Session = Depends(get_db)
):
    query = db.query(Pedido)
    if status and status.lower() != "todos":
        # Normaliza variações entre os módulos
        if status.lower() in ["em preparo", "em preparação"]:
            query = query.filter(Pedido.status.in_(["Em preparo", "Em preparação"]))
        elif status.lower() in ["enviado", "em transporte"]:
            query = query.filter(Pedido.status.in_(["Enviado", "Em transporte"]))
        else:
            query = query.filter(Pedido.status.ilike(status))
    return query.order_by(Pedido.id.desc()).all()

@router.get("/pedidos/{id}", response_model=PedidoResponse)
def get_pedido_vendedor_detalhes(id: int, db: Session = Depends(get_db)):
    p = db.query(Pedido).filter(Pedido.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Pedido não encontrado.")
    return p

@router.patch("/pedidos/{id}/status", response_model=PedidoResponse)
def update_status_pedido(id: int, status_in: StatusUpdate, db: Session = Depends(get_db)):
    p = db.query(Pedido).filter(Pedido.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Pedido não encontrado.")

    novo_status = status_in.status.strip()
    p.status = novo_status

    # Sincronização em tempo real entre os 3 apps (equivalente aos triggers SQL)
    if novo_status.lower() in ["em preparo", "em preparação"]:
        p.status = "Em preparação"
        p.timeline_step = 1
    elif novo_status.lower() in ["enviado", "em transporte"]:
        p.status = "Em transporte"
        p.timeline_step = 2

        # Sincroniza corrida do entregador
        c = db.query(Corrida).filter(Corrida.id == id).first()
        if c:
            c.status = "Em andamento"
            c.etapa_atual = 2
    elif novo_status.lower() == "entregue":
        p.status = "Entregue"
        p.timeline_step = 3

        c = db.query(Corrida).filter(Corrida.id == id).first()
        if c:
            c.status = "Concluída"
            c.etapa_atual = 3

    db.commit()
    db.refresh(p)
    return p

# ====================
# ESTATÍSTICAS DE VENDAS
# ====================
@router.get("/estatisticas", response_model=List[VendaDiariaResponse])
def get_estatisticas(db: Session = Depends(get_db)):
    return db.query(VendaDiaria).order_by(VendaDiaria.id.asc()).all()
