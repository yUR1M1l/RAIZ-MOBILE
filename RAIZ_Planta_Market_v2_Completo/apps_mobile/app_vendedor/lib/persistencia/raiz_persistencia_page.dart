import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'raiz_repository.dart';

/// Tela integrada aos apps Cliente e Vendedor, com CRUD real e SQLite local.
class RaizPersistenciaPage extends StatefulWidget {
  const RaizPersistenciaPage({super.key});
  @override
  State<RaizPersistenciaPage> createState() => _RaizPersistenciaPageState();
}

class _RaizPersistenciaPageState extends State<RaizPersistenciaPage> {
  final repo = RaizRepository.instance;
  final email = TextEditingController();
  final password = TextEditingController();
  final authName = TextEditingController();
  final profileName = TextEditingController();
  final profilePhone = TextEditingController();
  final productName = TextEditingController();
  final productPrice = TextEditingController();
  final productStock = TextEditingController(text: '0');
  final productDescription = TextEditingController();
  final search = TextEditingController();
  String category = 'plantas';
  String? editingId;
  bool active = true;
  bool loading = false;
  String connection = 'Modo local (SQLite)';
  int pending = 0;
  List<Map<String, dynamic>> products = [];

  @override
  void initState() {
    super.initState();
    _load();
    search.addListener(_load);
  }

  @override
  void dispose() {
    for (final c in [email, password, authName, profileName, profilePhone,
      productName, productPrice, productStock, productDescription, search]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final all = await repo.listProducts(search: search.text);
      final numPending = await repo.pendingCount();
      final profile = await repo.getProfile();
      if (!mounted) return;
      if (profile != null) {
        profileName.text = profile['deleted'] == 1 ? '' : (profile['nome'] as String? ?? '');
        profilePhone.text = profile['deleted'] == 1 ? '' : (profile['telefone'] as String? ?? '');
      }
      setState(() { products = all; pending = numPending; });
    } catch (e) {
      _msg('SQLite indisponivel: $e', error: true);
    }
  }

