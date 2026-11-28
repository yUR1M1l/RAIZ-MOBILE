import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raiz_ui/raiz_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'registration.dart';
part 'journeys.dart';
part 'finance.dart';

enum RaizRole {
  cliente('Cliente'),
  vendedor('Vendedor'),
  entregador('Entregador'),
  admin('Administrador');

  const RaizRole(this.label);
  final String label;
}

Future<void> runRaiz(RaizRole role, {required Widget demo}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('DEMO_MODE')) {
    runApp(demo);
    return;
  }
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || key.isEmpty) {
    runApp(
      _shell(
        role,
        const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Configure o Supabase com --dart-define-from-file.'),
            ),
          ),
        ),
      ),
    );
    return;
  }
  try {
    await Supabase.initialize(url: url, publishableKey: key);
  } catch (_) {
    runApp(
      _shell(
        role,
        const Scaffold(
          body: Center(child: Text('Não foi possível iniciar a conexão RAIZ.')),
        ),
      ),
    );
    return;
  }
  runApp(_shell(role, _SessionGate(role: role, db: Supabase.instance.client)));
}

MaterialApp _shell(RaizRole role, Widget home) => MaterialApp(
  title: 'RAIZ ${role.label}',
  debugShowCheckedModeBanner: false,
  theme: buildRaizTheme(),
  home: home,
);

enum _ClientLogin { voluntary, checkout }

