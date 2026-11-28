-- ==============================================================================
-- RAIZ — SCHEMA DO APP DO CLIENTE (cliente)
-- ==============================================================================

CREATE SCHEMA IF NOT EXISTS cliente;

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

CREATE TABLE IF NOT EXISTS cliente.favoritos (
    id SERIAL PRIMARY KEY,
    cliente_id UUID REFERENCES cliente.usuarios(id) ON DELETE CASCADE,
    produto_id INT REFERENCES cliente.produtos(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(cliente_id, produto_id)
);

CREATE TABLE IF NOT EXISTS cliente.carrinho (
    id SERIAL PRIMARY KEY,
    cliente_id UUID REFERENCES cliente.usuarios(id) ON DELETE CASCADE,
    produto_id INT REFERENCES cliente.produtos(id) ON DELETE CASCADE,
    quantidade INT NOT NULL DEFAULT 1 CHECK (quantidade > 0),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(cliente_id, produto_id)
);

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
