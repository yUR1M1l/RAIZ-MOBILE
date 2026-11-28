import 'package:flutter/material.dart';
import 'package:raiz_online/raiz_online.dart';
import 'package:raiz_ui/raiz_ui.dart';

// =========================================================================
// RAIZ — APP MOBILE DO ADMINISTRADOR (UA) (FLUTTER + POSTGRESQL + RBAC)
// =========================================================================

Future<void> main() =>
    runRaiz(RaizRole.admin, demo: const RaizAdminApp());

class RaizAdminApp extends StatelessWidget {
  const RaizAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAIZ Mobile — Admin (UA)',
      debugShowCheckedModeBanner: false,
      theme: buildRaizTheme(),
      home: const AdminHomeScreen(),
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> users = [
    {'id': 1, 'nome': 'Ana Beatriz Silva', 'email': 'ana.cliente@raiz.com', 'role': 'cliente', 'status': 'Ativo', 'cidade': 'Cáceres - MT'},
    {'id': 2, 'nome': 'Flora Verde (Lojista)', 'email': 'contato@floraverde.com', 'role': 'vendedor', 'status': 'Verificado', 'cidade': 'Cáceres - MT'},
    {'id': 3, 'nome': 'Lucas Motoboy', 'email': 'lucas.entrega@raiz.com', 'role': 'entregador', 'status': 'Verificado', 'cidade': 'Cáceres - MT'},
    {'id': 4, 'nome': 'Helena Martins (Admin UA)', 'email': 'admin@raizmarketplace.com', 'role': 'admin', 'status': 'Master RBAC', 'cidade': 'Cáceres - MT'},
    {'id': 5, 'nome': 'Carlos M. Silva', 'email': 'carlos.silva@email.com', 'role': 'cliente', 'status': 'Ativo', 'cidade': 'Cuiabá - MT'},
    {'id': 6, 'nome': 'Viveiro Pantanal', 'email': 'viveiro@pantanal.com', 'role': 'vendedor', 'status': 'Em análise', 'cidade': 'Cáceres - MT'},
  ];

  final List<Map<String, dynamic>> catalog = [
    {'id': 1, 'nome': 'Costela de Adão', 'vendedor': 'Flora Verde', 'preco': 79.90, 'estoque': 8, 'ativo': true, 'emoji': '🌿'},
    {'id': 2, 'nome': 'Zamioculca', 'vendedor': 'Flora Verde', 'preco': 49.90, 'estoque': 14, 'ativo': true, 'emoji': '🌱'},
    {'id': 3, 'nome': 'Lírio da Paz', 'vendedor': 'Casa Botânica', 'preco': 49.90, 'estoque': 6, 'ativo': true, 'emoji': '🌾'},
    {'id': 4, 'nome': 'Vaso de Cerâmica', 'vendedor': 'Ateliê Terra', 'preco': 34.90, 'estoque': 12, 'ativo': true, 'emoji': '🪴'},
  ];

  final List<Map<String, dynamic>> disputes = [
    {'id': 901, 'pedido': 12344, 'cliente': 'Carlos M. Silva', 'loja': 'Flora Verde', 'motivo': 'Folhagem levemente amarelada no transporte', 'valor': 64.90, 'status': 'Em análise'},
    {'id': 902, 'pedido': 12340, 'cliente': 'Mariana Costa', 'loja': 'Ateliê Terra', 'motivo': 'Atraso de 25 min na entrega por chuva forte', 'valor': 15.90, 'status': 'Resolvida'},
    {'id': 903, 'pedido': 12345, 'cliente': 'Ana Beatriz', 'loja': 'Flora Verde', 'motivo': 'Solicitação de troca de cor do cachepô de cerâmica', 'valor': 39.90, 'status': 'Aberta'},
  ];

