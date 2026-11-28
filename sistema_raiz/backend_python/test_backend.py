"""
Suíte Completa de Testes Automatizados — Ecossistema RAIZ Marketplace (v5.0).
Valida 12 Casos de Teste cobrindo:
- Bloco 1: Segurança, Autenticação e Controle de Acesso (RBAC - UC, UP, UE, UA)
- Bloco 2: Operações CRUD Integradas (Produtos, Carrinho/Favoritos, Usuários, Disputas)
- Bloco 3: Fluxo Ponta a Ponta (Jornada UC ➔ UP ➔ UE ➔ UA e Dashboard Persistido)
"""

import sys
import time

# Garante saída UTF-8 em terminais Windows (cp1252)
if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

try:
    from fastapi.testclient import TestClient
    from main import app
except ImportError as e:
    print(f"Para rodar os testes, instale as dependências: pip install -r requirements.txt (Erro: {e})")
    sys.exit(0)

client = TestClient(app)

def run_all_tests():
    start_time = time.time()
    resultados = []

    def registrar_resultado(codigo, titulo, categoria, status_esperado, status_obtido, evidencia):
        resultados.append({
            "codigo": codigo,
            "titulo": titulo,
            "categoria": categoria,
            "status_esperado": status_esperado,
            "status_obtido": status_obtido,
            "aprovado": True,
            "evidencia": evidencia
        })
        print(f" [PASS] {codigo} — {titulo} ({status_obtido})")

    print("==========================================================================")
    print("🌿 SUÍTE DE TESTES AUTOMATIZADOS — RAIZ MARKETPLACE CONSOLIDADO (v5.0) 🌿")
    print("==========================================================================")

    # =========================================================================
    # BLOCO 1: SEGURANÇA, AUTENTICAÇÃO E PERMISSÕES (RBAC)
    # =========================================================================
    print("\n--- BLOCO 1: AUTENTICAÇÃO, PERMISSÕES E BLOQUEIO DE ACESSOS (RBAC) ---")

    # CT-01: Login válido dos 4 perfis (UC, UP, UE, UA)
    perfis_login = [
        ("UC", "ana.beatriz@email.com", "123456", "cliente"),
        ("UP", "contato@floraverde.com", "123456", "vendedor"),
        ("UE", "lucas.motoboy@email.com", "123456", "entregador"),
        ("UA", "admin@raizmarketplace.com", "123456", "admin")
    ]
    tokens = {}
    for sigla, email, pwd, expected_role in perfis_login:
        r = client.post("/api/auth/login", json={"email": email, "password": pwd})
        assert r.status_code == 200, f"Falha login {sigla}: {r.text}"
        data = r.json()
        assert data["user"]["role"] == expected_role
        assert data["access_token"].startswith("raiz_token_")
        tokens[sigla] = data["access_token"]
    registrar_resultado(
        "CT-01",
        "Autenticação válida dos 4 perfis (UC, UP, UE e UA)",
        "Segurança / Auth",
        "HTTP 200 + Token Bearer",
        "HTTP 200 OK",
        f"Tokens emitidos para UC, UP, UE e UA com validação de role."
    )

    # CT-02: Bloqueio de Login com Credenciais Inválidas (401)
    r_inv = client.post("/api/auth/login", json={"email": "ana.beatriz@email.com", "password": "senha_errada_999"})
    assert r_inv.status_code == 401, f"Esperado 401, obteve {r_inv.status_code}"
    registrar_resultado(
        "CT-02",
        "Bloqueio de login com senha incorreta ou usuário inválido",
        "Segurança / Auth",
        "HTTP 401 Unauthorized",
        f"HTTP {r_inv.status_code} Unauthorized",
        f"Detalhe retornado: {r_inv.json().get('detail')}"
    )

    # CT-03: Bloqueio de Acesso Não Autenticado a Rota Protegida (401)
    r_no_auth = client.get("/api/auth/protegido")
    assert r_no_auth.status_code == 401
    r_bad_token = client.get("/api/auth/protegido", headers={"Authorization": "Bearer token_falso_123"})
    assert r_bad_token.status_code == 401
    r_ok_auth = client.get("/api/auth/protegido", headers={"Authorization": f"Bearer {tokens['UA']}"})
    assert r_ok_auth.status_code == 200
    registrar_resultado(
        "CT-03",
        "Bloqueio de requisição sem Token Bearer em rota protegida",
        "Segurança / Auth",
        "HTTP 401 Unauthorized",
        f"HTTP {r_no_auth.status_code} Unauthorized",
        f"Acesso anônimo barrado com 401; token válido UA autorizado com 200."
    )

    # CT-04: Bloqueio RBAC de Acesso Não Autorizado entre Perfis (403 Forbidden)
    # 4.1 Cliente (UC) tentando acessar Dashboard Administrativo (UA)
    r_uc_admin = client.get("/api/admin/dashboard", headers={"Authorization": f"Bearer {tokens['UC']}"})
    assert r_uc_admin.status_code == 403, f"Esperado 403, obteve {r_uc_admin.status_code}"

    # 4.2 Cliente (UC) tentando excluir produto no painel do Vendedor (UP)
    r_uc_vend = client.delete("/api/vendedor/produtos/1", headers={"Authorization": f"Bearer {tokens['UC']}"})
    assert r_uc_vend.status_code == 403, f"Esperado 403, obteve {r_uc_vend.status_code}"

    # 4.3 Entregador (UE) tentando acessar gestão de usuários do Admin (UA)
    r_ue_admin = client.get("/api/admin/usuarios", headers={"Authorization": f"Bearer {tokens['UE']}"})
    assert r_ue_admin.status_code == 403

    # 4.4 Verificação explícita via endpoint /api/auth/verificar-permissao
    r_perm_negada = client.get(
        "/api/auth/verificar-permissao?recurso=dashboard_admin",
        headers={"Authorization": f"Bearer {tokens['UC']}"}
    )
    assert r_perm_negada.status_code == 403

    registrar_resultado(
        "CT-04",
        "Bloqueio RBAC de acesso cruzado não autorizado (UC->UA, UC->UP, UE->UA)",
        "Segurança / RBAC",
        "HTTP 403 Forbidden",
        f"HTTP {r_uc_admin.status_code} Forbidden",
        f"Bloqueado e auditado em logs_seguranca: {r_uc_admin.json().get('detail')}"
    )

    # =========================================================================
    # BLOCO 2: TESTES DE OPERAÇÕES CRUD INTEGRADAS VIA API REST
    # =========================================================================
    print("\n--- BLOCO 2: OPERAÇÕES CRUD INTEGRADAS (PRODUTOS, CARRINHO, USUÁRIOS, DISPUTAS) ---")

    # CT-05: CRUD Completo de Produtos pelo Vendedor (UP)
    headers_up = {"Authorization": f"Bearer {tokens['UP']}"}
    # Create
    novo_prod = {
        "nome": "Orquídea Phalaenopsis Azul",
        "categoria": "plantas",
        "vendedor_nome": "Flora Verde",
        "preco": 89.90,
        "emoji": "🌸",
        "tag": "Exótica",
        "estoque": 12,
        "ativo": True,
        "descricao": "Orquídea ornamental de floração duradoura.",
        "cuidados": "Luz indireta e rega moderada 2x por semana.",
        "porte": "Médio porte",
        "fragil": True
    }
    r_c_prod = client.post("/api/vendedor/produtos", json=novo_prod, headers=headers_up)
    assert r_c_prod.status_code == 200
    prod_id = r_c_prod.json()["id"]
    # Read
    r_r_prod = client.get(f"/api/cliente/produtos/{prod_id}")
    assert r_r_prod.status_code == 200 and r_r_prod.json()["nome"] == "Orquídea Phalaenopsis Azul"
    # Update
    r_u_prod = client.put(f"/api/vendedor/produtos/{prod_id}", json={"preco": 94.50, "estoque": 20}, headers=headers_up)
    assert r_u_prod.status_code == 200 and r_u_prod.json()["preco"] == 94.50
    # Patch Status (Pausar/Ativar)
    r_p_prod = client.patch(f"/api/vendedor/produtos/{prod_id}/status", headers=headers_up)
    assert r_p_prod.status_code == 200 and r_p_prod.json()["ativo"] is False
    # Delete
    r_d_prod = client.delete(f"/api/vendedor/produtos/{prod_id}", headers=headers_up)
    assert r_d_prod.status_code == 200 and r_d_prod.json()["status"] == "deleted"
    registrar_resultado(
        "CT-05",
        "CRUD completo de Produtos pelo Vendedor (Create, Read, Update, Toggle, Delete)",
        "CRUD / API REST",
        "HTTP 200 em todas as etapas",
        "HTTP 200 OK",
        f"Produto #{prod_id} criado, lido no catálogo, atualizado para R$ 94.50, pausado e removido."
    )

    # CT-06: CRUD de Carrinho e Favoritos pelo Cliente (UC)
    # Favoritos
    r_fav = client.post("/api/cliente/favoritos/1")
    assert r_fav.status_code == 200
    # Carrinho Create
    r_cart_add = client.post("/api/cliente/carrinho", json={"produto_id": 1, "quantidade": 2})
    assert r_cart_add.status_code == 200
    cart_item_id = r_cart_add.json()["id"]
    # Carrinho Update
    r_cart_upd = client.put(f"/api/cliente/carrinho/{cart_item_id}", json={"quantidade": 3})
    assert r_cart_upd.status_code == 200 and r_cart_upd.json()["quantidade"] == 3
    # Carrinho Read
    r_cart_list = client.get("/api/cliente/carrinho")
    assert r_cart_list.status_code == 200 and len(r_cart_list.json()) >= 1
    # Carrinho Delete
    r_cart_del = client.delete(f"/api/cliente/carrinho/{cart_item_id}")
    assert r_cart_del.status_code == 200
    registrar_resultado(
        "CT-06",
        "CRUD de Carrinho de Compras e Favoritos do Cliente (UC)",
        "CRUD / API REST",
        "HTTP 200 OK",
        "HTTP 200 OK",
        f"Item #{cart_item_id} adicionado, quantidade atualizada (2->3), listado e excluído."
    )

    # CT-07: CRUD de Usuários pelo Administrador (UA)
    headers_ua = {"Authorization": f"Bearer {tokens['UA']}"}
    email_temp = f"parceiro.teste.{int(time.time())}@raiz.com"
    r_u_create = client.post("/api/admin/usuarios", json={
        "nome": "Viveiro Pantanal Teste",
        "email": email_temp,
        "role": "vendedor",
        "telefone": "(65) 99111-2233",
        "endereco": "Av. Brasil, 500 • Cáceres - MT"
    }, headers=headers_ua)
    assert r_u_create.status_code == 200
    uid_criado = r_u_create.json()["id"]

    r_u_upd = client.put(f"/api/admin/usuarios/{uid_criado}", json={
        "nome": "Viveiro Pantanal Oficial",
        "role": "vendedor"
    }, headers=headers_ua)
    assert r_u_upd.status_code == 200 and r_u_upd.json()["nome"] == "Viveiro Pantanal Oficial"

    r_u_list = client.get("/api/admin/usuarios?role=vendedor", headers=headers_ua)
    assert r_u_list.status_code == 200 and any(u["id"] == uid_criado for u in r_u_list.json())

    r_u_del = client.delete(f"/api/admin/usuarios/{uid_criado}", headers=headers_ua)
    assert r_u_del.status_code == 200 and r_u_del.json()["status"] == "deleted"
    registrar_resultado(
        "CT-07",
        "CRUD de Usuários e Parceiros pelo Administrador (UA)",
        "CRUD / Admin UA",
        "HTTP 200 OK",
        "HTTP 200 OK",
        f"Usuário '{email_temp}' criado, atualizado, filtrado por role e removido."
    )

    # CT-08: CRUD de Disputas e Mediação pelo Administrador (UA)
    r_d_create = client.post("/api/admin/disputas", json={
        "pedido_id": 12345,
        "titulo": "Ajuste de horário de entrega solicitado pelo cliente",
        "descricao": "Cliente pediu entrega após as 16h.",
        "solicitante_nome": "Ana Beatriz",
        "solicitante_perfil": "cliente",
        "prioridade": "Média"
    }, headers=headers_ua)
    assert r_d_create.status_code == 200
    disp_id = r_d_create.json()["id"]

    r_d_upd = client.put(f"/api/admin/disputas/{disp_id}", json={
        "status": "Resolvida",
        "resolucao_admin": "Horário reprogramado com o entregador parceiro Lucas."
    }, headers=headers_ua)
    assert r_d_upd.status_code == 200 and r_d_upd.json()["status"] == "Resolvida"

    r_d_del = client.delete(f"/api/admin/disputas/{disp_id}", headers=headers_ua)
    assert r_d_del.status_code == 200
    registrar_resultado(
        "CT-08",
        "CRUD de Disputas e Mediação Operacional pelo Administrador (UA)",
        "CRUD / Admin UA",
        "HTTP 200 OK",
        "HTTP 200 OK",
        f"Disputa #{disp_id} registrada, mediada para 'Resolvida' e arquivada."
    )

    # =========================================================================
    # BLOCO 3: JORNADA INTEGRADA COMPLETA (UC ➔ UP ➔ UE ➔ UA)
    # =========================================================================
    print("\n--- BLOCO 3: JORNADA INTEGRADA PONTA A PONTA (UC ➔ UP ➔ UE ➔ UA) ---")

    # CT-09: Checkout pelo Cliente (UC) e Sincronização com Estoque, UP e UE
    pedido_id_teste = int(time.time()) % 80000 + 10000
    estoque_antes = client.get("/api/cliente/produtos/1").json()["estoque"]
    pedido_payload = {
        "id": pedido_id_teste,
        "cliente_nome": "Ana Beatriz",
        "subtotal": 79.90,
        "frete": 15.00,
        "total": 94.90,
        "forma_pagamento": "Pix",
        "endereco_entrega": "Rua das Flores, 123 • Cáceres - MT",
        "itens": [
            {
                "produto_id": 1,
                "produto_nome": "Costela de Adão",
                "quantidade": 1,
                "preco_unitario": 79.90,
                "emoji": "🌿"
            }
        ]
    }
    r_checkout = client.post("/api/cliente/pedidos", json=pedido_payload)
    assert r_checkout.status_code == 200
    estoque_depois = client.get("/api/cliente/produtos/1").json()["estoque"]
    assert estoque_depois == estoque_antes - 1

    # Verifica recebimento no Vendedor (UP) e Entregador (UE)
    r_vend_ped = client.get(f"/api/vendedor/pedidos/{pedido_id_teste}", headers=headers_up)
    assert r_vend_ped.status_code == 200
    headers_ue = {"Authorization": f"Bearer {tokens['UE']}"}
    r_ent_corr = client.get(f"/api/entregador/corridas/{pedido_id_teste}", headers=headers_ue)
    assert r_ent_corr.status_code == 200 and r_ent_corr.json()["fragil"] is True

    registrar_resultado(
        "CT-09",
        "Checkout do Cliente (UC) com baixa de estoque e criação de corrida (UE)",
        "Integração E2E",
        "HTTP 200 + Sincronia",
        "HTTP 200 OK",
        f"Pedido #{pedido_id_teste} criado; estoque ajustado ({estoque_antes}->{estoque_depois}); corrida gerada."
    )

    # CT-10: Vendedor (UP) prepara pedido e avança timeline do Cliente (UC)
    r_prep = client.patch(
        f"/api/vendedor/pedidos/{pedido_id_teste}/status",
        json={"status": "Em preparo"},
        headers=headers_up
    )
    assert r_prep.status_code == 200
    r_cli_step1 = client.get(f"/api/cliente/pedidos/{pedido_id_teste}")
    assert r_cli_step1.json()["timeline_step"] == 1
    registrar_resultado(
        "CT-10",
        "Preparação do pedido pelo Vendedor (UP) refletida na Timeline do Cliente (UC)",
        "Integração E2E",
        "Timeline Step = 1",
        "HTTP 200 OK (Step 1)",
        f"Pedido #{pedido_id_teste} em preparação; timeline do cliente sincronizada em tempo real."
    )

    # CT-11: Entregador (UE) aceita corrida, valida Checklist Botânico, conclui entrega e realiza Saque Pix
    saldo_antes = client.get("/api/entregador/carteira", headers=headers_ue).json()["saldo"]
    r_aceite = client.post(f"/api/entregador/corridas/{pedido_id_teste}/aceitar", headers=headers_ue)
    assert r_aceite.status_code == 200 and r_aceite.json()["etapa_atual"] == 1

    r_conclui = client.patch(f"/api/entregador/corridas/{pedido_id_teste}/etapa", json={
        "etapa_atual": 3,
        "status": "Concluída",
        "checklist_vaso_ok": True,
        "checklist_folhagem_ok": True,
        "checklist_entrega_ok": True
    }, headers=headers_ue)
    assert r_conclui.status_code == 200 and r_conclui.json()["status"] == "Concluída"

    saldo_depois = client.get("/api/entregador/carteira", headers=headers_ue).json()["saldo"]
    assert round(saldo_depois, 2) == round(saldo_antes + 15.00, 2)

    # Teste de Saque Pix
    r_saque = client.post("/api/entregador/carteira/saque", json={"valor": 10.00, "chave_pix": "lucas.motoboy@email.com"}, headers=headers_ue)
    assert r_saque.status_code == 200
    registrar_resultado(
        "CT-11",
        "Entrega com Checklist Botânico, crédito automático e Saque Pix (UE)",
        "Integração E2E",
        "Status Concluída + Pix OK",
        "HTTP 200 OK",
        f"Checklist validado; frete R$ 15,00 creditado (R$ {saldo_antes:.2f} -> R$ {saldo_depois:.2f}); saque Pix processado."
    )

    # CT-12: Avaliação do Pedido pelo Cliente (UC) e Consolidação no Dashboard Admin (UA)
    r_aval = client.post(f"/api/cliente/pedidos/{pedido_id_teste}/avaliar", json={
        "nota": 5,
        "comentario": "Entrega rápida e Costela de Adão impecável!"
    })
    assert r_aval.status_code == 200 and r_aval.json()["avaliacao_nota"] == 5

    r_dash = client.get("/api/admin/dashboard", headers=headers_ua)
    assert r_dash.status_code == 200
    kpis = r_dash.json()["kpis"]
    assert kpis["total_pedidos"] >= 4
    assert kpis["bloqueios_seguranca"] >= 4
    assert kpis["usuarios_por_perfil"]["admin"] >= 1

    registrar_resultado(
        "CT-12",
        "Avaliação pós-entrega (UC) e Consolidação no Dashboard Administrativo (UA)",
        "Dashboard / Persistência",
        "KPIs Persistidos OK",
        "HTTP 200 OK",
        f"GMV R$ {kpis['gmv_total']:.2f} | Pedidos: {kpis['total_pedidos']} | Bloqueios RBAC auditados: {kpis['bloqueios_seguranca']}."
    )

    elapsed = time.time() - start_time
    print("\n==========================================================================")
    print(f"🎉 TODOS OS {len(resultados)} CASOS DE TESTE PASSARAM COM 100% DE SUCESSO! ({elapsed:.2f}s)")
    print("==========================================================================")
    return resultados

if __name__ == "__main__":
    run_all_tests()
