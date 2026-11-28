# 🌿 RAIZ — Documentação Técnica do Backend Oficial (v2)

Backend completo, desacoplado e funcional desenvolvido para o ecossistema **RAIZ: Marketplace de Plantas e Jardinagem**, cobrindo 100% dos requisitos da especificação acadêmica (`RAIZ_Atividade2_DesenvolvimentoSistemasWeb-1.pdf`), os 3 schemas de banco de dados (`00_SETUP_COMPLETO_ECOSSISTEMA.sql`) e todas as rotas operacionais de **Cliente**, **Vendedor** e **Entregador**.

O projeto conta com duas implementações equivalentes em conformidade com o ecossistema solicitado:
1. **Python (FastAPI + SQLAlchemy + Pydantic + SQLite/PostgreSQL)**: Execução rápida, assíncrona, com recarga dinâmica e Swagger interativo nativo.
2. **Java (Spring Boot 3 + Spring Data JPA + H2/PostgreSQL + OpenAPI)**: Arquitetura corporativa em camadas (Controllers, Services, Repositories, DTOs e Entities).

---

## 📁 Estrutura de Diretórios dos Backends

```text
teste/
│
├── 🚀 EXECUTÁVEIS RÁPIDOS
│   ├── INICIAR_ECOSSISTEMA_COMPLETO.bat # Menu interativo (Python / Spring / Web / Testes)
│   ├── INICIAR_BACKEND_PYTHON.bat       # Inicia FastAPI na porta 8000 + Swagger
│   ├── INICIAR_BACKEND_SPRING.bat       # Inicia Spring Boot na porta 8080 + Swagger
│   └── README_BACKEND.md                # Este documento oficial de referência
│
├── 🐍 BACKEND PYTHON (`backend_python/`)
│   ├── main.py                          # Aplicação FastAPI, CORS e registro de rotas
│   ├── database.py                      # Conexão SQLAlchemy (SQLite local ou PostgreSQL)
│   ├── models.py                        # Modelos ORM fiéis aos 3 schemas SQL
│   ├── schemas.py                       # Schemas Pydantic com validação e documentação
│   ├── seed.py                          # Carga inicial com produtos e dados botânicos reais
│   ├── test_backend.py                  # Teste de integração de ponta a ponta
│   ├── requirements.txt                 # Dependências (FastAPI, Uvicorn, SQLAlchemy)
│   └── routers/
│       ├── auth.py                      # /api/auth (Login, Cadastro, Perfis Demo)
│       ├── cliente.py                   # /api/cliente (Catálogo, Carrinho, Pedidos, Avaliação)
│       ├── vendedor.py                  # /api/vendedor (Loja, CRUD Produtos, Pedidos, Vendas)
│       └── entregador.py                # /api/entregador (Corridas, GPS, Checklist, Carteira Pix)
│
├── ☕ BACKEND SPRING BOOT (`backend_spring/`)
│   ├── pom.xml                          # Configuração Maven e dependências Spring 3.x
│   └── src/main/
│       ├── resources/
│       │   └── application.properties   # Configuração de portas, H2 e Swagger
│       └── java/com/raiz/marketplace/
│           ├── RaizMarketplaceApplication.java
│           ├── model/                   # 10 Entidades JPA (Usuario, Produto, Pedido, etc.)
│           ├── repository/              # 10 Repositórios Spring Data JPA
│           ├── dto/                     # DTOs de entrada e saída
│           ├── service/                 # Serviços com regras de negócio e sincronização
│           ├── controller/              # 4 Controllers REST com anotações OpenAPI
│           └── config/                  # CorsConfig e DataInitializer (Seed Data)
│
└── 🌐 SISTEMA WEB (PWAs & Frontends)
    └── RAIZ_Planta_Market_v2_Completo/
        ├── config/api-backend.js        # Conector JavaScript para chamar as APIs REST
        ├── cliente/                     # Web App do Cliente
        ├── vendedor/                    # Web App do Vendedor
        └── entregador/                  # Web App do Entregador
```

---

## ⚡ Regras de Negócio e Sincronização em Tempo Real

O backend espelha com exatidão o comportamento dos **Triggers PL/pgSQL** do script `00_SETUP_COMPLETO_ECOSSISTEMA.sql`:

