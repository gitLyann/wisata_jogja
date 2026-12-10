import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';

/// Ubah kata sandi untuk pengguna yang sedang login.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _hideOld = true;
  bool _hideNew = true;
  bool _saving = false;
  bool _sendingReset = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    setState(() => _saving = true);
    final error = await auth.changePassword(_oldCtrl.text, _newCtrl.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(context, 'Kata sandi berhasil diubah');
      Navigator.pop(context);
    } else {
      showSnack(context, error);
    }
  }

  Future<void> _sendReset() async {
    final auth = context.read<AuthProvider>();
    final email = auth.user?.email;
    if (email == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Kirim tautan reset',
      message: 'Tautan untuk membuat kata sandi baru akan dikirim ke $email. Lanjutkan?',
      okLabel: 'Kirim',
    );
    if (!ok || !mounted) return;
    setState(() => _sendingReset = true);
    final error = await auth.sendPasswordReset(email);
    if (!mounted) return;
    setState(() => _sendingReset = false);
    showSnack(
      context,
      error ?? 'Tautan reset dikirim ke $email. Cek kotak masuk dan folder Spam.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Kata Sandi')),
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
                    TextFormField(
                      controller: _oldCtrl,
                      obscureText: _hideOld,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Kata sandi lama wajib diisi' : null,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi lama',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_hideOld ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hideOld = !_hideOld),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _sendingReset ? null : _sendReset,
                        icon: _sendingReset
                            ? const SizedBox(
                                width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.mail_outline, size: 18),
                        label: const Text('Lupa sandi lama? Kirim tautan reset'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _newCtrl,
                      obscureText: _hideNew,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final base = validatePassword(v);
                        if (base != null) return base;
                        if (v == _oldCtrl.text) return 'Kata sandi baru harus berbeda dari yang lama';
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Kata sandi baru',
                        prefixIcon: const Icon(Icons.lock_reset),
                        suffixIcon: IconButton(
                          icon: Icon(_hideNew ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hideNew = !_hideNew),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _hideNew,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _saving ? null : _save(),
                      validator: (v) => v != _newCtrl.text ? 'Kata sandi tidak sama' : null,
                      decoration: const InputDecoration(
                        labelText: 'Ulangi kata sandi baru',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: const Text('Simpan kata sandi baru'),
                    ),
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
