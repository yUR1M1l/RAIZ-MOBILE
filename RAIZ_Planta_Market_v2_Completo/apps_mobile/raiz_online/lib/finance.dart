part of 'raiz_online.dart';

const _methods = {
  'pix': 'Pix',
  'credit': 'Cartão de crédito',
  'debit': 'Cartão de débito',
  'boleto': 'Boleto',
};

const _financeStatuses = {
  'paid': 'Aprovado',
  'pending': 'Aguardando pagamento',
  'review': 'Em análise',
  'rejected': 'Recusado',
  'cancelled': 'Cancelado',
  'expired': 'Expirado',
  'refunded': 'Estornado',
  'unknown': 'Sem registro',
};

typedef _FinanceOrder = ({
  int id,
  String status,
  num total,
  DateTime? created,
  Map<String, dynamic>? payment,
});

extension _FinanceOperations on _WorkspaceState {
  double? _decimal(String value) {
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    return parsed != null && parsed.isFinite && parsed.abs() <= 999999999
        ? parsed
        : null;
  }

  Future<void> _planPayment() async {
    final input = await _formFields(
      'Simular pagamento',
      [
        r'Preço (R$)',
        r'Mínimo por parcela (R$)',
        'Limite de parcelas',
        'Juros por parcela (%)',
        'Desconto no Pix (%)',
      ],
      ['100', '20', '3', '0', '0'],
      (index, value) {
        final number = _decimal(value);
        if (number == null ||
            number < 0 ||
            (index <= 1 && number == 0) ||
            (index == 2 &&
                (int.tryParse(value) == null || number < 1 || number > 3)) ||
            (index >= 3 && number > 100)) {
          return 'Informe um valor válido.';
        }
        return null;
      },
    );
    if (input == null || !mounted) return;
    final [price, minimum, limit, interest, discount] = input
        .map((value) => _decimal(value)!)
        .toList();
    var installments = limit.toInt();
    final rate = interest / 100;
    double part(int count) =>
        rate == 0 ? price / count : price * rate / (1 - pow(1 + rate, -count));
    while (installments > 1 && part(installments) < minimum) {
      installments--;
    }
    final rounded = (part(installments) * 100).round() / 100;
    await _financePreview('Prévia de pagamento', [
      'Crédito: $installments × ${_brl(rounded)}',
      'Total: ${_brl(rounded * installments)}',
      'Pix com desconto: ${_brl(price * (1 - discount / 100))}',
      if (rounded < minimum)
        'O valor fica abaixo do mínimo informado por parcela.',
    ]);
  }

