part of 'raiz_online.dart';

const _catalogColumns =
    'id,nome,vendedor_nome,categoria,preco,estoque,descricao,cuidados,porte,fragil,loja_id';

_Entry _catalogEntry(Map<String, dynamic> row) => _Entry(
  id: row['id'] as int,
  title: row['nome'] as String,
  details: row['vendedor_nome'] as String? ?? '',
  category: row['categoria'] as String?,
  price: row['preco'] as num?,
  stock: row['estoque'] as int?,
  description: row['descricao'] as String?,
  care: row['cuidados'] as String?,
  size: row['porte'] as String?,
  fragile: row['fragil'] == true,
  storeId: row['loja_id'] as int?,
);

bool _isPaymentSection(_Section section) => switch (section) {
  _Section.compras ||
  _Section.vendas ||
  _Section.administracaoPedidos ||
  _Section.financeiroVendedor ||
  _Section.financeiroAdmin => true,
  _ => false,
};

bool _hasJourneyPanel(_Section section) => switch (section) {
  _Section.visaoVendedor ||
  _Section.visaoAdmin ||
  _Section.relatorios ||
  _Section.carteira ||
  _Section.financeiroVendedor ||
  _Section.financeiroAdmin ||
  _Section.privacidade => true,
  _ => false,
};

String _brl(num value) {
  final parts = value.toStringAsFixed(2).split('.');
  final integer = parts.first.replaceAllMapped(
    RegExp(r'(?<=[0-9])(?=(?:[0-9]{3})+$)'),
    (_) => '.',
  );
  return 'R\$ $integer,${parts.last}';
}

extension _Journeys on _WorkspaceState {
  void _goToSection(_Section section) =>
      _reload(tab: _sections.indexOf(section), page: 0);

