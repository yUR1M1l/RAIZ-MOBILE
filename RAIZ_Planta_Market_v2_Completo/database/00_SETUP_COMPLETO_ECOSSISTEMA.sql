-- ==============================================================================
-- RAIZ — MARKETPLACE DE PLANTAS E JARDINAGEM (v2)
-- SCRIPT MESTRE DE BANCO DE DADOS POSTGRESQL ONLINE (SUPABASE / POSTGRES)
-- 3 SCHEMAS INDEPENDENTES INTEGRADOS: cliente, vendedor, entregador
-- ==============================================================================

-- 1. EXTENSÕES NECESSÁRIAS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 2. CRIAÇÃO DOS 3 SCHEMAS DEDICADOS
CREATE SCHEMA IF NOT EXISTS cliente;
CREATE SCHEMA IF NOT EXISTS vendedor;
CREATE SCHEMA IF NOT EXISTS entregador;

-- ==============================================================================
-- SEÇÃO 1: SCHEMA DO CLIENTE (cliente)
-- ==============================================================================

-- Tabela de Usuários/Clientes
CREATE TABLE IF NOT EXISTS cliente.usuarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nome VARCHAR(150) NOT NULL DEFAULT 'Ana Beatriz',
    email VARCHAR(150) UNIQUE DEFAULT 'ana.beatriz@email.com',
    telefone VARCHAR(30) DEFAULT '(65) 99654-3210',
    endereco TEXT NOT NULL DEFAULT 'Rua das Flores, 123 • Cáceres - MT',
    bairro VARCHAR(100) NOT NULL DEFAULT 'Jardim Primavera',
    cidade VARCHAR(100) NOT NULL DEFAULT 'Cáceres',
    estado VARCHAR(2) NOT NULL DEFAULT 'MT',
    cep VARCHAR(20) DEFAULT '78200-000',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Catálogo de Produtos para o Cliente