  void _msg(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text),
      backgroundColor: error ? Colors.red.shade700 : const Color(0xFF1B4332)));
  }

  Future<void> _perform(Future<void> Function() fn) async {
    if (loading) return;
    setState(() => loading = true);
    try { await fn(); await _load(); }
    catch (e) { _msg(e.toString(), error: true); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> _authenticate({required bool register}) async {
    await _perform(() async {
      if (email.text.trim().isEmpty || password.text.length < 6) {
        throw ArgumentError('Informe e-mail e senha com 6 ou mais caracteres.');
      }
      if (register) {
        final response = await Supabase.instance.client.auth.signUp(
          email: email.text.trim().toLowerCase(), password: password.text,
          data: {'nome': authName.text.trim()});
        if (response.session == null) {
          connection = 'Confirme seu e-mail para entrar';
          _msg('Cadastro recebido. Confirme o e-mail e depois entre.');
        } else {
          _msg('Usuario cadastrado e autenticado.');
        }
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email.text.trim().toLowerCase(), password: password.text);
        _msg('Login realizado.');
      }
      if (repo.user != null) {
        connection = 'Autenticado: ${repo.user!.email}';
        await repo.sync();
      }
    });
  }

  Future<void> _sync() async {
    await _perform(() async {
      await repo.sync();
      connection = 'Sincronizado com Supabase';
      _msg('Produtos e perfil sincronizados.');
    });
  }

  Future<void> _saveProduct() async {
    await _perform(() async {
      final preco = double.tryParse(productPrice.text.replaceAll(',', '.'));
      final stock = int.tryParse(productStock.text);
      if (preco == null || stock == null) throw ArgumentError('Preco e estoque devem ser numeros validos.');
      await repo.saveProduct(id: editingId, nome: productName.text,
        categoria: category, preco: preco, estoque: stock,
        descricao: productDescription.text, ativo: active);
      _clearEditor();
      connection = 'Alteracoes salvas localmente';
      _msg('Produto persistido em SQLite.');
    });
  }

  void _clearEditor() {
    editingId = null; productName.clear(); productPrice.clear();
    productStock.text = '0'; productDescription.clear(); category = 'plantas'; active = true;
    if (mounted) setState(() {});
  }

  void _editProduct(Map<String, dynamic> p) {
    editingId = p['id'] as String;
    productName.text = p['nome'] as String;
    productPrice.text = p['preco'].toString();
    productStock.text = p['estoque'].toString();
    productDescription.text = p['descricao'] as String;
    category = p['categoria'] as String;
    active = p['ativo'] == 1;
    setState(() {});
    _msg('Edicao carregada no formulario de produtos.');
  }

  Future<void> _deleteProduct(String id) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Excluir produto?'),
      content: const Text('Sera removido da lista local e sincronizado depois.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir'))]));
    if (confirmed == true) {
      await _perform(() async { await repo.deleteProduct(id); _msg('Exclusao registrada no SQLite.'); });
    }
  }

  InputDecoration field(String label) => InputDecoration(labelText: label,
    border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12));
  Widget section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFDCE7DE))),
    child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12), ...children])),
  );
  Widget gap() => const SizedBox(height: 10);

  @override
  Widget build(BuildContext context) {
    final logged = repo.user != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F6),
      appBar: AppBar(title: const Text('RAIZ | Persistencia'), actions: [
        IconButton(icon: const Icon(Icons.sync), tooltip: 'Sincronizar',
          onPressed: loading ? null : _sync)]),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.all(14), children: [
          Card(color: const Color(0xFFD8F3DC), child: Padding(padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(connection, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('SQLite local | $pending alteracao(oes) pendente(s)'),
              Text(logged ? 'Conta: ${repo.user!.email}' : 'Entre para sincronizar online'),
              gap(), OutlinedButton.icon(onPressed: loading ? null : _sync,
                icon: const Icon(Icons.cloud_upload_outlined), label: const Text('Sincronizar')),
            ]))),
          section('Cadastro de usuario (Supabase Auth)', [
            TextField(controller: authName, decoration: field('Nome para cadastro')),
            gap(), TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: field('E-mail')),
            gap(), TextField(controller: password, obscureText: true, decoration: field('Senha (minimo 6 caracteres)')),
            gap(), Wrap(spacing: 9, runSpacing: 5, children: [
              FilledButton(onPressed: loading ? null : () => _authenticate(register: false), child: const Text('Entrar')),
              OutlinedButton(onPressed: loading ? null : () => _authenticate(register: true), child: const Text('Criar conta')),
              if (logged) TextButton(onPressed: loading ? null : () => _perform(() async {
                await Supabase.instance.client.auth.signOut();
                connection = 'Sessao encerrada (SQLite permanece local)';
                profileName.clear(); profilePhone.clear();
              }), child: const Text('Sair')),
            ]),
          ]),
          section('Meu perfil (CRUD)', [
            TextField(controller: profileName, decoration: field('Nome')),
            gap(), TextField(controller: profilePhone, decoration: field('Telefone')),
            gap(), Wrap(spacing: 7, children: [
              FilledButton(onPressed: loading ? null : () => _perform(() async {
                await repo.saveProfile(profileName.text, profilePhone.text);
                _msg('Perfil salvo no SQLite.');
              }), child: const Text('Salvar perfil')),
              OutlinedButton(onPressed: loading ? null : () => _perform(() async {
                await repo.deleteProfile();profileName.clear();profilePhone.clear();
                _msg('Exclusao do perfil registrada. A conta Auth permanece ativa.');
              }), child: const Text('Excluir perfil')),
            ]),
          ]),
          section(editingId == null ? 'Novo produto' : 'Editar produto', [
            TextField(controller: productName, decoration: field('Nome do produto')),
            gap(), DropdownButtonFormField<String>(value: category, decoration: field('Categoria'),
              items: const [DropdownMenuItem(value: 'plantas', child: Text('Plantas')),
                DropdownMenuItem(value: 'vasos', child: Text('Vasos')),
                DropdownMenuItem(value: 'insumos', child: Text('Insumos')),
                DropdownMenuItem(value: 'ferramentas', child: Text('Ferramentas'))],
              onChanged: (value) { if (value != null) setState(() => category = value); }),
            gap(), TextField(controller: productPrice, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: field('Preco R$')),
            gap(), TextField(controller: productStock, keyboardType: TextInputType.number, decoration: field('Estoque')),
            gap(), TextField(controller: productDescription, maxLines: 2, decoration: field('Descricao')),
            SwitchListTile(value: active, onChanged: (v) => setState(() => active = v), title: const Text('Ativo')),
            Wrap(spacing: 8, children: [
              FilledButton(onPressed: loading ? null : _saveProduct, child: const Text('Salvar no SQLite')),
              OutlinedButton(onPressed: _clearEditor, child: const Text('Limpar')),
            ]),
          ]),
          section('Consulta e busca', [
            TextField(controller: search, decoration: field('Pesquisar produtos')),
            gap(), Text('${products.length} produto(s) encontrado(s)'),
            if (products.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Nenhum produto cadastrado.')),
            for (final p in products) ListTile(contentPadding: EdgeInsets.zero,
              title: Text(p['nome'] as String),
              subtitle: Text('R\$ ${p['preco']} | ${p['categoria']} | estoque: ${p['estoque']}${p['pending'] == 1 ? ' | pendente' : ''}'),
              trailing: PopupMenuButton<String>(onSelected: (action) {
                if (action == 'editar') _editProduct(p);
                if (action == 'excluir') _deleteProduct(p['id'] as String);
                if (action == 'ver') showDialog<void>(context: context, builder: (_) => AlertDialog(
                  title: Text(p['nome'] as String),
                  content: Text('Categoria: ${p['categoria']}\nDescricao: ${p['descricao']}\nUUID: ${p['id']}'),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))]));
              }, itemBuilder: (_) => const [PopupMenuItem(value: 'ver', child: Text('Visualizar')),
                PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(value: 'excluir', child: Text('Excluir'))]),
            ),
          ]),
          const Text('Offline: dados salvos no SQLite. Online: o botao Sincronizar envia a fila para o Supabase. Cadastro e primeiro login exigem internet.',
            style: TextStyle(fontSize: 12, color: Color(0xFF607267))),
          const SizedBox(height: 35),
        ]),
        if (loading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
      ]),
    );
  }
}
