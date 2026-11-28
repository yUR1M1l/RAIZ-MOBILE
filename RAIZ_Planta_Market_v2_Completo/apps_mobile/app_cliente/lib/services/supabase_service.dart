// Serviço de Conexão com o PostgreSQL Online (Supabase) — App do Cliente

class SupabaseConfig {
  // Substitua com a URL e chave pública do seu projeto Supabase
  static const String supabaseUrl = 'https://SEU_PROJETO.supabase.co';
  static const String supabaseAnonKey = 'SUA_CHAVE_ANON_AQUI';

  static bool get isConfigured =>
      supabaseUrl != 'https://SEU_PROJETO.supabase.co' &&
      supabaseAnonKey != 'SUA_CHAVE_ANON_AQUI';
}

/// Serviço de dados para o aplicativo do Cliente
/// Consome o schema `cliente` ou as views públicas no PostgreSQL online
class ClienteDatabaseService {
  static final ClienteDatabaseService _instance = ClienteDatabaseService._internal();
  factory ClienteDatabaseService() => _instance;
  ClienteDatabaseService._internal();

  /// Exemplo de carregamento de catálogo do PostgreSQL:
  ///
  /// ```dart
  /// final response = await Supabase.instance.client
  ///     .from('cliente_produtos')
  ///     .select('*');
  /// ```
  Future<List<Map<String, dynamic>>> buscarCatalogoProdutos() async {
    // Retorna lista com os dados do PostgreSQL online
    return [];
  }

  /// Exemplo de envio de pedido para o PostgreSQL:
  ///
  /// ```dart
  /// await Supabase.instance.client
  ///     .from('cliente_pedidos')
  ///     .insert({
  ///       'id': pedidoId,
  ///       'cliente_nome': 'Ana Beatriz',
  ///       'total': total,
  ///       'status': 'Confirmado',
  ///     });
  /// ```
  Future<bool> enviarPedido({
    required int id,
    required double total,
    required String data,
    required List<Map<String, dynamic>> itens,
  }) async {
    return true;
  }
}
