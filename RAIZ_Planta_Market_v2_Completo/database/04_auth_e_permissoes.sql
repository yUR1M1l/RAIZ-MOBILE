-- ==============================================================================
-- RAIZ — MARKETPLACE DE PLANTAS E JARDINAGEM (v2)
-- SCRIPT DE AUTENTICAÇÃO, PERFIS DE USUÁRIOS E PERMISSÕES (RLS)
-- Suporte completo a Google OAuth, E-mail/Senha e RBAC (Cliente, Vendedor, Entregador)
-- ==============================================================================

-- 1. TABELA DE PERFIS PÚBLICOS DE USUÁRIOS (Integrada com auth.users do Supabase)
CREATE TABLE IF NOT EXISTS public.perfis_usuarios (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    nome VARCHAR(255) NOT NULL DEFAULT '',
    avatar_url TEXT,
    role VARCHAR(50) NOT NULL DEFAULT 'cliente' CHECK (role IN ('cliente', 'vendedor', 'entregador', 'admin')),
    telefone VARCHAR(50),
    documento VARCHAR(50), -- CPF ou CNPJ
    cidade VARCHAR(100) DEFAULT 'Cáceres',
    estado VARCHAR(2) DEFAULT 'MT',
    endereco TEXT,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    dados_extras JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Índices de busca rápida
CREATE INDEX IF NOT EXISTS idx_perfis_usuarios_email ON public.perfis_usuarios(email);
CREATE INDEX IF NOT EXISTS idx_perfis_usuarios_role ON public.perfis_usuarios(role);

-- 2. FUNÇÕES DE SUPORTE A IDENTIDADE E ROLES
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

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM public.perfis_usuarios WHERE id = auth.uid() AND role = 'admin');
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- 3. TRIGGER AUTOMÁTICO AO CADASTRAR OU FAZER LOGIN COM O GOOGLE
-- Quando o Google ou e-mail registra em auth.users, sincroniza automaticamente no perfil
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER AS $$
DECLARE
    v_role VARCHAR(50);
    v_nome VARCHAR(255);
    v_avatar TEXT;
    v_telefone VARCHAR(50);
BEGIN
    -- Captura role enviada nos metadados da autenticação (ou padrão 'cliente')
    v_role := COALESCE(NEW.raw_user_meta_data->>'role', 'cliente');
    
    -- Captura nome do Google OAuth (full_name / name) ou parte do e-mail
    v_nome := COALESCE(
        NEW.raw_user_meta_data->>'full_name',
        NEW.raw_user_meta_data->>'name',
        split_part(NEW.email, '@', 1)
    );
    
    -- Captura foto de perfil do Google (avatar_url / picture)
    v_avatar := COALESCE(
        NEW.raw_user_meta_data->>'avatar_url',
        NEW.raw_user_meta_data->>'picture',
        ''
    );

    v_telefone := COALESCE(NEW.raw_user_meta_data->>'telefone', NEW.phone, '');

    -- Cria ou atualiza o perfil em public.perfis_usuarios
    INSERT INTO public.perfis_usuarios (id, email, nome, avatar_url, role, telefone)
    VALUES (NEW.id, NEW.email, v_nome, v_avatar, v_role, v_telefone)
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        nome = CASE WHEN EXCLUDED.nome <> '' THEN EXCLUDED.nome ELSE public.perfis_usuarios.nome END,
        avatar_url = CASE WHEN EXCLUDED.avatar_url <> '' THEN EXCLUDED.avatar_url ELSE public.perfis_usuarios.avatar_url END,
        role = CASE WHEN public.perfis_usuarios.role IS NOT NULL THEN public.perfis_usuarios.role ELSE EXCLUDED.role END,
        updated_at = now();

    -- Integração direta com os schemas específicos do ecossistema:
    IF v_role = 'cliente' THEN
        INSERT INTO cliente.usuarios (id, nome, email, telefone)
        VALUES (NEW.id, v_nome, NEW.email, v_telefone)
        ON CONFLICT (id) DO UPDATE SET
            nome = EXCLUDED.nome,
            email = EXCLUDED.email,
            updated_at = now();
    ELSIF v_role = 'vendedor' THEN
        -- Atualiza dono da loja Flora Verde ou registra nova
        UPDATE vendedor.lojas 
        SET updated_at = now()
        WHERE id = 1;
    ELSIF v_role = 'entregador' THEN
        -- Atualiza entregador padrão com os dados reais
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


