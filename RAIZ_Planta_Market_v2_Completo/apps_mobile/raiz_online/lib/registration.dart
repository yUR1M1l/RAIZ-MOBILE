part of 'raiz_online.dart';

const _termsVersion = '2026-11-23';
const _raizWebsite = 'dsw-raiz.onrender.com';

final _passwordRequirements = <(String, RegExp)>[
  ('8 a 128 caracteres', RegExp(r'^[^\r\n]{8,128}$')),
  ('Uma letra maiúscula', RegExp(r'[A-Z]')),
  ('Uma letra minúscula', RegExp(r'[a-z]')),
  ('Um número', RegExp(r'[0-9]')),
  ('Um símbolo, como !, @ ou #', RegExp(r'[^a-zA-Z0-9\s]')),
];

abstract final class _BrazilianPhone {
  static final _allowed = RegExp(r'^\+?[0-9\s().-]*$');
  static final _ddd = RegExp(
    r'^(?:1[1-9]|2[12478]|3[1-578]|4[1-9]|5[1345]|6[1-9]|7[134579]|8[1-9]|9[1-9])$',
  );
  static final _number = RegExp(r'^[0-9]{2}(?:9[0-9]{8}|[2-5][0-9]{7})$');

  static String _digits(String text) => text.replaceAll(RegExp(r'[^0-9]'), '');

  static String? normalize(String value) {
    final text = value.trim();
    if (!_allowed.hasMatch(text)) return null;
    final digits = _digits(text);
    if (text.startsWith('+')) {
      return digits.startsWith('55') ? digits.substring(2) : null;
    }
    if (text.startsWith('55') && (digits.length == 12 || digits.length == 13)) {
      return digits.substring(2);
    }
    return digits;
  }

  static bool isValid(String value) {
    final digits = normalize(value);
    return digits != null &&
        _number.hasMatch(digits) &&
        _ddd.hasMatch(digits.substring(0, 2));
  }

