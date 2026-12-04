import 'package:flutter/material.dart';

import '../viewmodels/auth_viewmodel.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.viewModel});

  final AuthViewModel viewModel;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _cadastro = false;
  bool _ocultar = true;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final vm = widget.viewModel;
    if (_cadastro) {
      await vm.cadastrar(_email.text, _senha.text);
    } else {
      await vm.entrar(_email.text, _senha.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) {
                  final vm = widget.viewModel;
                  return Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.sports_esports,
                          size: 64,
                          color: tema.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Catálogo de Jogos',
                          textAlign: TextAlign.center,
                          style: tema.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _cadastro ? 'Criar conta' : 'Entrar',
                          textAlign: TextAlign.center,
                          style: tema.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('campo_email'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) return 'Informe o e-mail';
                            if (!t.contains('@') || !t.contains('.')) {
                              return 'E-mail inválido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('campo_senha'),
                          controller: _senha,
                          obscureText: _ocultar,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _enviar(),
                          decoration: InputDecoration(
                            labelText: 'Senha',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _ocultar
                                  ? 'Mostrar senha'
                                  : 'Ocultar senha',
                              icon: Icon(
                                _ocultar
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () =>
                                  setState(() => _ocultar = !_ocultar),
                            ),
                          ),
                          validator: (v) {
                            if ((v ?? '').length < 6) {
                              return 'A senha precisa ter pelo menos 6 caracteres';
                            }
                            return null;
                          },
                        ),
                        if (vm.erro != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            vm.erro!,
                            key: const Key('erro_login'),
                            style: TextStyle(color: tema.colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          key: const Key('botao_entrar'),
                          onPressed: vm.carregando ? null : _enviar,
                          child: vm.carregando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_cadastro ? 'Cadastrar' : 'Entrar'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('alternar_cadastro'),
                          onPressed: vm.carregando
                              ? null
                              : () {
                                  vm.limparErro();
                                  setState(() => _cadastro = !_cadastro);
                                },
                          child: Text(
                            _cadastro
                                ? 'Já tenho conta: entrar'
                                : 'Não tenho conta: cadastrar',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
