from sqlalchemy.orm import Session
from models import (
    Usuario, Produto, Loja, VendaDiaria, EntregadorPerfil,
    Corrida, HistoricoCorrida, ExtratoCarteira, Pedido, PedidoItem,
    Disputa, LogSeguranca
)

def seed_database(db: Session):
    # 1. Usuários Padrão (UC, UP, UE e UA)
    if db.query(Usuario).count() == 0:
        db.add_all([
            Usuario(
                id="a0000000-0000-0000-0000-000000000001",
                nome="Ana Beatriz",
                email="ana.beatriz@email.com",
                senha_hash="123456",
                role="cliente",
                telefone="(65) 99654-3210",
                endereco="Rua das Flores, 123 • Cáceres - MT",
                bairro="Jardim Primavera",
                cidade="Cáceres",
                estado="MT",
                cep="78200-000",
                avatar_url="https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=120&h=120&q=80"
            ),
            Usuario(
                id="b0000000-0000-0000-0000-000000000002",
                nome="Flora Verde",
                email="contato@floraverde.com",
                senha_hash="123456",
                role="vendedor",
                telefone="(65) 99888-1122",
                endereco="Av. São João, 310 • Cáceres - MT",
                bairro="Centro",
                cidade="Cáceres",
                estado="MT",
                cep="78200-000",
                avatar_url="https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=120&h=120&q=80"
            ),
            Usuario(
                id="c0000000-0000-0000-0000-000000000003",
                nome="Lucas Motoboy",
                email="lucas.motoboy@email.com",
                senha_hash="123456",
                role="entregador",
                telefone="(65) 99876-5432",
                endereco="Rua Cuiabá, 789 • Cáceres - MT",
                bairro="Centro",
                cidade="Cáceres",
                estado="MT",
                cep="78200-000",
                avatar_url="https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=120&h=120&q=80"
            ),
            Usuario(
                id="d0000000-0000-0000-0000-000000000004",
                nome="Helena Martins (Admin UA)",
                email="admin@raizmarketplace.com",
                senha_hash="123456",
                role="admin",
                telefone="(65) 99900-0001",
                endereco="Sede Administrativa RAIZ • Cáceres - MT",
                bairro="Centro",
                cidade="Cáceres",
                estado="MT",
                cep="78200-000",
                avatar_url="https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&h=120&q=80"
            )
        ])
        db.commit()
    else:
        # Garante que o usuário Admin (UA) exista mesmo em banco já inicializado
        admin_exists = db.query(Usuario).filter(Usuario.role == "admin").first()
        if not admin_exists:
            db.add(Usuario(
                id="d0000000-0000-0000-0000-000000000004",
                nome="Helena Martins (Admin UA)",
                email="admin@raizmarketplace.com",
                senha_hash="123456",
                role="admin",
                telefone="(65) 99900-0001",
                endereco="Sede Administrativa RAIZ • Cáceres - MT",
                bairro="Centro",
                cidade="Cáceres",
                estado="MT",
                cep="78200-000",
                avatar_url="https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&h=120&q=80"
            ))
            db.commit()

    # 2. Loja Flora Verde
    if db.query(Loja).count() == 0:
        db.add(Loja(
            id=1,
            nome="Flora Verde",
            tagline="Plantas que transformam espaços",
            descricao="Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.",
            horario_funcionamento="Seg–Sáb, 08:00–18:00",
            endereco="Av. São João, 310 • Cáceres - MT",
            cnpj="12.345.678/0001-90",
            faturamento_mensal=1250.00,
            faturamento_crescimento_pct=12.0,
            visualizacoes_vitrine=342
        ))
        db.commit()

    # 3. Produtos Botânicos Oficiais
    if db.query(Produto).count() == 0:
        produtos_iniciais = [
            Produto(
                id=1, nome="Costela de Adão", categoria="plantas", vendedor_nome="Flora Verde",
                preco=79.90, emoji="🌿", tag="Interior", rating=4.8, reviews=120, estoque=14, ativo=True,
                descricao="Planta de interior de folhagem marcante, ideal para ambientes com luz indireta. Acrescenta um toque tropical e elegante ao espaço.",
                cuidados="Manter em luz indireta, regar quando a camada superficial do substrato estiver seca e evitar encharcamento.",
                porte="Médio porte", fragil=True
            ),
            Produto(
                id=2, nome="Zamioculca", categoria="plantas", vendedor_nome="Flora Verde",
                preco=49.90, emoji="🌱", tag="Fácil cuidado", rating=4.9, reviews=86, estoque=18, ativo=True,
                descricao="Espécie resistente e indicada para quem busca uma planta de baixa manutenção, com folhas brilhantes e crescimento compacto.",
                cuidados="Tolera meia-sombra. Regar moderadamente, deixando o substrato secar entre as regas.",
                porte="Pequeno porte", fragil=True
            ),
            Produto(
                id=3, nome="Lírio da Paz", categoria="plantas", vendedor_nome="Flora Verde",
                preco=49.90, emoji="🌾", tag="Interior", rating=4.7, reviews=73, estoque=9, ativo=True,
                descricao="Planta ornamental de interior com folhagem verde intensa e flores claras, adequada para ambientes protegidos do sol direto.",
                cuidados="Prefere luz filtrada e substrato levemente úmido. Evitar exposição prolongada ao sol forte.",
                porte="Médio porte", fragil=True
            ),
            Produto(
                id=4, nome="Jiboia", categoria="plantas", vendedor_nome="Flora Verde",
                preco=39.90, emoji="🍃", tag="Pendente", rating=4.9, reviews=142, estoque=22, ativo=True,
                descricao="Planta pendente versátil, indicada para prateleiras e vasos suspensos. Possui crescimento rápido em condições adequadas.",
                cuidados="Luz indireta ou meia-sombra. Regas moderadas, sem manter o solo constantemente encharcado.",
                porte="Pequeno porte", fragil=True
            ),
            Produto(
                id=5, nome="Vaso de Cerâmica Terracota", categoria="vasos", vendedor_nome="Flora Verde",
                preco=34.90, emoji="🏺", tag="Cerâmica", rating=4.8, reviews=54, estoque=31, ativo=True,
                descricao="Vaso decorativo de cerâmica artesanal para plantas de pequeno e médio porte, com acabamento neutro e uso em ambientes internos.",
                cuidados="Manusear com cuidado para evitar impactos. Conferir drenagem conforme a necessidade da espécie cultivada.",
                porte="Médio porte", fragil=True
            ),
            Produto(
                id=6, nome="Substrato Orgânico Premium", categoria="insumos", vendedor_nome="Flora Verde",
                preco=19.90, emoji="🧺", tag="Orgânico", rating=4.6, reviews=61, estoque=40, ativo=True,
                descricao="Mistura pronta para uso em vasos e jardineiras, desenvolvida para oferecer estrutura e matéria orgânica ao cultivo.",
                cuidados="Armazenar em local seco e protegido. Utilizar conforme a necessidade da espécie e do recipiente.",
                porte="Pacote 2 kg", fragil=False
            ),
            Produto(
                id=7, nome="Kit de Jardinagem Manual", categoria="ferramentas", vendedor_nome="Flora Verde",
                preco=59.90, emoji="🧰", tag="3 peças", rating=4.8, reviews=47, estoque=15, ativo=True,
                descricao="Conjunto básico para manutenção de vasos e pequenos jardins, composto por ferramentas manuais para plantio e cuidado.",
                cuidados="Limpar e secar as ferramentas após o uso. Guardar em local protegido da umidade.",
                porte="Kit compacto", fragil=False
            ),
            Produto(
                id=8, nome="Cachepô Artesanal", categoria="vasos", vendedor_nome="Flora Verde",
                preco=44.90, emoji="🪴", tag="Decorativo", rating=4.7, reviews=39, estoque=11, ativo=True,
                descricao="Cachepô decorativo para composição de ambientes internos, pensado para acomodar vasos menores e valorizar a apresentação da planta.",
                cuidados="Evitar contato prolongado com água. Utilize um vaso interno para facilitar a drenagem.",
                porte="Médio porte", fragil=True
            )
        ]
        db.add_all(produtos_iniciais)
        db.commit()

    # 4. Estatísticas de Vendas Semanais da Loja
    if db.query(VendaDiaria).count() == 0:
        db.add_all([
            VendaDiaria(loja_id=1, dia_semana="Seg", valor=240.00),
            VendaDiaria(loja_id=1, dia_semana="Ter", valor=180.00),
            VendaDiaria(loja_id=1, dia_semana="Qua", valor=320.00),
            VendaDiaria(loja_id=1, dia_semana="Qui", valor=290.00),
            VendaDiaria(loja_id=1, dia_semana="Sex", valor=450.00),
            VendaDiaria(loja_id=1, dia_semana="Sáb", valor=520.00),
            VendaDiaria(loja_id=1, dia_semana="Dom", valor=150.00)
        ])
        db.commit()

    # 5. Perfil do Entregador
    if db.query(EntregadorPerfil).count() == 0:
        db.add(EntregadorPerfil(
            id=1,
            nome="Lucas Motoboy",
            telefone="(65) 99876-5432",
            veiculo="Honda CG 160 Fan - Placa QRA-4210",
            online=True,
            saldo_carteira=245.30,
            chave_pix="lucas.motoboy@email.com",
            total_corridas_hoje=3,
            ganhos_hoje=46.40
        ))
        db.commit()

    # 6. Corridas Iniciais
    if db.query(Corrida).count() == 0:
        db.add_all([
            Corrida(
                id=5842, distancia="2,1 km", valor=12.50, coleta_loja="Flora Verde",
                coleta_endereco="Av. São João, 310 • Cáceres - MT", entrega_destino="Jardim Primavera",
                entrega_endereco="Rua Ipê, 456 • Cáceres - MT", item_descricao="Costela de Adão",
                produto_id=1, fragil=True, porte="Médio porte",
                nota_instrucao="Manter a planta em pé e evitar exposição direta ao sol.",
                status="Disponível", etapa_atual=0
            ),
            Corrida(
                id=5841, distancia="4,8 km", valor=18.90, coleta_loja="Flora Verde",
                coleta_endereco="Av. São João, 310 • Cáceres - MT", entrega_destino="Centro",
                entrega_endereco="Rua Cuiabá, 789 • Cáceres - MT", item_descricao="Zamioculca",
                produto_id=2, fragil=True, porte="Pequeno porte",
                nota_instrucao="Transportar o vaso em posição estável e sem pressionar a folhagem.",
                status="Disponível", etapa_atual=0
            ),
            Corrida(
                id=5839, distancia="3,6 km", valor=15.00, coleta_loja="Flora Verde",
                coleta_endereco="Av. São João, 310 • Cáceres - MT", entrega_destino="Jardim Guanabara",
                entrega_endereco="Rua 13 de Junho, 402 • Cáceres - MT", item_descricao="Substrato Orgânico Premium",
                produto_id=6, fragil=False, porte="Pacote 2 kg",
                nota_instrucao="Conferir se a embalagem está lacrada antes da coleta.",
                status="Disponível", etapa_atual=0
            )
        ])
        db.commit()

    # 7. Histórico & Extrato da Carteira
    if db.query(HistoricoCorrida).count() == 0:
        db.add_all([
            HistoricoCorrida(corrida_id=5837, entregador_id=1, valor=9.50, status="Cancelada", data_formatada="Ontem, 10:10"),
            HistoricoCorrida(corrida_id=5835, entregador_id=1, valor=22.00, status="Concluída", data_formatada="12/09/2026")
        ])
        db.commit()

    if db.query(ExtratoCarteira).count() == 0:
        db.add_all([
            ExtratoCarteira(entregador_id=1, tipo="ganho_corrida", descricao="Entrega #5835 • Kit de Jardinagem", valor=22.00, status="Concluído", data_formatada="12/09/2026"),
            ExtratoCarteira(entregador_id=1, tipo="saque_pix", descricao="Transferência Pix para chave cadastrada", valor=-50.00, status="Concluído", data_formatada="10/09/2026")
        ])
        db.commit()

    # 8. Pedidos Demonstrativos Iniciais
    if db.query(Pedido).count() == 0:
        p1 = Pedido(
            id=12345, cliente_id="a0000000-0000-0000-0000-000000000001",
            cliente_nome="Ana Beatriz", data_formatada="Hoje, 14:30",
            status="Em preparação", timeline_step=1, subtotal=114.80, frete=15.00, total=129.80,
            forma_pagamento="Cartão de Crédito", endereco_entrega="Rua das Flores, 123 • Cáceres - MT"
        )
        p2 = Pedido(
            id=12344, cliente_id="a0000000-0000-0000-0000-000000000001",
            cliente_nome="Carlos M. Silva", data_formatada="Ontem, 11:20",
            status="Em transporte", timeline_step=2, subtotal=49.90, frete=15.00, total=64.90,
            forma_pagamento="Pix", endereco_entrega="Av. São João, 310 • Cáceres - MT"
        )
        p3 = Pedido(
            id=12343, cliente_id="a0000000-0000-0000-0000-000000000001",
            cliente_nome="Juliana Pereira", data_formatada="09/09/2026 • 16:45",
            status="Entregue", timeline_step=3, subtotal=159.80, frete=15.00, total=174.80,
            forma_pagamento="Cartão de Crédito", endereco_entrega="Rua dos Ipês, 88 • Cáceres - MT",
            avaliacao_nota=5, avaliacao_comentario="Plantas chegaram impecáveis e super hidratadas!"
        )
        db.add_all([p1, p2, p3])
        db.commit()

        db.add_all([
            PedidoItem(pedido_id=12345, produto_id=1, produto_nome="Costela de Adão", quantidade=1, preco_unitario=79.90, emoji="🌿"),
            PedidoItem(pedido_id=12345, produto_id=5, produto_nome="Vaso de Cerâmica Terracota", quantidade=1, preco_unitario=34.90, emoji="🏺"),
            PedidoItem(pedido_id=12344, produto_id=2, produto_nome="Zamioculca", quantidade=1, preco_unitario=49.90, emoji="🌱"),
            PedidoItem(pedido_id=12343, produto_id=1, produto_nome="Costela de Adão", quantidade=2, preco_unitario=79.90, emoji="🌿")
        ])
        db.commit()

    # 9. Disputas e Mediação do Administrador (UA)
    if db.query(Disputa).count() == 0:
        db.add_all([
            Disputa(
                pedido_id=12344,
                titulo="Folha levemente dobrada no transporte",
                descricao="Cliente solicitou verificação da embalagem da Zamioculca após recebimento.",
                solicitante_nome="Carlos M. Silva",
                solicitante_perfil="cliente",
                status="Em análise",
                prioridade="Média",
                resolucao_admin="Acionado o vendedor Flora Verde para envio de cupom de reposição.",
                data_formatada="Hoje, 10:15"
            ),
            Disputa(
                pedido_id=5837,
                titulo="Endereço de coleta fechado no horário agendado",
                descricao="Entregador reportou que o viveiro parceiro estava em intervalo no momento da retirada.",
                solicitante_nome="Lucas Motoboy",
                solicitante_perfil="entregador",
                status="Resolvida",
                prioridade="Alta",
                resolucao_admin="Taxa de deslocamento de R$ 9,50 abonada ao entregador e horário da loja ajustado.",
                data_formatada="Ontem, 11:00"
            )
        ])
        db.commit()

    # 10. Logs de Auditoria e Segurança (RBAC & Auth)
    if db.query(LogSeguranca).count() == 0:
        db.add_all([
            LogSeguranca(
                evento="LOGIN_SUCESSO",
                usuario_email="admin@raizmarketplace.com",
                perfil_atual="admin",
                recurso_alvo="POST /api/auth/login",
                status_http=200,
                detalhes="Autenticação administrativa (UA) validada com token Bearer.",
                data_formatada="Hoje, 08:00"
            ),
            LogSeguranca(
                evento="BLOQUEIO_RBAC_403",
                usuario_email="ana.beatriz@email.com",
                perfil_atual="cliente",
                recurso_alvo="DELETE /api/admin/usuarios/b0000000-0000-0000-0000-000000000002",
                status_http=403,
                detalhes="Acesso bloqueado: Perfil UC (cliente) tentou executar operação restrita ao perfil UA (admin).",
                data_formatada="Hoje, 08:12"
            ),
            LogSeguranca(
                evento="BLOQUEIO_AUTH_401",
                usuario_email="anonimo",
                perfil_atual="visitante",
                recurso_alvo="GET /api/auth/protegido",
                status_http=401,
                detalhes="Tentativa de acesso sem credenciais/token Bearer válido bloqueada.",
                data_formatada="Hoje, 08:15"
            )
        ])
        db.commit()
