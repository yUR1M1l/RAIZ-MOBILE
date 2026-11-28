import 'package:flutter/material.dart';
import 'package:raiz_online/raiz_online.dart';
import 'package:raiz_ui/raiz_ui.dart';

Future<void> main() =>
    runRaiz(RaizRole.entregador, demo: const RaizEntregadorApp());

// CORES DO DESIGN SYSTEM RAIZ (99% FIEL AO WEB)
class DeliveryOpportunity {
  final int id;
  final String distance;
  final double value;
  final String pickup;
  final String pickupAddress;
  final String drop;
  final String dropAddress;
  final String item;
  final String emoji;
  final bool fragile;
  final String size;
  final String note;

  DeliveryOpportunity({
    required this.id,
    required this.distance,
    required this.value,
    required this.pickup,
    required this.pickupAddress,
    required this.drop,
    required this.dropAddress,
    required this.item,
    required this.emoji,
    required this.fragile,
    required this.size,
    required this.note,
  });
}

class DeliveryHistoryItem {
  final int id;
  final double value;
  final String status;
  final String date;
  DeliveryHistoryItem({required this.id, required this.value, required this.status, required this.date});
}

class RaizEntregadorApp extends StatelessWidget {
  const RaizEntregadorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAIZ Entregador',
      debugShowCheckedModeBanner: false,
      theme: buildRaizTheme(),
      home: const CourierMainScreen(),
    );
  }
}

class CourierMainScreen extends StatefulWidget {
  const CourierMainScreen({super.key});

  @override
  State<CourierMainScreen> createState() => _CourierMainScreenState();
}

class _CourierMainScreenState extends State<CourierMainScreen> {
  int _currentIndex = 0;
  bool _isOnline = true;
  double _wallet = 245.30;
  int _todayDeliveries = 0;
  double _todayEarnings = 0.0;

  final List<DeliveryOpportunity> _deliveries = [
    DeliveryOpportunity(
      id: 5842,
      distance: '2,1 km',
      value: 12.50,
      pickup: 'Floricultura Verde Vida',
      pickupAddress: 'Rua das Flores, 123 • Cáceres - MT',
      drop: 'Jardim Primavera',
      dropAddress: 'Rua Ipê, 456 • Cáceres - MT',
      item: 'Costela de Adão',
      emoji: '🌿',
      fragile: true,
      size: 'Médio porte',
      note: 'Manter a planta em pé e evitar exposição direta ao sol.',
    ),
    DeliveryOpportunity(
      id: 5841,
      distance: '4,8 km',
      value: 18.90,
      pickup: 'Viveiro Raízes',
      pickupAddress: 'Av. Getúlio Vargas, 321 • Cáceres - MT',
      drop: 'Centro',
      dropAddress: 'Rua Cuiabá, 789 • Cáceres - MT',
      item: 'Zamioculca',
      emoji: '🌱',
      fragile: true,
      size: 'Pequeno porte',
      note: 'Transportar o vaso em posição estável sem amassar as folhas.',
    ),
    DeliveryOpportunity(
      id: 5839,
      distance: '3,6 km',
      value: 15.00,
      pickup: 'Casa Botânica',
      pickupAddress: 'Rua Tiradentes, 119 • Cáceres - MT',
      drop: 'Jardim Guanabara',
      dropAddress: 'Rua 13 de Junho, 402 • Cáceres - MT',
      item: 'Substrato Orgânico 2kg',
      emoji: '🧺',
      fragile: false,
      size: 'Pacote 2 kg',
      note: 'Conferir se o pacote está bem lacrado antes da partida.',
    ),
  ];

  final List<DeliveryHistoryItem> _history = [
    DeliveryHistoryItem(id: 5837, value: 9.50, status: 'Cancelada', date: 'Ontem, 10:10'),
    DeliveryHistoryItem(id: 5835, value: 22.00, status: 'Concluída', date: '12/09/2026'),
  ];

  DeliveryOpportunity? _currentDelivery;
  int _deliveryStep = 0; // 0: A caminho da coleta, 1: Coletado / Em rota, 2: Entregue
  String _historyFilter = 'todas';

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