  Future<void> _showOrderItems(int orderId, bool seller) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('Pedido #$orderId')),
          body: _NativeJourneyPage(
            title: 'Itens do pedido',
            load: () async {
              final rows = await widget.db
                  .from(
                    seller ? 'vendedor_itens_pedido' : 'cliente_itens_pedido',
                  )
                  .select(
                    seller
                        ? 'produto_nome,quantidade'
                        : 'produto_nome,quantidade,preco_unitario',
                  )
                  .eq('pedido_id', orderId)
                  .order('id')
                  .timeout(const Duration(seconds: 12));
              if (rows.isEmpty) return [const Text('Nenhum item encontrado.')];
              return [
                for (final row in rows)
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(row['produto_nome'] as String? ?? 'Produto'),
                      subtitle: Text('${row['quantidade']} un.'),
                      trailing: row['preco_unitario'] is num
                          ? Text(_brl(row['preco_unitario'] as num))
                          : null,
                    ),
                  ),
              ];
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showProduct(_Entry product) async {
    final id = product.id;
    if (id == null) return;
    final buy = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          appBar: AppBar(title: const Text('Produto')),
          body: _NativeJourneyPage(
            title: product.title,
            subtitle: product.details.isEmpty
                ? null
                : 'Vendido por ${product.details}',
            load: () async {
              final category =
                  _WorkspaceState._categories.containsKey(product.category)
                  ? product.category
                  : 'plantas';
              final available =
                  (product.stock ?? 0) > 0 && product.storeId != null;
              return [
                Card(
                  color: RaizColors.subtle,
                  margin: EdgeInsets.zero,
                  child: Image.asset(
                    'assets/catalog-$category.png',
                    package: 'raiz_online',
                    height: 232,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
                Text(
                  _brl(product.price ?? 0),
                  style: Theme.of(pageContext).textTheme.headlineMedium,
                ),
                Text(
                  available
                      ? '${product.stock} unidade(s) disponível(is)'
                      : 'Produto indisponível',
                ),
                if (product.storeId case final store?)
                  OutlinedButton(
                    onPressed: () => _showStore(store, product.details),
                    child: const Text('Ver perfil do vendedor'),
                  ),
                FilledButton(
                  onPressed: available
                      ? () => Navigator.pop(pageContext, true)
                      : null,
                  child: const Text('Comprar agora'),
                ),
                OutlinedButton(
                  onPressed: available
                      ? () => Navigator.pop(pageContext, false)
                      : null,
                  child: const Text('Adicionar ao carrinho'),
                ),
                Text(
                  'Sobre o produto',
                  style: Theme.of(pageContext).textTheme.titleLarge,
                ),
                Text(
                  product.description ??
                      'O vendedor ainda não adicionou uma descrição.',
                ),
                Text(
                  'Cuidados',
                  style: Theme.of(pageContext).textTheme.titleLarge,
                ),
                Text(
                  product.care ??
                      'Consulte a loja sobre os cuidados deste produto.',
                ),
                if (product.size case final size? when size.isNotEmpty)
                  Text('Porte: $size'),
                if (product.fragile)
                  const Text('Produto frágil: transporte com cuidado.'),
              ];
            },
          ),
        ),
      ),
    );
    if (!mounted || buy == null) return;
    final added = await _quantity(
      id,
      _guestCart[id]?.quantity ?? 1,
      guestProduct: _guest ? product : null,
      removing: false,
    );
    if (!mounted || !added || !buy) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _goToSection(_Section.carrinho);
    await _checkout();
  }

  Future<void> _showStore(int id, String name) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Loja na RAIZ')),
          body: _NativeJourneyPage(
            title: name.isEmpty ? 'Loja RAIZ' : name,
            subtitle: 'Produtos da loja',
            load: () async {
              final products = <_Entry>[];
              for (var offset = 0; ; offset += 100) {
                final rows = await widget.db
                    .from('cliente_produtos')
                    .select(_catalogColumns)
                    .eq('loja_id', id)
                    .eq('ativo', true)
                    .order('id')
                    .range(offset, offset + 99)
                    .timeout(const Duration(seconds: 12));
                products.addAll(rows.map(_catalogEntry));
                if (rows.length < 100) break;
              }
              if (products.isEmpty)
                return [const Text('Nenhum anúncio ativo.')];
              return [
                for (final product in products)
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(product.title),
                      subtitle: Text(_brl(product.price ?? 0)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showProduct(product),
                    ),
                  ),
              ];
            },
          ),
        ),
      ),
    );
  }

  Widget _journeyMobileNav() => Material(
    color: RaizColors.card,
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          spacing: 8,
          children: [
            for (final (index, section) in _sections.indexed)
              ChoiceChip(
                selected: _tab == index,
                showCheckmark: false,
                selectedColor: RaizColors.deep,
                avatar: Icon(
                  section.icon,
                  size: 18,
                  color: _tab == index ? Colors.white : RaizColors.deep,
                ),
                label: Text(
                  _navigationLabel(section),
                  style: TextStyle(
                    color: _tab == index ? Colors.white : RaizColors.deep,
                  ),
                ),
                onSelected: (_) => _goToSection(section),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _journeyPanel(_Section section) => switch (section) {
    _Section.financeiroVendedor || _Section.financeiroAdmin => _FinancePage(
      key: ValueKey(_data),
      fetch: () => _loadFinance(section.view!),
      onPlanPayment: _planPayment,
      onPlanSettlement: section == _Section.financeiroAdmin
          ? _planSettlement
          : null,
      onPrepare: section == _Section.financeiroVendedor
          ? (id) => _confirmOrder('Iniciar preparo', 'raiz_preparo', id)
          : null,
    ),
    _ => _NativeJourneyPage(
      key: ValueKey(_data),
      title: section.label,
      subtitle: section.description,
      alwaysVisible: section == _Section.privacidade
          ? _privacyDocuments()
          : const [],
      load: switch (section) {
        _Section.visaoVendedor => () => _overview(false),
        _Section.visaoAdmin => () => _overview(true),
        _Section.relatorios => _salesReport,
        _Section.carteira => _wallet,
        _Section.privacidade => _privacy,
        _ => throw StateError('Seção indisponível'),
      },
    ),
  };

  Future<int> _count(String view, [Map<String, Object> filters = const {}]) {
    var query = widget.db.from(view).count(CountOption.exact);
    for (final filter in filters.entries) {
      query = query.eq(filter.key, filter.value);
    }
    return query.timeout(const Duration(seconds: 12));
  }

  Future<List<Widget>> _overview(bool admin) async {
    final metrics = admin
        ? [
            (
              'Pedidos do marketplace',
              _Section.administracaoPedidos,
              _count('cliente_pedidos'),
            ),
            (
              'Entregas em andamento',
              _Section.administracaoEntregas,
              _count('entregador_corridas', {'status': 'Em andamento'}),
            ),
            (
              'Produtos ativos',
              _Section.moderacao,
              _count('cliente_produtos', {'ativo': true}),
            ),
          ]
        : [
            (
              'Pedidos para preparar',
              _Section.vendas,
              _count('vendedor_pedidos', {'status': 'Pendente'}),
            ),
            (
              'Produtos ativos',
              _Section.produtos,
              _count('vendedor_produtos', {'ativo': true}),
            ),
            (
              'Ativos sem estoque',
              _Section.produtos,
              _count('vendedor_produtos', {'ativo': true, 'estoque': 0}),
            ),
            (
              'Produtos cadastrados',
              _Section.produtos,
              _count('vendedor_produtos'),
            ),
          ];
    return [
      ...await Future.wait([
        for (final (label, destination, value) in metrics)
          value.then((total) => _metric(label, '$total', destination)),
      ]),
      if (admin)
        _metric(
          'Cadastros de parceiros',
          'Ver solicitações',
          _Section.solicitacoes,
        )
      else
        _metric('Vendas e relatórios', 'Ver registros', _Section.relatorios),
    ];
  }

  Widget _metric(String name, String value, [_Section? destination]) => Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      onTap: destination == null ? null : () => _goToSection(destination),
      leading: destination == null ? null : Icon(destination.icon),
      title: Text(name),
      subtitle: Text(value, style: Theme.of(context).textTheme.titleLarge),
      trailing: destination == null ? null : const Icon(Icons.chevron_right),
    ),
  );

  Future<List<Widget>> _salesReport() async {
    final days = <String, num>{};
    num total = 0;
    for (var offset = 0; ; offset += 200) {
      final rows = await widget.db
          .from('vendedor_vendas_diarias')
          .select('id,data_referencia,valor')
          .order('id', ascending: true)
          .range(offset, offset + 199)
          .timeout(const Duration(seconds: 12));
      for (final row in rows) {
        final amount = row['valor'] as num? ?? 0;
        total += amount;
        if (row['data_referencia'] case final String date) {
          days.update(date, (sum) => sum + amount, ifAbsent: () => amount);
        }
      }
      if (rows.length < 200) break;
    }
    if (!mounted) return [];
    final dates = days.keys.toList()..sort();
    final recent = dates.reversed.take(7).toList().reversed;
    final highest = recent.fold<num>(
      1,
      (highest, date) => max(highest, days[date]!),
    );
    return [
      _metric('Total registrado', _brl(total)),
      _metric('Dias com registro', '${days.length}'),
      Text('Vendas por dia', style: Theme.of(context).textTheme.titleLarge),
      if (days.isEmpty) const Text('Ainda não há registros de vendas.'),
      for (final date in recent)
        ListTile(
          title: Text(
            MaterialLocalizations.of(context)
                .formatCompactDate(DateTime.parse(date)),
          ),
          subtitle: LinearProgressIndicator(
            value: (days[date]! / highest).clamp(0, 1).toDouble(),
          ),
          trailing: Text(_brl(days[date]!)),
        ),
    ];
  }

  Future<List<Widget>> _wallet() async {
    final (profiles, rows) = await (
      widget.db
          .from('entregador_perfil')
          .select('saldo_carteira,ganhos_hoje')
          .limit(1)
          .timeout(const Duration(seconds: 12)),
      widget.db
          .from('entregador_extrato')
          .select('descricao,valor,status,data_formatada')
          .order('id')
          .limit(100)
          .timeout(const Duration(seconds: 12)),
    ).wait;
    if (!mounted) return [];
    final profile = profiles.firstOrNull;
    return [
      if (profile != null) ...[
        _metric('Saldo registrado', _brl(profile['saldo_carteira'] as num)),
        _metric('Ganhos de hoje', _brl(profile['ganhos_hoje'] as num)),
      ],
      Text('Movimentações', style: Theme.of(context).textTheme.titleLarge),
      if (rows.isEmpty) const Text('Sua carteira ainda não tem movimentações.'),
      for (final row in rows)
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(row['descricao'].toString()),
            subtitle: Text('${row['data_formatada']} · ${row['status']}'),
            trailing: Text(_brl(row['valor'] as num)),
          ),
        ),
    ];
  }

  List<Widget> _privacyDocuments() => [
    OutlinedButton(
      onPressed: () => _showLegalDocument(context, 'Termos de uso', 'termos'),
      child: const Text('Termos de uso'),
    ),
    OutlinedButton(
      onPressed: () =>
          _showLegalDocument(context, 'Política de privacidade', 'privacidade'),
      child: const Text('Política de privacidade'),
    ),
  ];

  Future<PostgrestList?> _readPrivacy(
    String label,
    Future<PostgrestList> query,
  ) async {
    try {
      return await query.timeout(const Duration(seconds: 12));
    } catch (error) {
      _logOptionalQuery(label, error);
      return null;
    }
  }

  Future<List<Widget>> _privacy() async {
    if (_guest) {
      return [
        const Text('Entre para gerenciar os dados da sua conta.'),
        FilledButton(onPressed: widget.onLogin, child: const Text('Entrar')),
      ];
    }
    final user = widget.db.auth.currentUser;
    if (user == null) return [];
    final (accepted, requests) = await (
      _readPrivacy(
        'aceite dos termos',
        widget.db
            .from('raiz_aceites')
            .select('versao')
            .eq('usuario_id', user.id)
            .eq('versao', _termsVersion)
            .limit(1),
      ),
      _readPrivacy(
        'solicitação de exclusão',
        widget.db
            .from('raiz_solicitacoes_privacidade')
            .select('id,status')
            .eq('usuario_id', user.id)
            .order('created_at', ascending: false)
            .limit(1),
      ),
    ).wait;
    if (!mounted) return [];
    return [
      _metric('Conta de ${widget.role.label}', user.email ?? ''),
      if (accepted == null)
        const Text('Não foi possível consultar o aceite dos termos.'),
      if (accepted?.isNotEmpty == true)
        const Text('Aceite dos termos registrado.')
      else
        FilledButton(
          onPressed: () async {
            if (!await _confirmAdmin(
                  'Registrar aceite?',
                  'Confirme que leu os termos de uso e a política de privacidade.',
                ) ||
                !mounted)
              return;
            await _save(
              () => _rpc('raiz_aceitar_termos', {'p_versao': _termsVersion}),
              success: 'Aceite registrado.',
            );
          },
          child: const Text('Aceitar termos de uso'),
        ),
      if (requests == null)
        const Text(
          'Não foi possível consultar o andamento da solicitação de exclusão.',
        ),
      if (requests?.firstOrNull case final request?)
        _metric(
          'Solicitação de exclusão',
          '${request['status']} · Protocolo ${request['id']}',
        ),
      OutlinedButton(
        onPressed: _requestDeletion,
        child: const Text('Solicitar exclusão da conta'),
      ),
      if (accepted == null || requests == null)
        TextButton(
          onPressed: _reload,
          child: const Text('Recarregar dados da conta'),
        ),
      OutlinedButton(
        onPressed: widget.onLogout,
        child: const Text('Sair da conta'),
      ),
    ];
  }

  Future<void> _requestDeletion() async {
    const phrase = 'EXCLUIR MINHA CONTA';
    final answer = await _formFields(
      'Solicitar exclusão',
      ['Digite $phrase'],
      [''],
      (_, value) => value == phrase ? null : 'Digite a frase de confirmação.',
    );
    if (answer == null || !mounted) return;
    await _save(
      () => _rpc('raiz_solicitar_exclusao', {'p_confirmacao': phrase}),
      success: 'Solicitação de exclusão registrada.',
    );
  }
}

