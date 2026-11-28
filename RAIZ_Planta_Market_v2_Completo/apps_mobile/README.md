## Execução conectada ao Supabase

Copie env/exemplo.json para env/local.json e preencha a URL e a chave pública do mesmo projeto usado pelo site. Dentro da pasta do aplicativo, execute:

```powershell
flutter pub get
flutter run --dart-define-from-file=../env/local.json
```

O modo conectado é o padrão. Cliente inclui catálogo, favoritos, carrinho, endereço, checkout e ações de pedido. Vendedor inclui consulta de loja e pedidos, edição de produtos, preparo e cancelamento. Entregador inclui disponibilidade, ofertas e etapas da corrida. Admin tem um projeto Android e consulta solicitações. As operações dependem das RPCs instaladas no Supabase. Cadastro, recuperação de senha e candidatura de parceiros seguem pendentes. Os fluxos novos precisam de teste em aparelho.

As descrições abaixo são da versão demonstrativa anterior, acessível com DEMO_MODE=true.

# 📱 Aplicativos Móveis Nativos em Flutter (Dart) — RAIZ v5.0

Esta pasta contém o código-fonte nativo dos **4 aplicativos** desenvolvidos em **Flutter 3** com arquitetura desacoplada, integração ao PostgreSQL / Supabase e API REST com RBAC:

1. **`app_cliente/` (UC)**: Aplicativo mobile do Cliente comprador.
   - Catálogo botânico com visualização de cards, fotos e especificações de iluminação/rega;
   - Carrinho lateral interativo com cálculo de frete e total dinâmico;
   - Checkout com opções de Cartão, Pix e Boleto;
   - Timeline de rastreamento com atualização em tempo real.

2. **`app_vendedor/` (UP)**: Aplicativo mobile do Produtor / Lojista (Flora Verde).
   - Dashboard de faturamento, vendas do dia e métricas de desempenho;
   - Gestão completa de produtos (CRUD: cadastrar espécie, alterar preço, pausar estoque);
   - Separação e controle de etapas de pedidos com despacho para entrega.

3. **`app_entregador/` (UE)**: Aplicativo mobile do Entregador Parceiro (Lucas Motoboy).
   - Chave Online/Offline para recebimento de corridas;
   - Rota no mapa vetorial com marcadores de coleta e destino;
   - Checklists de segurança no transporte de plantas delicadas;
   - Extrato da carteira digital com solicitação de repasse Pix.

4. **`app_admin/` (UA)**: Aplicativo mobile do Administrador e Governança (Helena Martins).
   - Dashboard 360° com GMV, total de pedidos, base de usuários e bloqueios RBAC;
   - Gestão completa de usuários e parceiros (CRUD);
   - Moderação de catálogo e central de mediação de disputas (CRUD);
   - Auditoria de segurança e logs de controle de acesso RBAC (HTTP 200 / 401 / 403).

---

## 🛠️ Como Executar os Apps Flutter

Para rodar qualquer um dos 4 aplicativos no emulador ou dispositivo físico conectado:

```bash
# 1. Navegue até o aplicativo desejado:
cd app_cliente      # ou app_vendedor, app_entregador, app_admin

# 2. Baixe as dependências:
flutter pub get

# 3. Inicie no emulador ou aparelho:
flutter run
```

---

> [!TIP]
> Se você deseja testar imediatamente no celular sem compilar código, basta iniciar o servidor (`INICIAR_PROJETO.bat` ou `INICIAR_ECOSSISTEMA_COMPLETO.bat`) e escanear o **QR Code Mobile (`📲 Celular`)** na barra superior do sistema, ou instalar os `.apk` disponíveis em [`../APKs_Android/`](../APKs_Android/).
