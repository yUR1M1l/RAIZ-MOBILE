# 🐘 Guia de Configuração do Banco de Dados PostgreSQL Online (Supabase)

Este projeto utiliza uma arquitetura com **3 Schemas dedicados** em uma instância de PostgreSQL na nuvem (Supabase):
1. **`cliente`**: Catálogo, carrinho, favoritos, dados do comprador e pedidos.
2. **`vendedor`**: Loja Flora Verde, gestão de produtos/estoque, pedidos recebidos e vendas.
3. **`entregador`**: Corridas ativas/disponíveis, rotas com checklists botânicos e carteira digital.

Triggers nativos em PL/pgSQL sincronizam automaticamente os pedidos e status entre os 3 aplicativos em tempo real.

---

## ⚡ Passo 1: Criar sua conta e projeto gratuito no Supabase

1. Acesse **[supabase.com](https://supabase.com)** e crie uma conta gratuita (ou faça login com GitHub/Google).
2. Clique no botão **"New Project"**.
3. Defina:
   - **Name**: `raiz-marketplace` (ou o nome que preferir)
   - **Database Password**: Escolha uma senha segura e anote.
   - **Region**: Selecione `São Paulo (South America)` para menor latência.
4. Clique em **"Create new project"** e aguarde cerca de 1 a 2 minutos para o provisionamento do PostgreSQL.

---

## 🚀 Passo 2: Executar o Script Mestre de Banco de Dados

1. No menu lateral esquerdo do painel do Supabase, clique em **SQL Editor** (ícone `>_`).
2. Clique em **"New Query"**.
3. Abra o arquivo [00_SETUP_COMPLETO_ECOSSISTEMA.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/00_SETUP_COMPLETO_ECOSSISTEMA.sql) do projeto, copie todo o seu conteúdo e cole no editor do Supabase.
4. Clique no botão verde **"Run"** (ou aperte `Ctrl + Enter`).
5. Você verá a mensagem de sucesso: `Success. No rows returned`.
   - Isso terá criado:
     - Os 3 schemas: `cliente`, `vendedor`, `entregador`;
     - Todas as tabelas e relacionamentos;
     - As views no schema `public` para acesso direto via API;
     - As permissões para chave pública `anon`;
     - Todos os triggers de sincronização em tempo real;
     - A carga de dados iniciais com as plantas, corridas e pedidos de teste!

---

## 🔑 Passo 3: Obter a URL e a Chave Anon do Projeto

1. No menu lateral esquerdo do Supabase, clique em **Project Settings** (ícone de engrenagem) e depois em **API**.
2. Copie:
   - **Project URL** (ex: `https://xyzcompany.supabase.co`)
   - **Project API Keys** -> chave chamada **`anon`** / **`public`** (ex: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`)

---

## ⚙️ Passo 4: Onde inserir as credenciais no Ecossistema RAIZ

### 1. No Portal Web (Automático para os 3 Web Apps)
- Abra o arquivo [index.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/index.html) no navegador.
- No topo da página, clique no botão **"⚙️ Conectar PostgreSQL Supabase"**.
- Cole sua **URL do Supabase** e sua **Anon Key** e clique em **Salvar**.
- Os três Web Apps (`cliente`, `vendedor`, `entregador`) serão conectados imediatamente!

### 2. No arquivo `.env` dos Web Apps
Você também pode editar diretamente o arquivo [supabase-config.js](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/config/supabase-config.js):
```javascript
window.RAIZ_SUPABASE_CONFIG = {
  url: 'https://SEU_PROJETO.supabase.co',
  anonKey: 'SUA_CHAVE_ANON_AQUI'
};
```

### 3. Nos Aplicativos Flutter (Dart)
Edite os arquivos de serviço correspondentes em:
- [app_cliente/lib/services/supabase_service.dart](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/app_cliente/lib/services/supabase_service.dart)
- [app_vendedor/lib/services/supabase_service.dart](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/app_vendedor/lib/services/supabase_service.dart)
- [app_entregador/lib/services/supabase_service.dart](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/app_entregador/lib/services/supabase_service.dart)

---

## 🔄 Como Funciona a Sincronização Automática

| Ação | Disparador | O que acontece no PostgreSQL |
| :--- | :--- | :--- |
| **Cliente faz um Pedido** | `cliente.pedidos` | Trigger cria o pedido em `vendedor.pedidos` e cria a corrida em `entregador.corridas`. |
| **Vendedor avança para 'Em preparo'** | `vendedor.pedidos` | Trigger atualiza a timeline do Cliente para "Em preparação". |
| **Vendedor avança para 'Enviado'** | `vendedor.pedidos` | Trigger atualiza o Cliente para "Em transporte" e notifica o Entregador. |
| **Entregador conclui a Entrega** | `entregador.corridas` | Trigger conclui o pedido no Cliente e Vendedor, credita o frete na carteira do Entregador e gera o extrato Pix. |
| **Vendedor cadastra produto** | `vendedor.produtos` | Trigger replica automaticamente para a vitrine do Cliente `cliente.produtos`. |
