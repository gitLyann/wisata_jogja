import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../services/prefs_service.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _remember = true;
  bool _hidePass = true;

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    final email = await PrefsService.getRememberedEmail();
    if (!mounted) return;
    if (email != null) setState(() => _emailCtrl.text = email);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_emailCtrl.text, _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      await PrefsService.setRememberedEmail(_remember ? _emailCtrl.text.trim() : null);
      // AuthGate otomatis berpindah ke Home
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error ?? 'Login gagal')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    // Tablet / landscape: panel branding di kiri, form di kanan.
    final twoPane = context.useTwoPane;
    final form = LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!twoPane) ...[
                        _Branding(iconSize: context.isLandscape ? 48 : 72),
                        SizedBox(height: context.isLandscape ? 16 : 28),
                      ] else ...[
                        Text('Masuk', style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 20),
                      ],
                      AppTextField(
                        controller: _emailCtrl,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: validateEmail,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _hidePass,
                        validator: validateLoginPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_hidePass ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _hidePass = !_hidePass),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.pushNamed(
                            context,
                            AppRoutes.forgotPassword,
                            arguments: _emailCtrl.text.trim(),
                          ),
                          child: const Text('Lupa kata sandi?'),
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _remember,
                        onChanged: (v) => setState(() => _remember = v ?? false),
                        title: const Text('Ingat email saya'),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: auth.loading ? null : _submit,
                        child: auth.loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Masuk'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
                        child: const Text('Belum punya akun? Daftar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: twoPane
            ? Row(
                children: [
                  Expanded(
                    child: ColoredBox(
                      color: theme.colorScheme.primaryContainer,
                      child: const Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(24),
                          child: _Branding(iconSize: 96),
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: form),
                ],
              )
            : form,
      ),
    );
  }
}

/// Logo, nama aplikasi, dan slogan.
class _Branding extends StatelessWidget {
  final double iconSize;
  const _Branding({required this.iconSize});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.travel_explore, size: iconSize, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text('WisataJogja', textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        const Text('Jelajahi destinasi wisata Yogyakarta', textAlign: TextAlign.center),
      ],
    );
  }
}
