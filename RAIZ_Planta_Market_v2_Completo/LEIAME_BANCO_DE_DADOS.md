# 🐘 LEIAME — Como Usar o Banco de Dados PostgreSQL (Supabase)
### Ecossistema RAIZ Marketplace de Plantas & Jardinagem (v2)

Este guia prático e detalhado explica como configurar, conectar, testar e utilizar o banco de dados **PostgreSQL Online na nuvem (via Supabase)** integrado aos 3 aplicativos do ecossistema RAIZ: **Cliente**, **Vendedor** e **Entregador**.

---

## 📑 Sumário
1. [Visão Geral da Arquitetura](#-visão-geral-da-arquitetura)
2. [Passo a Passo Rápido de Configuração (5 Minutos)](#-passo-a-passo-rápido-de-configuração-5-minutos)
3. [Como Conectar os Aplicativos](#-como-conectar-os-aplicativos)
   - [Método 1: Pela Interface Web (Recomendado)](#método-1-pela-interface-web-recomendado)
   - [Método 2: Via Arquivo de Configuração JavaScript](#método-2-via-arquivo-de-configuração-javascript)
   - [Método 3: Nos Aplicativos Flutter (Dart)](#método-3-nos-aplicativos-flutter-dart)
   - [Método 4: Conexão Direta via DBeaver / pgAdmin / Backend](#método-4-conexão-direta-via-dbeaver--pgadmin--backend)
4. [Como Usar o Banco no Código (JavaScript e Dart)](#-como-usar-o-banco-no-código-javascript-e-dart)
5. [Dicionário de Dados e Schemas](#-dicionário-de-dados-e-schemas)
6. [Sincronização em Tempo Real (Triggers Automáticos)](#-sincronização-em-tempo-real-triggers-automáticos)
7. [Autenticação, Perfis e Login com Google (OAuth)](#-autenticação-perfis-e-login-com-google-oauth)
8. [Perguntas Frequentes e Resolução de Problemas](#-perguntas-frequentes-e-resolução-de-problemas)

---

## 🏗️ Visão Geral da Arquitetura

O banco de dados foi modelado seguindo as melhores práticas de isolamento de domínio, com **3 Schemas dedicados** em uma única instância do PostgreSQL:

```mermaid
flowchart TD
    subgraph Schemas PostgreSQL
        C[🪴 Schema: cliente]
        V[🏪 Schema: vendedor]
        E[🛵 Schema: entregador]
        P[🌐 Views: public]
    end

    subgraph Triggers PL/pgSQL
        T1[⚡ trg_novo_pedido_cliente]
        T2[⚡ trg_status_vendedor]
        T3[⚡ trg_etapa_entregador]
        T4[⚡ trg_produto_vendedor]
    end

    C -->|Novo Pedido| T1
    T1 -->|Gera Pedido| V
    T1 -->|Gera Corrida| E
    
    V -->|Avança Status| T2
    T2 -->|Atualiza Rastreio| C
    T2 -->|Notifica Corrida| E
    
    E -->|Conclui Entrega| T3
    T3 -->|Finaliza| C
    T3 -->|Finaliza & Credita Pix| V
    
    V -->|Novo Produto| T4
    T4 -->|Replica Vitrine| C

    C -.->|Exposto via| P
    V -.->|Exposto via| P
    E -.->|Exposto via| P
```

- **Isolamento de Domínio:** Cada perfil tem seu próprio schema de tabelas.
- **Views Públicas:** No schema `public` (`cliente_produtos`, `vendedor_pedidos`, `entregador_corridas`, etc.) para permitir consumo facilitado pela API REST do Supabase.
- **Sincronização Ativa:** Triggers nativos em PL/pgSQL sincronizam pedidos, rotas e estoque automaticamente sem necessidade de intermediários.
- **Fallback Inteligente:** Se o banco online não estiver configurado, as aplicações continuam funcionando normalmente com `localStorage`.

---

## ⚡ Passo a Passo Rápido de Configuração (5 Minutos)

### 1. Criar Projeto Gratuito no Supabase
1. Acesse [supabase.com](https://supabase.com) e crie uma conta gratuita (ou faça login com GitHub).
2. Clique no botão **"New Project"**.
3. Preencha os campos:
   - **Name**: `raiz-marketplace`
   - **Database Password**: Defina uma senha forte (anote-a para conexões externas).
   - **Region**: Selecione `São Paulo (South America)` para garantir a menor latência.
4. Clique em **"Create new project"** e aguarde cerca de 1 a 2 minutos até o status ficar verde (*Active*).

---

### 2. Executar o Script Mestre de Banco de Dados
1. No menu lateral esquerdo do painel do Supabase, clique em **SQL Editor** (ícone `>_`).
2. Clique em **"New Query"**.
3. Abra o arquivo local [`database/00_SETUP_COMPLETO_ECOSSISTEMA.sql`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/00_SETUP_COMPLETO_ECOSSISTEMA.sql), selecione todo o conteúdo (`Ctrl + A`) e copie (`Ctrl + C`).
4. Cole no editor SQL do Supabase e clique no botão verde **"Run"** (ou aperte `Ctrl + Enter`).
5. Você verá a mensagem: **`Success. No rows returned`**.

> [!TIP]
> O script mestre cria automaticamente:
> - Os 3 schemas: `cliente`, `vendedor` e `entregador`.
> - Todas as tabelas, relacionamentos, chaves primárias e estrangeiras.
> - As views públicas com prefixo para a API (`cliente_*`, `vendedor_*`, `entregador_*`).
> - As permissões públicas para a chave `anon`.
> - Todos os 5 triggers de sincronização em tempo real.
> - A carga de dados semente (*seed*) com plantas, floricultura Flora Verde, motoboy Lucas e pedidos para testes!

---

### 3. Obter as Chaves de Acesso da API
1. No menu lateral esquerdo do painel do Supabase, clique em **Project Settings** (ícone de engrenagem ⚙️) e em seguida clique em **API**.
2. Copie os seguintes valores:
   - **Project URL** (Exemplo: `https://abcdefghijklm.supabase.co`)
   - **Project API Keys** ➔ copie a chave chamada **`anon` / `public`** (chave longa iniciando com `eyJhbGciOi...`).

---

## 🔌 Como Conectar os Aplicativos

### Método 1: Pela Interface Web (Recomendado)
Você pode conectar todos os 3 aplicativos de uma única vez diretamente pelo navegador:

1. Abra o arquivo [`index.html`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/index.html) no navegador (ou qualquer um dos apps em `cliente/index.html`, `vendedor/index.html`, `entregador/index.html`).
2. No portal central, clique no botão **"⚙️ Configurar Credenciais"** (ou no badge flutuante inferior direito **"PostgreSQL: Configurar"** em qualquer app).
3. Cole a sua **SUPABASE URL** e sua **SUPABASE ANON KEY**.
4. Clique em **"Salvar e Conectar"**.
5. O badge mudará para **"PostgreSQL Online (Ativo)"** verde 🟢 e os 3 apps estarão sincronizados com a nuvem!

> [!NOTE]
> As credenciais ficam salvas de forma segura no `localStorage` do navegador para conveniência no desenvolvimento local. Se desejar remover, basta abrir a modal novamente e clicar em **"Desconectar"**.

---

### Método 2: Via Arquivo de Configuração JavaScript
Caso queira deixar as credenciais pré-configuradas no código para que qualquer navegador já abra conectado:

Edite o arquivo [`config/supabase-client.js`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/config/supabase-client.js) ou defina globalmente antes de carregar o script:

```javascript
window.RAIZ_SUPABASE_CONFIG = {
  url: 'https://SEU_PROJETO.supabase.co',
  anonKey: 'sua-chave-anon-publica-aqui'
};
```

---

### Método 3: Nos Aplicativos Flutter (Dart)
Para conectar as versões mobile em Flutter nativo:

1. Abra o arquivo de serviço do aplicativo desejado:
   - Cliente: [`apps_mobile/app_cliente/lib/services/supabase_service.dart`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/apps_mobile/app_cliente/lib/services/supabase_service.dart)
   - Vendedor: `apps_mobile/app_vendedor/lib/services/supabase_service.dart`
   - Entregador: `apps_mobile/app_entregador/lib/services/supabase_service.dart`
2. Preencha as constantes com as suas credenciais:
   ```dart
   class SupabaseConfig {
     static const String supabaseUrl = 'https://SEU_PROJETO.supabase.co';
     static const String supabaseAnonKey = 'sua-chave-anon-publica-aqui';
   }
   ```
3. Execute o aplicativo normalmente:
   ```bash
   flutter run
   ```

---

### Método 4: Conexão Direta via DBeaver / pgAdmin / Backend
Você também pode gerenciar o banco diretamente por qualquer cliente SQL profissional:

- **Host:** `db.SEU_PROJETO.supabase.co`
- **Porta:** `5432` (conexão direta) ou `6543` (connection pooler)
- **Database:** `postgres`
- **Usuário:** `postgres`
- **Senha:** *(A senha definida ao criar o projeto)*
- **SSL Mode:** `Require`

---

## 💻 Como Usar o Banco no Código (JavaScript e Dart)

### 1. Objeto Global `window.RaizDB` (JavaScript)

O cliente de integração [`config/supabase-client.js`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/config/supabase-client.js) exporta métodos utilitários prontos para uso em qualquer página:

#### Verificar se o banco está configurado:
```javascript
if (window.RaizDB.isConfigured()) {
  console.log("Conectado ao PostgreSQL Online!");
} else {
  console.log("Operando em modo LocalStorage.");
}
```

#### Operações do Cliente:
```javascript
// Buscar lista de produtos da vitrine
const produtos = await window.RaizDB.cliente.getProdutos();

// Criar um novo pedido com itens
const novoPedido = {
  id: 12346,
  customer: 'Ana Beatriz',
  date: 'Agora',
  subtotal: 129.80,
  shipping: 15.00,
  total: 144.80,
  paymentMethod: 'Pix',
  address: 'Rua das Flores, 123 • Cáceres - MT'
};

const itens = [
  { productId: 1, name: 'Costela de Adão', qty: 1, price: 79.90, emoji: '🌿' }
];

await window.RaizDB.cliente.criarPedido(novoPedido, itens);
```

#### Operações do Vendedor:
```javascript
// Buscar pedidos recebidos pela loja
const pedidos = await window.RaizDB.vendedor.getPedidos();

// Atualizar status do pedido (aciona os triggers automáticos!)
await window.RaizDB.vendedor.atualizarStatus(12346, 'Em preparo');
// Ou avançar para enviado:
await window.RaizDB.vendedor.atualizarStatus(12346, 'Enviado');
```

#### Operações do Entregador:
```javascript
// Buscar corridas disponíveis e em andamento
const corridas = await window.RaizDB.entregador.getCorridas();

// Atualizar etapa da corrida (0: Aceita, 1: Coletada, 2: Em rota, 3: Entregue)
await window.RaizDB.entregador.atualizarEtapa(12346, 2, 'Em andamento');

// Concluir a entrega (credita saldo Pix na carteira automaticamente!)
await window.RaizDB.entregador.atualizarEtapa(12346, 3, 'Concluída');
```

#### Acesso Direto com Supabase Client:
```javascript
const client = window.RaizDB.getClient();
if (client) {
  const { data, error } = await client
    .from('cliente_produtos')
    .select('*')
    .eq('categoria', 'plantas');
}
```

---

## 🗄️ Dicionário de Dados e Schemas

### 🪴 Schema `cliente`

| Tabela / View | Descrição | Principais Campos |
| :--- | :--- | :--- |
| `cliente.usuarios` (`cliente_usuarios`) | Cadastro de clientes | `id` (UUID), `nome`, `email`, `telefone`, `endereco`, `cidade`, `estado` |
| `cliente.produtos` (`cliente_produtos`) | Catálogo visível ao comprador | `id`, `nome`, `categoria`, `preco`, `estoque`, `ativo`, `emoji`, `cuidados`, `fragil` |
| `cliente.pedidos` (`cliente_pedidos`) | Pedidos realizados pelo cliente | `id`, `cliente_nome`, `status`, `timeline_step`, `total`, `forma_pagamento`, `endereco_entrega` |
| `cliente.itens_pedido` (`cliente_itens_pedido`) | Itens de cada pedido | `id`, `pedido_id`, `produto_id`, `produto_nome`, `quantidade`, `preco_unitario` |
| `cliente.carrinho` (`cliente_carrinho`) | Carrinho persistente | `id`, `cliente_id`, `produto_id`, `quantidade` |
| `cliente.favoritos` (`cliente_favoritos`) | Lista de produtos favoritos | `id`, `cliente_id`, `produto_id` |

---

### 🏪 Schema `vendedor`

| Tabela / View | Descrição | Principais Campos |
| :--- | :--- | :--- |
| `vendedor.lojas` (`vendedor_lojas`) | Perfil da loja Flora Verde | `id`, `nome`, `tagline`, `faturamento_mensal`, `faturamento_crescimento_pct`, `visualizacoes_vitrine` |
| `vendedor.produtos` (`vendedor_produtos`) | Gestão de estoque da floricultura | `id`, `loja_id`, `nome`, `categoria`, `preco`, `estoque`, `ativo`, `porte`, `fragil` |
| `vendedor.pedidos` (`vendedor_pedidos`) | Pedidos recebidos na loja | `id`, `loja_id`, `cliente_nome`, `data_pedido`, `status`, `total`, `endereco_entrega` |
| `vendedor.itens_pedido` (`vendedor_itens_pedido`) | Itens para separação e embalagem | `id`, `pedido_id`, `produto_id`, `produto_nome`, `quantidade`, `preco_unitario` |
| `vendedor.vendas_diarias` (`vendedor_vendas_diarias`) | Dados do gráfico semanal | `id`, `loja_id`, `dia_semana` (Seg a Dom), `valor`, `data_referencia` |

---

### 🛵 Schema `entregador`

| Tabela / View | Descrição | Principais Campos |
| :--- | :--- | :--- |
| `entregador.perfil` (`entregador_perfil`) | Perfil do motoboy | `id`, `nome`, `veiculo`, `online`, `saldo_carteira`, `chave_pix`, `total_corridas_hoje` |
| `entregador.corridas` (`entregador_corridas`) | Entregas e rotas ativas | `id`, `distancia`, `valor`, `coleta_loja`, `coleta_endereco`, `entrega_destino`, `item_descricao`, `fragil`, `status`, `etapa_atual` |
| `entregador.historico_corridas` (`entregador_historico`) | Histórico de entregas | `id`, `corrida_id`, `entregador_id`, `valor`, `status`, `data_formatada` |
| `entregador.extrato_carteira` (`entregador_extrato`) | Extrato financeiro da carteira | `id`, `entregador_id`, `tipo` (`ganho_corrida` ou `saque_pix`), `descricao`, `valor`, `status` |

---

## 🔄 Sincronização em Tempo Real (Triggers Automáticos)

O PostgreSQL gerencia todo o ciclo de vida do pedido automaticamente através das seguintes funções de gatilho:

| Gatilho | Tabela Origem | O que acontece nos outros Schemas |
| :--- | :--- | :--- |
| **`trg_novo_pedido_cliente`** | `cliente.pedidos` (INSERT) | Cria o pedido correspondente em `vendedor.pedidos` e cria automaticamente uma corrida disponível em `entregador.corridas`. |
| **`trg_itens_pedido_cliente`** | `cliente.itens_pedido` (INSERT) | Replica os itens comprados diretamente para a lista de separação em `vendedor.itens_pedido`. |
| **`trg_status_vendedor`** | `vendedor.pedidos` (UPDATE status) | Ao mudar para `"Em preparo"`, atualiza a timeline do cliente para etapa 1 (`"Em preparação"`). Ao mudar para `"Enviado"`, atualiza o cliente para etapa 2 (`"Em transporte"`) e a corrida do entregador para etapa 2 (`"Em andamento"`). |
| **`trg_etapa_entregador`** | `entregador.corridas` (UPDATE etapa/status) | Ao avançar para a rota (etapa 2), reflete no cliente e vendedor. Ao concluir a entrega (etapa 3 ou `"Concluída"`), conclui o pedido nos 3 apps, soma o frete no saldo da carteira do entregador e insere o registro no extrato Pix! |
| **`trg_produto_vendedor`** | `vendedor.produtos` (INSERT/UPDATE) | Sempre que o vendedor cadastra uma nova planta ou altera estoque/preço, a vitrine do cliente (`cliente.produtos`) é atualizada instantaneamente. |

---

## 🔐 Autenticação, Perfis e Login com Google (OAuth)

O sistema possui uma camada moderna de autenticação compatível com **Google OAuth 2.0**, **E-mail/Senha** e **RBAC (Controle de Acesso Baseado em Papéis)**, isolando os dados de Cliente, Vendedor e Entregador:

```mermaid
flowchart TD
    G["🔑 Google OAuth / Email"] --> AU["auth.users (Supabase)"]
    AU -->|Trigger trg_on_auth_user_created| PU["public.perfis_usuarios"]
    PU -->|role = cliente| CU["cliente.usuarios"]
    PU -->|role = vendedor| VL["vendedor.lojas"]
    PU -->|role = entregador| EP["entregador.perfil"]
    
    subgraph RLS [Row Level Security - Políticas por Papel]
        CU -.->|Vê apenas pedidos próprios| CP["cliente.pedidos"]
        VL -.->|Gerencia estoque e pedidos da loja| VP["vendedor.produtos"]
        EP -.->|Gerencia corridas e extrato Pix| EC["entregador.corridas"]
    end
```

### 1. Script de Banco Dedicado
O arquivo [`database/04_auth_e_permissoes.sql`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/04_auth_e_permissoes.sql) (também integrado na Seção 8 do script mestre) cria:
- A tabela `public.perfis_usuarios` com `id UUID REFERENCES auth.users(id) ON DELETE CASCADE`.
- As funções de segurança: `public.get_current_role()`, `public.is_cliente()`, `public.is_vendedor()`, `public.is_entregador()`.
- O trigger automático `trg_on_auth_user_created` que sincroniza a foto e nome do Google diretamente nos schemas correspondentes.
- As políticas de **Row Level Security (RLS)** que protegem a integridade dos dados por perfil.

---

### 2. Como Habilitar o Login com Google no Supabase (Passo a Passo)

1. **Obter a Callback URL no Supabase:**
   - No painel do seu projeto no Supabase, acesse **Authentication** ➔ **Providers** ➔ **Google**.
   - Ative a chave **"Enable Google Provider"**.
   - Copie o campo **Callback URL (for OAuth)** (exemplo: `https://abcdefgh.supabase.co/auth/v1/callback`).

2. **Criar as Credenciais no Google Cloud Console:**
   - Acesse o [Google Cloud Console](https://console.cloud.google.com).
   - Crie um novo projeto ou selecione um existente.
   - Acesse **APIs e Serviços** ➔ **Tela de permissão OAuth** (configure como *Externo*, preencha o nome do app "RAIZ Marketplace" e seu e-mail de suporte).
   - Vá para **APIs e Serviços** ➔ **Credenciais** ➔ clique em **+ Criar Credenciais** ➔ **ID do cliente OAuth**.
   - Selecione o tipo de aplicativo: **Aplicativo da Web**.
   - Em **"URIs de redirecionamento autorizados"**, clique em **Adicionar URI** e cole a **Callback URL** copiada do Supabase.
   - Clique em **Criar** e copie o **ID do cliente** e a **Chave secreta do cliente**.

3. **Salvar no Supabase:**
   - Volte à aba do Google Provider no Supabase, cole o **Client ID** e o **Client Secret** e clique em **Save**.
   - Pronto! O login com o Google estará ativo na nuvem.

---

### 3. Tela de Login Unificada (`login.html`)
O ecossistema possui a tela [`login.html`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/login.html) na raiz do projeto com:
- **Chips Interativos de Papel:** Alterne com 1 clique entre 🪴 **Cliente**, 🏪 **Vendedor** e 🛵 **Entregador**.
- **Botão Oficial do Google:** Autentica via Google OAuth enviando os metadados do papel selecionado.
- **Formulário E-mail e Senha:** Permite alternar entre "Entrar" e "Criar nova conta".
- **⚡ Acesso Rápido Demo (1 Clique):** Permite testar imediatamente como **Ana Beatriz** (Cliente), **Flora Verde** (Lojista) ou **Lucas Motoboy** (Entregador) sem precisar configurar o Google Cloud de antemão!

---

## ❓ Perguntas Frequentes e Resolução de Problemas

### 1. "O que acontece se eu não configurar o Supabase?"
Os aplicativos detectam a ausência de credenciais e acionam o modo de fallback transparente. Todos os dados continuam funcionando via `localStorage` no seu navegador sem quebrar nenhuma tela.

### 2. "Erro de permissão ou CORS ao fazer queries"
Certifique-se de ter executado todo o arquivo [`database/00_SETUP_COMPLETO_ECOSSISTEMA.sql`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/00_SETUP_COMPLETO_ECOSSISTEMA.sql). Ele contém os comandos `GRANT ALL ON ALL TABLES IN SCHEMA cliente, vendedor, entregador, public TO anon, authenticated;` que liberam as consultas para a chave pública.

### 3. "Como resetar os dados para o estado inicial?"
Basta abrir o **SQL Editor** do Supabase e executar novamente o script [`database/00_SETUP_COMPLETO_ECOSSISTEMA.sql`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/00_SETUP_COMPLETO_ECOSSISTEMA.sql). Ele possui comandos `ON CONFLICT` e recria as views e dados iniciais sem corromper as estruturas.

### 4. "Erro: 'localhost recusou a conexão' após fazer login com o Google"
- **Causa:** O Google e o Supabase autenticam e redirecionam o navegador de volta para `http://localhost:3000/`. Se o seu projeto estiver aberto diretamente pelo Windows Explorer (`file:///...`) ou não houver um servidor web ativo na porta 3000, o navegador não encontra o servidor e exibe `ERR_CONNECTION_REFUSED`.
- **Como Resolver:**
  1. Vá até a raiz do projeto e dê **2 cliques** no arquivo [`INICIAR_SERVIDOR_LOCAL.bat`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/INICIAR_SERVIDOR_LOCAL.bat). Ele subirá o servidor na porta 3000 e abrirá seu navegador automaticamente.
  2. Ou pelo terminal, execute: `python -m http.server 3000`.
  3. No painel do Supabase, certifique-se de que em **Authentication ➔ URL Configuration** o campo **Site URL** está como `http://localhost:3000` e em **Redirect URLs** adicione `http://localhost:3000/**`.

---

> [!NOTE]
> Para mais detalhes sobre os scripts individuais de cada schema, consulte a pasta [`database/`](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/).
