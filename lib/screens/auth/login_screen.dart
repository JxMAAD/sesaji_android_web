import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _registering = false;
  String _role = 'DONOR_INDIVIDUAL';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    if (_registering) {
      final created = await auth.register(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        role: _role,
      );
      if (created && mounted) {
        setState(() => _registering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Akun berhasil dibuat. Silakan masuk untuk melanjutkan.',
            ),
          ),
        );
      }
    } else {
      final success = await auth.signIn(_email.text.trim(), _password.text);
      if (success && mounted) context.go(kIsWeb ? '/admin' : '/app');
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 760;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: wide
                  ? Row(
                      children: [
                        Expanded(child: _brandPanel(context)),
                        const SizedBox(width: 72),
                        Expanded(child: _formPanel(context)),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          _brandPanel(context),
                          const SizedBox(height: 28),
                          _formPanel(context),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandPanel(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 360),
    padding: const EdgeInsets.all(30),
    decoration: BoxDecoration(
      color: const Color(0xFF124B3D),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFFD9ED91),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.volunteer_activism,
            color: Color(0xFF124B3D),
            size: 32,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'SESAJI',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Selamatkan surplus.\nBagikan pangan. Ciptakan dampak.',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            height: 1.25,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Menghubungkan makanan berlebih dengan komunitas yang membutuhkan.',
          style: TextStyle(color: Color(0xFFD2E1D8), height: 1.5),
        ),
        const SizedBox(height: 24),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pill(label: 'Donatur'),
            _Pill(label: 'Penerima'),
            _Pill(label: 'Relawan'),
          ],
        ),
      ],
    ),
  );

  Widget _formPanel(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 440),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kIsWeb
                ? 'Masuk ke Panel Admin'
                : _registering
                ? 'Buat akun SESAJI'
                : 'Selamat datang kembali',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF173D32),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            kIsWeb
                ? 'Gunakan akun admin untuk mengelola SESAJI.'
                : _registering
                ? 'Pilih peran Anda dan mulai berbagi pangan.'
                : 'Masuk untuk menemukan atau membagikan makanan.',
            style: const TextStyle(color: Color(0xFF65736C)),
          ),
          const SizedBox(height: 28),
          if (_registering) ...[
            const Text(
              'Nama lengkap',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                hintText: 'Nama Anda',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) =>
                  _registering && (value == null || value.trim().isEmpty)
                  ? 'Nama lengkap wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Peran'),
              items: const [
                DropdownMenuItem(
                  value: 'DONOR_INDIVIDUAL',
                  child: Text('Donatur individu'),
                ),
                DropdownMenuItem(
                  value: 'DONOR_BUSINESS',
                  child: Text('Donatur bisnis'),
                ),
                DropdownMenuItem(
                  value: 'RECEIVER',
                  child: Text('Lembaga penerima'),
                ),
                DropdownMenuItem(
                  value: 'VOLUNTEER',
                  child: Text('Relawan pengantar'),
                ),
              ],
              onChanged: (value) => setState(() => _role = value ?? _role),
            ),
            const SizedBox(height: 18),
          ],
          const Text(
            'Alamat email',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(
              hintText: 'nama@email.com',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) => value == null || !value.contains('@')
                ? 'Masukkan alamat email yang valid.'
                : null,
          ),
          const SizedBox(height: 18),
          const Text(
            'Kata sandi',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              hintText: 'Masukkan kata sandi',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscure
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Kata sandi minimal 8 karakter.'
                : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          Consumer<AuthProvider>(
            builder: (context, auth, _) => auth.errorMessage == null
                ? const SizedBox.shrink()
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEE8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Color(0xFF963E26),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            auth.errorMessage!,
                            style: const TextStyle(color: Color(0xFF963E26)),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Consumer<AuthProvider>(
            builder: (context, auth, _) => SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: auth.isLoading ? null : _submit,
                child: auth.isLoading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _registering ? 'Daftar' : 'Masuk',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (!kIsWeb)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () => setState(() => _registering = !_registering),
                child: Text(
                  _registering
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Daftar',
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Chip(
    label: Text(label),
    backgroundColor: const Color(0xFF286252),
    labelStyle: const TextStyle(color: Colors.white),
    side: BorderSide.none,
    visualDensity: VisualDensity.comfortable,
  );
}
