# RAIZ Marketplace — Documentação Incremental de Persistência (v6.0)

**Data:** 03 de novembro de 2026  
**Projeto:** RAIZ — Marketplace de plantas e jardinagem  
**Escopo:** cadastro, consulta, atualização, exclusão, cache offline, sincronização online, telas e validação da API.

> **Estado da entrega:** foi implementado um módulo novo de persistência Web e um módulo Flutter no aplicativo Cliente e no Vendedor, aproveitando a estrutura preexistente. A conexão real ao Supabase depende da execução da migração SQL no projeto e de testes com uma conta autenticada. As vitrines antigas e os aplicativos Flutter de Entregador e Administrador mantêm parte dos dados demonstrativos. Não há sincronização automática entre o SQLite do FastAPI e o PostgreSQL do Supabase.

## 1. Atualização do modelo de dados

O projeto anterior possuía entidades `usuarios`, `produtos`, `carrinho`, `pedidos`, `itens_pedido`, `lojas`, `corridas`, `disputas` e outras, modeladas em SQLAlchemy no backend, além de scripts SQL antigos em schemas específicos. **Não foram apagadas nem migradas automaticamente essas tabelas:** a versão 6 acrescenta duas tabelas próprias, para uma integração segura e incremental.

![Modelo de dados adicionado na versão 6](diagramas/modelo_dados_v6.png)

| Entidade | Campos principais | Relacionamentos e restrições |
|---|---|---|
| `auth.users` (gerenciada pelo Supabase) | `id` UUID, `email`, credenciais gerenciadas pelo serviço Auth | Um usuário possui 0–1 perfil e 0–N produtos. |
| `public.raiz_perfis` | `id` UUID PK/FK, `nome`, `telefone`, `created_at`, `updated_at` | `id` referencia `auth.users.id`; acesso apenas ao próprio registro por RLS. |
| `public.raiz_produtos` | `id` UUID PK, `owner_id` UUID FK, `nome`, `categoria`, `preco`, `estoque`, `descricao`, `ativo`, `deleted_at`, `created_at`, `updated_at` | Cada produto pertence a um usuário; preço e estoque não podem ser negativos; categoria restrita a quatro opções; RLS para alterações do proprietário. |
| Cache SQLite Android/iOS ou IndexedDB PWA | Espelho de campos de produto e perfil, mais `pending` e vínculo com dono | Os registros são escritos imediatamente no dispositivo, mesmo sem conexão. |

**Alterações em relação à versão anterior:** identificadores UUID estáveis entre dispositivos para o novo módulo; coluna `owner_id` vinculada ao usuário autenticado; marca `pending` apenas no cache local; `deleted_at` para exclusão lógica que pode ser propagada após ficar offline; controle de permissões RLS. **A tabela `raiz_produtos` não é igual à tabela legada `produtos`** usada pelos painéis antigos. A unificação integral das vitrines ficou fora desta migração incremental.

## 2. Tecnologias de persistência

| Tecnologia | Onde é usada | Justificativa |
|---|---|---|
| **SQLite (`sqflite`)** | Flutter `app_cliente` e `app_vendedor` (tela nova de persistência), dispositivos Android/iOS | Banco relacional local sem internet, com tabelas tipadas, chave primária e atualização transacional. |
| **IndexedDB** | Web/PWA em `dados/index.html` | Armazenamento estruturado disponível no navegador, inclusive desconectado. Não é SQLite; foi escolhida a alternativa apropriada à plataforma web. |
| **SQLite (`SQLAlchemy`)** | Backend Python já existente em `sistema_raiz/backend_python` | Mantém CRUD e fluxos locais de pedidos com armazenamento persistente no servidor. É **independente** do cache móvel e das tabelas novas do Supabase. |
| **Supabase Auth** | Cadastro, login e sessão de usuário real no novo módulo | Centraliza autenticação; alteração dos dados depende de um JWT de usuário, não da chave pública isolada. |
| **Supabase REST/PostgREST e PostgreSQL** | Sincronização e consulta remota | Armazena dados entre sessões/dispositivos, transmite JSON por HTTPS e aplica Row Level Security (RLS). |
| **Service Worker (PWA)** | Arquivos do módulo `dados/` | Faz cache dos arquivos locais do painel para abertura sem internet após ao menos uma visita online. |

**Chave pública:** o código inclui apenas `sb_publishable_...`. Ela não é credencial administrativa. Nunca colocar `service_role`, senha do PostgreSQL ou token pessoal em JavaScript/Dart público. O endereço de projeto é `https://rlftmxxqlfyvfsgjtsdd.supabase.co` (sem `/rest/v1/` na configuração do cliente).

## 3. Arquitetura de armazenamento

![Arquitetura de dados da versão 6](diagramas/arquitetura_v6.png)

**Camada de interface:** o PWA `dados/` fornece autenticação, formulário de perfil e produto, listagem, busca, detalhes, edição, exclusão, indicadores de carregamento e mensagens de erro. Uma tela análoga foi integrada aos aplicativos Flutter Cliente e Vendedor por meio do ícone de armazenamento na barra superior.