class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.role, required this.db});
  final RaizRole role;
  final SupabaseClient db;

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final StreamSubscription<AuthState> _subscription;
  String? _message;
  String? _authorizedUser;
  bool _checking = true;
  bool _submitting = false;
  bool _showPassword = false;
  _ClientLogin? _clientLogin;
  bool _resumeCheckout = false;
  bool _registering = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _subscription = widget.db.auth.onAuthStateChange.listen(
      (event) {
        if (event.event != AuthChangeEvent.initialSession) {
          unawaited(_check());
        }
      },
      onError: (Object error) {
        if (!mounted) return;
        ++_revision;
        setState(() {
          _authorizedUser = null;
          _checking = false;
          _message = 'Não foi possível validar a sessão. Entre novamente.';
        });
      },
    );
    unawaited(_check());
  }

  Future<void> _check() async {
    final revision = ++_revision;
    final user = widget.db.auth.currentSession?.user.id;
    if (user == null) {
      setState(() {
        _authorizedUser = null;
        _checking = false;
        _resumeCheckout = false;
      });
      return;
    }
    setState(() {
      if (_authorizedUser != user) _authorizedUser = null;
      _checking = true;
    });
    String? error;
    try {
      final role = await widget.db
          .rpc('raiz_acesso')
          .timeout(const Duration(seconds: 12));
      if (role != widget.role.name) {
        error = role == 'cliente' && _isPartner(widget.role)
            ? await _partnerRegistrationStatus(widget.db, widget.role, user)
            : role == 'inativo'
            ? 'Sua conta está inativa.'
            : 'Esta conta não tem acesso ao perfil ${widget.role.label}.';
      }
    } catch (_) {
      error = 'Não foi possível verificar seu acesso. Tente novamente.';
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _authorizedUser = error == null ? user : null;
      if (error == null) {
        if (_clientLogin != null) {
          _resumeCheckout = _clientLogin == _ClientLogin.checkout;
        }
        _clientLogin = null;
        _registering = false;
      }
      _message = error;
      _checking = false;
    });
  }

  Future<void> _signIn() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await widget.db.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (mounted) _password.clear();
    } on AuthException {
      if (mounted)
        setState(
          () => _message = 'Não foi possível entrar. Confira seu e-mail, sua senha e a confirmação da conta.',
        );
    } catch (_) {
      if (mounted)
        setState(
          () => _message = 'Não foi possível conectar. Tente novamente.',
        );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.db.auth.signOut();
    } catch (_) {
      if (mounted)
        setState(
          () =>
              _message = 'Não foi possível encerrar a sessão. Tente novamente.',
        );
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == RaizRole.cliente) {
      final registering = _registering;
      return PopScope(
        canPop: _clientLogin == null || registering,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !registering) _closeClientLogin();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Offstage(
              offstage: _clientLogin != null,
              child: _Workspace(
                role: widget.role,
                db: widget.db,
                onLogout: _signOut,
                authorizedUser: _authorizedUser,
                resumeCheckout: _resumeCheckout,
                onLogin: () => _openClientLogin(_ClientLogin.voluntary),
                onPurchaseLogin: () => _openClientLogin(_ClientLogin.checkout),
                message: _authorizedUser == null ? null : _message,
              ),
            ),
            if (_clientLogin != null) _loginScreen(),
          ],
        ),
      );
    }
    final user = _authorizedUser;
    if (user != null) {
      return _Workspace(
        key: ValueKey(user),
        role: widget.role,
        db: widget.db,
        onLogout: _signOut,
        message: _message,
      );
    }
    return _loginScreen();
  }

  void _openClientLogin(_ClientLogin reason) {
    setState(() {
      _clientLogin = reason;
      _resumeCheckout = false;
      if (widget.db.auth.currentSession == null) _message = null;
    });
  }

  void _closeClientLogin() {
    if (_clientLogin == null || _submitting) return;
    _password.clear();
    setState(() {
      _clientLogin = null;
      _registering = false;
    });
  }

  Widget _loginScreen() {
    if (_registering) {
      return _Registration(
        db: widget.db,
        role: widget.role,
        onFinished: (email, message) => setState(() {
          _registering = false;
          if (email != null) _email.text = email;
          if (message != null) _message = message;
        }),
      );
    }
    final hasSession = widget.db.auth.currentSession != null;
    return Scaffold(
      appBar: AppBar(
        leading: _clientLogin != null
            ? BackButton(onPressed: _closeClientLogin)
            : null,
        title: const RaizAppBarTitle(
          title: 'RAIZ',
          subtitle: 'Marketplace de Plantas',
        ),
      ),
      body: SafeArea(
        child: _AccessLayout(
          children: [
            Text(
              _clientLogin == _ClientLogin.checkout
                  ? 'Entre para continuar sua compra'
                  : 'Entre na sua conta',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            if (_checking) const LinearProgressIndicator(),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(message, semanticsLabel: message),
              ),
            if (!_checking && hasSession) ...[
              OutlinedButton(
                onPressed: _check,
                child: const Text('Verificar acesso'),
              ),
              TextButton(
                onPressed: _signOut,
                child: const Text('Sair desta conta'),
              ),
            ],
            if (!_checking && !hasSession)
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (value) =>
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(value?.trim() ?? '')
                          ? null
                          : 'Informe um e-mail válido.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Ocultar senha'
                              : 'Mostrar senha',
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      obscureText: !_showPassword,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Informe a senha.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _submitting ? null : _signIn,
                      child: Text(_submitting ? 'Entrando…' : 'Entrar'),
                    ),
                    if (widget.role != RaizRole.admin)
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                _password.clear();
                                _message = null;
                                _registering = true;
                              }),
                        child: const Text('Criar cadastro'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _CatalogOrder {
  recent('Mais recentes'),
  lowest('Menor preço'),
  highest('Maior preço');

  const _CatalogOrder(this.label);
  final String label;
}

enum _Section {
  catalogo(
    'Catálogo',
    Icons.storefront_outlined,
    'cliente_produtos',
    _catalogColumns,
    'nome',
    ['vendedor_nome'],
    'id',
  ),
  carrinho(
    'Carrinho',
    Icons.shopping_cart_outlined,
    'cliente_carrinho',
    'produto_id,quantidade',
    'produto_id',
    ['quantidade'],
    'produto_id',
  ),
  favoritos(
    'Favoritos',
    Icons.favorite_border,
    'cliente_favoritos',
    'produto_id',
    'produto_id',
    [],
    'produto_id',
  ),
  endereco(
    'Perfil',
    Icons.person_outline,
    'cliente_usuarios',
    'id,endereco,nome,telefone',
    'endereco',
    [],
    'id',
  ),
  compras(
    'Pedidos',
    Icons.receipt_long_outlined,
    'cliente_pedidos',
    'id,status,total',
    'id',
    ['status', 'total'],
    'id',
  ),
  loja(
    'Loja',
    Icons.store_outlined,
    'vendedor_lojas',
    'nome,endereco,horario_funcionamento',
    'nome',
    ['endereco', 'horario_funcionamento'],
    'nome',
  ),
  visaoVendedor(
    'Visão geral',
    Icons.space_dashboard_outlined,
    null,
    '',
    '',
    [],
    '',
  ),
  relatorios('Vendas e relatórios', Icons.bar_chart, null, '', '', [], ''),
  financeiroVendedor(
    'Financeiro',
    Icons.payments_outlined,
    'vendedor_pedidos',
    'id,status,total',
    'id',
    ['status', 'total'],
    'id',
  ),
  financeiroAdmin(
    'Financeiro',
    Icons.payments_outlined,
    'cliente_pedidos',
    'id,status,total',
    'id',
    ['status', 'total'],
    'id',
  ),
  carteira(
    'Carteira',
    Icons.account_balance_wallet_outlined,
    null,
    '',
    '',
    [],
    '',
  ),
  privacidade('Privacidade', Icons.privacy_tip_outlined, null, '', '', [], ''),
  visaoAdmin(
    'Visão geral',
    Icons.space_dashboard_outlined,
    null,
    '',
    '',
    [],
    '',
  ),
  produtos(
    'Produtos',
    Icons.inventory_2_outlined,
    'vendedor_produtos',
    'id,nome,categoria,preco,estoque,ativo,descricao',
    'nome',
    ['preco', 'estoque', 'ativo'],
    'id',
  ),
  vendas(
    'Pedidos',
    Icons.receipt_long_outlined,
    'vendedor_pedidos',
    'id,status,total',
    'id',
    ['status', 'total'],
    'id',
  ),
  disponibilidade(
    'Disponibilidade',
    Icons.power_settings_new,
    'entregador_perfil',
    'nome,veiculo,online',
    'nome',
    ['veiculo'],
    'nome',
  ),
  ofertas('Ofertas', Icons.local_shipping_outlined, null, '', 'coleta_loja', [
    'item_descricao',
    'valor',
  ], ''),
  corridas(
    'Corridas',
    Icons.two_wheeler_outlined,
    'entregador_corridas',
    'id,status,etapa_atual,coleta_loja,coleta_endereco,entrega_endereco,item_descricao,valor',
    'coleta_loja',
    [
      'status',
      'item_descricao',
      'valor',
      'coleta_endereco',
      'entrega_endereco',
    ],
    'id',
  ),
  historico(
    'Histórico',
    Icons.history,
    'entregador_historico',
    'corrida_id,status,data_formatada',
    'corrida_id',
    ['status', 'data_formatada'],
    'corrida_id',
  ),
  solicitacoes('Candidaturas', Icons.assignment_outlined, null, '', 'perfil', [
    'status',
  ], ''),
  usuarios('Usuários', Icons.people_outline, null, '', 'email', ['perfil'], ''),
  administracaoPedidos(
    'Pedidos',
    Icons.receipt_long_outlined,
    'cliente_pedidos',
    'id,status,total',
    'id',
    ['status', 'total'],
    'id',
  ),
  administracaoEntregas(
    'Entregas',
    Icons.local_shipping_outlined,
    'entregador_corridas',
    'id,status',
    'id',
    ['status'],
    'id',
  ),
  moderacao(
    'Moderação',
    Icons.inventory_2_outlined,
    'cliente_produtos',
    'id,nome,vendedor_nome,ativo',
    'nome',
    ['vendedor_nome'],
    'id',
  ),
  exclusoes(
    'Exclusões',
    Icons.person_remove_outlined,
    'raiz_solicitacoes_privacidade',
    'id,status,created_at',
    'id',
    ['status', 'created_at'],
    'id',
  ),
  eventos(
    'Eventos',
    Icons.history,
    'raiz_eventos_operacao',
    'id,evento,area,referencia,created_at',
    'evento',
    ['area', 'referencia', 'created_at'],
    'id',
  );

  const _Section(
    this.label,
    this.icon,
    this.view,
    this.columns,
    this.title,
    this.details,
    this.order,
  );
  final String label;
  final IconData icon;
  final String? view;
  final String columns;
  final String title;
  final List<String> details;
  final String order;
}

class _Workspace extends StatefulWidget {
  const _Workspace({
    required this.role,
    required this.db,
    required this.onLogout,
    this.message,
    this.authorizedUser,
    this.onPurchaseLogin,
    this.onLogin,
    this.resumeCheckout = false,
    super.key,
  });
  final RaizRole role;
  final SupabaseClient db;
  final Future<void> Function() onLogout;
  final String? message;
  final String? authorizedUser;
  final VoidCallback? onPurchaseLogin;
  final VoidCallback? onLogin;
  final bool resumeCheckout;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  int _tab = 0;
  int _page = 0;
  bool _saving = false;
  String _candidateStatus = 'Pendente';
  String _userSearch = '';
  bool _catalogFiltersExpanded = true;
  late Future<List<_Entry>> _data;
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  String _search = '';
  String? _category;
  _CatalogOrder _catalogOrder = _CatalogOrder.recent;
  final _guestCart = <int, _Entry>{};
  final _guestFavorites = <int, _Entry>{};

  bool get _guest =>
      widget.role == RaizRole.cliente &&
      (widget.authorizedUser == null ||
          widget.authorizedUser != widget.db.auth.currentUser?.id);

  @override
  void didUpdateWidget(covariant _Workspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.authorizedUser == oldWidget.authorizedUser) return;
    _page = 0;
    _data = _fetch();
    if (widget.resumeCheckout &&
        !_guest &&
        _guestCart.isNotEmpty &&
        _sections[_tab] == _Section.carrinho) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_checkout());
      });
    }
  }

  static const _categories = {
    'plantas': 'Plantas',
    'vasos': 'Vasos',
    'insumos': 'Insumos',
    'ferramentas': 'Ferramentas',
  };

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _applySearch() {
    _searchTimer?.cancel();
    final search = _searchController.text.trim();
    if (search == _search || _sections[_tab] != _Section.catalogo) return;
    _search = search;
    _reload(page: 0);
  }

  List<_Section> get _sections => switch (widget.role) {
    RaizRole.cliente => [
      _Section.catalogo,
      _Section.favoritos,
      _Section.carrinho,
      _Section.compras,
      _Section.endereco,
      _Section.privacidade,
    ],
    RaizRole.vendedor => [
      _Section.visaoVendedor,
      _Section.vendas,
      _Section.financeiroVendedor,
      _Section.produtos,
      _Section.loja,
      _Section.relatorios,
      _Section.privacidade,
    ],
    RaizRole.entregador => [
      _Section.disponibilidade,
      _Section.ofertas,
      _Section.corridas,
      _Section.historico,
      _Section.carteira,
      _Section.privacidade,
    ],
    RaizRole.admin => [
      _Section.solicitacoes,
      _Section.visaoAdmin,
      _Section.usuarios,
      _Section.administracaoPedidos,
      _Section.administracaoEntregas,
      _Section.financeiroAdmin,
      _Section.moderacao,
      _Section.exclusoes,
      _Section.eventos,
      _Section.privacidade,
    ],
  };

  @override
  void initState() {
    super.initState();
    _data = _fetch();
  }

  Future<List<_Entry>> _fetch() async {
    final section = _sections[_tab];
    if (_hasJourneyPanel(section)) return [];
    if (_guest && section != _Section.catalogo) {
      return switch (section) {
        _Section.carrinho => _guestCart.values.toList(),
        _Section.favoritos => _guestFavorites.values.toList(),
        _ => [],
      };
    }
    final page = _page;
    final view = section.view;
    final Object? result;
    if (section == _Section.ofertas) {
      result = await _fetchOffers(page);
    } else if (section == _Section.usuarios) {
      result = await _adminUsers(page);
    } else if (view == null) {
      final response = await _rpc('raiz_cadastros_listar', {
        'p_status': _candidateStatus,
        'p_pagina': page,
      });
      result = (response as Map)['itens'];
    } else {
      Future<Object?> load(String columns) async {
        var query = widget.db.from(view).select(columns);
        if (section == _Section.exclusoes)
          query = query.neq('status', 'Concluída');
        if (section == _Section.catalogo) {
          query = query.eq('ativo', true);
          if (_category case final category?)
            query = query.eq('categoria', category);
          if (_search.isNotEmpty) {
            final term = _search
                .replaceAll(r'\', r'\\')
                .replaceAll('%', r'\%')
                .replaceAll('_', r'\_')
                .replaceAll('*', r'\*');
            final pattern = jsonEncode('%$term%');
            query = query.or(
              'nome.ilike.$pattern,vendedor_nome.ilike.$pattern',
            );
          }
          final order = _catalogOrder;
          return (order == _CatalogOrder.recent
                  ? query.order('id', ascending: false)
                  : query
                        .order(
                          'preco',
                          ascending: order == _CatalogOrder.lowest,
                        )
                        .order('id'))
              .range(page * 12, page * 12 + 11)
              .timeout(const Duration(seconds: 12));
        }
        return query
            .order(section.order)
            .range(page * 12, page * 12 + 11)
            .timeout(const Duration(seconds: 12));
      }

      result = await load(section.columns);
    }
    final records = (result as List).cast<Map<String, dynamic>>();
    if (section == _Section.catalogo) {
      return records.map(_catalogEntry).toList(growable: false);
    }
    final products = <int, String>{};
    if ((section == _Section.carrinho || section == _Section.favoritos) &&
        records.isNotEmpty) {
      final data = await widget.db
          .from('cliente_produtos')
          .select('id,nome')
          .inFilter('id', records.map((row) => row['produto_id']).toList())
          .timeout(const Duration(seconds: 12));
      for (final product in data) {
        products[product['id'] as int] = product['nome'] as String;
      }
    }
    final (payments, receipts) = await (
      _payments(section, records.isNotEmpty),
      _receipts(section, records),
    ).wait;
    return records
        .cast<Map<String, dynamic>>()
        .map(
          (row) => _Entry(
            online: row['online'] as bool?,
            payment: payments?[row['id']]?['estado'] as String?,
            paymentMethod: payments?[row['id']]?['metodo'] as String?,
            paymentData: payments?[row['id']],
            paymentUnavailable: payments == null,
            received: receipts[row['id']],
            status: row['status'] as String?,
            profileName: section == _Section.endereco
                ? row['nome'] as String?
                : null,
            profilePhone: section == _Section.endereco
                ? row['telefone'] as String?
                : null,
            orderTotal: section == _Section.vendas
                ? row['total'] as num?
                : null,
            reference: row['id']?.toString(),
            candidate: section == _Section.solicitacoes
                ? _candidateFields(row)
                : const {},
            productId: row['produto_id'] as int?,
            quantity: row['quantidade'] as int?,
            category: row['categoria'] as String?,
            price: row['preco'] as num?,
            stock: row['estoque'] as int?,
            active: row['ativo'] as bool?,
            description: row['descricao'] as String?,
            id: row['id'] is int ? row['id'] as int : null,
            etapa: switch (section) {
              _Section.ofertas => 1,
              _Section.corridas when row['status'] == 'Em andamento' =>
                switch (row['etapa_atual']) {
                  1 => 2,
                  2 => 3,
                  _ => null,
                },
              _ => null,
            },
            title:
                (section == _Section.solicitacoes
                    ? (row['dados'] as Map? ?? const {})['nome']?.toString()
                    : null) ??
                products[row['produto_id']] ??
                row[section.title]?.toString() ??
                'Registro',
            details: section.details
                .map((key) => row[key]?.toString())
                .whereType<String>()
                .where((value) => value.isNotEmpty)
                .followedBy([
                  if (section == _Section.usuarios ||
                      section == _Section.moderacao)
                    row['ativo'] == true ? 'Ativo' : 'Inativo',
                ])
                .join(' · '),
          ),
        )
        .toList(growable: false);
  }

  bool _missingRpc(PostgrestException error) =>
      error.code == 'PGRST202' || error.code == '42883';

  Future<Object?> _adminUsers(int page) async {
    final search = _userSearch;
    try {
      final data = await _rpc('raiz_usuarios_pagina', {
        'p_busca': '',
        'p_pagina': page,
      });
      return (data as Map)['itens'];
    } on PostgrestException catch (error) {
      if (!_missingRpc(error)) rethrow;
      final data = await _rpc('raiz_usuarios', {});
      return (data as List)
          .cast<Map<String, dynamic>>()
          .where(
            (row) => '${row['email'] ?? ''} ${row['perfil'] ?? ''}'
                .toLowerCase()
                .contains(search.toLowerCase()),
          )
          .skip(page * 12)
          .take(12)
          .toList();
    }
  }

  Map<String, String> _candidateFields(Map<String, dynamic> row) {
    final data = row['dados'] as Map? ?? const {};
    return {
      for (final pair in {
        'Perfil': row['perfil'],
        'Situação': row['status'],
        'E-mail': row['email'],
        'Telefone': data['telefone'],
        'Loja': data['loja'],
        'Endereço de coleta': data['endereco'],
        'Horário': data['horario'],
        'Veículo': data['veiculo'],
        'Protocolo': row['id'],
        'Motivo': row['motivo'],
      }.entries)
        if (pair.value != null && pair.value.toString().trim().isNotEmpty)
          pair.key: pair.value.toString(),
    };
  }

  Future<void> _showCandidate(_Entry row) async {
    final id = row.reference;
    if (id == null) return;
    final decision = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(row.title),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final field in row.candidate.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('${field.key} · ${field.value}'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
          if (row.status == 'Pendente') ...[
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Recusar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aprovar'),
            ),
          ],
        ],
      ),
    );
    if (decision == null || !mounted) return;
    String? reason;
    if (decision) {
      if (!await _confirmAdmin(
        'Aprovar candidatura?',
        'A aprovação libera o acesso do parceiro à operação.',
      ))
        return;
    } else {
      final fields = await _formFields(
        'Recusar candidatura',
        ['Motivo da recusa'],
        [''],
        (_, value) => value.length < 5 || value.length > 500
            ? 'Use de 5 a 500 caracteres.'
            : null,
      );
      if (fields == null) return;
      reason = fields.first;
    }
    if (!mounted) return;
    await _save(
      () => _rpc('raiz_cadastro_decidir', {
        'p_id': id,
        'p_aprovar': decision,
        'p_motivo': reason,
      }),
      success: decision ? 'Candidatura aprovada.' : 'Candidatura recusada.',
    );
  }

  Future<bool> _confirmAdmin(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _moderate(_Entry row) async {
    if (!await _confirmAdmin('Desativar produto?', row.title) || !mounted)
      return;
    await _save(
      () => _rpc('raiz_moderar_produto', {'p_produto': row.id}),
      success: 'Produto desativado.',
    );
  }

  String _navigationLabel(_Section section) => switch (section) {
    _Section.loja => 'Minha loja',
    _Section.vendas => 'Pedidos',
    _Section.disponibilidade => 'Início',
    _Section.corridas => 'Entregas',
    _Section.solicitacoes => 'Cadastros de parceiros',
    _ => section.label,
  };

  Widget _panelNavigation({required bool drawer}) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        child: Text(
          widget.role.label,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final (index, section) in _sections.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            leading: Icon(section.icon),
            title: Text(_navigationLabel(section)),
            selected: _tab == index,
            selectedColor: Colors.white,
            selectedTileColor: RaizColors.deep,
            onTap: () {
              if (drawer) Navigator.of(context).pop();
              _reload(tab: index, page: 0);
            },
          ),
        ),
    ],
  );

  Widget _adminUserSearch() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: TextFormField(
      initialValue: _userSearch,
      maxLength: 120,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        labelText: 'Buscar por e-mail ou perfil',
        counterText: '',
      ),
      textInputAction: TextInputAction.search,
      onFieldSubmitted: (value) {
        _userSearch = value.trim();
        _reload(page: 0);
      },
    ),
  );

  Widget _candidateFilter() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: DropdownButtonFormField<String>(
      initialValue: _candidateStatus,
      decoration: const InputDecoration(labelText: 'Situação da candidatura'),
      items: const [
        DropdownMenuItem(value: 'Pendente', child: Text('Aguardando análise')),
        DropdownMenuItem(value: 'Aprovado', child: Text('Aprovadas')),
        DropdownMenuItem(value: 'Recusado', child: Text('Recusadas')),
        DropdownMenuItem(value: '', child: Text('Todas')),
      ],
      onChanged: (value) {
        _candidateStatus = value ?? 'Pendente';
        _reload(page: 0);
      },
    ),
  );

  Future<Map<int, bool>> _receipts(
    _Section section,
    List<Map<String, dynamic>> orders,
  ) async {
    if (section != _Section.compras) return {};
    final ids = [
      for (final order in orders)
        if (order['status'] == 'Entregue') order['id'],
    ];
    if (ids.isEmpty) return {};
    try {
      final rows = await widget.db
          .from('cliente_pedidos')
          .select('id,recebimento_confirmado_em')
          .inFilter('id', ids)
          .timeout(const Duration(seconds: 8));
      return {
        for (final row in rows)
          if (row['id'] is int)
            row['id'] as int: row['recebimento_confirmado_em'] != null,
      };
    } catch (error) {
      _logOptionalQuery('recebimento', error);
      return {};
    }
  }

  Future<Map<int, Map<String, dynamic>>?> _payments(
    _Section section,
    bool hasOrders,
  ) async {
    if (!hasOrders || !_isPaymentSection(section)) return {};
    try {
      final data = await widget.db
          .rpc('raiz_pagamentos')
          .timeout(const Duration(seconds: 8));
      return {
        for (final row in (data as List).cast<Map<String, dynamic>>())
          if (row['pedido_id'] is int && row['estado'] is String)
            row['pedido_id'] as int: row,
      };
    } catch (error) {
      if (error is PostgrestException &&
          (error.code == 'PGRST202' || error.code == '42883'))
        return {};
      _logOptionalQuery('pagamentos', error);
      return null;
    }
  }

  void _logOptionalQuery(String name, Object error) {
    final code = error is PostgrestException ? error.code : error.runtimeType;
    debugPrint('RAIZ: consulta de $name indisponível ($code).');
  }

  Future<void> _payment(
    int id,
    String action,
    String label, {
    String? method,
    int installments = 1,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: Text('Pagamento acadêmico do pedido #$id'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save(
      () => _rpc('raiz_pagamento_acao', {
        'p_pedido': id,
        'p_acao': action,
        'p_metodo': method,
        'p_parcelas': installments,
      }),
    );
  }

  Future<Object?> _fetchOffers(int page) async {
    const deadline = Duration(seconds: 12);
    try {
      final response = await widget.db
          .rpc('raiz_ofertas_pagina', params: {'p_pagina': page})
          .timeout(deadline);
      return (response as Map)['itens'];
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
      // A web usa a RPC anterior em ambientes sem o contrato paginado.
      final response = await widget.db.rpc('raiz_ofertas').timeout(deadline);
      return (response as List).skip(page * 12).take(12).toList();
    }
  }

  String? _unavailableAdminModule(Object? error) {
    if (widget.role != RaizRole.admin ||
        error is! PostgrestException ||
        error.code != 'PGRST205')
      return null;
    return switch (_sections[_tab]) {
      _Section.exclusoes => 'O Supabase deste ambiente ainda não disponibiliza a consulta de solicitações de exclusão.',
      _Section.eventos => 'O Supabase deste ambiente ainda não disponibiliza a consulta de eventos operacionais.',
      _ => null,
    };
  }

  String _readError(Object? error) => switch (error) {
    TimeoutException() => 'O servidor demorou a responder.',
    PostgrestException(code: '42501') =>
      'O servidor negou o acesso. Confira o vínculo da sua conta.',
    PostgrestException(code: final code?) =>
      'O servidor recusou a consulta (código $code).',
    _ => 'Não foi possível carregar esta seção.',
  };

  Future<Object?> _rpc(String name, Map<String, dynamic> params) =>
      widget.db.rpc(name, params: params).timeout(const Duration(seconds: 15));

  Future<void> _save(
    Future<Object?> Function() action, {
    String? success,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await action();
      if (!mounted) return;
      _reload();
      if (success != null) _notice(success);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _notice(
        error.code == 'PGRST202'
            ? 'Esta operação ainda não está disponível no servidor.'
            : error.code == 'P0001'
            ? error.message
            : _readError(error),
      );
    } on FormatException catch (error) {
      if (mounted) _notice(error.message);
    } catch (error) {
      if (mounted) _notice(_readError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<List<String>?> _formFields(
    String title,
    List<String> labels,
    List<String> initial,
    String? Function(int, String) validate, {
    Map<int, Map<String, String>> options = const {},
  }) async {
    final form = GlobalKey<FormState>();
    final values = initial.toList();
    return showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: options.containsKey(i)
                        ? DropdownButtonFormField<String>(
                            initialValue: options[i]!.containsKey(values[i])
                                ? values[i]
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: labels[i]),
                            hint: const Text('Selecione uma opção'),
                            items: [
                              for (final choice in options[i]!.entries)
                                DropdownMenuItem(
                                  value: choice.key,
                                  child: Text(choice.value),
                                ),
                            ],
                            onChanged: (value) => values[i] = value ?? '',
                            validator: (value) => validate(i, value ?? ''),
                          )
                        : TextFormField(
                            initialValue: values[i],
                            keyboardType: labels[i] == 'Telefone com DDD'
                                ? TextInputType.phone
                                : null,
                            decoration: InputDecoration(labelText: labels[i]),
                            validator: (value) =>
                                validate(i, value?.trim() ?? ''),
                            onSaved: (value) => values[i] = value!.trim(),
                          ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              form.currentState!.save();
              Navigator.pop(context, values);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  String? _normalizePhone(String value) {
    return _BrazilianPhone.isValid(value)
        ? _BrazilianPhone.normalize(value)
        : null;
  }

  Future<void> _editContact(String name, String phone) async {
    final user = widget.db.auth.currentUser;
    if (user == null) return;
    final values = await _formFields(
      'Editar perfil',
      ['Nome', 'Telefone com DDD'],
      [name, phone],
      (index, value) => switch (index) {
        0 when value.length < 3 || value.length > 150 =>
          'Informe um nome de 3 a 150 caracteres.',
        1 when value.isNotEmpty && _normalizePhone(value) == null =>
          'Informe um telefone brasileiro com DDD.',
        _ => null,
      },
    );
    if (values == null || !mounted || widget.db.auth.currentUser?.id != user.id)
      return;
    await _save(
      () => widget.db.auth
          .updateUser(
            UserAttributes(
              data: {
                'full_name': values[0],
                'telefone': values[1].isEmpty ? '' : _normalizePhone(values[1]),
              },
            ),
          )
          .timeout(const Duration(seconds: 12)),
      success: 'Perfil atualizado.',
    );
  }

  Widget _profileCard(_Entry? address) {
    final user = widget.db.auth.currentUser;
    final data = user?.userMetadata;
    final name =
        data?['full_name']?.toString() ??
        address?.profileName ??
        data?['name']?.toString() ??
        '';
    final phone = data?['telefone']?.toString() ?? address?.profilePhone ?? '';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              name.isEmpty ? 'Dados da conta' : name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (user?.email case final email?) Text(email),
            const SizedBox(height: 8),
            Text(
              phone.isEmpty
                  ? 'Telefone ainda não informado'
                  : 'Telefone: $phone',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _editContact(name, phone),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar nome e telefone'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _address([String initial = '']) async {
    final values = await _formFields(
      'Endereço de entrega',
      ['Endereço completo'],
      [initial],
      (_, value) => value.length < 5 || value.length > 300
          ? 'Informe de 5 a 300 caracteres.'
          : null,
    );
    if (values == null || !mounted) return;
    await _save(() => _rpc('raiz_endereco', {'p_endereco': values.first}));
  }

  Future<bool> _quantity(
    int id,
    int initial, {
    _Entry? guestProduct,
    bool removing = true,
  }) async {
    final product = guestProduct ?? _guestCart[id];
    final guest = _guest;
    final values = await _formFields(
      'Quantidade',
      [removing ? 'Unidades (0 remove)' : 'Unidades'],
      ['$initial'],
      (_, value) {
        final quantity = int.tryParse(value) ?? -1;
        final minimum = removing ? 0 : 1;
        return quantity < minimum || quantity > 99
            ? 'Informe uma quantidade de $minimum a 99.'
            : null;
      },
    );
    if (values == null || !mounted || guest != _guest) return false;
    final quantity = int.parse(values.first);
    if (product != null && (guest || _guestCart.containsKey(id))) {
      if (quantity > (product.stock ?? 0)) {
        _notice('A quantidade excede o estoque disponível.');
        return false;
      }
      if (quantity == 0) {
        _guestCart.remove(id);
      } else {
        _guestCart[id] = _Entry(
          productId: id,
          title: product.title,
          details: '$quantity un.',
          quantity: quantity,
          stock: product.stock,
        );
      }
      _reload();
      _notice('Carrinho atualizado.');
      return true;
    }
    var saved = false;
    await _save(() async {
      final result = await _rpc('raiz_item_cliente', {
        'p_produto': id,
        'p_quantidade': quantity,
        'p_favorito': null,
      });
      saved = true;
      return result;
    }, success: 'Carrinho atualizado.');
    return saved;
  }

  Future<void> _favorite(int id, bool favorite) async {
    if (_guest) {
      _guestFavorites.remove(id);
      _reload();
      return;
    }
    await _save(
      () => _rpc('raiz_item_cliente', {
        'p_produto': id,
        'p_quantidade': 0,
        'p_favorito': favorite,
      }),
      success: 'Favoritos atualizados.',
    );
  }

  Future<void> _product([_Entry? row]) async {
    final values = await _formFields(
      'Produto',
      ['Nome', 'Categoria', 'Preço', 'Estoque', 'Descrição'],
      [
        row?.title ?? '',
        row?.category ?? '',
        row?.price?.toString() ?? '',
        row?.stock?.toString() ?? '',
        row?.description ?? '',
      ],
      (index, value) => switch (index) {
        0 when value.isEmpty => 'Informe o nome.',
        1 when !_categories.containsKey(value) => 'Selecione uma categoria.',
        2
            when !(double.tryParse(value.replaceAll(',', '.'))?.isFinite ??
                    false) ||
                (double.tryParse(value.replaceAll(',', '.')) ?? 0) <= 0 =>
          'Informe um preço válido.',
        3 when (int.tryParse(value) ?? -1) < 0 => 'Informe um estoque válido.',
        _ => null,
      },
      options: {1: _categories},
    );
    if (values == null || !mounted) return;
    await _save(
      () => _rpc('raiz_produto', {
        'p_id': row?.id,
        'p_nome': values[0],
        'p_categoria': values[1],
        'p_preco': double.parse(values[2].replaceAll(',', '.')),
        'p_estoque': int.parse(values[3]),
        'p_ativo': row?.active ?? true,
        'p_descricao': values[4],
      }),
    );
  }

  Future<void> _toggleProduct(_Entry row) => _save(
    () => _rpc('raiz_produto', {
      'p_id': row.id,
      'p_nome': row.title,
      'p_categoria': row.category,
      'p_preco': row.price,
      'p_estoque': row.stock,
      'p_ativo': !(row.active ?? false),
      'p_descricao': row.description ?? '',
    }),
  );

  Future<void> _confirmOrder(String label, String rpc, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: Text('Pedido #$id'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _save(() => _rpc(rpc, {'p_pedido': id}));
    }
  }

  Future<void> _cancelOrder(int id) async {
    final values = await _formFields(
      'Cancelar pedido #$id',
      ['Motivo'],
      [''],
      (_, value) => value.length < 3 || value.length > 300
          ? 'Informe de 3 a 300 caracteres.'
          : null,
    );
    if (values == null || !mounted) return;
    await _save(
      () => _rpc('raiz_cancelar_pedido', {
        'p_pedido': id,
        'p_motivo': values.first,
      }),
    );
  }

  Future<void> _review(int id) async {
    final values = await _formFields(
      'Avaliar loja',
      ['Nota de 1 a 5', 'Comentário'],
      ['', ''],
      (index, value) => index == 0 && !['1', '2', '3', '4', '5'].contains(value)
          ? 'Informe uma nota de 1 a 5.'
          : value.length > 1000
          ? 'Use até 1000 caracteres.'
          : null,
    );
    if (values == null || !mounted) return;
    await _save(
      () => _rpc('raiz_avaliar_pedido', {
        'p_pedido': id,
        'p_nota': int.parse(values[0]),
        'p_comentario': values[1],
      }),
    );
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<_CheckoutReview?> _checkoutSummary() async {
    final cart = await widget.db
        .from('cliente_carrinho')
        .select('produto_id,quantidade')
        .timeout(const Duration(seconds: 12));
    if (cart.isEmpty) return null;
    final products = await widget.db
        .from('cliente_produtos')
        .select('id,loja_id,preco,nome,vendedor_nome')
        .inFilter('id', cart.map((item) => item['produto_id']).toList())
        .timeout(const Duration(seconds: 12));
    final byId = {for (final product in products) product['id']: product};
    final stores = <Object, _CheckoutStore>{};
    var subtotal = 0;
    for (final item in cart) {
      final product = byId[item['produto_id']];
      if (product == null || product['loja_id'] == null) {
        throw const FormatException('Há produtos indisponíveis no carrinho.');
      }
      final quantity = item['quantidade'] as int;
      subtotal += ((product['preco'] as num) * 100).round() * quantity;
      final store = stores.putIfAbsent(
        product['loja_id'] as Object,
        () => _CheckoutStore(product['vendedor_nome'] as String? ?? 'Loja'),
      );
      store.items.add('$quantity × ${product['nome']}');
    }
    final address = await widget.db
        .from('cliente_usuarios')
        .select('endereco')
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    final destination = address?['endereco'] as String?;
    if (destination == null || destination.trim().length < 5) {
      throw const FormatException('Salve um endereço antes de finalizar.');
    }
    return _CheckoutReview(destination, stores.values.toList(), subtotal);
  }

  Future<void> _checkout() async {
    if (_guest) {
      if (_guestCart.isNotEmpty) widget.onPurchaseLogin?.call();
      return;
    }
    final user = widget.db.auth.currentUser?.id;
    if (user == null || _saving) return;
    await _save(() async {
      final storage = SharedPreferencesAsync();
      final key = 'raiz_checkout_$user';
      final pending = await storage.getString(key);
      if (pending == null && _guestCart.isNotEmpty) {
        final existing = await widget.db
            .from('cliente_carrinho')
            .select('produto_id,quantidade')
            .timeout(const Duration(seconds: 12));
        final quantities = {
          for (final item in existing)
            item['produto_id'] as int: item['quantidade'] as int,
        };
        for (final item in _guestCart.entries.toList()) {
          if (!mounted || _guest || widget.authorizedUser != user) return null;
          // Definir um total mínimo permite repetir a sincronização sem duplicar itens.
          final quantity = item.value.quantity!;
          if (quantity > (quantities[item.key] ?? 0)) {
            await _rpc('raiz_item_cliente', {
              'p_produto': item.key,
              'p_quantidade': quantity,
              'p_favorito': null,
            });
          }
          if (!mounted || _guest || widget.authorizedUser != user) return null;
          _guestCart.remove(item.key);
        }
      }
      Map<String, dynamic> request;
      if (pending == null) {
        if (!mounted) return null;
        final summary = await _checkoutSummary();
        if (!mounted) return null;
        if (summary == null) {
          _notice('Adicione itens ao carrinho antes de finalizar.');
          return null;
        }
        final payment = await showDialog<({String method, int installments})>(
          context: context,
          builder: (_) => _CheckoutDialog(review: summary),
        );
        if (payment == null ||
            !mounted ||
            widget.db.auth.currentUser?.id != user)
          return null;
        request = {
          'p_requisicao': _uuid(),
          'p_metodo': payment.method,
          'p_parcelas': payment.installments,
        };
        await storage.setString(key, jsonEncode(request));
      } else {
        request = Map<String, dynamic>.from(jsonDecode(pending) as Map);
      }
      if (widget.db.auth.currentUser?.id != user) return null;
      Object? result;
      try {
        if (request['legacy'] == true) {
          result = await _rpc('raiz_checkout', {
            'p_requisicao': request['p_requisicao'],
          });
        } else {
          result = await _rpc('raiz_checkout_pagamento', request);
        }
      } on PostgrestException catch (error) {
        if (request['legacy'] == true ||
            error.code != 'PGRST202' ||
            !mounted ||
            widget.db.auth.currentUser?.id != user) {
          rethrow;
        }
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Simulador indisponível'),
            content: const Text(
              'O servidor disponibiliza o checkout anterior, sem registro de pagamento. Deseja continuar?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continuar sem pagamento'),
              ),
            ],
          ),
        );
        if (accepted != true ||
            !mounted ||
            widget.db.auth.currentUser?.id != user)
          return null;
        request['legacy'] = true;
        await storage.setString(key, jsonEncode(request));
        if (widget.db.auth.currentUser?.id != user) return null;
        result = await _rpc('raiz_checkout', {
          'p_requisicao': request['p_requisicao'],
        });
      }
      await storage.remove(key);
      if (mounted) {
        _reload(tab: _sections.indexOf(_Section.compras), page: 0);
        _notice(
          request['legacy'] == true
              ? 'Compra registrada sem pagamento integrado.'
              : 'Compra registrada. Confira a situação do pagamento em Pedidos.',
        );
      }
      return result;
    });
  }

  Widget? _rowAction(_Entry row) {
    final section = _sections[_tab];
    if (_saving) return null;
    final id = row.id;
    final product = row.productId;
    Widget menu(Map<String, VoidCallback> actions) => PopupMenuButton<String>(
      onSelected: (label) => actions[label]?.call(),
      itemBuilder: (_) => [
        for (final label in actions.keys)
          PopupMenuItem(value: label, child: Text(label)),
      ],
    );
    if (section == _Section.solicitacoes) {
      return IconButton(
        tooltip: 'Analisar candidatura',
        icon: const Icon(Icons.open_in_new),
        onPressed: () => _showCandidate(row),
      );
    }
    if (section == _Section.moderacao && row.active == true && id != null) {
      return menu({'Desativar produto': () => _moderate(row)});
    }
    if (section == _Section.carrinho && product != null) {
      return menu({
        'Alterar quantidade': () => _quantity(product, row.quantity ?? 1),
      });
    }
    if (section == _Section.favoritos && product != null) {
      return menu({'Remover favorito': () => _favorite(product, false)});
    }
    if (section == _Section.endereco)
      return menu({'Editar endereço': () => _address(row.title)});
    if (section == _Section.produtos && id != null) {
      return menu({
        'Editar': () => _product(row),
        if (row.active != null)
          row.active! ? 'Inativar' : 'Ativar': () => _toggleProduct(row),
      });
    }
    if (section == _Section.vendas && id != null) {
      return menu({
        'Ver itens do pedido': () => _showOrderItems(id, true),
        if (row.status == 'Pendente' &&
            !row.paymentUnavailable &&
            (row.payment == null || row.payment == 'paid'))
          'Iniciar preparo': () =>
              _confirmOrder('Iniciar preparo', 'raiz_preparo', id),
        if (row.status == 'Pendente' || row.status == 'Em preparo')
          'Cancelar pedido': () => _cancelOrder(id),
      });
    }
    if (section == _Section.compras && id != null) {
      final actions = <String, VoidCallback>{
        'Ver itens do pedido': () => _showOrderItems(id, false),
        if (row.status == 'Confirmado')
          'Cancelar pedido': () => _cancelOrder(id),
        if (row.status == 'Entregue' && row.received == false)
          'Confirmar recebimento': () => _confirmOrder(
            'Confirmar recebimento',
            'raiz_confirmar_recebimento',
            id,
          ),
        if (row.status == 'Entregue' && row.received == true)
          'Avaliar loja': () => _review(id),
        if (row.payment != null)
          'Atualizar pagamento': () =>
              _payment(id, 'refresh', 'Atualizar pagamento'),
        if (row.payment == 'pending')
          'Simular aprovação': () =>
              _payment(id, 'approve', 'Simular aprovação'),
        if (row.payment == 'pending' &&
            const {'credit', 'debit'}.contains(row.paymentMethod))
          'Simular recusa de cartão': () =>
              _payment(id, 'reject', 'Simular recusa de cartão'),
        if (row.paymentData != null)
          'Ver comprovante': () => _showPaymentReceipt(id, row),
        if (row.payment == 'rejected')
          'Tentar pagamento novamente': () => _retryPayment(id),
        if (row.payment == 'paid' && row.status == 'Confirmado')
          'Simular estorno': () => _payment(id, 'refund', 'Simular estorno'),
      };
      return actions.isEmpty ? null : menu(actions);
    }
    if (section == _Section.administracaoPedidos && id != null) {
      return menu({'Ver itens do pedido': () => _showOrderItems(id, false)});
    }
    if (row.actionLabel != null) {
      return IconButton(
        tooltip: row.actionLabel,
        onPressed: () => _advance(row),
        icon: const Icon(Icons.arrow_forward),
      );
    }
    return null;
  }

  Future<void> _setAvailability(bool online) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.db
          .rpc('raiz_disponibilidade', params: {'p_online': online})
          .timeout(const Duration(seconds: 12));
      if (mounted) _reload();
    } catch (_) {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível atualizar a disponibilidade.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _advance(_Entry entry) async {
    final id = entry.id;
    final etapa = entry.etapa;
    if (_saving || id == null || etapa == null) return;
    setState(() => _saving = true);
    try {
      final checks = switch (etapa) {
        1 => ['Aceito esta oferta de entrega.'],
        2 => [
          'O vaso está em boas condições.',
          'A folhagem está em boas condições.',
        ],
        _ => ['O pedido foi entregue ao destinatário.'],
      };
      final verified = List.filled(checks.length, false);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: Text(entry.actionLabel!),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < checks.length; i++)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(checks[i]),
                      value: verified[i],
                      onChanged: (value) =>
                          update(() => verified[i] = value ?? false),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: verified.every((checked) => checked)
                    ? () => Navigator.pop(context, true)
                    : null,
                child: const Text('Confirmar'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      await widget.db
          .rpc(
            'raiz_etapa',
            params: {
              'p_pedido': id,
              'p_etapa': etapa,
              'p_vaso': etapa == 2,
              'p_folhagem': etapa == 2,
              'p_entrega': etapa == 3,
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) _reload();
    } catch (_) {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível confirmar a etapa. Confira o estado atualizado.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _catalogFilters() {
    final summary = [
      if (_search.isNotEmpty) _search,
      if (_categories[_category] case final category?) category,
      if (_catalogOrder != _CatalogOrder.recent) _catalogOrder.label,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 888),
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.search),
                  title: const Text('Busca e filtros'),
                  subtitle: !_catalogFiltersExpanded && summary.isNotEmpty
                      ? Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  trailing: Tooltip(
                    message: _catalogFiltersExpanded
                        ? 'Minimizar busca'
                        : 'Expandir busca',
                    child: Icon(
                      _catalogFiltersExpanded
                          ? Icons.expand_less
                          : Icons.expand_more,
                    ),
                  ),
                  onTap: () {
                    if (_catalogFiltersExpanded) {
                      FocusScope.of(context).unfocus();
                      _applySearch();
                    }
                    setState(
                      () => _catalogFiltersExpanded = !_catalogFiltersExpanded,
                    );
                  },
                ),
                if (_catalogFiltersExpanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _catalogFilterFields(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _catalogFilterFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _searchController,
        decoration: InputDecoration(
          labelText: 'Buscar produto ou loja',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Limpar busca',
            onPressed: () {
              _searchController.clear();
              _applySearch();
            },
            icon: const Icon(Icons.close),
          ),
        ),
        maxLength: 80,
        buildCounter: (
          _, {
          required currentLength,
          required isFocused,
          maxLength,
        }) => null,
        textInputAction: TextInputAction.search,
        onChanged: (_) {
          _searchTimer?.cancel();
          _searchTimer = Timer(const Duration(milliseconds: 400), _applySearch);
        },
        onSubmitted: (_) => _applySearch(),
      ),
      if (MediaQuery.viewInsetsOf(context).bottom == 0)
        const SizedBox(height: 6),
      if (MediaQuery.viewInsetsOf(context).bottom == 0)
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: _category == null,
              onSelected: (_) {
                _category = null;
                _reload(page: 0);
              },
            ),
            for (final category in _categories.entries)
              ChoiceChip(
                label: Text(category.value),
                selected: _category == category.key,
                onSelected: (_) {
                  _category = category.key;
                  _reload(page: 0);
                },
              ),
            PopupMenuButton<_CatalogOrder>(
              tooltip: 'Ordenar vitrine',
              initialValue: _catalogOrder,
              onSelected: (order) {
                _catalogOrder = order;
                _reload(page: 0);
              },
              itemBuilder: (_) => [
                for (final order in _CatalogOrder.values)
                  PopupMenuItem(value: order, child: Text(order.label)),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Text('Ordenar · ${_catalogOrder.label}'),
              ),
            ),
          ],
        ),
    ],
  );

  Widget _catalogCard(_Entry row) {
    final category = _categories.containsKey(row.category)
        ? row.category
        : 'plantas';
    final id = row.id;
    final available = (row.stock ?? 0) > 0;
    final saved = _guest && _guestFavorites.containsKey(id);
    final imageBackground = switch (category) {
      'vasos' => const Color(0xFFF5EDE3),
      'insumos' => const Color(0xFFF0F3DF),
      'ferramentas' => const Color(0xFFEAF2EE),
      _ => const Color(0xFFEAF2E4),
    };
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontSize: 15,
      height: 1.25,
      fontWeight: FontWeight.w700,
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Semantics(
                button: id != null,
                label: 'Ver produto: ${row.title}',
                child: InkWell(
                  onTap: id == null ? null : () => _showProduct(row),
                  child: Ink(
                    color: imageBackground,
                    child: AspectRatio(
                      aspectRatio: 1.15,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Image.asset(
                          'assets/catalog-$category.png',
                          package: 'raiz_online',
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton.filledTonal(
                  tooltip: saved
                      ? 'Remover dos favoritos'
                      : 'Salvar nos favoritos',
                  onPressed: _saving || id == null
                      ? null
                      : () {
                          if (!_guest || saved) {
                            unawaited(_favorite(id, !saved));
                            return;
                          }
                          setState(() {
                            _guestFavorites[id] = _Entry(
                              productId: id,
                              title: row.title,
                              details: row.details,
                            );
                          });
                          _notice('Produto salvo nos favoritos.');
                        },
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: RaizColors.deep,
                  ),
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _categories[row.category] ?? 'Produto',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: RaizColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(15) * 2.55,
                  child: InkWell(
                    onTap: id == null ? null : () => _showProduct(row),
                    child: Text(
                      row.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                  ),
                ),
                Text(
                  row.details.isEmpty ? 'Loja RAIZ' : row.details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: RaizColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  row.price == null ? 'Preço indisponível' : _brl(row.price!),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: RaizColors.deep,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  available ? 'Em estoque' : 'Sem estoque',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: available ? RaizColors.green : RaizColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: !_saving && available && id != null
                      ? () => _quantity(
                          id,
                          _guest ? (_guestCart[id]?.quantity ?? 1) : 1,
                          guestProduct: _guest ? row : null,
                          removing: false,
                        )
                      : null,
                  child: const Text('Adicionar', textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sellerOrderStatus(_Entry row) {
    final status = _SellerOrderStatus.fromLabel(row.status);
    final color = switch (status) {
      _SellerOrderStatus.delivered => RaizColors.green,
      _SellerOrderStatus.cancelled => Theme.of(context).colorScheme.error,
      _SellerOrderStatus.transit => RaizColors.blue,
      _ => RaizColors.deep,
    };
    final total = row.orderTotal?.toStringAsFixed(2).replaceAll('.', ',');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(status.icon, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                status.label,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
        if (status.progress case final progress?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              value: progress,
              color: color,
              backgroundColor: RaizColors.field,
              semanticsLabel: status.label,
            ),
          ),
        if (total != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Total do pedido · R\$ $total'),
          ),
      ],
    );
  }

  Widget _recordCard(_Entry row, _Section section, bool paymentSection) {
    if (section == _Section.catalogo) return _catalogCard(row);
    if (row.online case final online?) {
      return Card(
        margin: EdgeInsets.zero,
        child: SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          secondary: _IconTile(
            icon: online
                ? Icons.check_circle_outline
                : Icons.pause_circle_outline,
          ),
          title: Text(online ? 'Disponível' : 'Indisponível'),
          subtitle: Text(row.title),
          value: online,
          onChanged: _saving ? null : _setAvailability,
        ),
      );
    }
    final action = row.actionLabel;
    final actionButton = action == null ? _rowAction(row) : null;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconTile(icon: section.icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      paymentSection
                          ? 'Pedido #${row.title}'
                          : section == _Section.endereco
                          ? 'Endereço de entrega'
                          : row.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                if (actionButton != null) actionButton,
              ],
            ),
            if (section == _Section.vendas) ...[
              const SizedBox(height: 10),
              _sellerOrderStatus(row),
            ] else if (section == _Section.endereco) ...[
              const SizedBox(height: 10),
              Text(row.title),
            ] else if (row.details.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(row.details, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (paymentSection)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: row.payment == 'paid'
                          ? RaizColors.subtle
                          : RaizColors.field,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text('Pagamento · ${row.paymentLabel}'),
                    ),
                  ),
                ),
              ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _saving ? null : () => _advance(row),
                  label: Text(action),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _reload({int? page, int? tab}) => setState(() {
    _tab = tab ?? _tab;
    if (tab != null && _sections[_tab] == _Section.catalogo) {
      _search = _searchController.text.trim();
    }
    _page = page ?? _page;
    _data = _fetch();
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 920;
    final admin = widget.role == RaizRole.admin;
    final sidebar = wide && widget.role != RaizRole.cliente;
    return Scaffold(
      appBar: AppBar(
        title: RaizAppBarTitle(title: 'RAIZ', subtitle: widget.role.label),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          if (!_guest)
            IconButton(
              tooltip: 'Sair',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout),
            ),
          if (_guest)
            TextButton.icon(
              onPressed: widget.onLogin,
              icon: const Icon(Icons.login),
              label: const Text('Entrar'),
            ),
        ],
      ),
      drawer: admin && !sidebar
          ? Drawer(child: SafeArea(child: _panelNavigation(drawer: true)))
          : null,
      body: SafeArea(
        child: Row(
          children: [
            if (sidebar) ...[
              SizedBox(
                width: 224,
                child: ColoredBox(
                  color: RaizColors.card,
                  child: _panelNavigation(drawer: false),
                ),
              ),
              const VerticalDivider(width: 1, color: RaizColors.border),
            ],
            Expanded(child: _workspaceContent()),
          ],
        ),
      ),
      floatingActionButton: switch (_sections[_tab]) {
        _Section.endereco when !_guest => FloatingActionButton(
          onPressed: _saving ? null : _address,
          tooltip: 'Salvar endereço',
          child: const Icon(Icons.edit_location_alt_outlined),
        ),
        _Section.carrinho when !_guest || _guestCart.isNotEmpty =>
          FloatingActionButton.extended(
            onPressed: _saving ? null : _checkout,
            label: const Text('Finalizar'),
          ),
        _ => null,
      },
      bottomNavigationBar: admin || sidebar ? null : _journeyMobileNav(),
    );
  }

  Widget _workspaceContent() => _hasJourneyPanel(_sections[_tab])
      ? _journeyPanel(_sections[_tab])
      : Column(
          children: [
            if (_sections[_tab] == _Section.solicitacoes) _candidateFilter(),
            if (_sections[_tab] == _Section.usuarios) _adminUserSearch(),
            if (_sections[_tab] == _Section.catalogo) _catalogFilters(),
            Expanded(
              child: FutureBuilder<List<_Entry>>(
                future: _data,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _unavailableAdminModule(snapshot.error) ??
                                  _readError(snapshot.error),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _reload,
                              child: const Text('Tentar novamente'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final section = _sections[_tab];
                  final records = snapshot.requireData;
                  final rows =
                      section == _Section.carrinho &&
                          !_guest &&
                          _guestCart.isNotEmpty
                      ? [
                          ..._guestCart.values,
                          ...records.where(
                            (row) => !_guestCart.containsKey(row.productId),
                          ),
                        ]
                      : records;
                  final paymentSection = _isPaymentSection(section);
                  return RefreshIndicator(
                    onRefresh: () async {
                      _reload();
                      try {
                        await _data;
                      } catch (_) {
                        // O FutureBuilder apresenta a falha com opção de nova tentativa.
                      }
                    },
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = min(920.0, constraints.maxWidth);
                        final columns =
                            MediaQuery.textScalerOf(context).scale(16) > 22
                            ? 1
                            : section == _Section.catalogo
                            ? width >= 880
                                  ? 4
                                  : width >= 650
                                  ? 3
                                  : width >= 350
                                  ? 2
                                  : 1
                            : width >= 650
                            ? 2
                            : 1;
                        final cardWidth =
                            (width - 32 - 12 * (columns - 1)) / columns;
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            (constraints.maxWidth - width) / 2 + 16,
                            16,
                            (constraints.maxWidth - width) / 2 + 16,
                            96,
                          ),
                          children: [
                            if (section == _Section.catalogo && _page == 0)
                              const _BotanicalPanel(
                                title: 'Um pouco mais de verde em casa.',
                                subtitle: 'Encontre plantas, vasos, insumos e ferramentas.',
                              )
                            else
                              _workspaceHeading(section),
                            if (_saving) const LinearProgressIndicator(),
                            const SizedBox(height: 16),
                            if (section == _Section.endereco && !_guest) ...[
                              _profileCard(rows.firstOrNull),
                              const SizedBox(height: 16),
                            ],
                            if (rows.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Icon(
                                        section.icon,
                                        size: 32,
                                        color: RaizColors.green,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _guest && section == _Section.endereco
                                            ? 'Entre na sua conta para acessar seu perfil.'
                                            : section.emptyMessage,
                                        textAlign: TextAlign.center,
                                      ),
                                      if (_guest &&
                                          section == _Section.endereco)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: FilledButton(
                                            onPressed: widget.onLogin,
                                            child: const Text(
                                              'Entrar na minha conta',
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            if (rows.isNotEmpty)
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  for (final row in rows)
                                    SizedBox(
                                      width: max(0.0, cardWidth),
                                      child: _recordCard(
                                        row,
                                        section,
                                        paymentSection,
                                      ),
                                    ),
                                ],
                              ),
                            if (widget.message case final message?)
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(message),
                              ),
                            if (_page > 0 ||
                                (!_guest || section == _Section.catalogo) &&
                                    records.length == 12)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 12,
                                  children: [
                                    if (_page > 0)
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _reload(page: _page - 1),
                                        icon: const Icon(Icons.chevron_left),
                                        label: const Text('Anterior'),
                                      ),
                                    if ((!_guest ||
                                            section == _Section.catalogo) &&
                                        records.length == 12)
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _reload(page: _page + 1),
                                        icon: const Icon(Icons.chevron_right),
                                        label: const Text('Próxima'),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        );

  Widget _workspaceHeading(_Section section) {
    final action = switch (section) {
      _Section.produtos => FilledButton.icon(
        onPressed: _saving ? null : _product,
        icon: const Icon(Icons.add),
        label: const Text('Novo produto'),
      ),
      _Section.disponibilidade => OutlinedButton.icon(
        onPressed: () =>
            _reload(tab: _sections.indexOf(_Section.ofertas), page: 0),
        icon: const Icon(Icons.local_shipping_outlined),
        label: const Text('Ver oportunidades'),
      ),
      _Section.loja => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () =>
                _reload(tab: _sections.indexOf(_Section.vendas), page: 0),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Ver pedidos'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                _reload(tab: _sections.indexOf(_Section.produtos), page: 0),
            icon: const Icon(Icons.eco_outlined),
            label: const Text('Ver produtos'),
          ),
        ],
      ),
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section == _Section.disponibilidade
              ? 'Disponibilidade para entregas'
              : _navigationLabel(section),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          section.description,
          style: const TextStyle(color: RaizColors.muted),
        ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 12), child: action),
      ],
    );
  }
}

class _CheckoutStore {
  _CheckoutStore(this.name);
  final String name;
  final items = <String>[];
}

class _CheckoutReview {
  const _CheckoutReview(this.address, this.stores, this.subtotal);
  final String address;
  final List<_CheckoutStore> stores;
  final int subtotal;
  int get shipping => stores.length * 1500;
}

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog({required this.review});
  final _CheckoutReview review;

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  String _method = 'pix';
  int _installments = 1;

  static const _methods = {
    'pix': ('Pix', Icons.pix_outlined),
    'boleto': ('Boleto', Icons.receipt_long_outlined),
    'credit': ('Crédito', Icons.credit_card),
    'debit': ('Débito', Icons.payment_outlined),
  };

  String _money(int cents) =>
      'R\$ ${(cents / 100).toStringAsFixed(2).replaceAll('.', ',')}';

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Revisar compra'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Entrega em', style: theme.textTheme.titleSmall),
          Text(review.address),
          const SizedBox(height: 16),
          for (final store in review.stores)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(store.name, style: theme.textTheme.titleSmall),
                  for (final item in store.items) Text(item),
                ],
              ),
            ),
          const Divider(),
          Text('Produtos · ${_money(review.subtotal)}'),
          Text('Frete · ${review.stores.length} × ${_money(1500)}'),
          const SizedBox(height: 8),
          Text(
            'Total estimado · ${_money(review.subtotal + review.shipping)}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Text('Pagamento simulado', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final method in _methods.entries)
                ChoiceChip(
                  avatar: Icon(method.value.$2, size: 18),
                  label: Text(method.value.$1),
                  selected: _method == method.key,
                  onSelected: (_) => setState(() => _method = method.key),
                ),
            ],
          ),
          if (_method == 'credit')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DropdownButtonFormField<int>(
                initialValue: _installments,
                decoration: const InputDecoration(labelText: 'Parcelas'),
                items: [
                  for (var count = 1; count <= 3; count++)
                    DropdownMenuItem(value: count, child: Text('$count×')),
                ],
                onChanged: (count) =>
                    setState(() => _installments = count ?? 1),
              ),
            ),
          const SizedBox(height: 8),
          const Text('A simulação não gera uma cobrança real.'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (
            method: _method,
            installments: _method == 'credit' ? _installments : 1,
          )),
          child: const Text('Confirmar compra'),
        ),
      ],
    );
  }
}