  final List<Map<String, dynamic>> securityLogs = [
    {'id': 1, 'data': 'Hoje, 14:42', 'email': 'admin@raizmarketplace.com', 'role': 'admin', 'endpoint': 'GET /api/admin/dashboard', 'http': 200, 'detalhe': 'Acesso autorizado via JWT RBAC (UA)'},
    {'id': 2, 'data': 'Hoje, 14:38', 'email': 'ana.cliente@raiz.com', 'role': 'cliente', 'endpoint': 'DELETE /api/vendedor/produtos/1', 'http': 403, 'detalhe': 'RBAC Forbidden: Perfil cliente bloqueado em rota exclusiva de vendedor'},
    {'id': 3, 'data': 'Hoje, 14:31', 'email': 'lucas.entrega@raiz.com', 'role': 'entregador', 'endpoint': 'GET /api/admin/usuarios', 'http': 403, 'detalhe': 'RBAC Forbidden: Perfil entregador bloqueado em rota exclusiva de admin'},
    {'id': 4, 'data': 'Hoje, 14:15', 'email': 'anonimo@externo.com', 'role': 'visitante', 'endpoint': 'POST /api/cliente/pedidos', 'http': 401, 'detalhe': 'Unauthorized: Token Bearer ausente no cabeçalho HTTP'},
  ];

  String money(double v) => 'R\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      _buildUsers(),
      _buildCatalog(),
      _buildDisputes(),
      _buildSecurity(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const RaizAppBarTitle(
          title: 'Painel administrativo',
          subtitle: 'RAIZ',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'In?cio'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Usuários'),
          NavigationDestination(icon: Icon(Icons.eco), label: 'Catálogo'),
          NavigationDestination(icon: Icon(Icons.gavel), label: 'Disputas'),
          NavigationDestination(icon: Icon(Icons.security), label: 'Segurança'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1B4332), Color(0xFF2D6A4F)]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🛡️ Governança 360° (UA)', style: TextStyle(color: Color(0xFFD8F3DC), fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('Visão Consolidada do Ecossistema RAIZ', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              Text('Monitoramento em tempo real de GMV, usuários (UC, UP, UE, UA), catálogo e segurança RBAC.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.5,
          children: [
            _kpiCard('GMV Acumulado', 'R\$ 1.619,50', '3 pedidos ativos'),
            _kpiCard('Base de Usuários', '${users.length} contas', 'UC, UP, UE e UA'),
            _kpiCard('Catálogo Ativo', '${catalog.where((p) => p['ativo'] == true).length}/${catalog.length}', 'Moderação ativa'),
            _kpiCard('Bloqueios RBAC', '3 eventos', 'HTTP 401/403'),
          ],
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, String sub) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE3DCCF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1B4332))),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11, color: Color(0xFF2D6A4F))),
        ],
      ),
    );
  }

  Widget _buildUsers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Gestão de Usuários (CRUD)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...users.map((u) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFD8F3DC),
                  child: Text(u['role'].toString().toUpperCase().substring(0, 2)),
                ),
                title: Text(u['nome'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${u['email']} • ${u['cidade']}\nPerfil: ${u['role']} (${u['status']})', style: const TextStyle(fontSize: 12)),
                isThreeLine: true,
              ),
            )),
      ],
    );
  }

  Widget _buildCatalog() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Moderação de Catálogo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...catalog.map((p) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Text(p['emoji'], style: const TextStyle(fontSize: 28)),
                title: Text(p['nome'], style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${p['vendedor']} • ${money(p['preco'])} • Estoque: ${p['estoque']}'),
                trailing: Switch(
                  value: p['ativo'],
                  onChanged: (v) => setState(() => p['ativo'] = v),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildDisputes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Central de Disputas (CRUD)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...disputes.map((d) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('Disputa #${d['id']} • Pedido #${d['pedido']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${d['cliente']} vs ${d['loja']}\n${d['motivo']} • ${money(d['valor'])}', style: const TextStyle(fontSize: 12)),
                isThreeLine: true,
                trailing: TextButton(
                  onPressed: () => setState(() => d['status'] = 'Resolvida'),
                  child: Text(d['status']),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildSecurity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Auditoria de Segurança & RBAC', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...securityLogs.map((l) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: l['http'] == 200 ? const Color(0xFFD8F3DC) : const Color(0xFFFEE2E2),
                  child: Text('${l['http']}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: l['http'] == 200 ? const Color(0xFF1B4332) : Colors.red)),
                ),
                title: Text('${l['endpoint']} (${l['role']})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${l['detalhe']}\n${l['email']} • ${l['data']}', style: const TextStyle(fontSize: 11)),
                isThreeLine: true,
              ),
            )),
      ],
    );
  }
}
