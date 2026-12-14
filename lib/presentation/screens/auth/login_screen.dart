import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/palette.dart';
import '../../components/vet_widgets.dart';
import '../../state/auth_notifier.dart';

/// Екран входу релізу 2.0: та сама дизайн-система й перемикач теми, що й решта екранів.
/// Помилки сервера (401 / 429) показуються зрозумілим текстом у картці під формою.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthNotifier>().login(_email.text, _password.text);
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final t = context.type;
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                const BrandHeader(),
                const SizedBox(height: 40),
                Text(UkStrings.loginTitle, style: t.h1),
                const SizedBox(height: 8),
                Text(UkStrings.loginSubtitle, style: t.body),
                const SizedBox(height: 24),
                VetCard(
                  padding: 20,
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const Key('login-email'),
                          controller: _email,
                          enabled: !auth.busy,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: UkStrings.email,
                              prefixIcon: Icon(Icons.mail_outline_rounded)),
                          validator: (v) =>
                              _emailPattern.hasMatch(v?.trim() ?? '')
                                  ? null
                                  : UkStrings.emailInvalid,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('login-password'),
                          controller: _password,
                          enabled: !auth.busy,
                          obscureText: _hidden,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: UkStrings.password,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _hidden
                                  ? UkStrings.showPassword
                                  : UkStrings.hidePassword,
                              icon: Icon(_hidden
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () =>
                                  setState(() => _hidden = !_hidden),
                            ),
                          ),
                          validator: (v) => (v ?? '').length >= 8
                              ? null
                              : UkStrings.passwordShort,
                        ),
                        if (auth.error != null) ...[
                          const SizedBox(height: 16),
                          _ErrorNote(message: auth.error!),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          key: const Key('login-submit'),
                          onPressed: auth.busy ? null : _submit,
                          style: accentButtonStyle(context),
                          child: auth.busy
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5, color: p.onAccent),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(UkStrings.loggingIn),
                                  ],
                                )
                              : const Text(UkStrings.login),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: error.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, color: error),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: context.type.body)),
          ],
        ),
      ),
    );
  }
}
