-- ==============================================================================
-- RAIZ — SCHEMA DO APP DO ENTREGADOR (entregador)
-- ==============================================================================

CREATE SCHEMA IF NOT EXISTS entregador;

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

CREATE TABLE IF NOT EXISTS entregador.corridas (
    id BIGINT PRIMARY KEY,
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

CREATE TABLE IF NOT EXISTS entregador.historico_corridas (
    id BIGSERIAL PRIMARY KEY,
    corrida_id BIGINT,
    entregador_id INT REFERENCES entregador.perfil(id) ON DELETE CASCADE,
    valor NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'Concluída',
    data_formatada VARCHAR(50) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE IF EXISTS entregador.historico_corridas 
DROP CONSTRAINT IF EXISTS historico_corridas_corrida_id_fkey;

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
