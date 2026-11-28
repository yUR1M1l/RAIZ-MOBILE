import 'dart:math';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// SQLite local (Android/iOS) + fila de alteracoes + REST PostgreSQL/Supabase.
/// Estrutura remota: database/05_PERSISTENCIA_SEGURA_SUPABASE.sql
class RaizRepository {
  static final RaizRepository instance = RaizRepository._();
  RaizRepository._();
  Database? _db;
  SupabaseClient get remote => Supabase.instance.client;
  User? get user => remote.auth.currentUser;
  String get owner => user?.id ?? 'guest';

  Future<Database> get db async {
    if (_db != null) return _db!;
    final file = path.join(await getDatabasesPath(), 'raiz_persistencia_v1.db');
    _db = await openDatabase(file, version: 1, onCreate: (db, version) async {
      await db.execute('''CREATE TABLE produtos (
        id TEXT PRIMARY KEY, owner_id TEXT NOT NULL, nome TEXT NOT NULL,
        categoria TEXT NOT NULL, preco REAL NOT NULL, estoque INTEGER NOT NULL,
        descricao TEXT NOT NULL, ativo INTEGER NOT NULL, updated_at TEXT NOT NULL,
        deleted_at TEXT, pending INTEGER NOT NULL DEFAULT 1)''');
      await db.execute('''CREATE TABLE perfis (
        id TEXT PRIMARY KEY, nome TEXT NOT NULL, telefone TEXT NOT NULL,
        updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
        pending INTEGER NOT NULL DEFAULT 1)''');
    });
    return _db!;
  }

