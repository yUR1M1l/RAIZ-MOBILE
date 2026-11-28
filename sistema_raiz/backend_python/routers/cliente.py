from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime
import random
from database import get_db
from models import Produto, Favorito, CarrinhoItem, Pedido, PedidoItem, Corrida, Usuario
from schemas import (
    ProdutoResponse, CarrinhoItemCreate, CarrinhoItemUpdate, CarrinhoItemResponse,
    PedidoCreate, PedidoResponse, AvaliacaoCreate
)

router = APIRouter(prefix="/api/cliente", tags=["Cliente Botânico"])

DEFAULT_CLIENTE_ID = "a0000000-0000-0000-0000-000000000001"

# ====================
# CATÁLOGO DE PRODUTOS
# ====================
@router.get("/produtos", response_model=List[ProdutoResponse])
def get_produtos(
    categoria: Optional[str] = Query(None, description="plantas, vasos, insumos, ferramentas"),
    q: Optional[str] = Query(None, description="Busca textual por nome ou descrição"),
    db: Session = Depends(get_db)
):
    query = db.query(Produto).filter(Produto.ativo == True)
    if categoria and categoria.lower() != "todos":
        query = query.filter(Produto.categoria == categoria.lower().strip())
    if q:
        search = f"%{q.strip()}%"
        query = query.filter((Produto.nome.ilike(search)) | (Produto.descricao.ilike(search)) | (Produto.tag.ilike(search)))
    return query.order_by(Produto.id.asc()).all()

@router.get("/produtos/{id}", response_model=ProdutoResponse)
def get_produto_by_id(id: int, db: Session = Depends(get_db)):
    produto = db.query(Produto).filter(Produto.id == id).first()
    if not produto:
        raise HTTPException(status_code=404, detail="Produto não encontrado.")
    return produto