  Future<void> _planSettlement() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now(),
      helpText: 'Data de aprovação',
    );
    if (date == null || !mounted) return;
    final input = await _formFields(
      'Simular repasse',
      [r'Valor bruto (R$)', 'Tarifa (%)', 'Antecipação (%)', 'Prazo em dias'],
      ['100', '0', '0', '14'],
      (index, value) {
        final number = _decimal(value);
        if (number == null ||
            number < 0 ||
            ((index == 1 || index == 2) && number > 100) ||
            (index == 3 && (int.tryParse(value) == null || number > 365))) {
          return 'Informe um valor válido.';
        }
        return null;
      },
    );
    if (input == null || !mounted) return;
    final [price, fee, advance, days] = input
        .map((value) => _decimal(value)!)
        .toList();
    final gross = (price * 100).round();
    final feeCents = (gross * fee / 100).round();
    final advanceCents = ((gross - feeCents) * advance / 100).round();
    final available = date.add(Duration(days: days.toInt()));
    await _financePreview('Prévia de repasse', [
      'Tarifa: ${_brl(feeCents / 100)}',
      'Antecipação: ${_brl(advanceCents / 100)}',
      'Líquido simulado: ${_brl((gross - feeCents - advanceCents) / 100)}',
      'Disponibilidade simulada: ${available.day}/${available.month}/${available.year}',
    ]);
  }

  Future<void> _financePreview(String title, List<String> values) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(values.join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );

  Future<void> _showPaymentReceipt(int id, _Entry row) async {
    final payment = row.paymentData;
    if (payment == null) return;
    final cents = payment['valor_centavos'] as num? ?? 0;
    final receipt = [
      'RAIZ — DEMONSTRAÇÃO ACADÊMICA',
      'Pedido #$id',
      'Pagamento: ${row.paymentLabel}',
      'Meio: ${_methods[row.paymentMethod] ?? 'Não informado'}',
      'Valor: ${_brl(cents / 100)}',
      if (payment['parcelas'] case final num installments)
        'Parcelas: $installments',
      if (payment['referencia'] case final String reference)
        'Referência: $reference',
    ].join('\n');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Comprovante de demonstração'),
        content: SingleChildScrollView(child: SelectableText(receipt)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fechar'),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: receipt));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (mounted) _notice('Comprovante copiado.');
            },
            child: const Text('Copiar comprovante'),
          ),
        ],
      ),
    );
  }

  Future<void> _retryPayment(int id) async {
    final values = await _formFields(
      'Nova tentativa de pagamento',
      ['Meio de pagamento', 'Parcelas'],
      ['pix', '1'],
      (index, value) => switch (index) {
        0 when !_methods.containsKey(value) => 'Escolha um meio de pagamento.',
        1 when !const {'1', '2', '3'}.contains(value) =>
          'Escolha de 1 a 3 parcelas.',
        _ => null,
      },
      options: {
        0: _methods,
        1: const {'1': '1', '2': '2', '3': '3'},
      },
    );
    if (values == null || !mounted) return;
    await _payment(
      id,
      'retry',
      'Criar nova tentativa',
      method: values[0],
      installments: values[0] == 'credit' ? int.parse(values[1]) : 1,
    );
  }

  Future<({List<_FinanceOrder> orders, bool paymentsAvailable})> _loadFinance(
    String view,
  ) async {
    Future<List<Map<String, dynamic>>?> payments() async {
      try {
        final result = await _rpc('raiz_pagamentos', {});
        return (result as List).cast<Map<String, dynamic>>();
      } catch (error) {
        _logOptionalQuery('pagamentos', error);
        return null;
      }
    }

    Future<List<Map<String, dynamic>>> orders() async {
      final all = <Map<String, dynamic>>[];
      for (var offset = 0; ; offset += 200) {
        final rows = await widget.db
            .from(view)
            .select('id,status,total,created_at')
            .order('id', ascending: true)
            .range(offset, offset + 199)
            .timeout(const Duration(seconds: 12));
        all.addAll(rows);
        if (rows.length < 200) return all;
      }
    }

    final (rows, transactions) = await (orders(), payments()).wait;
    final byId = <Object?, Map<String, dynamic>>{
      for (final transaction in transactions ?? const <Map<String, dynamic>>[])
        transaction['pedido_id']: transaction,
    };
    return (
      paymentsAvailable: transactions != null,
      orders: [
        for (final row in rows.reversed)
          (
            id: row['id'] as int,
            status: row['status']?.toString() ?? '',
            total: row['total'] as num? ?? 0,
            created: DateTime.tryParse(row['created_at']?.toString() ?? '')
                ?.toLocal(),
            payment: byId[row['id']],
          ),
      ],
    );
  }
}

class _FinancePage extends StatefulWidget {
  const _FinancePage({
    required this.fetch,
    required this.onPlanPayment,
    this.onPlanSettlement,
    this.onPrepare,
    super.key,
  });

  final Future<({List<_FinanceOrder> orders, bool paymentsAvailable})>
  Function()
  fetch;
  final Future<void> Function(int)? onPrepare;
  final VoidCallback onPlanPayment;
  final VoidCallback? onPlanSettlement;

