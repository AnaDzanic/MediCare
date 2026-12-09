import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/mock_data.dart';
import '../models/app_user.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_text_field.dart';
import '../widgets/gradient_header.dart';
import '../widgets/logo_mark.dart';
import '../widgets/segmented_tabs.dart';
import 'admin_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'forgot_password_screen.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  int _roleIndex = 0;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite e-adresu i lozinku.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = await AuthService.instance.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      final expectedRole = UserRole.values[_roleIndex];
      if (user.role != expectedRole) {
        await AuthService.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ovaj nalog nije registrovan za izabranu ulogu.'),
            ),
          );
        }
        return;
      }

      final Widget next;
      if (user.role == UserRole.patient) {
        MockData.signInPatient(user.name, user.email);
        next = const MainShell(useFirestore: true);
      } else if (user.role == UserRole.doctor) {
        next = DoctorDashboardScreen(doctorName: user.name, useFirestore: true);
      } else {
        next = const AdminScreen();
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => next),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      _showMessage(authErrorMessage(error));
    } on FirebaseException catch (error) {
      _showMessage(
        error.message ?? 'Nije moguće učitati profil iz Firestore baze.',
      );
    } on UserProfileMissingException {
      _showMessage(
        'Nalog postoji, ali mu nedostaje profil u Firestore bazi. Obratite se administratoru.',
      );
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on StateError catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _selectRole(int index) {
    setState(() => _roleIndex = index);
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
          GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LogoMark(size: 34, onDark: true),
                const SizedBox(height: 28),
                const Text(
                  'Dobro došli\nnazad.',
                  style: AppText.onGradientTitle,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Zdravlje počinje dobrim izborom.',
                  style: AppText.onGradientBody,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prijavite se kao', style: AppText.label),
                const SizedBox(height: 8),
                SegmentedTabs(
                  labels: const ['Pacijent', 'Lekar', 'Administrator'],
                  selected: _roleIndex,
                  onChanged: _selectRole,
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'E-adresa',
                  hint: 'ime@email.com',
                  icon: Icons.mail_outline_rounded,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                AppTextField(
                  label: 'Lozinka',
                  hint: 'Unesite lozinku',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  controller: _passwordController,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordScreen(),
                        ),
                      );
                    },
                    child: const Text('Zaboravili ste lozinku?'),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Prijavite se'),
                ),
                const SizedBox(height: 12),
                if (_roleIndex == UserRole.patient.index)
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: const Text('Nemate nalog? Registrujte se'),
                    ),
                  )
                else
                  const Center(
                    child: Text(
                      'Nalog kreira administrator aplikacije.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Prijava je dostupna samo registrovanim korisnicima.',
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
