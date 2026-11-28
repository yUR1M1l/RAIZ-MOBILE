import 'package:flutter/material.dart';
import 'package:raiz_online/raiz_online.dart';
import 'package:raiz_ui/raiz_ui.dart';

Future<void> main() =>
    runRaiz(RaizRole.vendedor, demo: const RaizVendedorApp());

// CORES DO DESIGN SYSTEM RAIZ (99% FIEL AO WEB)
class SellerProduct {
  final int id;
  String name;
  String category;
  double price;
  int stock;
  String description;
  String emoji;
  bool active;

  SellerProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.description,
    required this.emoji,
    this.active = true,
  });
}

class SellerOrderItem {
  final String name;
  final int qty;
  final double price;
  final String emoji;
  SellerOrderItem({required this.name, required this.qty, required this.price, required this.emoji});
}

class SellerOrder {
  final int id;
  final String customer;
  final String date;
  String status; // Pendente, Em preparo, Enviado, Entregue
  final double total;
  final String address;
  final List<SellerOrderItem> items;

  SellerOrder({
    required this.id,
    required this.customer,
    required this.date,
    required this.status,
    required this.total,
    required this.address,
    required this.items,
  });
}

class RaizVendedorApp extends StatelessWidget {
  const RaizVendedorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAIZ Vendedor',
      debugShowCheckedModeBanner: false,
      theme: buildRaizTheme(),
      home: const SellerMainScreen(),
    );
  }
}

class SellerMainScreen extends StatefulWidget {
  const SellerMainScreen({super.key});

  @override
  State<SellerMainScreen> createState() => _SellerMainScreenState();
}

class _SellerMainScreenState extends State<SellerMainScreen> {
  int _currentIndex = 0;

  final List<SellerProduct> _products = [
    SellerProduct(id: 1, name: 'Costela de Adão', category: 'plantas', price: 79.90, stock: 14, description: 'Planta de interior marcante.', emoji: '🌿', active: true),
    SellerProduct(id: 2, name: 'Zamioculca', category: 'plantas', price: 49.90, stock: 18, description: 'Planta resistente de baixa manutenção.', emoji: '🌱', active: true),
    SellerProduct(id: 3, name: 'Lírio da Paz', category: 'plantas', price: 49.90, stock: 9, description: 'Flores brancas para ambientes internos.', emoji: '🌾', active: true),
    SellerProduct(id: 4, name: 'Jiboia', category: 'plantas', price: 39.90, stock: 22, description: 'Planta pendente clássica.', emoji: '🍃', active: true),
    SellerProduct(id: 5, name: 'Vaso de Cerâmica Terracota', category: 'vasos', price: 34.90, stock: 31, description: 'Vaso artesanal com acabamento nobre.', emoji: '🏺', active: true),
    SellerProduct(id: 6, name: 'Substrato Orgânico Premium', category: 'insumos', price: 19.90, stock: 40, description: 'Mistura pronta rica em nutrientes.', emoji: '🧺', active: true),
    SellerProduct(id: 7, name: 'Kit de Jardinagem 3 Peças', category: 'ferramentas', price: 59.90, stock: 15, description: 'Pazinha, ancinho e garfo para vasos.', emoji: '🧰', active: true),
  ];

  final List<SellerOrder> _orders = [
    SellerOrder(
      id: 12345,
      customer: 'Fernanda Almeida',
      date: '10/09/2026 • 14:30',
      status: 'Pendente',
      total: 114.80,
      address: 'Rua das Flores, 123 • Cáceres - MT',
      items: [
        SellerOrderItem(name: 'Costela de Adão', qty: 1, price: 79.90, emoji: '🌿'),
        SellerOrderItem(name: 'Vaso de Cerâmica Terracota', qty: 1, price: 34.90, emoji: '🏺'),
      ],
    ),
    SellerOrder(
      id: 12344,
      customer: 'Carlos M. Silva',
      date: '10/09/2026 • 11:20',
      status: 'Em preparo',
      total: 49.90,
      address: 'Av. São João, 310 • Cáceres - MT',
      items: [
        SellerOrderItem(name: 'Zamioculca', qty: 1, price: 49.90, emoji: '🌱'),
      ],
    ),
    SellerOrder(
      id: 12343,
      customer: 'Juliana Pereira',
      date: '09/09/2026 • 16:45',
      status: 'Enviado',
      total: 159.80,
      address: 'Rua dos Ipês, 88 • Cáceres - MT',
      items: [
        SellerOrderItem(name: 'Costela de Adão', qty: 2, price: 79.90, emoji: '🌿'),
      ],
    ),
  ];