CREATE TABLE IF NOT EXISTS cliente.produtos (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(200) NOT NULL,
    categoria VARCHAR(50) NOT NULL CHECK (categoria IN ('plantas', 'vasos', 'insumos', 'ferramentas')),
    vendedor_nome VARCHAR(150) NOT NULL DEFAULT 'Flora Verde',
    preco NUMERIC(10, 2) NOT NULL CHECK (preco >= 0),
    emoji VARCHAR(20) DEFAULT '🌿',
    tag VARCHAR(100),
    rating NUMERIC(3, 2) DEFAULT 4.8,
    reviews INT DEFAULT 0,
    estoque INT NOT NULL DEFAULT 10 CHECK (estoque >= 0),
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    descricao TEXT,
    cuidados TEXT,
    porte VARCHAR(50) DEFAULT 'Médio porte',
    fragil BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Favoritos
CREATE TABLE IF NOT EXISTS cliente.favoritos (
    id SERIAL PRIMARY KEY,
    cliente_id UUID REFERENCES cliente.usuarios(id) ON DELETE CASCADE,
    produto_id INT REFERENCES cliente.produtos(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(cliente_id, produto_id)
);

-- Tabela do Carrinho de Compras
CREATE TABLE IF NOT EXISTS cliente.carrinho (
    id SERIAL PRIMARY KEY,
    cliente_id UUID REFERENCES cliente.usuarios(id) ON DELETE CASCADE,
    produto_id INT REFERENCES cliente.produtos(id) ON DELETE CASCADE,
    quantidade INT NOT NULL DEFAULT 1 CHECK (quantidade > 0),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(cliente_id, produto_id)
);

-- Tabela de Pedidos do Cliente
CREATE TABLE IF NOT EXISTS cliente.pedidos (
    id BIGINT PRIMARY KEY,
    cliente_id UUID REFERENCES cliente.usuarios(id) ON DELETE SET NULL,
    cliente_nome VARCHAR(150) NOT NULL DEFAULT 'Ana Beatriz',
    data_formatada VARCHAR(60) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'Confirmado' 
        CHECK (status IN ('Confirmado', 'Em preparação', 'Em transporte', 'Entregue', 'Cancelado')),
    timeline_step INT NOT NULL DEFAULT 0 CHECK (timeline_step BETWEEN 0 AND 3),
    subtotal NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    frete NUMERIC(10, 2) NOT NULL DEFAULT 15.00,
    total NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    forma_pagamento VARCHAR(50) NOT NULL DEFAULT 'Cartão de Crédito',
    endereco_entrega TEXT NOT NULL,
    avaliacao_nota INT CHECK (avaliacao_nota BETWEEN 1 AND 5),
    avaliacao_comentario TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Itens do Pedido do Cliente
CREATE TABLE IF NOT EXISTS cliente.itens_pedido (
    id BIGSERIAL PRIMARY KEY,
    pedido_id BIGINT REFERENCES cliente.pedidos(id) ON DELETE CASCADE,
    produto_id INT REFERENCES cliente.produtos(id) ON DELETE SET NULL,
    produto_nome VARCHAR(200) NOT NULL,
    quantidade INT NOT NULL DEFAULT 1 CHECK (quantidade > 0),
    preco_unitario NUMERIC(10, 2) NOT NULL,
    emoji VARCHAR(20) DEFAULT '🌿',
    created_at TIMESTAMPTZ DEFAULT now()
);


-- ==============================================================================
-- SEÇÃO 2: SCHEMA DO VENDEDOR (vendedor)
-- ==============================================================================

-- Tabela da Loja / Vendedor
CREATE TABLE IF NOT EXISTS vendedor.lojas (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(150) NOT NULL DEFAULT 'Flora Verde',
    tagline VARCHAR(255) DEFAULT 'Plantas que transformam espaços',
    descricao TEXT DEFAULT 'Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.',
    horario_funcionamento VARCHAR(100) DEFAULT 'Seg–Sáb, 08:00–18:00',
    endereco TEXT DEFAULT 'Av. São João, 310 • Cáceres - MT',
    cnpj VARCHAR(30) DEFAULT '12.345.678/0001-90',
    faturamento_mensal NUMERIC(12, 2) DEFAULT 1250.00,
    faturamento_crescimento_pct NUMERIC(5, 2) DEFAULT 12.0,
    visualizacoes_vitrine INT DEFAULT 342,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Produtos do Vendedor (Estoque / Gestão)
CREATE TABLE IF NOT EXISTS vendedor.produtos (
    id SERIAL PRIMARY KEY,
    loja_id INT REFERENCES vendedor.lojas(id) ON DELETE CASCADE,
    nome VARCHAR(200) NOT NULL,
    categoria VARCHAR(50) NOT NULL CHECK (categoria IN ('plantas', 'vasos', 'insumos', 'ferramentas')),
    preco NUMERIC(10, 2) NOT NULL CHECK (preco >= 0),
    emoji VARCHAR(20) DEFAULT '🌿',
    tag VARCHAR(100),
    rating NUMERIC(3, 2) DEFAULT 4.8,
    reviews INT DEFAULT 0,
    estoque INT NOT NULL DEFAULT 10 CHECK (estoque >= 0),
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    descricao TEXT,
    cuidados TEXT,
    porte VARCHAR(50) DEFAULT 'Médio porte',
    fragil BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Pedidos Recebidos pelo Vendedor
CREATE TABLE IF NOT EXISTS vendedor.pedidos (
    id BIGINT PRIMARY KEY, -- Correlacionado ao ID do cliente.pedidos
    loja_id INT REFERENCES vendedor.lojas(id) ON DELETE SET NULL,
    cliente_nome VARCHAR(150) NOT NULL,
    data_pedido VARCHAR(60) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'Pendente' 
        CHECK (status IN ('Pendente', 'Em preparo', 'Enviado', 'Entregue', 'Cancelado')),
    subtotal NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    total NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    endereco_entrega TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Itens do Pedido do Vendedor
CREATE TABLE IF NOT EXISTS vendedor.itens_pedido (
    id BIGSERIAL PRIMARY KEY,
    pedido_id BIGINT REFERENCES vendedor.pedidos(id) ON DELETE CASCADE,
    produto_id INT REFERENCES vendedor.produtos(id) ON DELETE SET NULL,
    produto_nome VARCHAR(200) NOT NULL,
    quantidade INT NOT NULL DEFAULT 1 CHECK (quantidade > 0),
    preco_unitario NUMERIC(10, 2) NOT NULL,
    emoji VARCHAR(20) DEFAULT '🌿',
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Estatísticas de Vendas Diárias (Gráfico da Loja)
CREATE TABLE IF NOT EXISTS vendedor.vendas_diarias (
    id SERIAL PRIMARY KEY,
    loja_id INT REFERENCES vendedor.lojas(id) ON DELETE CASCADE,
    dia_semana VARCHAR(20) NOT NULL, -- Seg, Ter, Qua, Qui, Sex, Sáb, Dom
    valor NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    data_referencia DATE DEFAULT CURRENT_DATE
);


-- ==============================================================================
-- SEÇÃO 3: SCHEMA DO ENTREGADOR (entregador)
-- ==============================================================================

-- Tabela do Perfil do Entregador
CREATE TABLE IF NOT EXISTS entregador.perfil (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(150) NOT NULL DEFAULT 'Lucas Motoboy',
    telefone VARCHAR(30) DEFAULT '(65) 99876-5432',
    veiculo VARCHAR(100) DEFAULT 'Honda CG 160 Fan - Placa QRA-4210',
    online BOOLEAN NOT NULL DEFAULT TRUE,
    saldo_carteira NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    chave_pix VARCHAR(150) DEFAULT 'lucas.motoboy@email.com',
    total_corridas_hoje INT NOT NULL DEFAULT 0,
    ganhos_hoje NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela de Corridas / Entregas
CREATE TABLE IF NOT EXISTS entregador.corridas (
    id BIGINT PRIMARY KEY, -- Correlacionado ao ID do cliente.pedidos
    distancia VARCHAR(30) DEFAULT '2,5 km',
    valor NUMERIC(10, 2) NOT NULL DEFAULT 15.00,
    coleta_loja VARCHAR(150) NOT NULL DEFAULT 'Flora Verde',
    coleta_endereco TEXT NOT NULL DEFAULT 'Av. São João, 310 • Cáceres - MT',
    entrega_destino VARCHAR(150) NOT NULL DEFAULT 'Centro',
    entrega_endereco TEXT NOT NULL,
    item_descricao VARCHAR(200) NOT NULL,
    produto_id INT,
    fragil BOOLEAN DEFAULT TRUE,
    porte VARCHAR(50) DEFAULT 'Médio porte',
    nota_instrucao TEXT DEFAULT 'Manter o vaso em pé e evitar exposição direta ao sol.',
    status VARCHAR(50) NOT NULL DEFAULT 'Disponível'
        CHECK (status IN ('Disponível', 'Em andamento', 'Concluída', 'Cancelada')),
    etapa_atual INT NOT NULL DEFAULT 0 CHECK (etapa_atual BETWEEN 0 AND 3),
    checklist_vaso_ok BOOLEAN DEFAULT FALSE,
    checklist_folhagem_ok BOOLEAN DEFAULT FALSE,
    checklist_entrega_ok BOOLEAN DEFAULT FALSE,
    entregador_id INT REFERENCES entregador.perfil(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabela do Histórico de Corridas
CREATE TABLE IF NOT EXISTS entregador.historico_corridas (
    id BIGSERIAL PRIMARY KEY,
    corrida_id BIGINT, -- ID de referência da corrida (histórico/rastreio)
    entregador_id INT REFERENCES entregador.perfil(id) ON DELETE CASCADE,
    valor NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'Concluída',
    data_formatada VARCHAR(50) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Remove a restrição estrita de chave estrangeira caso a tabela já tenha sido criada anteriormente
ALTER TABLE IF EXISTS entregador.historico_corridas 
DROP CONSTRAINT IF EXISTS historico_corridas_corrida_id_fkey;

-- Tabela do Extrato da Carteira (Ganhos & Saques Pix)
CREATE TABLE IF NOT EXISTS entregador.extrato_carteira (
    id BIGSERIAL PRIMARY KEY,
    entregador_id INT REFERENCES entregador.perfil(id) ON DELETE CASCADE,
    tipo VARCHAR(50) NOT NULL CHECK (tipo IN ('ganho_corrida', 'saque_pix')),
    descricao VARCHAR(255) NOT NULL,
    valor NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'Concluído',
    data_formatada VARCHAR(50) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);


-- ==============================================================================
-- SEÇÃO 4: TRIGGERS DE SINCRONIZAÇÃO AUTOMÁTICA EM TEMPO REAL ENTRE OS 3 APPS
-- ==============================================================================

-- 1. Trigger: Ao criar pedido em cliente.pedidos, sincroniza no vendedor e no entregador
CREATE OR REPLACE FUNCTION public.fn_sync_novo_pedido_cliente()
RETURNS TRIGGER AS $$
DECLARE
    v_item_desc VARCHAR(200);
    v_prod_id INT;
    v_fragil BOOLEAN;
    v_porte VARCHAR(50);
BEGIN
    -- Sincroniza em vendedor.pedidos
    INSERT INTO vendedor.pedidos (id, loja_id, cliente_nome, data_pedido, status, subtotal, total, endereco_entrega)
    VALUES (
        NEW.id,
        1,
        NEW.cliente_nome,
        NEW.data_formatada,
        'Pendente',
        NEW.subtotal,
        NEW.total,
        NEW.endereco_entrega
    )
    ON CONFLICT (id) DO UPDATE SET
        status = EXCLUDED.status,
        total = EXCLUDED.total;

    -- Tenta obter informações do primeiro item para a rota do entregador
    SELECT produto_nome, produto_id INTO v_item_desc, v_prod_id 
    FROM cliente.itens_pedido 
    WHERE pedido_id = NEW.id LIMIT 1;

    IF v_item_desc IS NULL THEN
        v_item_desc := 'Plantas & Insumos RAIZ';
    END IF;

    SELECT fragil, porte INTO v_fragil, v_porte 
    FROM cliente.produtos 
    WHERE id = v_prod_id;

    -- Sincroniza uma corrida em entregador.corridas
    INSERT INTO entregador.corridas (
        id, distancia, valor, coleta_loja, coleta_endereco, 
        entrega_destino, entrega_endereco, item_descricao, produto_id, 
        fragil, porte, nota_instrucao, status, etapa_atual
    )
    VALUES (
        NEW.id,
        '2,8 km',
        COALESCE(NEW.frete, 15.00),
        'Flora Verde',
        'Av. São João, 310 • Cáceres - MT',
        COALESCE(SPLIT_PART(NEW.endereco_entrega, '•', 1), 'Centro'),
        NEW.endereco_entrega,
        v_item_desc,
        v_prod_id,
        COALESCE(v_fragil, TRUE),
        COALESCE(v_porte, 'Médio porte'),
        'Cuidado no transporte: manter em pé.',
        'Disponível',
        0
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_novo_pedido_cliente ON cliente.pedidos;
CREATE TRIGGER trg_novo_pedido_cliente
AFTER INSERT ON cliente.pedidos
FOR EACH ROW
EXECUTE FUNCTION public.fn_sync_novo_pedido_cliente();


-- 2. Trigger: Ao sincronizar itens em cliente.itens_pedido, reflete em vendedor.itens_pedido
CREATE OR REPLACE FUNCTION public.fn_sync_itens_pedido_cliente()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO vendedor.itens_pedido (pedido_id, produto_id, produto_nome, quantidade, preco_unitario, emoji)
    VALUES (NEW.pedido_id, NEW.produto_id, NEW.produto_nome, NEW.quantidade, NEW.preco_unitario, NEW.emoji);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_itens_pedido_cliente ON cliente.itens_pedido;
CREATE TRIGGER trg_itens_pedido_cliente
AFTER INSERT ON cliente.itens_pedido
FOR EACH ROW
EXECUTE FUNCTION public.fn_sync_itens_pedido_cliente();


-- 3. Trigger: Quando o Vendedor avança o status do pedido, atualiza a timeline do Cliente
CREATE OR REPLACE FUNCTION public.fn_sync_status_vendedor()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'Em preparo' THEN
        UPDATE cliente.pedidos 
        SET status = 'Em preparação', timeline_step = 1, updated_at = now()
        WHERE id = NEW.id;
    ELSIF NEW.status = 'Enviado' THEN
        UPDATE cliente.pedidos 
        SET status = 'Em transporte', timeline_step = 2, updated_at = now()
        WHERE id = NEW.id;
        
        UPDATE entregador.corridas
        SET status = 'Em andamento', etapa_atual = 2, updated_at = now()
        WHERE id = NEW.id;
    ELSIF NEW.status = 'Entregue' THEN
        UPDATE cliente.pedidos 
        SET status = 'Entregue', timeline_step = 3, updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_status_vendedor ON vendedor.pedidos;
CREATE TRIGGER trg_status_vendedor
AFTER UPDATE OF status ON vendedor.pedidos
FOR EACH ROW
EXECUTE FUNCTION public.fn_sync_status_vendedor();


-- 4. Trigger: Quando o Entregador avança as etapas ou conclui a corrida
CREATE OR REPLACE FUNCTION public.fn_sync_etapa_entregador()
RETURNS TRIGGER AS $$
BEGIN
    -- Etapa 2: A caminho do cliente
    IF NEW.etapa_atual = 2 AND (OLD.etapa_atual IS NULL OR OLD.etapa_atual <> 2) THEN
        UPDATE cliente.pedidos 
        SET status = 'Em transporte', timeline_step = 2, updated_at = now() 
        WHERE id = NEW.id;
        
        UPDATE vendedor.pedidos 
        SET status = 'Enviado', updated_at = now() 
        WHERE id = NEW.id;
    END IF;

    -- Conclusão da entrega (Etapa 3 ou Status Concluída)
    IF (NEW.etapa_atual = 3 OR NEW.status = 'Concluída') AND (OLD.status <> 'Concluída' OR OLD.etapa_atual <> 3) THEN
        -- Atualiza Cliente
        UPDATE cliente.pedidos 
        SET status = 'Entregue', timeline_step = 3, updated_at = now() 
        WHERE id = NEW.id;

        -- Atualiza Vendedor
        UPDATE vendedor.pedidos 
        SET status = 'Entregue', updated_at = now() 
        WHERE id = NEW.id;

        -- Credita na Carteira do Entregador
        UPDATE entregador.perfil 
        SET saldo_carteira = saldo_carteira + NEW.valor,
            ganhos_hoje = ganhos_hoje + NEW.valor,
            total_corridas_hoje = total_corridas_hoje + 1,
            updated_at = now()
        WHERE id = COALESCE(NEW.entregador_id, 1);

        -- Registra no histórico do entregador
        INSERT INTO entregador.historico_corridas (corrida_id, entregador_id, valor, status, data_formatada)
        VALUES (NEW.id, COALESCE(NEW.entregador_id, 1), NEW.valor, 'Concluída', to_char(now(), 'DD/MM/YYYY • HH24:MI'));

        -- Registra no extrato financeiro da carteira
        INSERT INTO entregador.extrato_carteira (entregador_id, tipo, descricao, valor, status, data_formatada)
        VALUES (COALESCE(NEW.entregador_id, 1), 'ganho_corrida', 'Entrega #' || NEW.id || ' • ' || NEW.item_descricao, NEW.valor, 'Concluído', to_char(now(), 'DD/MM/YYYY • HH24:MI'));
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_etapa_entregador ON entregador.corridas;
CREATE TRIGGER trg_etapa_entregador
AFTER UPDATE OF etapa_atual, status ON entregador.corridas
FOR EACH ROW
EXECUTE FUNCTION public.fn_sync_etapa_entregador();


-- 5. Trigger: Quando o Vendedor adiciona/atualiza um produto, reflete no catálogo do Cliente
CREATE OR REPLACE FUNCTION public.fn_sync_produto_vendedor_cliente()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO cliente.produtos (
        id, nome, categoria, vendedor_nome, preco, emoji, 
        tag, rating, reviews, estoque, ativo, descricao, cuidados, porte, fragil
    )
    VALUES (
        NEW.id, NEW.nome, NEW.categoria, 'Flora Verde', NEW.preco, NEW.emoji,
        NEW.tag, NEW.rating, NEW.reviews, NEW.estoque, NEW.ativo, NEW.descricao, NEW.cuidados, NEW.porte, NEW.fragil
    )
    ON CONFLICT (id) DO UPDATE SET
        nome = EXCLUDED.nome,
        categoria = EXCLUDED.categoria,
        preco = EXCLUDED.preco,
        emoji = EXCLUDED.emoji,
        tag = EXCLUDED.tag,
        estoque = EXCLUDED.estoque,
        ativo = EXCLUDED.ativo,
        descricao = EXCLUDED.descricao,
        cuidados = EXCLUDED.cuidados,
        porte = EXCLUDED.porte,
        fragil = EXCLUDED.fragil,
        updated_at = now();

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_produto_vendedor ON vendedor.produtos;
CREATE TRIGGER trg_produto_vendedor
AFTER INSERT OR UPDATE ON vendedor.produtos
FOR EACH ROW
EXECUTE FUNCTION public.fn_sync_produto_vendedor_cliente();


-- ==============================================================================
-- SEÇÃO 5: VIEWS NO SCHEMA PUBLIC (GARANTE ACESSO DIRETO VIA SUPABASE API)
-- ==============================================================================

CREATE OR REPLACE VIEW public.cliente_usuarios AS SELECT * FROM cliente.usuarios;
CREATE OR REPLACE VIEW public.cliente_produtos AS SELECT * FROM cliente.produtos;
CREATE OR REPLACE VIEW public.cliente_favoritos AS SELECT * FROM cliente.favoritos;
CREATE OR REPLACE VIEW public.cliente_carrinho AS SELECT * FROM cliente.carrinho;
CREATE OR REPLACE VIEW public.cliente_pedidos AS SELECT * FROM cliente.pedidos;
CREATE OR REPLACE VIEW public.cliente_itens_pedido AS SELECT * FROM cliente.itens_pedido;

CREATE OR REPLACE VIEW public.vendedor_lojas AS SELECT * FROM vendedor.lojas;
CREATE OR REPLACE VIEW public.vendedor_produtos AS SELECT * FROM vendedor.produtos;
CREATE OR REPLACE VIEW public.vendedor_pedidos AS SELECT * FROM vendedor.pedidos;
CREATE OR REPLACE VIEW public.vendedor_itens_pedido AS SELECT * FROM vendedor.itens_pedido;
CREATE OR REPLACE VIEW public.vendedor_vendas_diarias AS SELECT * FROM vendedor.vendas_diarias;

CREATE OR REPLACE VIEW public.entregador_perfil AS SELECT * FROM entregador.perfil;
CREATE OR REPLACE VIEW public.entregador_corridas AS SELECT * FROM entregador.corridas;
CREATE OR REPLACE VIEW public.entregador_historico AS SELECT * FROM entregador.historico_corridas;
CREATE OR REPLACE VIEW public.entregador_extrato AS SELECT * FROM entregador.extrato_carteira;


-- ==============================================================================
-- SEÇÃO 6: PERMISSÕES DE ACESSO (SUPABASE ANON / AUTHENTICATED / SERVICE_ROLE)
-- ==============================================================================

GRANT USAGE ON SCHEMA cliente, vendedor, entregador, public TO anon, authenticated, service_role;

GRANT ALL ON ALL TABLES IN SCHEMA cliente TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA vendedor TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;

GRANT ALL ON ALL SEQUENCES IN SCHEMA cliente TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA vendedor TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;

GRANT ALL ON ALL ROUTINES IN SCHEMA cliente TO anon, authenticated, service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA vendedor TO anon, authenticated, service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public TO anon, authenticated, service_role;


-- ==============================================================================
-- SEÇÃO 7: CARGA DE DADOS INICIAIS (SEED DATA REAL DO PROJETO RAIZ)
-- ==============================================================================

-- Cliente padrão
INSERT INTO cliente.usuarios (id, nome, email, telefone, endereco, bairro, cidade, estado, cep)
VALUES ('a0000000-0000-0000-0000-000000000001', 'Ana Beatriz', 'ana.beatriz@email.com', '(65) 99654-3210', 'Rua das Flores, 123', 'Jardim Primavera', 'Cáceres', 'MT', '78200-000')
ON CONFLICT (id) DO NOTHING;

-- Loja padrão
INSERT INTO vendedor.lojas (id, nome, tagline, descricao, horario_funcionamento, endereco, cnpj, faturamento_mensal, faturamento_crescimento_pct, visualizacoes_vitrine)
VALUES (1, 'Flora Verde', 'Plantas que transformam espaços', 'Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.', 'Seg–Sáb, 08:00–18:00', 'Av. São João, 310 • Cáceres - MT', '12.345.678/0001-90', 1250.00, 12.0, 342)
ON CONFLICT (id) DO NOTHING;

-- Perfil de Entregador padrão
INSERT INTO entregador.perfil (id, nome, telefone, veiculo, online, saldo_carteira, chave_pix, total_corridas_hoje, ganhos_hoje)
VALUES (1, 'Lucas Motoboy', '(65) 99876-5432', 'Honda CG 160 Fan - Placa QRA-4210', TRUE, 245.30, 'lucas.motoboy@email.com', 0, 0.00)
ON CONFLICT (id) DO NOTHING;

-- Produtos Vendedor (o trigger replica automaticamente para cliente.produtos)
INSERT INTO vendedor.produtos (id, loja_id, nome, categoria, preco, emoji, tag, rating, reviews, estoque, ativo, descricao, cuidados, porte, fragil)
VALUES
(1, 1, 'Costela de Adão', 'plantas', 79.90, '🌿', 'Interior', 4.8, 120, 14, TRUE, 'Planta de interior de folhagem marcante, ideal para ambientes com luz indireta. Acrescenta um toque tropical e elegante ao espaço.', 'Manter em luz indireta, regar quando a camada superficial do substrato estiver seca e evitar encharcamento.', 'Médio porte', TRUE),
(2, 1, 'Zamioculca', 'plantas', 49.90, '🌱', 'Fácil cuidado', 4.9, 86, 18, TRUE, 'Espécie resistente e indicada para quem busca uma planta de baixa manutenção, com folhas brilhantes e crescimento compacto.', 'Tolera meia-sombra. Regar moderadamente, deixando o substrato secar entre as regas.', 'Pequeno porte', TRUE),
(3, 1, 'Lírio da Paz', 'plantas', 49.90, '🌾', 'Interior', 4.7, 73, 9, TRUE, 'Planta ornamental de interior com folhagem verde intensa e flores claras, adequada para ambientes protegidos do sol direto.', 'Prefere luz filtrada e substrato levemente úmido. Evitar exposição prolongada ao sol forte.', 'Médio porte', TRUE),
(4, 1, 'Jiboia', 'plantas', 39.90, '🍃', 'Pendente', 4.9, 142, 22, TRUE, 'Planta pendente versátil, indicada para prateleiras e vasos suspensos. Possui crescimento rápido em condições adequadas.', 'Luz indireta ou meia-sombra. Regas moderadas, sem manter o solo constantemente encharcado.', 'Pequeno porte', TRUE),
(5, 1, 'Vaso de Cerâmica Terracota', 'vasos', 34.90, '🏺', 'Cerâmica', 4.8, 54, 31, TRUE, 'Vaso decorativo de cerâmica artesanal para plantas de pequeno e médio porte, com acabamento neutro e uso em ambientes internos.', 'Manusear com cuidado para evitar impactos. Conferir drenagem conforme a necessidade da espécie cultivada.', 'Médio porte', TRUE),
(6, 1, 'Substrato Orgânico Premium', 'insumos', 19.90, '🧺', 'Orgânico', 4.6, 61, 40, TRUE, 'Mistura pronta para uso em vasos e jardineiras, desenvolvida para oferecer estrutura e matéria orgânica ao cultivo.', 'Armazenar em local seco e protegido. Utilizar conforme a necessidade da espécie e do recipiente.', 'Pacote 2 kg', FALSE),
(7, 1, 'Kit de Jardinagem Manual', 'ferramentas', 59.90, '🧰', '3 peças', 4.8, 47, 15, TRUE, 'Conjunto básico para manutenção de vasos e pequenos jardins, composto por ferramentas manuais para plantio e cuidado.', 'Limpar e secar as ferramentas após o uso. Guardar em local protegido da umidade.', 'Kit compacto', FALSE),
(8, 1, 'Cachepô Artesanal', 'vasos', 44.90, '🪴', 'Decorativo', 4.7, 39, 11, TRUE, 'Cachepô decorativo para composição de ambientes internos, pensado para acomodar vasos menores e valorizar a apresentação da planta.', 'Evitar contato prolongado com água. Utilize um vaso interno para facilitar a drenagem.', 'Médio porte', TRUE)
ON CONFLICT (id) DO NOTHING;

-- Ajusta a sequência de IDs de produtos
SELECT setval(pg_get_serial_sequence('vendedor.produtos', 'id'), COALESCE(MAX(id), 1)) FROM vendedor.produtos;
SELECT setval(pg_get_serial_sequence('cliente.produtos', 'id'), COALESCE(MAX(id), 1)) FROM cliente.produtos;

-- Estatísticas de Vendas Diárias da Loja
INSERT INTO vendedor.vendas_diarias (id, loja_id, dia_semana, valor) VALUES
(1, 1, 'Seg', 240.00),
(2, 1, 'Ter', 180.00),
(3, 1, 'Qua', 320.00),
(4, 1, 'Qui', 290.00),
(5, 1, 'Sex', 450.00),
(6, 1, 'Sáb', 520.00),
(7, 1, 'Dom', 150.00)
ON CONFLICT (id) DO NOTHING;
SELECT setval(pg_get_serial_sequence('vendedor.vendas_diarias', 'id'), COALESCE(MAX(id), 1)) FROM vendedor.vendas_diarias;

-- Corridas Iniciais no Entregador (Ativas e Históricas)
INSERT INTO entregador.corridas (id, distancia, valor, coleta_loja, coleta_endereco, entrega_destino, entrega_endereco, item_descricao, produto_id, fragil, porte, nota_instrucao, status, etapa_atual)
VALUES
(5842, '2,1 km', 12.50, 'Floricultura Verde Vida', 'Rua das Flores, 123 • Cáceres - MT', 'Jardim Primavera', 'Rua Ipê, 456 • Cáceres - MT', 'Costela de Adão', 1, TRUE, 'Médio porte', 'Manter a planta em pé e evitar exposição direta ao sol.', 'Disponível', 0),
(5841, '4,8 km', 18.90, 'Viveiro Raízes', 'Av. Getúlio Vargas, 321 • Cáceres - MT', 'Centro', 'Rua Cuiabá, 789 • Cáceres - MT', 'Zamioculca', 2, TRUE, 'Pequeno porte', 'Transportar o vaso em posição estável e sem pressionar a folhagem.', 'Disponível', 0),
(5839, '3,6 km', 15.00, 'Casa Botânica', 'Rua Tiradentes, 119 • Cáceres - MT', 'Jardim Guanabara', 'Rua 13 de Junho, 402 • Cáceres - MT', 'Substrato Orgânico', 6, FALSE, 'Pacote 2 kg', 'Conferir se a embalagem está lacrada antes da coleta.', 'Disponível', 0),
(5837, '1,9 km', 9.50, 'Flora Verde', 'Av. São João, 310 • Cáceres - MT', 'Centro', 'Rua 15 de Novembro, 200 • Cáceres - MT', 'Cachepô Artesanal', 8, TRUE, 'Médio porte', 'Cancelada pelo cliente antes da coleta.', 'Cancelada', 0),
(5835, '5,2 km', 22.00, 'Viveiro Raízes', 'Av. Getúlio Vargas, 321 • Cáceres - MT', 'Jardim Universitário', 'Av. Europa, 45 • Cáceres - MT', 'Kit de Jardinagem Manual', 7, FALSE, 'Kit compacto', 'Entrega finalizada com sucesso.', 'Concluída', 3)
ON CONFLICT (id) DO NOTHING;

-- Histórico de Corridas Entregador
INSERT INTO entregador.historico_corridas (id, corrida_id, entregador_id, valor, status, data_formatada) VALUES
(1, 5837, 1, 9.50, 'Cancelada', 'Ontem, 10:10'),
(2, 5835, 1, 22.00, 'Concluída', '12/09/2026')
ON CONFLICT (id) DO NOTHING;
SELECT setval(pg_get_serial_sequence('entregador.historico_corridas', 'id'), COALESCE(MAX(id), 1)) FROM entregador.historico_corridas;

-- Pedidos Iniciais (Exemplo de sincronização)
INSERT INTO cliente.pedidos (id, cliente_id, cliente_nome, data_formatada, status, timeline_step, subtotal, frete, total, forma_pagamento, endereco_entrega)
VALUES
(12345, 'a0000000-0000-0000-0000-000000000001', 'Fernanda Almeida', '10/09/2026 • 14:30', 'Confirmado', 0, 114.80, 15.00, 129.80, 'Cartão de Crédito', 'Rua das Flores, 123 • Cáceres - MT'),
(12344, 'a0000000-0000-0000-0000-000000000001', 'Carlos M. Silva', '10/09/2026 • 11:20', 'Em preparação', 1, 49.90, 15.00, 64.90, 'Pix', 'Av. São João, 310 • Cáceres - MT'),
(12343, 'a0000000-0000-0000-0000-000000000001', 'Juliana Pereira', '09/09/2026 • 16:45', 'Entregue', 3, 159.80, 15.00, 174.80, 'Cartão de Crédito', 'Rua dos Ipês, 88 • Cáceres - MT')
ON CONFLICT (id) DO NOTHING;

INSERT INTO cliente.itens_pedido (id, pedido_id, produto_id, produto_nome, quantidade, preco_unitario, emoji) VALUES
(1, 12345, 1, 'Costela de Adão', 1, 79.90, '🌿'),
(2, 12345, 5, 'Vaso de Cerâmica Terracota', 1, 34.90, '🏺'),
(3, 12344, 2, 'Zamioculca', 1, 49.90, '🌱'),
(4, 12343, 1, 'Costela de Adão', 2, 79.90, '🌿')
ON CONFLICT (id) DO NOTHING;
SELECT setval(pg_get_serial_sequence('cliente.itens_pedido', 'id'), COALESCE(MAX(id), 1)) FROM cliente.itens_pedido;


-- ==============================================================================
-- SEÇÃO 8: AUTENTICAÇÃO, PERFIS DE USUÁRIOS (GOOGLE OAUTH) E PERMISSÕES (RLS)
-- ==============================================================================

-- 1. Tabela de Perfis Públicos vinculada ao auth.users do Supabase
CREATE TABLE IF NOT EXISTS public.perfis_usuarios (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    nome VARCHAR(255) NOT NULL DEFAULT '',
    avatar_url TEXT,
    role VARCHAR(50) NOT NULL DEFAULT 'cliente' CHECK (role IN ('cliente', 'vendedor', 'entregador', 'admin')),
    telefone VARCHAR(50),
    documento VARCHAR(50),
    cidade VARCHAR(100) DEFAULT 'Cáceres',
    estado VARCHAR(2) DEFAULT 'MT',
    endereco TEXT,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    dados_extras JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Funções de Identidade e Roles
CREATE OR REPLACE FUNCTION public.get_current_role()
RETURNS VARCHAR(50) AS $$
    SELECT role FROM public.perfis_usuarios WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.is_cliente()
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM public.perfis_usuarios WHERE id = auth.uid() AND role = 'cliente');
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.is_vendedor()
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM public.perfis_usuarios WHERE id = auth.uid() AND role = 'vendedor');
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.is_entregador()
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM public.perfis_usuarios WHERE id = auth.uid() AND role = 'entregador');
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Trigger Automático do Google OAuth / Cadastro de Usuários
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER AS $$
DECLARE
    v_role VARCHAR(50);
    v_nome VARCHAR(255);
    v_avatar TEXT;
    v_telefone VARCHAR(50);
BEGIN
    v_role := COALESCE(NEW.raw_user_meta_data->>'role', 'cliente');
    v_nome := COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1));
    v_avatar := COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture', '');
    v_telefone := COALESCE(NEW.raw_user_meta_data->>'telefone', NEW.phone, '');

    INSERT INTO public.perfis_usuarios (id, email, nome, avatar_url, role, telefone)
    VALUES (NEW.id, NEW.email, v_nome, v_avatar, v_role, v_telefone)
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        nome = CASE WHEN EXCLUDED.nome <> '' THEN EXCLUDED.nome ELSE public.perfis_usuarios.nome END,
        avatar_url = CASE WHEN EXCLUDED.avatar_url <> '' THEN EXCLUDED.avatar_url ELSE public.perfis_usuarios.avatar_url END,
        role = CASE WHEN public.perfis_usuarios.role IS NOT NULL THEN public.perfis_usuarios.role ELSE EXCLUDED.role END,
        updated_at = now();

    IF v_role = 'cliente' THEN
        INSERT INTO cliente.usuarios (id, nome, email, telefone)
        VALUES (NEW.id, v_nome, NEW.email, v_telefone)
        ON CONFLICT (id) DO UPDATE SET
            nome = EXCLUDED.nome,
            email = EXCLUDED.email,
            updated_at = now();
    ELSIF v_role = 'vendedor' THEN
        UPDATE vendedor.lojas SET updated_at = now() WHERE id = 1;
    ELSIF v_role = 'entregador' THEN
        UPDATE entregador.perfil 
        SET nome = v_nome,
            telefone = CASE WHEN v_telefone <> '' THEN v_telefone ELSE entregador.perfil.telefone END,
            updated_at = now()
        WHERE id = 1;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_on_auth_user_created ON auth.users;
CREATE TRIGGER trg_on_auth_user_created
AFTER INSERT OR UPDATE ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

CREATE OR REPLACE VIEW public.vw_perfis_usuarios AS 
SELECT id, email, nome, avatar_url, role, telefone, documento, cidade, estado, endereco, ativo, created_at
FROM public.perfis_usuarios;

-- Permissões gerais
GRANT ALL ON TABLE public.perfis_usuarios TO anon, authenticated, service_role;
GRANT ALL ON VIEW public.vw_perfis_usuarios TO anon, authenticated, service_role;

-- Carga das Contas Iniciais para Teste (UC, UP, UE e UA)
INSERT INTO public.perfis_usuarios (id, email, nome, avatar_url, role, telefone, documento, cidade, estado)
VALUES
('a0000000-0000-0000-0000-000000000001', 'ana.beatriz@email.com', 'Ana Beatriz', 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=120&h=120&q=80', 'cliente', '(65) 99654-3210', '123.456.789-00', 'Cáceres', 'MT'),
('b0000000-0000-0000-0000-000000000002', 'contato@floraverde.com', 'Flora Verde (Lojista)', 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=120&h=120&q=80', 'vendedor', '(65) 99888-1122', '12.345.678/0001-90', 'Cáceres', 'MT'),
('c0000000-0000-0000-0000-000000000003', 'lucas.motoboy@email.com', 'Lucas Motoboy', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=120&h=120&q=80', 'entregador', '(65) 99876-5432', '987.654.321-11', 'Cáceres', 'MT'),
('d0000000-0000-0000-0000-000000000004', 'admin@raizmarketplace.com', 'Helena Martins (Admin UA)', 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&h=120&q=80', 'admin', '(65) 99900-0001', '00.000.000/0001-01', 'Cáceres', 'MT')
ON CONFLICT (id) DO UPDATE SET
    nome = EXCLUDED.nome,
    avatar_url = EXCLUDED.avatar_url,
    role = EXCLUDED.role;

-- Tabelas Administrativas de Governança e Auditoria RBAC (UA)
CREATE TABLE IF NOT EXISTS public.disputas (
    id SERIAL PRIMARY KEY,
    pedido_id BIGINT,
    titulo VARCHAR(200) NOT NULL,
    descricao TEXT NOT NULL,
    solicitante_nome VARCHAR(150) NOT NULL,
    solicitante_perfil VARCHAR(30) DEFAULT 'cliente',
    status VARCHAR(50) DEFAULT 'Aberta',
    prioridade VARCHAR(30) DEFAULT 'Alta',
    resolucao_admin TEXT DEFAULT '',
    data_formatada VARCHAR(60) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.logs_seguranca (
    id SERIAL PRIMARY KEY,
    evento VARCHAR(100) NOT NULL,
    usuario_email VARCHAR(150) DEFAULT 'anonimo',
    perfil_atual VARCHAR(50) DEFAULT 'visitante',
    recurso_alvo VARCHAR(200) NOT NULL,
    status_http INT NOT NULL DEFAULT 200,
    detalhes TEXT DEFAULT '',
    data_formatada VARCHAR(60) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

GRANT ALL ON TABLE public.disputas, public.logs_seguranca TO anon, authenticated, service_role;

