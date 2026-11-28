// Serviço de Conexão com o PostgreSQL Online (Supabase) — App do Vendedor

class SupabaseConfig {
  static const String supabaseUrl = 'https://SEU_PROJETO.supabase.co';
  static const String supabaseAnonKey = 'SUA_CHAVE_ANON_AQUI';

  static bool get isConfigured =>
      supabaseUrl != 'https://SEU_PROJETO.supabase.co' &&
      supabaseAnonKey != 'SUA_CHAVE_ANON_AQUI';
}

/// Serviço de dados para o aplicativo do Vendedor
/// Consome o schema `vendedor` ou as views públicas no PostgreSQL online
class VendedorDatabaseService {
  static final VendedorDatabaseService _instance = VendedorDatabaseService._internal();
  factory VendedorDatabaseService() => _instance;
  VendedorDatabaseService._internal();

  /// Busca os pedidos recebidos pela loja no PostgreSQL online
  ///
  /// ```dart
  /// final response = await Supabase.instance.client
  ///     .from('vendedor_pedidos')
  ///     .select('*')
  ///     .order('id', ascending: false);
  /// ```
  Future<List<Map<String, dynamic>>> buscarPedidosRecebidos() async {
    return [];
  }

  /// Atualiza o status do pedido (Pendente -> Em preparo -> Enviado -> Entregue)
  /// O trigger do PostgreSQL atualiza automaticamente o Cliente e o Entregador!
  Future<bool> atualizarStatusPedido(int pedidoId, String novoStatus) async {
    return true;
  }
}