  @override
  State<_FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<_FinancePage> {
  late var _data = widget.fetch();
  String? _status;
  String? _method;
  DateTimeRange? _period;
  var _page = 0;
  static const _pageSize = 15;

  bool _matches(_FinanceOrder order) {
    if (_status != null && _status != (order.payment?['estado'] ?? 'unknown'))
      return false;
    if (_method != null && _method != order.payment?['metodo']) return false;
    final period = _period;
    if (period == null) return true;
    final date = order.created;
    if (date == null) return false;
    final day = DateUtils.dateOnly(date);
    return !day.isBefore(period.start) && !day.isAfter(period.end);
  }

  Future<void> _selectPeriod() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _period,
      helpText: 'Período dos pedidos',
    );
    if (mounted && range != null) {
      setState(() {
        _period = range;
        _page = 0;
      });
    }
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _copyCsv(List<_FinanceOrder> orders) async {
    final csv = StringBuffer('Pedido;Data;Valor;Andamento;Pagamento;Meio\n');
    String cell(Object? value) =>
        '"${(value?.toString() ?? '').replaceAll('"', '""')}"';
    for (final order in orders) {
      final row = [
        order.id,
        order.created == null ? null : _date(order.created!),
        order.total,
        order.status,
        _financeStatuses[order.payment?['estado']],
        _methods[order.payment?['metodo']],
      ];
      csv.writeln(row.map(cell).join(';'));
    }
    await Clipboard.setData(ClipboardData(text: csv.toString()));
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Relatório CSV copiado.')));
  }