class _BotanicalPanel extends StatelessWidget {
  const _BotanicalPanel({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final copy = Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: RaizColors.muted)),
        ],
      ),
    );
    final art = Image.asset(
      'assets/vitrine-botanica.webp',
      package: 'raiz_online',
      width: double.infinity,
      height: 156,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ColoredBox(
        color: RaizColors.subtle,
        child: LayoutBuilder(
          builder: (_, constraints) => constraints.maxWidth >= 560
              ? Row(
                  children: [
                    Expanded(child: copy),
                    Expanded(child: art),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [art, copy],
                ),
        ),
      ),
    );
  }
}

class _AccessLayout extends StatelessWidget {
  const _AccessLayout({required this.children, this.spacing = 0});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      final fields = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: children,
        ),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 880 : 480),
            child: Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (wide)
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: _BotanicalPanel(
                          title: 'RAIZ',
                          subtitle: 'Marketplace de plantas',
                        ),
                      ),
                    ),
                  Expanded(child: fields),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: RaizColors.subtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: RaizColors.deep),
    ),
  );
}

extension on _Section {
  String get description => switch (this) {
    _Section.catalogo => 'Encontre plantas, vasos, insumos e ferramentas.',
    _Section.favoritos => 'Produtos que você salvou.',
    _Section.carrinho => 'Revise as quantidades antes de finalizar.',
    _Section.compras => 'Acompanhe seus pedidos e pagamentos.',
    _Section.endereco =>
      'Gerencie seus dados de contato e endereço de entrega.',
    _Section.loja => 'Dados da sua loja no marketplace.',
    _Section.produtos => 'Gerencie preços, estoque e disponibilidade.',
    _Section.vendas => 'Acompanhe pedidos, pagamentos e preparo.',
    _Section.financeiroVendedor || _Section.financeiroAdmin =>
      'Consulte os pedidos e a situação dos pagamentos simulados.',
    _Section.visaoVendedor ||
    _Section.visaoAdmin => 'Acompanhe a operação da RAIZ.',
    _Section.relatorios => 'Acompanhe os registros de vendas da sua loja.',
    _Section.carteira => 'Confira o saldo e as movimentações de entrega.',
    _Section.privacidade => 'Gerencie o acesso e os dados da sua conta.',
    _Section.disponibilidade => 'Controle quando você pode receber ofertas.',
    _Section.ofertas => 'Entregas que estão disponíveis para aceite.',
    _Section.corridas =>
      'Acompanhe a coleta e a entrega dos pedidos atribuídos.',
    _Section.historico => 'Consulte suas entregas concluídas.',
    _Section.solicitacoes => 'Analise as candidaturas dos parceiros.',
    _Section.usuarios => 'Consulte as contas e seus perfis.',
    _Section.administracaoPedidos =>
      'Consulte pedidos e pagamentos registrados.',
    _Section.administracaoEntregas => 'Acompanhe as entregas do marketplace.',
    _Section.moderacao => 'Consulte e desative produtos do catálogo.',
    _Section.exclusoes =>
      'Consulte as solicitações de exclusão encaminhadas à equipe responsável.',
    _Section.eventos => 'Consulte eventos operacionais registrados.',
  };

