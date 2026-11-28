-- ==============================================================================
-- RAIZ — SCHEMA DO APP DO VENDEDOR (vendedor)
-- ==============================================================================

CREATE SCHEMA IF NOT EXISTS vendedor;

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

CREATE TABLE IF NOT EXISTS vendedor.pedidos (
    id BIGINT PRIMARY KEY,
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

CREATE TABLE IF NOT EXISTS vendedor.vendas_diarias (
    id SERIAL PRIMARY KEY,
    loja_id INT REFERENCES vendedor.lojas(id) ON DELETE CASCADE,
    dia_semana VARCHAR(20) NOT NULL,
    valor NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    data_referencia DATE DEFAULT CURRENT_DATE
);