1. **Criação de Pedido (`POST /api/cliente/pedidos`):**
   - Cria o pedido em `cliente.pedidos` com status `Confirmado` e `timeline_step = 0`.
   - Decrementa automaticamente a quantidade em estoque das plantas/vasos adquiridos.
   - Gera imediatamente uma **Corrida** correspondente para o motoboy em `entregador.corridas` com status `Disponível`, frete calculado, endereços e **alerta de manuseio frágil**.
   - Notifica o painel do lojista (`vendedor.pedidos`).
   - Limpa o carrinho de compras do cliente.

2. **Avanço de Preparação pelo Lojista (`PATCH /api/vendedor/pedidos/{id}/status`):**
   - Ao alterar para `Em preparo`: O cliente avança para `timeline_step = 1` (*Em preparação*).
   - Ao alterar para `Enviado`: O cliente avança para `timeline_step = 2` (*Em transporte*), e a corrida do motoboy muda para `Em andamento` (`etapa_atual = 2`).

3. **Ciclo de Entrega e Checklist Botânico (`PATCH /api/entregador/corridas/{id}/etapa`):**
   - `Etapa 1 (Coleta na Loja)`: Validação do **Checklist Botânico** (`checklist_vaso_ok = true`, `checklist_folhagem_ok = true`).
   - `Etapa 2 (A Caminho)`: Rota GPS em andamento, reflete `Em transporte` para cliente e vendedor.
   - `Etapa 3 (Conclusão)`: Validação do `checklist_entrega_ok = true`.
     * Pedido é marcado como `Entregue` (`timeline_step = 3`) nos 3 aplicativos.
     * O valor do frete é **creditado automaticamente na carteira do entregador**.
     * É registrado o histórico da corrida e o lançamento no extrato financeiro.

4. **Saque Pix (`POST /api/entregador/carteira/saque`):**
   - Valida se o valor solicitado é menor ou igual ao saldo disponível na carteira.
   - Debita o saldo e gera lançamento com status `Concluído` no extrato financeiro.

---

## 📋 Tabela Completa de Endpoints da API REST

### 1. Autenticação e Perfis (`/api/auth`)
| Método | Endpoint | Descrição |
|---|---|---|
| `POST` | `/api/auth/register` | Cadastra novo usuário (cliente, vendedor ou entregador). |
| `POST` | `/api/auth/login` | Autenticação por e-mail e senha. Retorna token e dados. |
| `GET` | `/api/auth/me` | Obtém dados do usuário autenticado. |
| `GET` | `/api/auth/demo/{role}` | Retorna usuário padrão de teste (Ana Beatriz, Flora Verde, Lucas). |

### 2. Módulo do Cliente (`/api/cliente`)
| Método | Endpoint | Descrição |
|---|---|---|
| `GET` | `/api/cliente/produtos` | Catálogo de produtos ativos com filtros (`categoria`, `q`). |
| `GET` | `/api/cliente/produtos/{id}` | Detalhes de um produto botânico e cuidados de cultivo. |
| `GET` | `/api/cliente/favoritos` | Lista itens favoritados pelo cliente. |
| `POST` | `/api/cliente/favoritos/{id}` | Adiciona ou remove item dos favoritos. |
| `GET` | `/api/cliente/carrinho` | Lista itens do carrinho com subtotal e frete. |
| `POST` | `/api/cliente/carrinho` | Adiciona item ao carrinho (`produto_id`, `quantidade`). |
| `PUT` | `/api/cliente/carrinho/{id}`| Atualiza quantidade do item no carrinho. |
| `DELETE`| `/api/cliente/carrinho/{id}`| Remove item do carrinho. |
| `DELETE`| `/api/cliente/carrinho` | Esvazia o carrinho de compras. |
| `POST` | `/api/cliente/pedidos` | **Checkout:** Cria pedido e gera corrida do motoboy. |
| `GET` | `/api/cliente/pedidos` | Lista histórico de compras do cliente. |
| `GET` | `/api/cliente/pedidos/{id}` | Detalhes e timeline de rastreamento (passos 0 a 3). |
| `POST` | `/api/cliente/pedidos/{id}/avaliar` | Envia nota (1 a 5) e comentário de avaliação. |

