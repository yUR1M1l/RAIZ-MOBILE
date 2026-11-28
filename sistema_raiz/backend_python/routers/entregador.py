from fastapi import APIRouter, Depends, HTTPException, Header, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime
from database import get_db
from models import EntregadorPerfil, Corrida, HistoricoCorrida, ExtratoCarteira, Pedido
from schemas import (
    PerfilResponse, PerfilStatusUpdate, CorridaResponse, EtapaUpdate,
    SaquePixRequest, ExtratoResponse, HistoricoCorridaResponse
)
from routers.auth import verificar_rbac_rota

def check_entregador_access(
    authorization: Optional[str] = Header(None),
    x_user_role: Optional[str] = Header(None),
    db: Session = Depends(get_db)
):
    return verificar_rbac_rota(["entregador", "admin"], "Módulo Entregador (UE)", authorization, x_user_role, db)

router = APIRouter(prefix="/api/entregador", tags=["Entregador Parceiro (UE)"], dependencies=[Depends(check_entregador_access)])

# ====================
# PERFIL & STATUS ONLINE
# ====================
@router.get("/perfil", response_model=PerfilResponse)
def get_perfil(db: Session = Depends(get_db)):
    perfil = db.query(EntregadorPerfil).filter(EntregadorPerfil.id == 1).first()
    if not perfil:
        perfil = db.query(EntregadorPerfil).first()
    if not perfil:
        raise HTTPException(status_code=404, detail="Perfil do entregador não encontrado.")
    return perfil

@router.patch("/perfil/status", response_model=PerfilResponse)
def toggle_online_status(status_in: PerfilStatusUpdate, db: Session = Depends(get_db)):
    perfil = db.query(EntregadorPerfil).filter(EntregadorPerfil.id == 1).first()
    if not perfil:
        raise HTTPException(status_code=404, detail="Perfil do entregador não encontrado.")
    perfil.online = status_in.online
    db.commit()
    db.refresh(perfil)
    return perfil

# ====================
# CORRIDAS & ENTREGAS
# ====================
@router.get("/corridas", response_model=List[CorridaResponse])
def get_corridas(
    status: Optional[str] = Query(None, description="Disponível, Em andamento, Concluída"),
    db: Session = Depends(get_db)
):
    query = db.query(Corrida)
    if status and status.lower() != "todas":
        query = query.filter(Corrida.status.ilike(status.strip()))
    return query.order_by(Corrida.id.desc()).all()

@router.get("/corridas/{id}", response_model=CorridaResponse)
def get_corrida_detalhes(id: int, db: Session = Depends(get_db)):
    c = db.query(Corrida).filter(Corrida.id == id).first()
    if not c:
        raise HTTPException(status_code=404, detail="Corrida não encontrada.")
    return c

@router.post("/corridas/{id}/aceitar", response_model=CorridaResponse)
def aceitar_corrida(id: int, db: Session = Depends(get_db)):
    c = db.query(Corrida).filter(Corrida.id == id).first()
    if not c:
        raise HTTPException(status_code=404, detail="Corrida não encontrada.")
    c.status = "Em andamento"
    c.etapa_atual = 1 # Coleta
    c.entregador_id = 1
    db.commit()
    db.refresh(c)
    return c