  @override
  Widget build(BuildContext context) {
    final titles = ['Painel do Entregador', 'Entregas Disponíveis', 'Rota Ativa', 'Histórico', 'Minha Carteira'];

    return Scaffold(
      appBar: AppBar(
        title: RaizAppBarTitle(
          title: titles[_currentIndex],
          subtitle: _isOnline ? 'RAIZ ? Dispon?vel' : 'RAIZ ? Indispon?vel',
        ),
        actions: [
          Row(
            children: [
              Text(_isOnline ? 'Online' : 'Offline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _isOnline ? RaizColors.green : RaizColors.muted)),
              Switch(
                value: _isOnline,
                activeThumbColor: RaizColors.green,
                onChanged: (v) {
                  setState(() => _isOnline = v);
                  _showToast(v ? 'Você está ONLINE' : 'Você ficou OFFLINE');
                },
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: RaizColors.deep),
            onPressed: () => _showToast('Sem novas notificações de corrida'),
          ),
        ],
      ),
      body: _buildPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.two_wheeler_outlined), selectedIcon: Icon(Icons.two_wheeler, color: RaizColors.deep), label: 'Início'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _isOnline && _deliveries.isNotEmpty,
              label: Text('${_deliveries.length}'),
              backgroundColor: RaizColors.green,
              child: const Icon(Icons.list_alt),
            ),
            selectedIcon: Badge(
              isLabelVisible: _isOnline && _deliveries.isNotEmpty,
              label: Text('${_deliveries.length}'),
              backgroundColor: RaizColors.green,
              child: const Icon(Icons.list_alt, color: RaizColors.deep),
            ),
            label: 'Entregas',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _currentDelivery != null,
              label: const Text('!'),
              backgroundColor: RaizColors.blue,
              child: const Icon(Icons.map_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _currentDelivery != null,
              label: const Text('!'),
              backgroundColor: RaizColors.blue,
              child: const Icon(Icons.map, color: RaizColors.deep),
            ),
            label: 'Mapa',
          ),
          const NavigationDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history, color: RaizColors.deep), label: 'Histórico'),
          const NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet, color: RaizColors.deep), label: 'Carteira'),
        ],
      ),
    );
  }

  Widget _buildPage() {
    switch (_currentIndex) {
      case 0: return _buildHomePage();
      case 1: return _buildDeliveriesPage();
      case 2: return _buildActiveDeliveryPage();
      case 3: return _buildHistoryPage();
      case 4: return _buildWalletPage();
      default: return const SizedBox();
    }
  }

  // ABA 0: INÍCIO
  Widget _buildHomePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Olá, Pedro! 👋', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: RaizColors.ever)),
        Text(
          _isOnline ? 'Você está online e pronto para receber entregas.' : 'Você está offline. Ative sua disponibilidade para faturar.',
          style: const TextStyle(color: RaizColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 16),

        // HERO CARD STATUS
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isOnline
                  ? [const Color(0xFFE3F6E7), const Color(0xFFF6FBF7)]
                  : [const Color(0xFFFFF3E0), const Color(0xFFFFFDF9)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _isOnline ? const Color(0xFFD8ECD9) : const Color(0xFFFFE0B2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isOnline ? RaizColors.mint : const Color(0xFFFFCC80),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _isOnline ? '● Conectado à Rede' : '○ Modo Desconectado',
                  style: TextStyle(
                    color: _isOnline ? RaizColors.deep : const Color(0xFFE65100),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isOnline ? 'Novas entregas disponíveis!' : 'Fique online para receber corridas',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: RaizColors.ever),
              ),
              const SizedBox(height: 6),
              Text(
                _isOnline
                    ? '${_deliveries.length} oportunidade(s) aguardando parceiros em Cáceres - MT.'
                    : 'Ative sua chave de disponibilidade para ver valores e rotas na região.',
                style: const TextStyle(color: RaizColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () {
                  if (!_isOnline) {
                    setState(() => _isOnline = true);
                  }
                  setState(() => _currentIndex = 1);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: RaizColors.deep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(_isOnline ? 'Ver oportunidades disponíveis' : 'Ficar online agora'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // MÉTRICAS
        Row(
          children: [
            Expanded(child: _metricCard('Entregas hoje', '$_todayDeliveries', 'Meta: 5/dia')),
            const SizedBox(width: 12),
            Expanded(child: _metricCard('Ganhos de hoje', 'R\$ ${_todayEarnings.toStringAsFixed(2)}', 'Líquido')),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: RaizColors.border)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Saldo em Carteira', style: TextStyle(color: RaizColors.muted, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('R\$ ${_wallet.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: RaizColors.deep)),
                ],
              ),
              ElevatedButton(
                onPressed: () => setState(() => _currentIndex = 4),
                style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Ver carteira'),
              ),
            ],
          ),
        ),

        if (_currentDelivery != null) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RaizColors.blueBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: RaizColors.blue.withAlpha(100)),
            ),
            child: Row(
              children: [
                const Icon(Icons.navigation, color: RaizColors.blue, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Corrida em Andamento #${_currentDelivery!.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: RaizColors.blue)),
                      Text('${_currentDelivery!.item} • R\$ ${_currentDelivery!.value.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: RaizColors.text)),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _currentIndex = 2),
                  style: ElevatedButton.styleFrom(backgroundColor: RaizColors.blue, foregroundColor: Colors.white),
                  child: const Text('Ver rota'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricCard(String label, String value, String sub) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: RaizColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: RaizColors.muted, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: RaizColors.ever)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(color: RaizColors.green, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ABA 1: ENTREGAS DISPONÍVEIS
  Widget _buildDeliveriesPage() {
    if (!_isOnline) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.two_wheeler_outlined, size: 60, color: RaizColors.muted),
            const SizedBox(height: 12),
            const Text('Você está offline.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Fique online para receber corridas.', style: TextStyle(color: RaizColors.muted)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() => _isOnline = true),
              style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
              child: const Text('Ficar online'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Disponíveis (${_deliveries.length})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: RaizColors.mint, borderRadius: BorderRadius.circular(10)),
              child: const Text('● Online', style: TextStyle(color: RaizColors.deep, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_deliveries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('Nenhuma corrida disponível no momento.', style: TextStyle(color: RaizColors.muted))),
          )
        else
          ..._deliveries.map((d) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: RaizColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('📍 Distância: ${d.distance}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('R\$ ${d.value.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: RaizColors.green)),
                  ],
                ),
                const Divider(height: 20),
                Text('🟢 Coleta: ${d.pickup}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: RaizColors.deep)),
                Text(d.pickupAddress, style: const TextStyle(color: RaizColors.muted, fontSize: 11)),
                const SizedBox(height: 8),
                Text('🔴 Entrega: ${d.drop}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFC62828))),
                Text(d.dropAddress, style: const TextStyle(color: RaizColors.muted, fontSize: 11)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: RaizColors.subtle, borderRadius: BorderRadius.circular(10)),
                      child: Text('${d.emoji} ${d.item}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    if (d.fragile)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(10)),
                        child: const Text('⚠ Frágil', style: TextStyle(fontSize: 11, color: Color(0xFFA45100), fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _openDeliveryModal(d),
                    style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('Ver detalhes e aceitar'),
                  ),
                ),
              ],
            ),
          )),
      ],
    );
  }

  void _openDeliveryModal(DeliveryOpportunity d) {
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
                Text('Entrega #${d.id}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Valor da Corrida:'),
                Text('R\$ ${d.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: RaizColors.green)),
              ],
            ),
            const SizedBox(height: 16),
            Text('🟢 Ponto de Coleta: ${d.pickup}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text(d.pickupAddress, style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
            const SizedBox(height: 12),
            Text('🔴 Ponto de Destino: ${d.drop}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFC62828))),
            Text(d.dropAddress, style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: RaizColors.subtle, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Text(d.emoji, style: const TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.item, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('Porte: ${d.size} • ${d.fragile ? 'Frágil' : 'Padrão'}', style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Orientações de transporte: ${d.note}', style: const TextStyle(fontSize: 12, color: RaizColors.muted)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _currentDelivery = d;
                    _deliveryStep = 0;
                    _deliveries.removeWhere((item) => item.id == d.id);
                    _currentIndex = 2; // Leva ao mapa
                  });
                  Navigator.pop(context);
                  _showToast('Corrida aceita! Siga para a coleta.');
                },
                style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: Text('Aceitar entrega por R\$ ${d.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ABA 2: MAPA E ROTA ATIVA
  Widget _buildActiveDeliveryPage() {
    if (_currentDelivery == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.map_outlined, size: 60, color: RaizColors.muted),
            const SizedBox(height: 12),
            const Text('Nenhuma entrega em andamento.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Aceite uma corrida para visualizar o mapa.', style: TextStyle(color: RaizColors.muted)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() => _currentIndex = 1),
              style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
              child: const Text('Ver entregas'),
            ),
          ],
        ),
      );
    }

    final d = _currentDelivery!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Corrida #${d.id}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text('R\$ ${d.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: RaizColors.green)),
          ],
        ),
        const SizedBox(height: 14),

        // MAPA ESTILIZADO EM FLUTTER
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1EC),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: RaizColors.border),
          ),
          child: Stack(
            children: [
              // Ruas estilizadas
              Positioned(
                top: 70,
                left: -20,
                right: -20,
                height: 18,
                child: Container(color: Colors.white),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                left: 120,
                width: 16,
                child: Container(color: Colors.white),
              ),
              Positioned(
                bottom: 50,
                left: -20,
                right: -20,
                height: 14,
                child: Container(color: Colors.white),
              ),

              // Pin verde (coleta)
              const Positioned(
                top: 55,
                left: 60,
                child: CircleAvatar(radius: 14, backgroundColor: RaizColors.green, child: Icon(Icons.store, size: 14, color: Colors.white)),
              ),
              // Pin azul (posição do entregador)
              const Positioned(
                top: 100,
                left: 150,
                child: CircleAvatar(radius: 12, backgroundColor: RaizColors.blue, child: Icon(Icons.two_wheeler, size: 12, color: Colors.white)),
              ),
              // Pin vermelho (destino)
              const Positioned(
                bottom: 40,
                right: 50,
                child: CircleAvatar(radius: 14, backgroundColor: Color(0xFFE53935), child: Icon(Icons.location_on, size: 14, color: Colors.white)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => _showToast('GPS simulado ativo em Cáceres - MT'),
          icon: const Icon(Icons.navigation),
          label: const Text('Iniciar navegação GPS'),
          style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
        const SizedBox(height: 18),

        // TIMELINE DA ROTA
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Etapas da Entrega', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 14),
              _deliveryTimelineItem(0, 'Coleta', d.pickup, _deliveryStep),
              _deliveryTimelineItem(1, 'Em transporte seguro', 'Siga para o endereço do cliente', _deliveryStep),
              _deliveryTimelineItem(2, 'Entrega', d.drop, _deliveryStep, isLast: true),

              const Divider(height: 24),

              if (_deliveryStep == 0)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _confirmPickupDialog(d),
                    style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
                    child: const Text('Confirmar coleta na loja'),
                  ),
                )
              else if (_deliveryStep == 1)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _confirmDropoffDialog(d),
                    style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
                    child: const Text('Confirmar entrega ao cliente'),
                  ),
                )
              else
                Column(
                  children: [
                    const Icon(Icons.check_circle, color: RaizColors.green, size: 48),
                    const SizedBox(height: 8),
                    const Text('Entrega concluída!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('+ R\$ ${d.value.toStringAsFixed(2)} adicionados à carteira', style: const TextStyle(color: RaizColors.green, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _currentDelivery = null;
                          _deliveryStep = 0;
                          _currentIndex = 1;
                        });
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
                      child: const Text('Voltar para entregas'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _deliveryTimelineItem(int stepIdx, String title, String subtitle, int currentStep, {bool isLast = false}) {
    final isDone = currentStep > stepIdx;
    final isCurrent = currentStep == stepIdx;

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
                border: Border.all(color: isDone || isCurrent ? RaizColors.green : RaizColors.border, width: 2),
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

  void _confirmPickupDialog(DeliveryOpportunity d) {
    bool checked = false;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirmar Coleta', style: TextStyle(fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Loja: ${d.pickup}'),
              Text('Item: ${d.item} (${d.size})'),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: checked,
                title: const Text('Confirmo que coletei a planta e vaso em perfeitas condições.', style: TextStyle(fontSize: 12)),
                onChanged: (v) => setDialogState(() => checked = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (!checked) {
                  _showToast('Marque a confirmação');
                  return;
                }
                setState(() => _deliveryStep = 1);
                Navigator.pop(context);
                _showToast('Coleta confirmada! Siga para a entrega.');
              },
              style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDropoffDialog(DeliveryOpportunity d) {
    bool checked = false;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirmar Entrega', style: TextStyle(fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Destino: ${d.drop}'),
              Text(d.dropAddress, style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: checked,
                title: const Text('Confirmo que entreguei o pedido botânico ao cliente.', style: TextStyle(fontSize: 12)),
                onChanged: (v) => setDialogState(() => checked = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (!checked) {
                  _showToast('Marque a confirmação');
                  return;
                }
                setState(() {
                  _deliveryStep = 2;
                  _wallet += d.value;
                  _todayDeliveries += 1;
                  _todayEarnings += d.value;
                  _history.insert(0, DeliveryHistoryItem(id: d.id, value: d.value, status: 'Concluída', date: 'Hoje, agora'));
                });
                Navigator.pop(context);
                _showToast('Entrega finalizada com sucesso! + R\$ ${d.value.toStringAsFixed(2)}');
              },
              style: ElevatedButton.styleFrom(backgroundColor: RaizColors.deep, foregroundColor: Colors.white),
              child: const Text('Finalizar'),
            ),
          ],
        ),
      ),
    );
  }

  // ABA 3: HISTÓRICO
  Widget _buildHistoryPage() {
    final filtered = _history.where((h) {
      if (_historyFilter == 'concluidas') return h.status == 'Concluída';
      if (_historyFilter == 'canceladas') return h.status == 'Cancelada';
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _historyFilterChip('todas', 'Todas (${_history.length})'),
              const SizedBox(width: 8),
              _historyFilterChip('concluidas', 'Concluídas'),
              const SizedBox(width: 8),
              _historyFilterChip('canceladas', 'Canceladas'),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final h = filtered[i];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: RaizColors.border)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Corrida #${h.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(h.date, style: const TextStyle(color: RaizColors.muted, fontSize: 12)),
                      ],
                    ),
                    Row(
                      children: [
                        Text('R\$ ${h.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: h.status == 'Concluída' ? RaizColors.mint : const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            h.status,
                            style: TextStyle(
                              color: h.status == 'Concluída' ? RaizColors.deep : const Color(0xFFD32F2F),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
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

  Widget _historyFilterChip(String val, String label) {
    final active = _historyFilter == val;
    return FilterChip(
      selected: active,
      label: Text(label),
      onSelected: (_) => setState(() => _historyFilter = val),
      selectedColor: RaizColors.deep,
      labelStyle: TextStyle(color: active ? Colors.white : RaizColors.muted, fontWeight: FontWeight.bold, fontSize: 12),
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? RaizColors.deep : RaizColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  // ABA 4: CARTEIRA
  Widget _buildWalletPage() {
    final barValues = [24, 42, 35, 58, 48, 70, 62];
    final days = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [RaizColors.deep, Color(0xFF40916C)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Saldo disponível para saque Pix', style: TextStyle(color: Color(0xFFD8F3DC), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('R\$ ${_wallet.toStringAsFixed(2)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => _showToast('Transferência Pix simulada com sucesso!'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: RaizColors.deep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Sacar valor via Pix', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: RaizColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Ganhos da Semana', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text('R\$ 98,40', style: TextStyle(fontWeight: FontWeight.w900, color: RaizColors.green, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 100,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: barValues[i].toDouble(),
                            width: 18,
                            decoration: BoxDecoration(color: RaizColors.green, borderRadius: BorderRadius.circular(4)),
                          ),
                          const SizedBox(height: 6),
                          Text(days[i], style: const TextStyle(fontSize: 10, color: RaizColors.muted)),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        const Text('Últimas Transações', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: RaizColors.ever)),
        const SizedBox(height: 10),
        ..._history.where((h) => h.status == 'Concluída').map((h) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: RaizColors.border)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const CircleAvatar(radius: 16, backgroundColor: RaizColors.subtle, child: Icon(Icons.check, size: 16, color: RaizColors.green)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Entrega #${h.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(h.date, style: const TextStyle(color: RaizColors.muted, fontSize: 11)),
                    ],
                  ),
                ],
              ),
              Text('+ R\$ ${h.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, color: RaizColors.green, fontSize: 14)),
            ],
          ),
        )),
      ],
    );
  }
}