  String _searchProductQuery = '';
  String _orderFilter = 'todos';
  String _storeName = 'Flora Verde';
  String _storeHours = 'Seg–Sáb, 08:00–18:00';

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: RaizColors.ever,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  int get _pendingCount => _orders.where((o) => o.status == 'Pendente').length;

  @override
  Widget build(BuildContext context) {
    final titles = ['Painel da Loja', 'Meus Produtos', 'Gestão de Pedidos', 'Minha Loja', 'Estatísticas'];

    return Scaffold(
      appBar: AppBar(
        title: RaizAppBarTitle(
          title: titles[_currentIndex],
          subtitle: 'RAIZ ? $_storeName',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: RaizColors.deep),
            onPressed: () => _openProductForm(null),
            tooltip: 'Novo produto',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: RaizColors.deep),
            onPressed: () => _showToast('Nenhum alerta de estoque pendente'),
          ),
        ],
      ),
      body: _buildPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard, color: RaizColors.deep), label: 'Início'),
          const NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view, color: RaizColors.deep), label: 'Produtos'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _pendingCount > 0,
              label: Text('$_pendingCount'),
              backgroundColor: RaizColors.terracotta,
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _pendingCount > 0,
              label: Text('$_pendingCount'),
              backgroundColor: RaizColors.terracotta,
              child: const Icon(Icons.receipt_long, color: RaizColors.deep),
            ),
            label: 'Pedidos',
          ),
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront, color: RaizColors.deep), label: 'Loja'),
          const NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: RaizColors.deep), label: 'Estatísticas'),
        ],
      ),
    );
  }

  Widget _buildPage() {
    switch (_currentIndex) {
      case 0: return _buildDashboardPage();
      case 1: return _buildProductsPage();
      case 2: return _buildOrdersPage();
      case 3: return _buildStorePage();
      case 4: return _buildStatsPage();
      default: return const SizedBox();
    }
  }

  // ABA 0: DASHBOARD
  Widget _buildDashboardPage() {
    final activeProducts = _products.where((p) => p.active).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Olá, Marcos! 👋', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: RaizColors.ever)),
        const Text('Aqui está o resumo da sua floricultura hoje.', style: TextStyle(color: RaizColors.muted, fontSize: 13)),
        const SizedBox(height: 16),

        // CARDS DE MÉTRICAS EM GRID
        Row(
          children: [
            Expanded(child: _metricCard('Vendas no mês', 'R\$ 1.250,00', '↑ 12%')),
            const SizedBox(width: 12),
            Expanded(child: _metricCard('Produtos ativos', '$activeProducts', '${_products.length} no total')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _metricCard('Pedidos pendentes', '$_pendingCount', 'Aguardando preparo', isAlert: _pendingCount > 0)),
            const SizedBox(width: 12),
            Expanded(child: _metricCard('Visualizações', '1.430', '↑ 24% na vitrine')),
          ],
        ),
        const SizedBox(height: 20),

        // ACESSO RÁPIDO
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Acesso Rápido', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: RaizColors.ever)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _quickAction(Icons.add_box_outlined, 'Adicionar', 'Novo produto', () => _openProductForm(null)),
                  _quickAction(Icons.receipt_long, 'Pedidos', '$_pendingCount pendente(s)', () => setState(() => _currentIndex = 2)),
                  _quickAction(Icons.bar_chart, 'Relatórios', 'Ver vendas', () => setState(() => _currentIndex = 4)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // HERO BANNER LOJA
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFE3F6E7), Color(0xFFF6FBF7)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFD8ECD9)),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sua vitrine digital 🌿', style: TextStyle(fontWeight: FontWeight.bold, color: RaizColors.deep, fontSize: 12)),
                    SizedBox(height: 6),
                    Text('Plantas conectam pessoas!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: RaizColors.ever)),
                    SizedBox(height: 4),
                    Text('Mantenha seu estoque sempre em dia.', style: TextStyle(color: RaizColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              Text('🏪', style: TextStyle(fontSize: 48)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricCard(String label, String value, String sub, {bool isAlert = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isAlert ? RaizColors.terracotta.withAlpha(100) : RaizColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: RaizColors.muted, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: isAlert ? RaizColors.terracotta : RaizColors.ever)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(color: isAlert ? RaizColors.terracotta : RaizColors.green, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String title, String sub, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: RaizColors.field, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              Icon(icon, color: RaizColors.deep),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: RaizColors.ever)),
              Text(sub, style: const TextStyle(fontSize: 10, color: RaizColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }

  // ABA 1: PRODUTOS
  Widget _buildProductsPage() {
    final filtered = _products.where((p) => p.name.toLowerCase().contains(_searchProductQuery.toLowerCase().trim())).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _searchProductQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar meus produtos...',
                    prefixIcon: const Icon(Icons.search, color: RaizColors.muted),
                    filled: true,
                    fillColor: RaizColors.field,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: () => _openProductForm(null),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Novo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: RaizColors.deep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final p = filtered[i];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RaizColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: RaizColors.subtle,
                      radius: 24,
                      child: Text(p.emoji, style: const TextStyle(fontSize: 24)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('R\$ ${p.price.toStringAsFixed(2)} • Estoque: ${p.stock} un.', style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.active ? RaizColors.mint : const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        p.active ? '● Ativo' : '○ Pausado',
                        style: TextStyle(
                          color: p.active ? RaizColors.deep : const Color(0xFFA45100),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20, color: RaizColors.deep),
                      onPressed: () => _openProductForm(p),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openProductForm(SellerProduct? existing) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toStringAsFixed(2) : '');
    final stockCtrl = TextEditingController(text: existing != null ? '${existing.stock}' : '10');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String cat = existing?.category ?? 'plantas';
    bool active = existing?.active ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(20),
            child: ListView(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(existing == null ? 'Novo Produto' : 'Editar Produto', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                  ],
                ),
                const Divider(),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome do produto')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: cat,
                  items: const [
                    DropdownMenuItem(value: 'plantas', child: Text('Plantas 🌿')),
                    DropdownMenuItem(value: 'vasos', child: Text('Vasos 🏺')),
                    DropdownMenuItem(value: 'insumos', child: Text('Insumos 🧺')),
                    DropdownMenuItem(value: 'ferramentas', child: Text('Ferramentas 🧰')),
                  ],
                  onChanged: (v) => setModalState(() => cat = v!),
                  decoration: const InputDecoration(labelText: 'Categoria'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Preço (R\$)'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Estoque'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Descrição detalhada')),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Produto ativo na vitrine', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text('Visível para compra dos clientes', style: TextStyle(fontSize: 12)),
                  value: active,
                  activeThumbColor: RaizColors.green,
                  onChanged: (v) => setModalState(() => active = v),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      final pr = double.tryParse(priceCtrl.text) ?? 29.90;
                      final st = int.tryParse(stockCtrl.text) ?? 5;
                      final emMap = {'plantas': '🌿', 'vasos': '🏺', 'insumos': '🧺', 'ferramentas': '🧰'};

                      setState(() {
                        if (existing != null) {
                          existing.name = nameCtrl.text;
                          existing.category = cat;
                          existing.price = pr;
                          existing.stock = st;
                          existing.description = descCtrl.text;
                          existing.active = active;
                        } else {
                          _products.add(SellerProduct(
                            id: DateTime.now().millisecondsSinceEpoch,
                            name: nameCtrl.text.isEmpty ? 'Nova Planta' : nameCtrl.text,
                            category: cat,
                            price: pr,
                            stock: st,
                            description: descCtrl.text,
                            emoji: emMap[cat] ?? '🌱',
                            active: active,
                          ));
                        }
                      });
                      Navigator.pop(context);
                      _showToast(existing == null ? 'Produto cadastrado com sucesso!' : 'Produto atualizado!');
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text(existing == null ? 'Publicar produto' : 'Salvar alterações', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ABA 2: PEDIDOS
  Widget _buildOrdersPage() {
    final filtered = _orders.where((o) {
      if (_orderFilter == 'pendente') return o.status == 'Pendente';
      if (_orderFilter == 'preparo') return o.status == 'Em preparo';
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _orderFilterChip('todos', 'Todos (${_orders.length})'),
              const SizedBox(width: 8),
              _orderFilterChip('pendente', 'Pendentes ($_pendingCount)'),
              const SizedBox(width: 8),
              _orderFilterChip('preparo', 'Em preparo'),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final o = filtered[i];
              return GestureDetector(
                onTap: () => _openOrderDetail(o),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: RaizColors.border)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Pedido #${o.id} • ${o.customer}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: RaizColors.ever)),
                          _statusBadge(o.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${o.items.length} item(ns) • R\$ ${o.total.toStringAsFixed(2)} • ${o.date}', style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
                      const SizedBox(height: 10),
                      Text(o.address, style: const TextStyle(fontSize: 11, color: RaizColors.text)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _orderFilterChip(String val, String label) {
    final active = _orderFilter == val;
    return FilterChip(
      selected: active,
      label: Text(label),
      onSelected: (_) => setState(() => _orderFilter = val),
      selectedColor: RaizColors.deep,
      labelStyle: TextStyle(color: active ? Colors.white : RaizColors.muted, fontWeight: FontWeight.bold, fontSize: 12),
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? RaizColors.deep : RaizColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _statusBadge(String status) {
    Color bg;
    Color fg;
    if (status == 'Pendente') {
      bg = const Color(0xFFFFF3E0);
      fg = const Color(0xFFA45100);
    } else if (status == 'Em preparo') {
      bg = const Color(0xFFE1F5FE);
      fg = const Color(0xFF036B9C);
    } else if (status == 'Enviado') {
      bg = const Color(0xFFEDE7F6);
      fg = const Color(0xFF5E35B1);
    } else {
      bg = RaizColors.mint;
      fg = RaizColors.deep;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(status, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  void _openOrderDetail(SellerOrder o) {
    final nextAction = o.status == 'Pendente' ? 'Iniciar preparação' : o.status == 'Em preparo' ? 'Confirmar preparação e chamar entregador' : o.status == 'Enviado' ? 'Marcar como entregue' : '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pedido #${o.id}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _statusBadge(o.status),
                Text('Total: R\$ ${o.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Itens para separação:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  ...o.items.map((i) => ListTile(
                    leading: Text(i.emoji, style: const TextStyle(fontSize: 24)),
                    title: Text(i.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text('${i.qty} unidade(s) • R\$ ${i.price.toStringAsFixed(2)}'),
                  )),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.person, color: RaizColors.deep),
                    title: Text(o.customer, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(o.address),
                  ),
                ],
              ),
            ),
            if (nextAction.isNotEmpty)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    final seq = ['Pendente', 'Em preparo', 'Enviado', 'Entregue'];
                    final idx = seq.indexOf(o.status);
                    if (idx < seq.length - 1) {
                      setState(() => o.status = seq[idx + 1]);
                      Navigator.pop(context);
                      _showToast('Pedido #${o.id} atualizado para: ${o.status}');
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: Text(nextAction, style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ABA 3: MINHA LOJA
  Widget _buildStorePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            children: [
              const CircleAvatar(radius: 36, backgroundColor: RaizColors.subtle, child: Text('🏪', style: TextStyle(fontSize: 36))),
              const SizedBox(height: 12),
              Text(_storeName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: RaizColors.ever)),
              const Text('Plantas que transformam espaços • Cáceres - MT', style: TextStyle(color: RaizColors.muted, fontSize: 12)),
              const Divider(height: 30),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: RaizColors.deep),
                title: const Text('Nome da loja'),
                subtitle: Text(_storeName),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editStoreField('Nome da loja', _storeName, (v) => setState(() => _storeName = v)),
              ),
              ListTile(
                leading: const Icon(Icons.access_time, color: RaizColors.deep),
                title: const Text('Horário de atendimento'),
                subtitle: Text(_storeHours),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editStoreField('Horário', _storeHours, (v) => setState(() => _storeHours = v)),
              ),
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined, color: RaizColors.deep),
                title: const Text('Formas de entrega'),
                subtitle: const Text('Entregador parceiro RAIZ ativo'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showToast('Entregas ativas via parceiros'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _editStoreField(String title, String initial, Function(String) onSave) {
    final ctrl = TextEditingController(text: initial);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar $title'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              onSave(ctrl.text);
              Navigator.pop(context);
              _showToast('Alteração salva com sucesso');
            },
            style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  // ABA 4: ESTATÍSTICAS
  Widget _buildStatsPage() {
    final barValues = [45, 62, 88, 55, 105, 76, 120, 91, 68, 132, 112, 96];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: _metricCard('Faturamento', 'R\$ 1.250,00', '↑ 12% no mês')),
            const SizedBox(width: 12),
            Expanded(child: _metricCard('Pedidos fechados', '${_orders.length + 15}', '↑ 8% novos')),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Vendas Diárias (Setembro)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const Text('Valores em R\$ por dia', style: TextStyle(color: RaizColors.muted, fontSize: 12)),
              const SizedBox(height: 20),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: barValues.map((v) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: v.toDouble(),
                              decoration: BoxDecoration(
                                color: RaizColors.green,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