# ====================
# FAVORITOS
# ====================
@router.get("/favoritos", response_model=List[ProdutoResponse])
def get_favoritos(cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    favoritos = db.query(Favorito).filter(Favorito.cliente_id == cliente_id).all()
    prod_ids = [f.produto_id for f in favoritos]
    return db.query(Produto).filter(Produto.id.in_(prod_ids)).all() if prod_ids else []

@router.post("/favoritos/{produto_id}")
def toggle_favorito(produto_id: int, cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    fav = db.query(Favorito).filter(Favorito.cliente_id == cliente_id, Favorito.produto_id == produto_id).first()
    if fav:
        db.delete(fav)
        db.commit()
        return {"status": "removed", "produto_id": produto_id}
    else:
        novo = Favorito(cliente_id=cliente_id, produto_id=produto_id)
        db.add(novo)
        db.commit()
        return {"status": "added", "produto_id": produto_id}

@router.delete("/favoritos/{produto_id}")
def remove_favorito(produto_id: int, cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    fav = db.query(Favorito).filter(Favorito.cliente_id == cliente_id, Favorito.produto_id == produto_id).first()
    if fav:
        db.delete(fav)
        db.commit()
    return {"status": "removed", "produto_id": produto_id}

# ====================
# CARRINHO DE COMPRAS
# ====================
@router.get("/carrinho", response_model=List[CarrinhoItemResponse])
def get_carrinho(cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    return db.query(CarrinhoItem).filter(CarrinhoItem.cliente_id == cliente_id).all()

@router.post("/carrinho", response_model=CarrinhoItemResponse)
def add_to_carrinho(item: CarrinhoItemCreate, cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    existente = db.query(CarrinhoItem).filter(
        CarrinhoItem.cliente_id == cliente_id,
        CarrinhoItem.produto_id == item.produto_id
    ).first()
    if existente:
        existente.quantidade += item.quantidade
        db.commit()
        db.refresh(existente)
        return existente

    novo = CarrinhoItem(cliente_id=cliente_id, produto_id=item.produto_id, quantidade=item.quantidade)
    db.add(novo)
    db.commit()
    db.refresh(novo)
    return novo

@router.put("/carrinho/{item_id}", response_model=CarrinhoItemResponse)
def update_carrinho_item(item_id: int, item: CarrinhoItemUpdate, db: Session = Depends(get_db)):
    c_item = db.query(CarrinhoItem).filter(CarrinhoItem.id == item_id).first()
    if not c_item:
        raise HTTPException(status_code=404, detail="Item do carrinho não encontrado.")
    if item.quantidade <= 0:
        db.delete(c_item)
        db.commit()
        return c_item
    c_item.quantidade = item.quantidade
    db.commit()
    db.refresh(c_item)
    return c_item

@router.delete("/carrinho/{item_id}")
def delete_carrinho_item(item_id: int, db: Session = Depends(get_db)):
    c_item = db.query(CarrinhoItem).filter(CarrinhoItem.id == item_id).first()
    if c_item:
        db.delete(c_item)
        db.commit()
    return {"status": "deleted", "item_id": item_id}

@router.delete("/carrinho")
def clear_carrinho(cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    db.query(CarrinhoItem).filter(CarrinhoItem.cliente_id == cliente_id).delete()
    db.commit()
    return {"status": "cleared"}

# ====================
# PEDIDOS & CHECKOUT
# ====================
@router.post("/pedidos", response_model=PedidoResponse)
def checkout(pedido_in: PedidoCreate, cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    pedido_id = pedido_in.id or random.randint(10000, 99999)
    while db.query(Pedido).filter(Pedido.id == pedido_id).first():
        pedido_id = random.randint(10000, 99999)

    data_formatada = pedido_in.data_formatada or datetime.now().strftime("%d/%m/%Y • %H:%M")
    
    # 1. Cria o Pedido do Cliente
    novo_pedido = Pedido(
        id=pedido_id,
        cliente_id=cliente_id,
        cliente_nome=pedido_in.cliente_nome or "Ana Beatriz",
        data_formatada=data_formatada,
        status="Confirmado",
        timeline_step=0,
        subtotal=pedido_in.subtotal,
        frete=pedido_in.frete,
        total=pedido_in.total,
        forma_pagamento=pedido_in.forma_pagamento,
        endereco_entrega=pedido_in.endereco_entrega
    )
    db.add(novo_pedido)

    # 2. Cria os Itens do Pedido e atualiza estoque
    primeiro_item_nome = "Plantas & Insumos RAIZ"
    primeiro_prod_id = None
    is_fragil = True
    porte_desc = "Médio porte"

    for i, it in enumerate(pedido_in.itens):
        item_obj = PedidoItem(
            pedido_id=pedido_id,
            produto_id=it.produto_id,
            produto_nome=it.produto_nome,
            quantidade=it.quantidade,
            preco_unitario=it.preco_unitario,
            emoji=it.emoji or "🌿"
        )
        db.add(item_obj)

        if it.produto_id:
            p = db.query(Produto).filter(Produto.id == it.produto_id).first()
            if p:
                if p.estoque >= it.quantidade:
                    p.estoque -= it.quantidade
                if i == 0:
                    primeiro_item_nome = p.nome
                    primeiro_prod_id = p.id
                    is_fragil = p.fragil
                    porte_desc = p.porte or "Médio porte"

    # 3. Dispara a Sincronização Automática: Corrida para o Entregador
    corrida_existente = db.query(Corrida).filter(Corrida.id == pedido_id).first()
    if not corrida_existente:
        nova_corrida = Corrida(
            id=pedido_id,
            distancia="2,8 km",
            valor=pedido_in.frete or 15.00,
            coleta_loja="Flora Verde",
            coleta_endereco="Av. São João, 310 • Cáceres - MT",
            entrega_destino=pedido_in.endereco_entrega.split("•")[0].strip() if "•" in pedido_in.endereco_entrega else "Centro",
            entrega_endereco=pedido_in.endereco_entrega,
            item_descricao=primeiro_item_nome,
            produto_id=primeiro_prod_id,
            fragil=is_fragil,
            porte=porte_desc,
            nota_instrucao="Cuidado no transporte: manter em pé e proteger folhagem.",
            status="Disponível",
            etapa_atual=0
        )
        db.add(nova_corrida)

    # Limpa carrinho do cliente após compra
    db.query(CarrinhoItem).filter(CarrinhoItem.cliente_id == cliente_id).delete()

    db.commit()
    db.refresh(novo_pedido)
    return novo_pedido

@router.get("/pedidos", response_model=List[PedidoResponse])
def get_meus_pedidos(cliente_id: str = DEFAULT_CLIENTE_ID, db: Session = Depends(get_db)):
    return db.query(Pedido).order_by(Pedido.id.desc()).all()

@router.get("/pedidos/{id}", response_model=PedidoResponse)
def get_pedido_detalhes(id: int, db: Session = Depends(get_db)):
    p = db.query(Pedido).filter(Pedido.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Pedido não encontrado.")
    return p

@router.post("/pedidos/{id}/avaliar", response_model=PedidoResponse)
def avaliar_pedido(id: int, avaliacao: AvaliacaoCreate, db: Session = Depends(get_db)):
    p = db.query(Pedido).filter(Pedido.id == id).first()
    if not p:
        raise HTTPException(status_code=404, detail="Pedido não encontrado.")
    p.avaliacao_nota = avaliacao.nota
    p.avaliacao_comentario = avaliacao.comentario
    db.commit()
    db.refresh(p)
    return p
