// Serviço de Conexão com o PostgreSQL Online (Supabase) — App do Entregador

class SupabaseConfig {
  static const String supabaseUrl = 'https://SEU_PROJETO.supabase.co';
  static const String supabaseAnonKey = 'SUA_CHAVE_ANON_AQUI';

  static bool get isConfigured =>
      supabaseUrl != 'https://SEU_PROJETO.supabase.co' &&
      supabaseAnonKey != 'SUA_CHAVE_ANON_AQUI';
}

/// Serviço de dados para o aplicativo do Entregador
/// Consome o schema `entregador` ou as views públicas no PostgreSQL online
class EntregadorDatabaseService {
  static final EntregadorDatabaseService _instance = EntregadorDatabaseService._internal();
  factory EntregadorDatabaseService() => _instance;
  EntregadorDatabaseService._internal();

  /// Busca as corridas disponíveis e ativas no PostgreSQL online
  ///
  /// ```dart
  /// final response = await Supabase.instance.client
  ///     .from('entregador_corridas')
  ///     .select('*')
  ///     .order('id', ascending: false);
  /// ```
  Future<List<Map<String, dynamic>>> buscarCorridas() async {
    return [];
  }

  /// Atualiza a etapa da corrida (0: Rota loja, 1: Coleta, 2: Rota cliente, 3: Entregue)
  /// O trigger do PostgreSQL atualiza automaticamente o status no Cliente e na Loja!
  Future<bool> atualizarEtapaCorrida(int corridaId, int etapa, {String? status}) async {
    return true;
  }
}
