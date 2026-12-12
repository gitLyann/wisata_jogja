import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';

/// Form registrasi (Job 7: Form & Validasi).
/// - Form + GlobalKey<FormState>, TextFormField + validator, TextEditingController
/// - Validasi realtime (autovalidateMode) setelah tombol Daftar pertama kali ditekan
/// - Input formatter (hanya angka untuk nomor telepon)
/// - Checkbox persetujuan sebagai FormField yang ikut divalidasi
/// - AlertDialog konfirmasi sebelum data dikirim
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<bool> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi pendaftaran'),
        content: Text(
          'Nama: ${_nameCtrl.text.trim()}\n'
          'Email: ${_emailCtrl.text.trim()}\n'
          'No. telepon: ${_phoneCtrl.text.trim()}\n\n'
          'Pastikan data sudah benar. Daftar sekarang?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Periksa lagi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya, daftar')),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      // Setelah gagal sekali, pesan error diperbarui saat pengguna mengetik.
      setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
      return;
    }
    if (!await _confirm() || !mounted) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      _nameCtrl.text,
      _emailCtrl.text,
      _passCtrl.text,
      phone: _phoneCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Registrasi berhasil. Selamat datang!')));
      Navigator.pop(context); // AuthGate sudah menampilkan Home di bawahnya
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error ?? 'Registrasi gagal')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthProvider>().loading;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                autovalidateMode: _autoValidate,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Nama lengkap',
                      icon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      validator: validateName,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _phoneCtrl,
                      label: 'Nomor telepon',
                      hint: '08xxxxxxxxxx',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 13,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: validatePhone,
                    ),
                    const SizedBox(height: 6),
                    AppTextField(
                      controller: _passCtrl,
                      label: 'Kata sandi (min. 6 karakter)',
                      icon: Icons.lock_outline,
                      obscure: true,
                      textInputAction: TextInputAction.next,
                      validator: validatePassword,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _confirmCtrl,
                      label: 'Ulangi kata sandi',
                      icon: Icons.lock_reset,
                      obscure: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) => validateConfirmPassword(v, _passCtrl.text),
                    ),
                    const SizedBox(height: 8),
                    // Checkbox yang ikut divalidasi oleh Form (bukan hanya SnackBar).
                    FormField<bool>(
                      initialValue: false,
                      validator: (v) =>
                          v == true ? null : 'Anda harus menyetujui syarat & ketentuan',
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: field.value ?? false,
                            onChanged: (v) => field.didChange(v),
                            title: const Text(
                                'Saya menyetujui syarat & ketentuan serta kebijakan privasi WisataJogja'),
                          ),
                          if (field.hasError)
                            Text(
                              field.errorText!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: loading ? null : _submit,
                      child: loading
                          ? const SizedBox(
                              width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Daftar'),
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
