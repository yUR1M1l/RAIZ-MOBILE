# RAIZ — Ecossistema Marketplace de Plantas e Jardinagem (v2)

Projeto acadêmico composto por **3 aplicativos independentes** para cada persona do marketplace (**Cliente**, **Vendedor** e **Entregador**), desenvolvidos com fidelidade visual e funcional de **99% em relação ao protótipo web original**, disponíveis tanto em **Web Apps / PWAs dedicados** quanto em **Projetos Mobile completos em Flutter (Dart)**.

---

## 📁 Estrutura de Pastas do Projeto (Organizada por Função)

```text
projeto planta market v2/
│
├── 🚀 EXECUTÁVEIS E ATALHOS RÁPIDOS
│   ├── INICIAR_PROJETO.bat             # Inicia o servidor local na porta 3000 e abre o navegador
│   ├── INSTALADOR_E_CONFIGURADOR.bat   # Cria atalhos oficiais na Área de Trabalho e configura o PC
│   ├── GERAR_PACOTE_COLEGAS.bat        # Empacota o projeto em .ZIP limpo para envio aos colegas
│   └── LEIA_ME_PRIMEIROS_PASSOS.txt    # Instruções rápidas para quem acabou de descompactar
│
├── 🌐 SISTEMA WEB & PWAs (RAIZ DA APLICAÇÃO)
│   ├── index.html                      # Portal Central / Hub de navegação e simulação
│   ├── login.html                      # Tela Unificada de Login & Cadastro (Google + E-mail + Demo)
│   ├── cliente/                        # 🪴 Web App PWA do Cliente (Catálogo, Carrinho, Rastreamento)
│   ├── vendedor/                       # 🏪 Web App PWA do Vendedor (Dashboard, Produtos, Pedidos)
│   └── entregador/                     # 🛵 Web App PWA do Entregador (GPS, Corridas, Carteira Pix)
│
├── 📱 APLICATIVOS MÓVEIS NATIVOS (FLUTTER / DART)
│   └── apps_mobile/
│       ├── app_cliente/                # App nativo Flutter do Cliente
│       ├── app_vendedor/               # App nativo Flutter do Lojista
│       ├── app_entregador/             # App nativo Flutter do Entregador
│       └── README.md                   # Guia de compilação e execução mobile
│
├── ⚙️ INTEGRAÇÃO E BANCO DE DADOS
│   ├── config/                         # Cliente JavaScript Supabase (window.RaizDB)
│   └── database/                       # Scripts SQL completos (Schemas cliente, vendedor, entregador)
│
├── 📦 INSTALADORES E ARQUIVOS COMPILADOS
│   └── instaladores/                   # APKs Android compilados para teste direto no smartphone
│
└── 📚 DOCUMENTAÇÃO E HISTÓRICO
    ├── README.md                       # Documentação geral da arquitetura
    ├── LEIAME_BANCO_DE_DADOS.md        # Manual de conexão e permissões do PostgreSQL
    └── documentacao/
        ├── GUIA_PARA_COLEGAS.md        # Guia passo a passo para colegas e avaliadores
        └── versoes_anteriores/         # Protótipos monolíticos legados de referência
```

---

## 🌟 Funcionalidades Detalhadas por Aplicativo

### 1. 🪴 App do Cliente (`cliente/` e `app_cliente/`)
- **Início:** Saudação personalizada ("Olá, Ana 👋"), banner hero com espécies selecionadas, atalhos rápidos para categorias (*Plantas*, *Vasos*, *Insumos*, *Ferramentas*) e grade de destaques com preços e botão de favoritar.
- **Buscar / Catálogo:** Barra de pesquisa em tempo real com filtros dinâmicos em chips e estado vazio quando não há resultados.
- **Detalhes do Produto:** Modal com foto/emoji botânico grande em fundo degradê, tag de porte, avaliações em estrelas, especificações de cuidados, vendedor e transporte especial para espécies frágeis.
- **Carrinho de Compras:** Gaveta lateral animada (*drawer*) com cálculo dinâmico de subtotal, frete fixo regional (Cáceres - MT) e seletores de quantidade (+ / -).
- **Checkout & Confirmação:** Escolha entre Cartão de Crédito, Pix e Boleto, endereço de entrega e tela animada de confirmação.
- **Meus Pedidos & Rastreamento:** Timeline vertical visual com 4 etapas (*Pedido confirmado* ➔ *Em preparação* ➔ *Em transporte* ➔ *Entregue*), botão para simular avanço de status e modal de avaliação com 5 estrelas.
- **Favoritos & Perfil:** Gestão de itens salvos e preferências da conta.

### 2. 🏪 App do Vendedor (`vendedor/` e `app_vendedor/`)
- **Painel / Dashboard:** Indicadores em tempo real de faturamento mensal (`R$ 1.250,00 ↑ 12%`), total de produtos ativos, pedidos pendentes com badge de alerta e visualizações da vitrine.
- **Meus Produtos:** Lista completa com foto/emoji, estoque, preço, badges de status (*Ativo* / *Pausado*), filtro por busca e modal completo para **adicionar novos produtos** ou **editar/pausar existentes**.
- **Gestão de Pedidos:** Filtros rápidos (*Todos*, *Pendentes*, *Em preparo*), visualização dos itens a embalar e botão com avanço progressivo de etapas (*Iniciar preparação* ➔ *Confirmar preparação e chamar entregador* ➔ *Marcar como entregue*).
- **Minha Loja:** Perfil comercial da "Flora Verde", horário de funcionamento, configurações fiscais e endereço físico.
- **Estatísticas:** Métricas detalhadas e gráfico visual de barras de vendas diárias.

