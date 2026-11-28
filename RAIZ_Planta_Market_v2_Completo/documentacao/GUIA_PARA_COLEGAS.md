# 🌿 Guia do Ecossistema RAIZ — Para Colegas e Avaliadores

Seja bem-vindo ao **RAIZ — Marketplace de Plantas e Jardinagem (v2)**!
Este projeto é um ecossistema completo composto por 3 aplicativos sincronizados:
- 🪴 **App do Cliente:** Catálogo botânico, carrinho lateral, cálculo de frete, checkout com Pix/Cartão/Boleto e rastreamento de pedidos em tempo real.
- 🏪 **App do Vendedor (Flora Verde):** Painel do lojista, faturamento, estoque de espécies, gestão e preparação de pedidos.
- 🛵 **App do Entregador (Lucas Motoboy):** Modo Online/Offline, lista de corridas, rota GPS no mapa, checklist botânico e carteira digital com saque Pix.

---

## 🚀 Como Iniciar no Computador (Sem Instalar Nada)

Você **não precisa instalar Node.js nem configurar nada** para testar o sistema completo no seu computador!

### Passo 1: Iniciar o Servidor Local
Basta dar **dois cliques** no arquivo:
👉 **`INICIAR_PROJETO.bat`** (na raiz da pasta)

> 💡 **O que ele faz?** Ele inicia um servidor web local na porta `3000` (usando Python ou o próprio Windows PowerShell nativo caso você não tenha Python instalado) e abre o navegador automaticamente na tela de login!

### Passo 2: Criar Atalhos na sua Área de Trabalho (Opcional)
Se quiser colocar atalhos diretos na sua Área de Trabalho para cada um dos 3 aplicativos:
👉 Dê dois cliques em **`INSTALADOR_E_CONFIGURADOR.bat`**.

---

## 🔐 Como Fazer Login

Ao abrir o sistema, você verá a tela de **Login Unificado**:

### Opção A: ⚡ Acesso Rápido Demo (1 Clique — Recomendado para Testes)
No rodapé da tela de login, clique em qualquer um dos botões:
- **🪴 Ana Beatriz** ➔ Entra direto no App do Cliente.
- **🏪 Flora Verde** ➔ Entra direto no App do Vendedor / Lojista.
- **🛵 Lucas Motoboy** ➔ Entra direto no App do Entregador Parceiro.

### Opção B: 🌐 Entrar com Google
- Selecione o perfil desejado no topo (**Cliente**, **Vendedor** ou **Entregador**).
- Clique em **"Continuar com o Google"**.
- Como você está rodando pelo servidor local (`http://localhost:3000`), a autenticação é segura e redireciona direto para o seu app com seu nome e avatar da conta Google!

### Opção C: ✍️ Cadastrar com E-mail e Senha
- Clique em **"Cadastre-se"**.
- Digite seu nome, e-mail, telefone (com máscara brasileira) e crie uma senha forte (o sistema valida os requisitos de segurança em tempo real com indicador visual).

---

## 🔄 Como Testar a Sincronização Entre os 3 Aplicativos

Para ver a mágica do ecossistema acontecendo em tempo real:

1. **Abra duas ou três abas no navegador:**
   - Aba 1: `http://localhost:3000/cliente/index.html` (Cliente)
   - Aba 2: `http://localhost:3000/vendedor/index.html` (Vendedor)
   - Aba 3: `http://localhost:3000/entregador/index.html` (Entregador)

2. **Faça um Pedido no App do Cliente:**
   - Escolha uma planta (ex: *Costela de Adão* ou *Monstera*), adicione ao carrinho e finalize a compra.

3. **Veja o Pedido chegar no App do Vendedor:**
   - A floricultura recebe o alerta instantaneamente. Clique em **"Iniciar Preparação"** e depois **"Chamar Entregador"**.

4. **Veja a Corrida aparecer no App do Entregador:**
   - O entregador aceita a corrida, segue a rota no mapa e conclui a entrega com o checklist.

5. **Acompanhe a Timeline no App do Cliente:**
   - O cliente vê o pedido mudar de etapa automaticamente até o status **"Entregue"**!

---

## 📱 Aplicativos para Celular Android (APKs)

Se você quiser testar os aplicativos diretamente no seu celular Android:
1. Abra a pasta **`instaladores/`**.
2. Envie o arquivo `.apk` desejado para o celular (via WhatsApp, Telegram ou cabo USB):
   - `RAIZ_Cliente.apk`
   - `RAIZ_Vendedor.apk`
   - `RAIZ_Entregador.apk`
3. Toque no arquivo para instalar no seu aparelho!

---

## 🗄️ Banco de Dados PostgreSQL Online (Supabase)

O ecossistema já funciona perfeitamente no modo local (`localStorage`), mas também possui integração nativa completa com o **PostgreSQL na nuvem via Supabase**.

Para conectar o seu próprio banco de dados na nuvem:
1. Abra o arquivo [`LEIAME_BANCO_DE_DADOS.md`](../LEIAME_BANCO_DE_DADOS.md).
2. Siga o passo a passo com o script [`database/00_SETUP_COMPLETO_ECOSSISTEMA.sql`](../database/00_SETUP_COMPLETO_ECOSSISTEMA.sql).
3. Insira sua URL e Anon Key no modal do sistema (ícone ⚙️ no topo).

---

Equipe RAIZ — Desenvolvido com carinho para o ecossistema botânico. 🌿
