import 'package:flutter/material.dart';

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
  final TextEditingController _emailController = TextEditingController(
    text: MockData.patientEmail,
  );
  final TextEditingController _passwordController = TextEditingController(
    text: MockData.demoPatientPassword,
  );

  int _roleIndex = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite e-adresu i lozinku.')),
      );
      return;
    }

    final UserRole role = UserRole.values[_roleIndex];
    final user = MockData.findUser(_emailController.text, role);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nalog nije pronađen. Registrujte se pre prijave.'),
        ),
      );
      return;
    }

    if (user.password != _passwordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lozinka nije ispravna.')));
      return;
    }

    Widget next;

    if (role == UserRole.patient) {
      MockData.signInPatient(user.name, user.email);
      next = const MainShell();
    } else if (role == UserRole.doctor) {
      next = const DoctorDashboardScreen();
    } else {
      next = const AdminScreen();
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => next),
      (route) => false,
    );
  }

  void _selectRole(int index) {
    setState(() {
      _roleIndex = index;
      if (index == UserRole.doctor.index) {
        _emailController.text = MockData.demoDoctorEmail;
        _passwordController.text = MockData.demoDoctorPassword;
      } else if (index == UserRole.admin.index) {
        _emailController.text = MockData.demoAdminEmail;
        _passwordController.text = MockData.demoAdminPassword;
      } else {
        _emailController.text = MockData.demoEmail;
        _passwordController.text = MockData.demoPatientPassword;
      }
    });
  }

  String get _demoCredentials {
    if (_roleIndex == UserRole.doctor.index) {
      return 'Demo lekar: ${MockData.demoDoctorEmail} · lozinka: ${MockData.demoDoctorPassword}';
    }
    if (_roleIndex == UserRole.admin.index) {
      return 'Demo administrator: ${MockData.demoAdminEmail} · lozinka: ${MockData.demoAdminPassword}';
    }
    return 'Demo pacijent: ${MockData.demoEmail} · lozinka: ${MockData.demoPatientPassword}';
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
                const SizedBox(height: 8),
                Text(
                  _demoCredentials,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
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
                  onPressed: _login,
                  child: const Text('Prijavite se'),
                ),
                const SizedBox(height: 12),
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