  String get emptyMessage => switch (this) {
    _Section.ofertas => 'Nenhuma oferta disponível agora.',
    _Section.corridas => 'Nenhuma corrida atribuída à sua conta.',
    _Section.carrinho => 'Seu carrinho está vazio.',
    _Section.favoritos => 'Você ainda não tem favoritos.',
    _Section.catalogo =>
      'Nenhum produto encontrado. Tente outra busca ou categoria.',
    _Section.endereco => 'Nenhum endereço cadastrado.',
    _Section.solicitacoes => 'Nenhuma solicitação nesta página.',
    _ => 'Nenhum registro nesta página.',
  };
}

enum _SellerOrderStatus {
  pending('Aguardando preparo', Icons.schedule, 0.25),
  preparing('Em preparação', Icons.inventory_2_outlined, 0.5),
  transit('Em transporte', Icons.local_shipping_outlined, 0.75),
  delivered('Entregue', Icons.check_circle_outline, 1.0),
  cancelled('Cancelado', Icons.cancel_outlined, null),
  unknown('Status indisponível', Icons.info_outline, null);

  const _SellerOrderStatus(this.label, this.icon, this.progress);
  final String label;
  final IconData icon;
  final double? progress;

  static _SellerOrderStatus fromLabel(String? label) => switch (label) {
    'Pendente' => pending,
    'Em preparo' || 'Em preparação' => preparing,
    'Enviado' || 'Em transporte' => transit,
    'Entregue' => delivered,
    'Cancelado' => cancelled,
    _ => unknown,
  };
}