-- 4. VIEW PÚBLICA PARA A API
CREATE OR REPLACE VIEW public.vw_perfis_usuarios AS 
SELECT id, email, nome, avatar_url, role, telefone, documento, cidade, estado, endereco, ativo, created_at
FROM public.perfis_usuarios;


-- 5. HABILITAÇÃO DO ROW LEVEL SECURITY (RLS) E POLÍTICAS DE PERMISSÕES

-- 5.1 Permissões em public.perfis_usuarios
ALTER TABLE public.perfis_usuarios ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Leitura de perfil por usuário ou anônimo" ON public.perfis_usuarios;
CREATE POLICY "Leitura de perfil por usuário ou anônimo"
ON public.perfis_usuarios FOR SELECT
USING (true);

DROP POLICY IF EXISTS "Usuário atualiza próprio perfil" ON public.perfis_usuarios;
CREATE POLICY "Usuário atualiza próprio perfil"
ON public.perfis_usuarios FOR UPDATE
USING (auth.uid() = id);

DROP POLICY IF EXISTS "Inserção de perfil autenticado ou trigger" ON public.perfis_usuarios;
CREATE POLICY "Inserção de perfil autenticado ou trigger"
ON public.perfis_usuarios FOR INSERT
WITH CHECK (true);


-- 5.2 Políticas do Schema CLIENTE
ALTER TABLE cliente.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE cliente.produtos ENABLE ROW LEVEL SECURITY;
ALTER TABLE cliente.carrinho ENABLE ROW LEVEL SECURITY;
ALTER TABLE cliente.favoritos ENABLE ROW LEVEL SECURITY;
ALTER TABLE cliente.pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE cliente.itens_pedido ENABLE ROW LEVEL SECURITY;

-- Catálogo de produtos é público para todos
DROP POLICY IF EXISTS "Produtos visíveis a todos" ON cliente.produtos;
CREATE POLICY "Produtos visíveis a todos" ON cliente.produtos FOR SELECT USING (true);

-- Usuários gerenciam seu próprio perfil
DROP POLICY IF EXISTS "Clientes acessam próprio perfil" ON cliente.usuarios;
CREATE POLICY "Clientes acessam próprio perfil" ON cliente.usuarios FOR ALL 
USING (auth.uid() = id OR auth.role() = 'anon');

-- Carrinho: Apenas o dono ou anônimo no modo demo
DROP POLICY IF EXISTS "Gestão de carrinho próprio" ON cliente.carrinho;
CREATE POLICY "Gestão de carrinho próprio" ON cliente.carrinho FOR ALL 
USING (cliente_id = auth.uid() OR auth.role() = 'anon');

-- Favoritos: Apenas o dono
DROP POLICY IF EXISTS "Gestão de favoritos próprios" ON cliente.favoritos;
CREATE POLICY "Gestão de favoritos próprios" ON cliente.favoritos FOR ALL 
USING (cliente_id = auth.uid() OR auth.role() = 'anon');

-- Pedidos: Clientes veem os seus pedidos; Vendedores e Entregadores têm acesso aos pedidos ativos
DROP POLICY IF EXISTS "Visualização de pedidos" ON cliente.pedidos;
CREATE POLICY "Visualização de pedidos" ON cliente.pedidos FOR SELECT 
USING (
    cliente_id = auth.uid() 
    OR public.is_vendedor() 
    OR public.is_entregador() 
    OR auth.role() = 'anon'
);

DROP POLICY IF EXISTS "Criação de novos pedidos" ON cliente.pedidos;
CREATE POLICY "Criação de novos pedidos" ON cliente.pedidos FOR INSERT 
WITH CHECK (true);

DROP POLICY IF EXISTS "Atualização de status de pedidos" ON cliente.pedidos;
CREATE POLICY "Atualização de status de pedidos" ON cliente.pedidos FOR UPDATE 
USING (
    cliente_id = auth.uid() 
    OR public.is_vendedor() 
    OR public.is_entregador() 
    OR auth.role() = 'anon'
);