Future<void> _showLegalDocument(
  BuildContext context,
  String title,
  String asset,
) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _NativeJourneyPage(
          title: title,
          subtitle: 'Versão de 23 de novembro de 2026',
          load: () async {
            final data = await rootBundle.loadString(
              'packages/raiz_online/assets/$asset.txt',
            );
            if (!context.mounted) return [];
            return [
              for (final block in data.trim().split(RegExp(r'\r?\n\r?\n')))
                if (block.startsWith('## '))
                  Text(
                    block.substring(3),
                    style: Theme.of(context).textTheme.titleLarge,
                  )
                else
                  SelectableText(block),
            ];
          },
        ),
      ),
    ),
  );
}

class _NativeJourneyPage extends StatefulWidget {
  const _NativeJourneyPage({
    required this.title,
    this.subtitle,
    this.alwaysVisible = const [],
    required this.load,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> alwaysVisible;
  final Future<List<Widget>> Function() load;

  @override
  State<_NativeJourneyPage> createState() => _NativeJourneyPageState();
}

class _NativeJourneyPageState extends State<_NativeJourneyPage> {
  late Future<List<Widget>> _content = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Widget>>(
    future: _content,
    builder: (context, snapshot) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 888),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (widget.subtitle case final subtitle?) Text(subtitle),
            const SizedBox(height: 16),
            for (final child in widget.alwaysVisible)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
            if (snapshot.connectionState != ConnectionState.done)
              const LinearProgressIndicator()
            else if (snapshot.hasError) ...[
              const Text('Não foi possível carregar esta seção.'),
              OutlinedButton(
                onPressed: () => setState(() => _content = widget.load()),
                child: const Text('Tentar novamente'),
              ),
            ] else
              for (final child in snapshot.requireData)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: child,
                ),
          ],
        ),
      ),
    ),
  );
}