  void _detail(_FinanceOrder order) {
    final payment = order.payment;
    final available =
        widget.onPrepare != null &&
        order.status == 'Pendente' &&
        payment?['estado'] == 'paid';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pedido #${order.id}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text('Valor do pedido: ${_brl(order.total)}'),
              Text('Andamento: ${order.status}'),
              if (order.created case final date?)
                Text('Criado em: ${_date(date)}'),
              Text(
                'Pagamento: ${_financeStatuses[payment?['estado']] ?? 'Sem registro'}',
              ),
              if (_methods[payment?['metodo']] case final method?)
                Text('Meio: $method'),
              if (payment?['valor_centavos'] case final num value)
                Text('Valor registrado: ${_brl(value / 100)}'),
              if (payment?['parcelas'] case final num installments)
                Text('Parcelas: $installments'),
              if (payment?['referencia'] case final String reference)
                SelectableText(reference),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
          if (available)
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onPrepare!(order.id);
              },
              child: const Text('Iniciar preparo'),
            ),
        ],
      ),
    );
  }

  Widget _filter(
    String label,
    String? value,
    Map<String, String> values,
    ValueChanged<String?> change,
  ) => SizedBox(
    width: 240,
    child: DropdownButtonFormField<String>(
      key: ValueKey((label, value)),
      initialValue: value ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: '', child: Text('Todos')),
        for (final option in values.entries)
          DropdownMenuItem(value: option.key, child: Text(option.value)),
      ],
      onChanged: (next) => setState(() {
        change(next == '' ? null : next);
        _page = 0;
      }),
    ),
  );

  Widget _financeHeader() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [RaizColors.ever, RaizColors.deep, RaizColors.green],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: RaizColors.mint,
          ),
          Text(
            'Vendas e pagamentos',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white),
          ),
          const Text(
            'Acompanhe os pagamentos simulados.',
            style: TextStyle(color: RaizColors.mint),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: widget.onPlanPayment,
                style: FilledButton.styleFrom(
                  backgroundColor: RaizColors.mint,
                  foregroundColor: RaizColors.deep,
                ),
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Simular pagamento'),
              ),
              if (widget.onPlanSettlement case final simulate?)
                OutlinedButton.icon(
                  onPressed: simulate,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: RaizColors.sage),
                  ),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Simular repasse'),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _amountCard(String label, num amount, IconData icon, Color color) =>
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Icon(icon, size: 20, color: color),
              Text(label, style: const TextStyle(color: RaizColors.muted)),
              Text(
                _brl(amount),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: RaizColors.deep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _orderCard(_FinanceOrder order) {
    final status = order.payment?['estado'];
    final color = switch (status) {
      'paid' => RaizColors.green,
      'pending' || 'review' => const Color(0xFF765022),
      'refunded' ||
      'rejected' ||
      'cancelled' => Theme.of(context).colorScheme.error,
      _ => RaizColors.muted,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: const CircleAvatar(
          backgroundColor: RaizColors.subtle,
          foregroundColor: RaizColors.deep,
          child: Icon(Icons.receipt_long_outlined),
        ),
        title: Text(
          'Pedido #${order.id}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(order.status),
            Text(
              _financeStatuses[status] ?? 'Sem registro',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        trailing: Text(
          _brl(order.total),
          style: const TextStyle(
            color: RaizColors.deep,
            fontWeight: FontWeight.w800,
          ),
        ),
        onTap: () => _detail(order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _data,
    builder: (context, snapshot) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 888),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _financeHeader(),
            const SizedBox(height: 16),
            if (snapshot.connectionState != ConnectionState.done)
              const LinearProgressIndicator()
            else if (snapshot.hasError)
              OutlinedButton(
                onPressed: () => setState(() => _data = widget.fetch()),
                child: const Text('Tentar novamente'),
              )
            else
              ..._results(
                snapshot.requireData.orders,
                snapshot.requireData.paymentsAvailable,
              ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _results(List<_FinanceOrder> orders, bool paymentsAvailable) {
    final filtered = orders.where(_matches).toList();
    num amount(String state) => filtered.fold<num>(
      0,
      (total, order) => order.payment?['estado'] == state
          ? total + (order.payment?['valor_centavos'] as num? ?? 0) / 100
          : total,
    );
    return [
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _filter(
                    'Pagamento',
                    _status,
                    _financeStatuses,
                    (value) => _status = value,
                  ),
                  _filter(
                    'Meio de pagamento',
                    _method,
                    _methods,
                    (value) => _method = value,
                  ),
                  OutlinedButton.icon(
                    onPressed: _selectPeriod,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      _period == null
                          ? 'Selecionar período'
                          : '${_date(_period!.start)} a ${_date(_period!.end)}',
                    ),
                  ),
                  if (_status != null || _method != null || _period != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _status = null;
                        _method = null;
                        _period = null;
                        _page = 0;
                      }),
                      child: const Text('Limpar filtros'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (paymentsAvailable)
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = MediaQuery.textScalerOf(context).scale(16) > 22
                ? 1
                : constraints.maxWidth >= 540
                ? 3
                : constraints.maxWidth >= 300
                ? 2
                : 1;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, status, icon, color) in const [
                  (
                    'Aprovado',
                    'paid',
                    Icons.check_circle_outline,
                    RaizColors.green,
                  ),
                  ('Pendente', 'pending', Icons.schedule, Color(0xFF765022)),
                  ('Estornado', 'refunded', Icons.undo, RaizColors.muted),
                ])
                  SizedBox(
                    width: (constraints.maxWidth - 8 * (columns - 1)) / columns,
                    child: _amountCard(label, amount(status), icon, color),
                  ),
              ],
            );
          },
        )
      else
        const Text('Pagamentos indisponíveis nesta consulta.'),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pedidos', style: Theme.of(context).textTheme.titleLarge),
                Text(
                  '${filtered.length} na seleção',
                  style: const TextStyle(color: RaizColors.muted),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: filtered.isEmpty ? null : () => _copyCsv(filtered),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Copiar CSV'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (filtered.isEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              orders.isEmpty
                  ? 'Nenhum pedido registrado.'
                  : 'Nenhum pedido corresponde aos filtros.',
            ),
          ),
        ),
      for (final order in filtered.skip(_page * _pageSize).take(_pageSize))
        _orderCard(order),
      if (filtered.length > _pageSize)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton(
              onPressed: _page == 0 ? null : () => setState(() => _page--),
              child: const Text('Anterior'),
            ),
            OutlinedButton(
              onPressed: (_page + 1) * _pageSize >= filtered.length
                  ? null
                  : () => setState(() => _page++),
              child: const Text('Próxima'),
            ),
          ],
        ),
    ];
  }
}