DROP POLICY IF EXISTS "Itens de pedidos visíveis" ON cliente.itens_pedido;
CREATE POLICY "Itens de pedidos visíveis" ON cliente.itens_pedido FOR ALL USING (true);


-- 5.3 Políticas do Schema VENDEDOR
ALTER TABLE vendedor.lojas ENABLE ROW LEVEL SECURITY;
ALTER TABLE vendedor.produtos ENABLE ROW LEVEL SECURITY;
ALTER TABLE vendedor.pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE vendedor.itens_pedido ENABLE ROW LEVEL SECURITY;
ALTER TABLE vendedor.vendas_diarias ENABLE ROW LEVEL SECURITY;

-- Vitrine da loja e produtos visíveis para todos
DROP POLICY IF EXISTS "Lojas visíveis a todos" ON vendedor.lojas;
CREATE POLICY "Lojas visíveis a todos" ON vendedor.lojas FOR SELECT USING (true);

DROP POLICY IF EXISTS "Produtos da loja visíveis a todos" ON vendedor.produtos;
CREATE POLICY "Produtos da loja visíveis a todos" ON vendedor.produtos FOR SELECT USING (true);

-- Gestão de produtos restrita a vendedores (ou anon em demo)
DROP POLICY IF EXISTS "Vendedores gerenciam produtos" ON vendedor.produtos;
CREATE POLICY "Vendedores gerenciam produtos" ON vendedor.produtos FOR ALL 
USING (public.is_vendedor() OR auth.role() = 'anon');

-- Pedidos do vendedor
DROP POLICY IF EXISTS "Vendedores gerenciam pedidos" ON vendedor.pedidos;
CREATE POLICY "Vendedores gerenciam pedidos" ON vendedor.pedidos FOR ALL 
USING (public.is_vendedor() OR auth.role() = 'anon');

DROP POLICY IF EXISTS "Vendedores visualizam itens" ON vendedor.itens_pedido;
CREATE POLICY "Vendedores visualizam itens" ON vendedor.itens_pedido FOR ALL USING (true);

DROP POLICY IF EXISTS "Vendas diárias da loja" ON vendedor.vendas_diarias;
CREATE POLICY "Vendas diárias da loja" ON vendedor.vendas_diarias FOR ALL USING (true);


-- 5.4 Políticas do Schema ENTREGADOR
ALTER TABLE entregador.perfil ENABLE ROW LEVEL SECURITY;
ALTER TABLE entregador.corridas ENABLE ROW LEVEL SECURITY;
ALTER TABLE entregador.historico_corridas ENABLE ROW LEVEL SECURITY;
ALTER TABLE entregador.extrato_carteira ENABLE ROW LEVEL SECURITY;

-- Perfil e carteira do entregador
DROP POLICY IF EXISTS "Entregadores gerenciam perfil" ON entregador.perfil;
CREATE POLICY "Entregadores gerenciam perfil" ON entregador.perfil FOR ALL 
USING (public.is_entregador() OR auth.role() = 'anon');

-- Corridas ativas: Visíveis para entregadores
DROP POLICY IF EXISTS "Corridas visíveis a entregadores" ON entregador.corridas;
CREATE POLICY "Corridas visíveis a entregadores" ON entregador.corridas FOR ALL 
USING (public.is_entregador() OR auth.role() = 'anon');

DROP POLICY IF EXISTS "Histórico do entregador" ON entregador.historico_corridas;
CREATE POLICY "Histórico do entregador" ON entregador.historico_corridas FOR ALL 
USING (public.is_entregador() OR auth.role() = 'anon');

DROP POLICY IF EXISTS "Extrato da carteira do entregador" ON entregador.extrato_carteira;
CREATE POLICY "Extrato da carteira do entregador" ON entregador.extrato_carteira FOR ALL 
USING (public.is_entregador() OR auth.role() = 'anon');


-- 6. CONCESSÃO DE PERMISSÕES DE ACESSO GERAL (SUPABASE API ANON E AUTHENTICATED)
GRANT USAGE ON SCHEMA public, cliente, vendedor, entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA cliente TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA vendedor TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public, cliente, vendedor, entregador TO anon, authenticated, service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public, cliente, vendedor, entregador TO anon, authenticated, service_role;

-- 7. CARGA DE CONTAS DEMO EM public.perfis_usuarios (UC, UP, UE e UA)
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
