import 'package:flutter/material.dart';
import 'package:raiz_online/raiz_online.dart';
import 'package:raiz_ui/raiz_ui.dart';

Future<void> main() =>
    runRaiz(RaizRole.cliente, demo: const RaizClienteApp());

// CORES DO DESIGN SYSTEM RAIZ (99% FIEL AO WEB)
// MODELO DE PRODUTO
class Product {
  final int id;
  final String name;
  final String category;
  final String seller;
  final double price;
  final String emoji;
  final String tag;
  final double rating;
  final int reviews;
  final int stock;
  final String description;
  final String care;
  final String size;
  final bool fragile;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.seller,
    required this.price,
    required this.emoji,
    required this.tag,
    required this.rating,
    required this.reviews,
    required this.stock,
    required this.description,
    required this.care,
    required this.size,
    required this.fragile,
  });
}

class CartItem {
  final Product product;
  int qty;
  CartItem({required this.product, this.qty = 1});
}

class ClientOrder {
  final int id;
  final double total;
  final String date;
  int step; // 0: Confirmado, 1: Em preparo, 2: Em transporte, 3: Entregue
  final List<CartItem> items;

  ClientOrder({
    required this.id,
    required this.total,
    required this.date,
    this.step = 0,
    required this.items,
  });

  String get statusText {
    const s = ['Pedido confirmado', 'Em preparação', 'Em transporte', 'Entregue'];
    return s[step.clamp(0, 3)];
  }
}

class RaizClienteApp extends StatelessWidget {
  const RaizClienteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAIZ Cliente',
      debugShowCheckedModeBanner: false,
      theme: buildRaizTheme(),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // BASE DE DADOS IDÊNTICA AO WEB
  final List<Product> _products = [
    Product(id: 1, name: 'Costela de Adão', category: 'plantas', seller: 'Verde Vivo', price: 79.90, emoji: '🌿', tag: 'Interior', rating: 4.8, reviews: 120, stock: 14, description: 'Planta de interior de folhagem marcante, ideal para ambientes com luz indireta.', care: 'Manter em luz indireta, regar quando o solo estiver seco.', size: 'Médio porte', fragile: true),
    Product(id: 2, name: 'Zamioculca', category: 'plantas', seller: 'Flora Verde', price: 49.90, emoji: '🌱', tag: 'Fácil cuidado', rating: 4.9, reviews: 86, stock: 18, description: 'Espécie resistente e indicada para quem busca uma planta de baixa manutenção.', care: 'Tolera meia-sombra. Regar moderadamente.', size: 'Pequeno porte', fragile: true),
    Product(id: 3, name: 'Lírio da Paz', category: 'plantas', seller: 'Casa Botânica', price: 49.90, emoji: '🌾', tag: 'Interior', rating: 4.7, reviews: 73, stock: 9, description: 'Planta ornamental de interior com folhagem verde intensa e flores claras.', care: 'Prefere luz filtrada e solo úmido.', size: 'Médio porte', fragile: true),
    Product(id: 4, name: 'Jiboia', category: 'plantas', seller: 'Verde Vivo', price: 39.90, emoji: '🍃', tag: 'Pendente', rating: 4.9, reviews: 142, stock: 22, description: 'Planta pendente versátil, indicada para prateleiras e vasos suspensos.', care: 'Luz indireta ou meia-sombra. Regas moderadas.', size: 'Pequeno porte', fragile: true),
    Product(id: 5, name: 'Vaso de Cerâmica', category: 'vasos', seller: 'Ateliê Terra', price: 34.90, emoji: '🏺', tag: 'Cerâmica', rating: 4.8, reviews: 54, stock: 31, description: 'Vaso decorativo de cerâmica para plantas de pequeno e médio porte.', care: 'Manusear com cuidado para evitar impactos.', size: 'Médio porte', fragile: true),
    Product(id: 6, name: 'Substrato Orgânico', category: 'insumos', seller: 'Raiz Forte', price: 19.90, emoji: '🧺', tag: 'Orgânico', rating: 4.6, reviews: 61, stock: 40, description: 'Mistura pronta para uso em vasos e jardineiras com matéria orgânica.', care: 'Armazenar em local seco e ventilado.', size: 'Pacote 2 kg', fragile: false),
    Product(id: 7, name: 'Kit de Jardinagem', category: 'ferramentas', seller: 'Jardim & Cia', price: 59.90, emoji: '🧰', tag: '3 peças', rating: 4.8, reviews: 47, stock: 15, description: 'Conjunto básico para manutenção de vasos e pequenos jardins.', care: 'Limpar e secar após o uso.', size: 'Kit compacto', fragile: false),
    Product(id: 8, name: 'Cachepô Natural', category: 'vasos', seller: 'Ateliê Terra', price: 44.90, emoji: '🪴', tag: 'Decorativo', rating: 4.7, reviews: 39, stock: 11, description: 'Cachepô decorativo para compor ambientes com plantas.', care: 'Evitar contato prolongado com água parada.', size: 'Médio porte', fragile: true),
  ];