@router.patch("/corridas/{id}/etapa", response_model=CorridaResponse)
def atualizar_etapa(id: int, etapa_in: EtapaUpdate, db: Session = Depends(get_db)):
    c = db.query(Corrida).filter(Corrida.id == id).first()
    if not c:
        raise HTTPException(status_code=404, detail="Corrida não encontrada.")

    c.etapa_atual = etapa_in.etapa_atual
    if etapa_in.status:
        c.status = etapa_in.status
    if etapa_in.checklist_vaso_ok is not None:
        c.checklist_vaso_ok = etapa_in.checklist_vaso_ok
    if etapa_in.checklist_folhagem_ok is not None:
        c.checklist_folhagem_ok = etapa_in.checklist_folhagem_ok
    if etapa_in.checklist_entrega_ok is not None:
        c.checklist_entrega_ok = etapa_in.checklist_entrega_ok

    # Sincronização em tempo real equivalente aos triggers do PostgreSQL:
    # Etapa 2: A caminho do cliente
    if c.etapa_atual == 2:
        c.status = "Em andamento"
        pedido = db.query(Pedido).filter(Pedido.id == id).first()
        if pedido:
            pedido.status = "Em transporte"
            pedido.timeline_step = 2

    # Etapa 3: Conclusão da Entrega
    elif c.etapa_atual == 3 or c.status == "Concluída":
        c.status = "Concluída"
        c.etapa_atual = 3

        # 1. Atualiza Pedido
        pedido = db.query(Pedido).filter(Pedido.id == id).first()
        if pedido:
            pedido.status = "Entregue"
            pedido.timeline_step = 3

        # 2. Credita valor na carteira do entregador
        perfil = db.query(EntregadorPerfil).filter(EntregadorPerfil.id == 1).first()
        if perfil:
            perfil.saldo_carteira += c.valor
            perfil.ganhos_hoje += c.valor
            perfil.total_corridas_hoje += 1

        data_agora = datetime.now().strftime("%d/%m/%Y • %H:%M")

        # 3. Adiciona ao histórico de corridas
        novo_hist = HistoricoCorrida(
            corrida_id=c.id,
            entregador_id=1,
            valor=c.valor,
            status="Concluída",
            data_formatada=data_agora
        )
        db.add(novo_hist)

        # 4. Adiciona ao extrato da carteira
        novo_extrato = ExtratoCarteira(
            entregador_id=1,
            tipo="ganho_corrida",
            descricao=f"Entrega #{c.id} • {c.item_descricao}",
            valor=c.valor,
            status="Concluído",
            data_formatada=data_agora
        )
        db.add(novo_extrato)

    db.commit()
    db.refresh(c)
    return c

# ====================
# CARTEIRA & SAQUE PIX
# ====================
@router.get("/carteira")
def get_carteira(db: Session = Depends(get_db)):
    perfil = db.query(EntregadorPerfil).filter(EntregadorPerfil.id == 1).first()
    extrato = db.query(ExtratoCarteira).order_by(ExtratoCarteira.id.desc()).all()
    return {
        "saldo": perfil.saldo_carteira if perfil else 0.0,
        "ganhos_hoje": perfil.ganhos_hoje if perfil else 0.0,
        "corridas_hoje": perfil.total_corridas_hoje if perfil else 0,
        "chave_pix": perfil.chave_pix if perfil else "",
        "extrato": [ExtratoResponse.model_validate(e) for e in extrato]
    }

@router.post("/carteira/saque")
def solicitar_saque_pix(saque_in: SaquePixRequest, db: Session = Depends(get_db)):
    perfil = db.query(EntregadorPerfil).filter(EntregadorPerfil.id == 1).first()
    if not perfil:
        raise HTTPException(status_code=404, detail="Perfil não encontrado.")

    if saque_in.valor <= 0:
        raise HTTPException(status_code=400, detail="Valor de saque inválido.")
    if saque_in.valor > perfil.saldo_carteira:
        raise HTTPException(status_code=400, detail="Saldo insuficiente para saque.")

    perfil.saldo_carteira -= saque_in.valor
    data_agora = datetime.now().strftime("%d/%m/%Y • %H:%M")

    extrato = ExtratoCarteira(
        entregador_id=1,
        tipo="saque_pix",
        descricao=f"Saque Pix transferido para {saque_in.chave_pix or perfil.chave_pix}",
        valor=-saque_in.valor,
        status="Concluído",
        data_formatada=data_agora
    )
    db.add(extrato)
    db.commit()
    db.refresh(perfil)

    return {
        "status": "sucesso",
        "mensagem": f"Saque Pix de R$ {saque_in.valor:.2f} realizado com sucesso!",
        "novo_saldo": perfil.saldo_carteira
    }

# ====================
# HISTÓRICO DE CORRIDAS
# ====================
@router.get("/historico", response_model=List[HistoricoCorridaResponse])
def get_historico(db: Session = Depends(get_db)):
    return db.query(HistoricoCorrida).order_by(HistoricoCorrida.id.desc()).all()
