import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';

/// Lupa kata sandi: mengirim tautan reset ke email lewat Firebase Authentication.
/// Argumen opsional: String email untuk mengisi kolom otomatis.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int _cooldownSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  Timer? _timer;
  bool _inited = false;
  bool _sending = false;
  bool _sent = false;
  int _cooldown = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && arg.isNotEmpty) _emailCtrl.text = arg;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    setState(() => _sending = true);
    final error = await auth.sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error == null) {
      setState(() => _sent = true);
      _startCooldown();
    } else {
      showSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disabled = _sending || _cooldown > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Kata Sandi')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.lock_reset, size: 64, color: theme.colorScheme.primary),
                    const SizedBox(height: 12),
                    Text('Atur ulang kata sandi',
                        textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'Masukkan email akunmu. Kami akan mengirim tautan untuk membuat kata sandi baru. '
                      'Kata sandi lama tidak diperlukan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    AppTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => disabled ? null : _submit(),
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: disabled ? null : _submit,
                      icon: _sending
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send),
                      label: Text(_cooldown > 0
                          ? 'Kirim ulang (${_cooldown}s)'
                          : (_sent ? 'Kirim ulang tautan' : 'Kirim tautan reset')),
                    ),
                    if (_sent) ...[
                      const SizedBox(height: 20),
                      Card(
                        color: theme.colorScheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.mark_email_read,
                                  color: theme.colorScheme.onPrimaryContainer),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Jika email terdaftar, tautan reset telah dikirim.\n\n'
                                  '- Cek kotak masuk dan juga folder Spam.\n'
                                  '- Buka tautannya, buat kata sandi baru, lalu masuk kembali di aplikasi.',
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Kembali ke halaman masuk'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