### 3. Módulo do Vendedor (`/api/vendedor`)
| Método | Endpoint | Descrição |
|---|---|---|
| `GET` | `/api/vendedor/loja` | Perfil da loja Flora Verde e faturamento mensal. |
| `PUT` | `/api/vendedor/loja` | Atualiza dados comerciais da floricultura. |
| `GET` | `/api/vendedor/produtos` | Lista todos os produtos da loja (ativos e pausados). |
| `POST` | `/api/vendedor/produtos` | Cadastra novo produto (reflete na vitrine dos clientes). |
| `PUT` | `/api/vendedor/produtos/{id}` | Edita preço, descrição ou estoque do produto. |
| `PATCH`| `/api/vendedor/produtos/{id}/status` | Pausa ou reativa anúncio do produto. |
| `DELETE`| `/api/vendedor/produtos/{id}` | Remove produto do catálogo. |
| `GET` | `/api/vendedor/pedidos` | Lista pedidos recebidos com filtro por status. |
| `GET` | `/api/vendedor/pedidos/{id}` | Detalhes do pedido e itens a embalar. |
| `PATCH`| `/api/vendedor/pedidos/{id}/status` | Avança status do pedido e sincroniza em cascata. |
| `GET` | `/api/vendedor/estatisticas` | Dados do gráfico de vendas da semana (Seg a Dom). |

### 4. Módulo do Entregador (`/api/entregador`)
| Método | Endpoint | Descrição |
|---|---|---|
| `GET` | `/api/entregador/perfil` | Perfil de Lucas Motoboy, veículo, placa e status. |
| `PATCH`| `/api/entregador/perfil/status` | Alterna status Online / Offline no mapa. |
| `GET` | `/api/entregador/corridas` | Lista corridas disponíveis e em andamento. |
| `GET` | `/api/entregador/corridas/{id}` | Detalhes da rota GPS e instruções botânicas. |
| `POST` | `/api/entregador/corridas/{id}/aceitar` | Aceita corrida para entrega. |
| `PATCH`| `/api/entregador/corridas/{id}/etapa` | Atualiza etapa (0 a 3) com Checklist Botânico. |
| `GET` | `/api/entregador/carteira` | Consulta saldo, ganhos do dia e extrato financeiro. |
| `POST` | `/api/entregador/carteira/saque` | Solicita saque instantâneo via chave Pix. |
| `GET` | `/api/entregador/historico` | Histórico de corridas finalizadas ou canceladas. |

---

## 🚀 Como Executar os Backends

### Opção 1: Via Central Interativa
Dê um duplo clique no arquivo **`INICIAR_ECOSSISTEMA_COMPLETO.bat`** na raiz do projeto e selecione a opção desejada no menu.

### Opção 2: Backend Python (FastAPI)
1. Dê duplo clique em **`INICIAR_BACKEND_PYTHON.bat`** ou execute no terminal:
   ```powershell
   cd backend_python
   pip install -r requirements.txt
   python main.py
   ```
2. Acesse a documentação interativa Swagger:
   👉 **http://localhost:8000/docs**
3. Acesse a documentação ReDoc:
   👉 **http://localhost:8000/redoc**

### Opção 3: Backend Spring Boot (Java)
1. Dê duplo clique em **`INICIAR_BACKEND_SPRING.bat`** ou execute no terminal:
   ```powershell
   cd backend_spring
   mvn spring-boot:run
   ```
2. Acesse a documentação interativa OpenAPI / Swagger UI:
   👉 **http://localhost:8080/swagger-ui.html**
3. Acesse o console do banco H2:
   👉 **http://localhost:8080/h2-console** (JDBC URL: `jdbc:h2:mem:raizdb`, Usuário: `sa`, Senha em branco)

---

## 🧪 Testes Automatizados de Integração

O backend inclui um script de teste de integração que valida todo o ciclo de vida do marketplace de ponta a ponta:

```powershell
cd backend_python
python test_backend.py
```

**Etapas validadas pelo teste automatizado:**
1. ✅ Status da API: Online (`GET /`)
2. ✅ Catálogo do Cliente: 8 produtos botânicos oficiais carregados
3. ✅ Checkout do Cliente: Pedido #99001 criado e estoque decrementado
4. ✅ Sincronização no Vendedor: Pedido recebido na floricultura Flora Verde
5. ✅ Sincronização no Entregador: Corrida criada automaticamente com alerta de fragilidade
6. ✅ Atualização de Status: Lojista avança para *Em preparo* ➔ Timeline do Cliente avança para Passo 1
7. ✅ Aceite da Corrida: Motoboy aceita corrida ➔ Etapa 1 (Coleta)
8. ✅ Checklist Botânico: Integridade do vaso e folhagem validados e entrega concluída (Etapa 3)
9. ✅ Conclusão Integrada: Pedido entregue nos 3 apps e valor creditado na carteira Pix do motoboy!
