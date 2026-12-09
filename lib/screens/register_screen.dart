import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:medicare/screens/main_shell.dart';

import '../data/auth_service.dart';
import '../data/mock_data.dart';
import '../consts/app_colors.dart';
import '../widgets/app_text_field.dart';
import '../widgets/page_header.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_isLoading) return;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Popunite sva polja.')));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lozinka mora imati bar 6 znakova.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = await AuthService.instance.registerPatient(
        name: name,
        email: email,
        password: password,
      );
      MockData.users.add(user);
      MockData.signInPatient(user.name, user.email);

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nalog je napravljen.')));
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell(useFirestore: true)),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      _showMessage(authErrorMessage(error));
    } on FirebaseException catch (error) {
      _showMessage(
        'Profil nije sačuvan u Firestore bazi. Provjerite pravila baze. '
        '${error.message ?? ''}',
      );
    } on StateError catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Napravite nalog',
            subtitle: 'Jedan mali korak za zdraviji dan.',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  label: 'Ime i prezime',
                  hint: 'Milena Nikolić',
                  icon: Icons.person_outline_rounded,
                  controller: _nameController,
                ),
                AppTextField(
                  label: 'E-adresa',
                  hint: 'ime@email.com',
                  icon: Icons.mail_outline_rounded,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                AppTextField(
                  label: 'Lozinka',
                  hint: 'Najmanje 6 znakova',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  controller: _passwordController,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Napravite nalog'),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Već imate nalog? Prijavite se'),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Kreiranjem naloga prihvatate Uslove korišćenja\ni Politiku privatnosti.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