### 3. 🛵 App do Entregador (`entregador/` e `app_entregador/`)
- **Painel Inicial:** Chave seletora *Online / Offline* que altera a disponibilidade no ecossistema, métricas de corridas do dia, ganhos e saldo disponível.
- **Entregas Disponíveis:** Lista de corridas ordenáveis com distância (km), valor da entrega (R$), identificação de lojas de coleta, clientes de destino e alerta de espécie frágil.
- **Rota Ativa no Mapa:** Mapa estilizado com ruas, quarteirões e 3 marcadores (*Verde para coleta*, *Azul para o entregador*, *Vermelho para o cliente*), botão para navegação GPS e timeline do trajeto.
- **Fluxo com Checklists de Segurança Botânica:**
  - *Confirmação de Coleta:* Checklist de integridade do vaso e da folhagem na floricultura.
  - *Confirmação de Entrega:* Checklist de entrega em mãos ao cliente.
- **Carteira Digital:** Saldo em destaque com saque instantâneo via Pix, gráfico de ganhos da semana (Seg a Dom) e extrato das transações.

---

## ⚡ Integração e Sincronização em Tempo Real (Web)

Os 3 Web Apps compartilham dados através de chaves padronizadas de `localStorage` (`raiz_orders`, `raiz_products`, `raiz_deliveries`, `raiz_wallet`):
1. Quando um cliente realiza uma compra em `cliente/index.html`, o pedido aparece imediatamente em `vendedor/index.html`.
2. Uma nova corrida é gerada e disponibilizada em `entregador/index.html`.
3. Conforme o vendedor ou o entregador avançam o pedido, o status é refletido diretamente na timeline de `cliente/index.html`.
4. O arquivo raiz `index.html` possui botões para simular pedidos completos instantaneamente ou resetar a demonstração com 1 clique.

---

## 🐘 Banco de Dados PostgreSQL Online (Supabase)

O ecossistema conta agora com suporte a **PostgreSQL Online na nuvem (Supabase)**, com **3 Schemas dedicados** e **sincronização automática via Triggers em tempo real**:

1. **`cliente`**: Cadastro de usuários, catálogo de plantas/vasos/insumos, carrinho, favoritos, pedidos e histórico com avaliações.
2. **`vendedor`**: Perfil da floricultura Flora Verde, gestão de produtos e estoque, pedidos recebidos na loja e gráfico diário de vendas.
3. **`entregador`**: Perfil e status online, oportunidades de corridas, rotas com checklist botânico e carteira digital com solicitações Pix.

### Arquivos e Guias de Banco de Dados:
- 📖 **[LEIAME_BANCO_DE_DADOS.md](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/LEIAME_BANCO_DE_DADOS.md): Guia Completo Passo a Passo de como configurar e usar o DB.**
- [00_SETUP_COMPLETO_ECOSSISTEMA.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/00_SETUP_COMPLETO_ECOSSISTEMA.sql): Script completo para rodar com 1 clique no SQL Editor do Supabase (inclui schemas e auth).
- [01_schema_cliente.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/01_schema_cliente.sql): Schema isolado do Cliente.
- [02_schema_vendedor.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/02_schema_vendedor.sql): Schema isolado do Vendedor.
- [03_schema_entregador.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/03_schema_entregador.sql): Schema isolado do Entregador.
- [04_auth_e_permissoes.sql](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/04_auth_e_permissoes.sql): Script de Autenticação, Perfis de Usuários (Google OAuth) e regras de RLS.
- [README_POSTGRESQL.md](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/database/README_POSTGRESQL.md): Guia de configuração adicional no diretório database.

---

## 🚀 Como Executar

### Opção 1: Web Apps / PWAs (Navegador)
Basta abrir qualquer um dos arquivos `.html` diretamente em seu navegador (Google Chrome, Edge, etc.) ou via extensão Live Server do VS Code:
- **Central Geral:** [index.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/index.html) (Portal dos 3 Apps com atalhos e simulação de pedidos)
- **Portal de Login:** [login.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/login.html) (Login unificado com Google OAuth, Email/Senha e Acesso Rápido Demo)
- **App do Cliente:** [cliente/index.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/cliente/index.html)
- **App do Vendedor:** [vendedor/index.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/vendedor/index.html)
- **App do Entregador:** [entregador/index.html](file:///C:/Users/yuri-/OneDrive/Desktop/projeto%20planta%20market%20v2/entregador/index.html)

### Opção 2: Aplicativos em Flutter (Android / iOS / Chrome)
Abra o terminal em qualquer uma das pastas e execute o comando do Flutter:

#### 1. Rodar o App do Cliente:
```bash
cd app_cliente
flutter run
```

#### 2. Rodar o App do Vendedor:
```bash
cd app_vendedor
flutter run
```

#### 3. Rodar o App do Entregador:
```bash
cd app_entregador
flutter run
```