**Camada de serviço/repositório:** o JavaScript `dados/app.js` encapsula transações IndexedDB e chamadas Supabase; o Dart `lib/persistencia/raiz_repository.dart` encapsula SQLite e a API Supabase. A UI não executa comandos SQL remotos.

**Camada local:** IndexedDB no navegador e SQLite em dispositivos móveis, separando registros por identidade e anotando mudanças pendentes. O backend FastAPI tem seu próprio SQLite persistente.

**Camada remota:** Supabase Auth, API REST automática da tabela e PostgreSQL com políticas RLS. O SQL da versão 6 deve ser executado pelo administrador do projeto antes dos testes de sincronização.

## 4. Fluxo de dados e operações CRUD

**Cadastro de usuário (Create):** o formulário chama `signUp` com e-mail e senha pela conexão HTTPS ao Supabase Auth. Se a confirmação de e-mail estiver habilitada, a sessão não será concedida até a confirmação. Dados de perfil (`nome`, `telefone`) podem ser salvos no cache antes da primeira sincronização. Login inicial exige acesso à rede.

**Cadastro de produto (Create):** o formulário valida nome, categoria, preço e estoque; gera um UUID; grava primeiro o produto em SQLite/IndexedDB com `pending=1`; a lista reflete o dado local imediatamente. Ao sincronizar após login, o cliente envia JSON por `upsert` a `public.raiz_produtos` com `owner_id` igual ao usuário autenticado.

**Consulta (Read):** busca e filtro trabalham nos registros do cache local. A sincronização consulta produtos do próprio usuário e combina o resultado remoto com os registros locais ainda pendentes. A tela exibe detalhes, categoria, preço, estoque e estado da fila.

**Atualização (Update):** um produto é carregado no formulário, editado e salvo no cache com mesmo UUID, `updated_at` novo e `pending=1`. O serviço envia o estado atualizado à API. O perfil segue procedimento equivalente.

**Exclusão (Delete):** o usuário confirma a exclusão. No produto, grava-se `deleted_at` no cache e, posteriormente, no Supabase; a listagem omite tombstones. Isso impede que uma exclusão offline simplesmente desapareça da fila. Para perfil, usa-se exclusão remota do registro `raiz_perfis` — **a conta do Supabase Auth não é apagada**.

**JSON:** no web utiliza-se o objeto JavaScript enviado pelo SDK Supabase/PostgREST; no Flutter, `Map<String,dynamic>` é convertido para representação JSON pelo cliente Supabase. Os campos monetários são enviados como número e UUID como string.

## 5. Funcionamento online e offline

1. **Primeira abertura:** para o módulo Web funcionar sem rede depois, o navegador precisa ter acessado e armazenado a página previamente. No Android/iOS, o aplicativo precisa estar instalado; o SQLite é criado na primeira utilização da tela.
2. **Offline:** consultas, busca, cadastro, atualização e exclusão de produto e perfil acontecem localmente. O indicador de pendências aumenta; falhas de rede não apagam registros. Cadastro de uma conta *nova* e o primeiro login não funcionam sem internet.
3. **Reconexão:** no PWA, o evento `online` tenta executar sincronização; o botão **Sincronizar agora** permite repetição manual. No Flutter, o botão de sincronização é manual, permitindo testar falhas e repetir.
4. **Envio:** somente alterações marcadas `pending` são transmitidas com autenticação. Em cada sucesso, o registro local muda para `pending=0`. Caso a requisição falhe, o registro continua pendente e um erro aparece.
5. **Recebimento:** ao concluir o envio, são baixados os dados remotos vinculados ao usuário, preservando alterações locais ainda pendentes. UUID e `upsert` evitam duplicatas em tentativas repetidas.
6. **Conflitos:** modelo simplificado **última alteração pendente enviada prevalece**. Esta versão não resolve concorrência entre múltiplos aparelhos em edição simultânea e não oferece fusão campo a campo. Deleções são lógicas em produtos. É recomendável adicionar versões/ETags numa evolução futura.
7. **Limitações:** disponibilidade de rede indicada pelo navegador não comprova acesso ao servidor. O tratamento da falha real é feito na requisição. O aplicativo Flutter recém-acrescentado foi preparado para Android/iOS, não para Flutter Web/Desktop com `sqflite`. O checkout/pagamento não foi submetido a integração financeira real.

## 6. Organização do código

```text
Sistema_Raiz_Mobile/
├── INICIAR_TUDO.bat
├── RAIZ_Planta_Market_v2_Completo/
│   ├── index.html, login.html
│   ├── cliente/, vendedor/, entregador/, admin/     (telas originais)
│   ├── dados/
│   │   ├── index.html                            (interface CRUD)
│   │   ├── app.js                                (IndexedDB + Supabase REST)
│   │   ├── style.css, manifest.json, sw.js
│   ├── config/persistencia-config.js             (URL + chave publicável)
│   ├── config/supabase-client.js                 (conector original, ajustado)
│   ├── database/05_PERSISTENCIA_SEGURA_SUPABASE.sql
│   ├── apps_mobile/app_cliente/lib/persistencia/
│   │   ├── raiz_repository.dart                  (SQLite e sincronização)
│   │   └── raiz_persistencia_page.dart           (formulários e listagem)
│   ├── apps_mobile/app_vendedor/lib/persistencia/ (mesmos componentes)
│   └── documentacao/
│       ├── DOCUMENTO_FINAL_CONSOLIDADO_V6.md
│       ├── ADENDO_PERSISTENCIA_V6.md
│       └── diagramas/
├── sistema_raiz/backend_python/
│   ├── main.py, database.py, models.py, schemas.py
│   ├── routers/                                  (API FastAPI)
│   ├── security.py                               (hash e sessão local)
│   └── test_backend.py
└── LEIA_ME_PRIMEIRO.md
```

