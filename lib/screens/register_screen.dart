import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';

/// Formulir registrasi lengkap (Job 7): TextFormField + validator, Radio,
/// Date picker, Dropdown, Checkbox, Switch, AlertDialog konfirmasi, dan SnackBar.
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

  String _gender = 'Laki-laki';
  DateTime? _birthDate;
  String? _category;
  bool _agree = false;
  bool _newsletter = false;
  bool _hidePass = true;
  bool _submitted = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2005, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    // validate() menjalankan SEMUA validator TextFormField / Dropdown
    final formOk = _formKey.currentState!.validate();

    // Validasi tambahan di luar TextFormField: tanggal lahir dan persetujuan
    if (_birthDate == null) {
      showSnack(context, 'Tanggal lahir wajib dipilih');
      return;
    }
    if (!_agree) {
      showSnack(context, 'Anda harus menyetujui syarat dan ketentuan');
      return;
    }
    if (!formOk) {
      showSnack(context, 'Periksa kembali data yang belum valid');
      return;
    }
    _showConfirmation();
  }

  Future<void> _showConfirmation() async {
    final birth = formatDateLong(_birthDate!.millisecondsSinceEpoch);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Pendaftaran'),
        content: SingleChildScrollView(
          child: Text(
            'Nama: ${_nameCtrl.text.trim()}\n'
            'Email: ${_emailCtrl.text.trim()}\n'
            'Telepon: ${_phoneCtrl.text.trim()}\n'
            'Jenis kelamin: $_gender\n'
            'Tanggal lahir: $birth\n'
            'Kategori favorit: $_category\n'
            'Info event lewat email: ${_newsletter ? 'Ya' : 'Tidak'}\n\n'
            'Apakah data sudah benar? Kirim pendaftaran ini?',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Ya, Daftar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _register();
  }

  Future<void> _register() async {
    final auth = context.read<AuthProvider>();
    setState(() => _saving = true);
    final success = await auth.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
      phone: _phoneCtrl.text,
      gender: _gender,
      birthDate: _birthDate!.millisecondsSinceEpoch,
      favoriteCategory: _category ?? '',
      newsletter: _newsletter,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registrasi berhasil. Selamat datang!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // AuthGate sudah menampilkan Beranda di bawahnya
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Registrasi gagal'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error);

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Nama lengkap',
                      icon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Nama tidak boleh kosong';
                        if (v.trim().length < 3) return 'Nama minimal 3 karakter';
                        return null;
                      },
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
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: validatePhone,
                    ),
                    const SizedBox(height: 16),
                    Text('Jenis Kelamin', style: theme.textTheme.titleSmall),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Laki-laki'),
                      value: 'Laki-laki',
                      groupValue: _gender,
                      onChanged: (v) => setState(() => _gender = v!),
                    ),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Perempuan'),
                      value: 'Perempuan',
                      groupValue: _gender,
                      onChanged: (v) => setState(() => _gender = v!),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _birthDate == null
                            ? 'Pilih tanggal lahir'
                            : 'Tanggal lahir: ${formatDateLong(_birthDate!.millisecondsSinceEpoch)}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _pickBirthDate,
                    ),
                    // Visibility (bukan if) agar urutan widget tetap -> pesan error kolom lain tidak hilang.
                    Visibility(
                      visible: _submitted && _birthDate == null,
                      child: Text('Tanggal lahir wajib dipilih', style: errorStyle),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Kategori wisata favorit',
                        prefixIcon: Icon(Icons.favorite_border),
                      ),
                      items: kCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v),
                      validator: (v) => v == null ? 'Pilih kategori favorit terlebih dahulu' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _hidePass,
                      textInputAction: TextInputAction.next,
                      validator: validatePassword,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi (min. 8 karakter)',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_hidePass ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hidePass = !_hidePass),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _hidePass,
                      textInputAction: TextInputAction.done,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Konfirmasi kata sandi wajib diisi';
                        if (v != _passCtrl.text) return 'Konfirmasi kata sandi tidak sesuai';
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Konfirmasi kata sandi',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Berlangganan info event & wisata lewat email'),
                      value: _newsletter,
                      onChanged: (v) => setState(() => _newsletter = v),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Saya menyetujui syarat dan ketentuan'),
                      value: _agree,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                    ),
                    // Visibility (bukan if) agar urutan widget tetap -> pesan error kolom lain tidak hilang.
                    Visibility(
                      visible: _submitted && !_agree,
                      child: Text('Anda harus menyetujui syarat dan ketentuan', style: errorStyle),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _submit,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text('Daftar'),
                              ),
                      ),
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