  final List<int> _favorites = [];
  final List<CartItem> _cart = [];
  ClientOrder? _activeOrder;
  String _selectedCategory = 'todos';
  String _searchQuery = '';

  void _toggleFav(int id) {
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
        _showToast('Favorito removido');
      } else {
        _favorites.add(id);
        _showToast('Produto favoritado');
      }
    });
  }

  void _addToCart(Product p) {
    setState(() {
      final existing = _cart.where((c) => c.product.id == p.id).firstOrNull;
      if (existing != null) {
        existing.qty++;
      } else {
        _cart.add(CartItem(product: p));
      }
    });
    _showToast('${p.name} adicionado ao carrinho');
  }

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

  int get _cartCount => _cart.fold(0, (sum, i) => sum + i.qty);
  double get _cartSubtotal => _cart.fold(0.0, (sum, i) => sum + (i.product.price * i.qty));

  @override
  Widget build(BuildContext context) {
    final titles = ['Início', 'Buscar produtos', 'Meus pedidos', 'Favoritos', 'Meu perfil'];

    return Scaffold(
      appBar: AppBar(
        title: RaizAppBarTitle(
          title: titles[_currentIndex],
          subtitle: 'RAIZ ? Marketplace de Plantas',
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined, color: RaizColors.deep),
                tooltip: 'Carrinho',
                onPressed: _openCartModal,
              ),
              if (_cartCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: RaizColors.terracotta, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: RaizColors.deep),
            onPressed: () => _showToast('Nenhuma notificação nova'),
          ),
        ],
      ),
      body: _buildPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: RaizColors.deep), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.search), selectedIcon: Icon(Icons.search, color: RaizColors.deep), label: 'Buscar'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2, color: RaizColors.deep), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite, color: RaizColors.terracotta), label: 'Favoritos'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: RaizColors.deep), label: 'Perfil'),
        ],
      ),
    );
  }

  Widget _buildPage() {
    switch (_currentIndex) {
      case 0: return _buildHomePage();
      case 1: return _buildCatalogPage();
      case 2: return _buildOrdersPage();
      case 3: return _buildFavoritesPage();
      case 4: return _buildProfilePage();
      default: return const SizedBox();
    }
  }

  // ABA 0: INÍCIO
  Widget _buildHomePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          color: RaizColors.subtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 2.2,
                child: Image.asset(
                  'assets/vitrine-botanica.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plantas que transformam seu dia.',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Encontre plantas, vasos, insumos e ferramentas.',
                      style: TextStyle(color: RaizColors.muted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() => _currentIndex = 1),
                      child: const Text('Ver cat?logo'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // CATEGORIAS RÁPIDAS
        Row(
          children: [
            _quickCatItem('plantas', '🌿', 'Plantas'),
            _quickCatItem('vasos', '🏺', 'Vasos'),
            _quickCatItem('insumos', '🌱', 'Insumos'),
            _quickCatItem('ferramentas', '🧰', 'Ferram.'),
          ],
        ),
        const SizedBox(height: 22),

        // DESTAQUES
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Destaques', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: RaizColors.ever)),
            TextButton(
              onPressed: () => setState(() => _currentIndex = 1),
              child: const Text('Ver todos', style: TextStyle(color: RaizColors.green, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildProductGrid(_products.take(4).toList()),
      ],
    );
  }

  Widget _quickCatItem(String cat, String icon, String title) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCategory = cat;
            _currentIndex = 1;
          });
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: RaizColors.border),
          ),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: RaizColors.ever)),
            ],
          ),
        ),
      ),
    );
  }

  // ABA 1: BUSCAR / CATÁLOGO
  Widget _buildCatalogPage() {
    final filtered = _products.where((p) {
      final matchCat = _selectedCategory == 'todos' || p.category == _selectedCategory;
      final matchText = '${p.name} ${p.seller} ${p.tag} ${p.description}'.toLowerCase().contains(_searchQuery.toLowerCase().trim());
      return matchCat && matchText;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Buscar plantas, vasos...',
              prefixIcon: const Icon(Icons.search, color: RaizColors.muted),
              filled: true,
              fillColor: RaizColors.field,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: ['todos', 'plantas', 'vasos', 'insumos', 'ferramentas'].map((cat) {
              final active = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: active,
                  label: Text(cat == 'todos' ? 'Todos' : cat[0].toUpperCase() + cat.substring(1)),
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: RaizColors.deep,
                  labelStyle: TextStyle(color: active ? Colors.white : RaizColors.muted, fontWeight: FontWeight.bold),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: active ? RaizColors.deep : RaizColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Nenhum produto encontrado.', style: TextStyle(color: RaizColors.muted)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildProductGrid(filtered),
                ),
        ),
      ],
    );
  }

  // GRADE DE PRODUTOS
  Widget _buildProductGrid(List<Product> list) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.68,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final p = list[i];
        final isFav = _favorites.contains(p.id);

        return GestureDetector(
          onTap: () => _openProductDetails(p),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: RaizColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Container(
                      height: 110,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [Color(0xFFF4FBF5), Color(0xFFDFEFE3)]),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                      ),
                      alignment: Alignment.center,
                      child: Text(p.emoji, style: const TextStyle(fontSize: 48)),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => _toggleFav(p.id),
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: Colors.white,
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: RaizColors.terracotta,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: RaizColors.mint, borderRadius: BorderRadius.circular(8)),
                        child: Text(p.tag, style: const TextStyle(color: RaizColors.deep, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 4),
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: RaizColors.ever), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(p.seller, style: const TextStyle(color: RaizColors.muted, fontSize: 11)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('R\$ ${p.price.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: RaizColors.ever)),
                          GestureDetector(
                            onTap: () => _addToCart(p),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: RaizColors.deep, borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.add, color: Colors.white, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // MODAL DETALHES DO PRODUTO
  void _openProductDetails(Product p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Detalhes do Produto', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            Expanded(
              child: ListView(
                children: [
                  Container(
                    height: 180,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFF5FCF6), Color(0xFFE1F0E4)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Text(p.emoji, style: const TextStyle(fontSize: 80)),
                  ),
                  const SizedBox(height: 16),
                  Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: RaizColors.ever)),
                  Text('${p.seller} • ★ ${p.rating} (${p.reviews} avaliações)', style: const TextStyle(color: RaizColors.muted, fontSize: 13)),
                  const SizedBox(height: 12),
                  Text('R\$ ${p.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: RaizColors.deep)),
                  const SizedBox(height: 12),
                  Text(p.description, style: const TextStyle(color: RaizColors.text, fontSize: 14)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: RaizColors.subtle, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('📦 Porte: ${p.size}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text('🚚 Transporte: ${p.fragile ? 'Item frágil (cuidados especiais)' : 'Manuseio padrão'}', style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Orientações de cuidado botânico:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(p.care, style: const TextStyle(color: RaizColors.muted, fontSize: 13)),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  _addToCart(p);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: RaizColors.deep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Adicionar ao carrinho', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MODAL CARRINHO E CHECKOUT
  void _openCartModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final delivery = _cart.isEmpty ? 0.0 : 15.90;
          final total = _cartSubtotal + delivery;

          return Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Meu Carrinho ($_cartCount)', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: _cart.isEmpty
                      ? const Center(child: Text('Seu carrinho está vazio 🛒', style: TextStyle(color: RaizColors.muted)))
                      : ListView.separated(
                          itemCount: _cart.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final item = _cart[i];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: RaizColors.field,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Text(item.product.emoji, style: const TextStyle(fontSize: 28)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text('R\$ ${item.product.price.toStringAsFixed(2)} cada', style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                                        onPressed: () {
                                          setState(() {
                                            if (item.qty > 1) {
                                              item.qty--;
                                            } else {
                                              _cart.removeAt(i);
                                            }
                                          });
                                          setModalState(() {});
                                        },
                                      ),
                                      Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline, size: 20),
                                        onPressed: () {
                                          setState(() => item.qty++);
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                if (_cart.isNotEmpty) ...[
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Subtotal:'), Text('R\$ ${_cartSubtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Entrega (Cáceres - MT):'), Text('R\$ ${delivery.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold))]),
                  const Divider(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)), Text('R\$ ${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: RaizColors.deep))]),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _checkout(total);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: const Text('Finalizar compra', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _checkout(double total) {
    setState(() {
      _activeOrder = ClientOrder(
        id: 12000 + (_products.length * 3),
        total: total,
        date: 'Hoje, agora',
        step: 0,
        items: List.from(_cart),
      );
      _cart.clear();
      _currentIndex = 2; // Leva para a aba de pedidos
    });
    _showToast('Pedido confirmado com sucesso!');
  }

  // ABA 2: PEDIDOS & TIMELINE
  Widget _buildOrdersPage() {
    if (_activeOrder == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 60, color: RaizColors.muted),
            const SizedBox(height: 12),
            const Text('Nenhum pedido recente.', style: TextStyle(color: RaizColors.muted, fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() => _currentIndex = 1),
              style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
              child: const Text('Fazer compras'),
            ),
          ],
        ),
      );
    }

    final o = _activeOrder!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: RaizColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: RaizColors.mint, borderRadius: BorderRadius.circular(10)),
                    child: Text('Pedido #${o.id}', style: const TextStyle(color: RaizColors.deep, fontWeight: FontWeight.bold)),
                  ),
                  Text('R\$ ${o.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: RaizColors.ever)),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Rua das Flores, 123 • Cáceres - MT', style: TextStyle(color: RaizColors.muted, fontSize: 12)),
              const Divider(height: 24),

              // TIMELINE VISUAL
              _timelineStep(0, 'Pedido confirmado', 'Compra registrada e paga', o.step),
              _timelineStep(1, 'Em preparação', 'Vendedor selecionando mudas', o.step),
              _timelineStep(2, 'Em transporte', 'Entregador em trânsito', o.step),
              _timelineStep(3, 'Entregue', 'Recebido no destino', o.step, isLast: true),

              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    if (o.step < 3) o.step++;
                  });
                  _showToast('Status avançado: ${o.statusText}');
                },
                icon: const Icon(Icons.skip_next),
                label: const Text('Simular próximo status'),
                style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
              if (o.step == 3) ...[
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _openRatingDialog,
                  style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('Avaliar pedido'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _timelineStep(int stepIndex, String title, String subtitle, int currentStep, {bool isLast = false}) {
    final isDone = currentStep > stepIndex;
    final isCurrent = currentStep == stepIndex;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: isDone ? RaizColors.green : isCurrent ? Colors.white : RaizColors.border,
                shape: BoxShape.circle,
                border: Border.all(color: isCurrent || isDone ? RaizColors.green : RaizColors.border, width: 2),
              ),
              child: isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            if (!isLast)
              Container(width: 2, height: 35, color: isDone ? RaizColors.green : RaizColors.border),
          ],
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isCurrent || isDone ? RaizColors.ever : RaizColors.muted)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: RaizColors.muted)),
          ],
        ),
      ],
    );
  }

  void _openRatingDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Avaliar Pedido', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Como foi sua experiência com a entrega e as plantas?'),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showToast('Avaliação 5 estrelas enviada! Obrigado.');
            },
            style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }

  // ABA 3: FAVORITOS
  Widget _buildFavoritesPage() {
    final favList = _products.where((p) => _favorites.contains(p.id)).toList();
    if (favList.isEmpty) {
      return const Center(child: Text('Você ainda não tem favoritos ♡', style: TextStyle(color: RaizColors.muted)));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildProductGrid(favList),
    );
  }

  // ABA 4: PERFIL
  Widget _buildProfilePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            children: [
              const CircleAvatar(radius: 34, backgroundColor: RaizColors.mint, child: Text('🪴', style: TextStyle(fontSize: 34))),
              const SizedBox(height: 12),
              const Text('Ana Cliente', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: RaizColors.ever)),
              const Text('ana@raiz.demo • (65) 99999-1234', style: TextStyle(color: RaizColors.muted, fontSize: 12)),
              const Divider(height: 30),
              ListTile(
                leading: const Icon(Icons.location_on_outlined, color: RaizColors.deep),
                title: const Text('Endereço principal'),
                subtitle: const Text('Rua das Flores, 123 • Cáceres - MT'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showToast('Endereço principal salvo'),
              ),
              ListTile(
                leading: const Icon(Icons.credit_card, color: RaizColors.deep),
                title: const Text('Formas de pagamento'),
                subtitle: const Text('Cartão cadastrado final •••• 4521'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showToast('Cartão ativo'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