  String _uuid() {
    final r = Random.secure();
    final bytes = List<int>.generate(16, (_) => r.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<List<Map<String, dynamic>>> listProducts({String search = ''}) async {
    final conn = await db;
    final rows = await conn.query('produtos',
      where: "deleted_at IS NULL AND (owner_id = ? OR owner_id = 'guest')",
      whereArgs: [owner], orderBy: 'updated_at DESC');
    final term = search.toLowerCase();
    return rows.map((e) => Map<String, dynamic>.from(e))
      .where((p) => p['nome'].toString().toLowerCase().contains(term) ||
                    p['descricao'].toString().toLowerCase().contains(term))
      .toList();
  }

  Future<Map<String, dynamic>?> getProduct(String id) async {
    final rows = await (await db).query('produtos', where: 'id = ? AND (owner_id = ? OR owner_id = ?)',
      whereArgs: [id, owner, 'guest'], limit: 1);
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<void> saveProduct({String? id, required String nome,
    required String categoria, required double preco, required int estoque,
    required String descricao, required bool ativo}) async {
    if (nome.trim().length < 2 || preco < 0 || estoque < 0 || !preco.isFinite) {
      throw ArgumentError('Informe nome, preco e estoque validos.');
    }
    final allowed = ['plantas', 'vasos', 'insumos', 'ferramentas'];
    if (!allowed.contains(categoria)) throw ArgumentError('Categoria invalida.');
    final previous = id == null ? null : await getProduct(id);
    if (id != null && previous == null) throw StateError('Produto nao encontrado.');
    await (await db).insert('produtos', {
      'id': id ?? _uuid(), 'owner_id': previous?['owner_id'] ?? owner,
      'nome': nome.trim(), 'categoria': categoria, 'preco': preco, 'estoque': estoque,
      'descricao': descricao.trim(), 'ativo': ativo ? 1 : 0,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'deleted_at': null, 'pending': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteProduct(String id) async {
    final existing = await getProduct(id);
    if (existing == null) throw StateError('Produto nao encontrado.');
    await (await db).update('produtos', {
      'deleted_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(), 'pending': 1,
    }, where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final rows = await (await db).query('perfis', where: 'id = ?', whereArgs: [owner], limit: 1);
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<void> saveProfile(String nome, String telefone) async {
    if (nome.trim().length < 2) throw ArgumentError('Nome deve ter pelo menos 2 caracteres.');
    await (await db).insert('perfis', {'id': owner, 'nome': nome.trim(),
      'telefone': telefone.trim(), 'deleted': 0, 'pending': 1,
      'updated_at': DateTime.now().toUtc().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<void> deleteProfile() async {
    await (await db).insert('perfis', {'id': owner, 'nome': '', 'telefone': '',
      'deleted': 1, 'pending': 1, 'updated_at': DateTime.now().toUtc().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> pendingCount() async {
    final prod = Sqflite.firstIntValue(await (await db).rawQuery(
      "SELECT COUNT(*) FROM produtos WHERE pending = 1 AND (owner_id = ? OR owner_id = 'guest')", [owner])) ?? 0;
    final profiles = Sqflite.firstIntValue(await (await db).rawQuery(
      "SELECT COUNT(*) FROM perfis WHERE pending = 1 AND (id = ? OR id = 'guest')", [owner])) ?? 0;
    return prod + profiles;
  }

  /// Envia somente mudancas pendentes, depois baixa itens do dono.
  /// O ultimo dispositivo a enviar uma alteracao pendente vence.
  Future<void> sync() async {
    final logged = user;
    if (logged == null || remote.auth.currentSession == null) {
      throw StateError('Faca login para sincronizar com Supabase.');
    }
    final conn = await db;
    final dirty = await conn.query('produtos', where: "pending = 1 AND (owner_id = ? OR owner_id = 'guest')", whereArgs: [logged.id]);
    for (final p in dirty) {
      final body = <String, dynamic>{
        'id': p['id'], 'owner_id': logged.id,
        'nome': p['nome'], 'categoria': p['categoria'], 'preco': p['preco'],
        'estoque': p['estoque'], 'descricao': p['descricao'],
        'ativo': p['ativo'] == 1, 'updated_at': p['updated_at'], 'deleted_at': p['deleted_at'],
      };
      await remote.from('raiz_produtos').upsert(body, onConflict: 'id');
      await conn.update('produtos', {'pending': 0, 'owner_id': logged.id},
        where: 'id = ?', whereArgs: [p['id']]);
    }
    final localProfiles = await conn.query('perfis',
      where: "pending = 1 AND (id = ? OR id = 'guest')", whereArgs: [logged.id], orderBy: 'updated_at DESC');
    if (localProfiles.isNotEmpty) {
      final p = localProfiles.first;
      if (p['deleted'] == 1) {
        await remote.from('raiz_perfis').delete().eq('id', logged.id);
      } else {
        await remote.from('raiz_perfis').upsert({
          'id': logged.id, 'nome': p['nome'], 'telefone': p['telefone'], 'updated_at': p['updated_at'],
        }, onConflict: 'id');
      }
      await conn.insert('perfis', {...p, 'id': logged.id, 'pending': 0},
        conflictAlgorithm: ConflictAlgorithm.replace);
      if (p['id'] == 'guest') await conn.delete('perfis', where: 'id = ?', whereArgs: ['guest']);
    }
    final remoteItems = await remote.from('raiz_produtos')
      .select('id,owner_id,nome,categoria,preco,estoque,descricao,ativo,updated_at,deleted_at')
      .eq('owner_id', logged.id);
    for (final row in remoteItems) {
      final local = await conn.query('produtos', where: 'id = ?', whereArgs: [row['id']], limit: 1);
      if (local.isNotEmpty && local.first['pending'] == 1) continue;
      if (local.isNotEmpty && (local.first['updated_at'] as String).compareTo(row['updated_at'] as String) > 0) continue;
      await conn.insert('produtos', {
        ...row, 'ativo': row['ativo'] == true ? 1 : 0, 'preco': (row['preco'] as num).toDouble(),
        'pending': 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    final remoteProfile = await remote.from('raiz_perfis')
      .select('id,nome,telefone,updated_at').eq('id', logged.id).maybeSingle();
    if (remoteProfile != null) {
      final local = await conn.query('perfis', where: 'id = ?', whereArgs: [logged.id], limit: 1);
      if (local.isEmpty || local.first['pending'] == 0) {
        await conn.insert('perfis', {...remoteProfile, 'deleted': 0, 'pending': 0},
          conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }
}