## 7. Instalação, execução e testes

**Windows — sistema web:** descompactar o ZIP, executar `INICIAR_TUDO.bat` na pasta principal; instalar Python 3 se solicitado. Navegar para `http://127.0.0.1:3000/dados/index.html` e `http://127.0.0.1:8000/docs`. O script prepara o ambiente Python e instala as dependências na primeira execução (exige internet). Caso a porta 3000 já esteja ocupada, encerrar o serviço antigo antes de iniciar.

**Supabase:** acessar a conta administrativa do projeto pelo Dashboard → SQL Editor e executar `database/05_PERSISTENCIA_SEGURA_SUPABASE.sql`. Esse script cria as duas tabelas incrementais e suas políticas RLS. Habilitar confirmação de e-mail ou desabilitá-la somente para teste controlado, conforme a política do projeto. Usar cadastro real de usuário; não utilizar personagens de demonstração para sincronizar.

**Flutter Android/iOS:** abrir `apps_mobile/app_cliente` ou `apps_mobile/app_vendedor` no ambiente Flutter; executar `flutter pub get`; instalar/compilar para aparelho Android ou iOS; tocar no ícone de banco de dados da barra superior. Verificar conexão móvel, login, CRUD offline, reconexão, sincronização e visibilidade na tabela Supabase. Não há `flutter` no ambiente usado para preparar esta entrega, portanto **compilação Flutter não foi validada aqui**.

**Testes de API local:** a suíte preexistente `test_backend.py` foi executada sobre SQLite isolado e concluiu **12/12 casos aprovados**. Os arquivos JavaScript foram verificados com `node --check`. Estes testes **não comprovam** a execução do SQL no projeto real, nem a sincronização em rede com o Supabase; esses testes dependem da conta e das permissões do usuário.

### Roteiro de aceitação manual

| Passo | Ação | Resultado esperado |
|---|---|---|
| 1 | Abrir `dados/index.html` | Tela de cadastro, CRUD e status visíveis, sem erro fatal. |
| 2 | Desconectar a internet e adicionar produto | Item aparece com indicador **Pendente de envio**. |
| 3 | Atualizar, buscar e excluir produtos offline | Lista e SQLite/IndexedDB refletem alterações após reiniciar. |
| 4 | Conectar e criar conta Supabase | Registro no Auth, podendo pedir confirmação de e-mail. |
| 5 | Entrar e clicar **Sincronizar** | Pendências são enviadas para `raiz_produtos` e `raiz_perfis`. |
| 6 | Conferir PostgreSQL no Supabase | Registro pertence ao `auth.uid()` do usuário correto. |
| 7 | Entrar com outra conta | Alteração dos produtos do primeiro usuário é bloqueada por RLS. |
| 8 | Forçar falha de rede | Mensagem de erro aparece e alterações pendentes permanecem no dispositivo. |

## 8. Matriz de avaliação: evidências e ressalvas

| Critério | Pontos | Evidências fornecidas |
|---|---:|---|
| CRUD funcional e integração com telas | 3,0 | Novo módulo Web com CRUD e telas, módulo Flutter com CRUD integrado à navegação de Cliente e Vendedor; backend possui CRUD testado. Vitrines legadas ainda usam mocks. |
| Persistência local | 2,0 | SQLite Flutter via `sqflite`, SQLite FastAPI via SQLAlchemy e IndexedDB Web; armazenamento reiniciável. |
| Integração REST/Firebase | 2,0 | Cliente Supabase Auth e API REST implementados; **validação real pendente da migração SQL e autenticação no projeto remoto**. |
| Loading, erros, online/offline | 1,0 | Indicadores, fila `pending`, tratamento de falhas, sincronização manual e automática no navegador. |
| Documentação técnica | 2,0 | Adendo v6, modelo de dados, justificativas, diagramas, fluxos e organização do código. |
| **Total possível** | **10,0** | A nota real depende de teste e avaliação do professor. Não representa 10/10 garantidos. |

**Observações de segurança:** as tabelas antigas criadas pelos scripts SQL `00_SETUP_COMPLETO_ECOSSISTEMA.sql` e `04_auth_e_permissoes.sql` devem ser revisadas porque podem ter permissões de demonstração demasiadamente amplas. A tabela nova usa RLS independente. O backend legado preserva fluxos de demonstração não adequados, sem auditoria adicional, para produção pública; mantenha o FastAPI ligado apenas em `127.0.0.1` e faça uma revisão completa antes do deploy.