class _Entry {
  const _Entry({
    required this.title,
    required this.details,
    this.id,
    this.etapa,
    this.online,
    this.status,
    this.profileName,
    this.profilePhone,
    this.orderTotal,
    this.payment,
    this.paymentMethod,
    this.paymentData,
    this.paymentUnavailable = false,
    this.reference,
    this.candidate = const {},
    this.received,
    this.productId,
    this.quantity,
    this.category,
    this.price,
    this.stock,
    this.active,
    this.description,
    this.care,
    this.size,
    this.fragile = false,
    this.storeId,
  });
  final int? id;
  final int? etapa;
  final bool? online;
  final String? status;
  final String? profileName;
  final String? profilePhone;
  final num? orderTotal;
  final String? payment;
  final String? paymentMethod;
  final Map<String, dynamic>? paymentData;
  final bool paymentUnavailable;
  final String? reference;
  final Map<String, String> candidate;
  final bool? received;
  String get paymentLabel => paymentUnavailable
      ? 'Consulta indisponível'
      : switch (payment) {
          'pending' => 'Aguardando pagamento',
          'paid' => 'Aprovado (simulado)',
          'rejected' => 'Recusado (simulado)',
          'expired' => 'Expirado',
          'cancelled' => 'Cancelado',
          'refunded' => 'Estornado (simulado)',
          null => 'Sem registro',
          _ => 'Situação desconhecida',
        };
  final int? productId;
  final int? quantity;
  final String? category;
  final num? price;
  final int? stock;
  final bool? active;
  final String? description;
  final String? care;
  final String? size;
  final bool fragile;
  final int? storeId;
  String? get actionLabel => switch (etapa) {
    1 => 'Aceitar oferta',
    2 => 'Confirmar coleta',
    3 => 'Confirmar entrega',
    _ => null,
  };
  final String title;
  final String details;
}