  static TextEditingValue formatEdit(
    TextEditingValue oldValue,
    TextEditingValue edit,
  ) {
    if (!edit.composing.isCollapsed) return edit;
    final digits = normalize(edit.text);
    if (digits == null ||
        digits.length < 3 ||
        digits.length > 11 ||
        (edit.text.trimLeft().startsWith('+') && !isValid(edit.text))) {
      return edit;
    }
    final local = digits.substring(2);
    final split = local.length == 9 ? 5 : 4;
    final number = local.length <= split
        ? local
        : '${local.substring(0, split)}-${local.substring(split)}';
    final formatted = '(${digits.substring(0, 2)}) $number';
    if (formatted == edit.text) return edit;
    final offset = edit.selection.extentOffset;
    final digitsToLeft = offset < 0 || offset >= edit.text.length
        ? digits.length
        : _digits(edit.text.substring(0, offset)).length -
              (_digits(edit.text).length - digits.length);
    var cursor = 0;
    var seen = 0;
    while (cursor < formatted.length && seen < digitsToLeft) {
      if (_digits(formatted[cursor]).isNotEmpty) seen++;
      cursor++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

bool _isPartner(RaizRole role) =>
    role == RaizRole.vendedor || role == RaizRole.entregador;

Future<String> _partnerRegistrationStatus(
  SupabaseClient db,
  RaizRole role,
  String userId,
) async {
  final status = await db
      .rpc('raiz_cadastro_status')
      .timeout(const Duration(seconds: 12));
  if (status is Map && status['perfil'] == role.name) {
    return switch (status['status']) {
      'Pendente' => 'Seu cadastro foi enviado e está em análise.',
      'Recusado' => 'Seu cadastro foi recusado. ${status['motivo'] ?? ''}',
      'Aprovado' => 'Seu cadastro foi aprovado. Verifique o acesso novamente.',
      _ => 'Não foi possível consultar a situação do cadastro.',
    };
  }
  final currentUser = db.auth.currentUser;
  final draft = currentUser?.userMetadata?['raiz_candidatura'];
  if (status == null &&
      currentUser?.id == userId &&
      draft is Map &&
      draft['versao'] == 1 &&
      draft['perfil'] == role.name &&
      draft['dados'] is Map &&
      draft['termos_versao'] == _termsVersion) {
    try {
      await db
          .rpc(
            'raiz_cadastro_enviar',
            params: {
              'p_perfil': role.name,
              'p_dados': draft['dados'],
              'p_termos': _termsVersion,
            },
          )
          .timeout(const Duration(seconds: 12));
      return 'Seu cadastro foi enviado e está em análise.';
    } on PostgrestException catch (error) {
      if (error.code == 'P0001') return error.message;
      rethrow;
    }
  }
  return 'Esta conta não tem acesso ao perfil ${role.label}.';
}

class _Registration extends StatefulWidget {
  const _Registration({
    required this.db,
    required this.role,
    required this.onFinished,
  });

  final SupabaseClient db;
  final RaizRole role;
  final void Function(String? email, String? message) onFinished;

  @override
  State<_Registration> createState() => _RegistrationState();
}

class _RegistrationState extends State<_Registration> {
  final _form = GlobalKey<FormState>();
  final _values = <String, String>{};
  final _password = TextEditingController();
  String _vehicle = 'Bicicleta';
  bool _accepted = false;
  bool _sending = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  String? _length(String value, int min, int max) =>
      value.length < min || value.length > max
      ? 'Informe de $min a $max caracteres.'
      : null;

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _field(
    String key,
    String label,
    String? Function(String) validate, {
    TextInputType? keyboard,
    String? autofill,
  }) => TextFormField(
    enabled: !_sending,
    decoration: InputDecoration(labelText: label),
    keyboardType: keyboard,
    autofillHints: autofill == null ? null : [autofill],
    validator: (value) => validate(value?.trim() ?? ''),
    onSaved: (value) => _values[key] = value?.trim() ?? '',
  );

  Widget _phoneField() => TextFormField(
    enabled: !_sending,
    decoration: const InputDecoration(
      labelText: 'Telefone com DDD',
      helperText: 'Informe o DDD e o número, com 10 ou 11 dígitos.',
      helperMaxLines: 2,
      errorMaxLines: 2,
    ),
    keyboardType: TextInputType.phone,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.telephoneNumber],
    inputFormatters: [
      TextInputFormatter.withFunction(_BrazilianPhone.formatEdit),
    ],
    validator: (value) => _BrazilianPhone.isValid(value ?? '')
        ? null
        : 'Confira o DDD e o número do telefone.',
    onSaved: (value) =>
        _values['telefone'] = _BrazilianPhone.normalize(value!)!,
  );

  Future<void> _submit() async {
    if (_sending || !_form.currentState!.validate()) return;
    if (!_accepted) {
      setState(() => _message = 'Aceite os termos para continuar.');
      return;
    }
    _form.currentState!.save();
    final email = _values['email']!.toLowerCase();
    final data = <String, String>{
      'nome': _values['nome']!,
      'telefone': _values['telefone']!,
      if (widget.role == RaizRole.vendedor) ...{
        'loja': _values['loja']!,
        'endereco': _values['endereco']!,
        'horario': _values['horario']!,
      },
      if (widget.role == RaizRole.entregador) 'veiculo': _vehicle,
    };
    final partner = _isPartner(widget.role);
    final profile = widget.role.name;
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      final result = await widget.db.auth.signUp(
        email: email,
        password: _password.text,
        emailRedirectTo: Uri.https(_raizWebsite, '/login.html', {
          'role': profile,
          'modo': 'online',
        }).toString(),
        data: {
          'full_name': data['nome'],
          'telefone': data['telefone'],
          'perfil_solicitado': profile,
          'termos_versao': _termsVersion,
          if (partner)
            'raiz_candidatura': {
              'versao': 1,
              'perfil': profile,
              'dados': data,
              'termos_versao': _termsVersion,
            },
        },
      );
      if (!mounted) return;
      widget.onFinished(
        email,
        result.session != null
            ? null
            : partner
            ? 'Confira seu e-mail para confirmar o cadastro. Depois, entre no app para enviar a solicitação para análise.'
            : 'Confira seu e-mail para confirmar a conta. Depois, entre no app para continuar.',
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _message =
            error.code == 'email_exists' || error.code == 'user_already_exists'
            ? 'Este e-mail já possui cadastro. Volte para entrar na conta.'
            : 'Não foi possível criar o cadastro. Confira seus dados e tente novamente.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Falha na conexão. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_sending) widget.onFinished(null, null);
    },
    child: Scaffold(
      appBar: AppBar(
        title: RaizAppBarTitle(title: 'RAIZ', subtitle: widget.role.label),
        leading: BackButton(
          onPressed: () {
            if (!_sending) widget.onFinished(null, null);
          },
        ),
      ),
      body: SafeArea(
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: _AccessLayout(
              spacing: 12,
              children: [
                Text(
                  'Criar cadastro',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (_isPartner(widget.role))
                  const Text(
                    'Seu acesso será liberado após análise e aprovação.',
                  ),
                _sectionTitle('Seus dados'),
                _field(
                  'nome',
                  'Nome completo',
                  (v) => _length(v, 3, 150),
                  autofill: AutofillHints.name,
                ),
                _phoneField(),
                if (widget.role == RaizRole.vendedor) ...[
                  _sectionTitle('Dados da loja'),
                  _field('loja', 'Nome da loja', (v) => _length(v, 3, 150)),
                  _field(
                    'endereco',
                    'Endereço completo de coleta',
                    (v) => _length(v, 10, 500),
                  ),
                  _field(
                    'horario',
                    'Horário de funcionamento (opcional)',
                    (v) => _length(v, 0, 100),
                  ),
                ],
                if (widget.role == RaizRole.entregador) ...[
                  _sectionTitle('Dados de entrega'),
                  DropdownButtonFormField<String>(
                    initialValue: _vehicle,
                    decoration: const InputDecoration(
                      labelText: 'Veículo de entrega',
                    ),
                    items: [
                      for (final vehicle in [
                        'Bicicleta',
                        'Motocicleta',
                        'Carro',
                        'Utilitário',
                      ])
                        DropdownMenuItem(value: vehicle, child: Text(vehicle)),
                    ],
                    onChanged: _sending
                        ? null
                        : (value) => setState(() => _vehicle = value!),
                  ),
                ],
                _sectionTitle('Dados de acesso'),
                _field(
                  'email',
                  'E-mail',
                  (v) =>
                      v.length <= 254 &&
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                      ? null
                      : 'Informe um e-mail válido.',
                  keyboard: TextInputType.emailAddress,
                  autofill: AutofillHints.email,
                ),
                TextFormField(
                  controller: _password,
                  enabled: !_sending,
                  decoration: const InputDecoration(labelText: 'Senha'),
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (value) =>
                      _passwordRequirements.every(
                        (rule) => rule.$2.hasMatch(value ?? ''),
                      )
                      ? null
                      : 'Confira os requisitos de senha abaixo.',
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _password,
                  builder: (context, value, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Requisitos da senha',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      for (final (label, pattern) in _passwordRequirements)
                        Row(
                          spacing: 8,
                          children: [
                            Icon(
                              pattern.hasMatch(value.text)
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: pattern.hasMatch(value.text)
                                  ? RaizColors.green
                                  : RaizColors.muted,
                              size: 16,
                              semanticLabel: pattern.hasMatch(value.text)
                                  ? 'Atendido'
                                  : 'Pendente',
                            ),
                            Expanded(child: Text(label)),
                          ],
                        ),
                    ],
                  ),
                ),
                TextFormField(
                  enabled: !_sending,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar senha',
                  ),
                  obscureText: true,
                  validator: (value) => value == _password.text
                      ? null
                      : 'As senhas não coincidem.',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => _showLegalDocument(
                        context,
                        'Termos de uso',
                        'termos',
                      ),
                      child: const Text('Termos de uso'),
                    ),
                    TextButton(
                      onPressed: () => _showLegalDocument(
                        context,
                        'Política de privacidade',
                        'privacidade',
                      ),
                      child: const Text('Política de privacidade'),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Aceito os termos e estou ciente da política de privacidade.',
                  ),
                  value: _accepted,
                  onChanged: _sending
                      ? null
                      : (value) => setState(() => _accepted = value ?? false),
                ),
                if (_message case final message?) Text(message),
                FilledButton(
                  onPressed: _sending ? null : _submit,
                  child: Text(_sending ? 'Enviando…' : 'Criar cadastro'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
