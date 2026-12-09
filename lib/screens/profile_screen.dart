import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/auth_service.dart';
import '../data/mock_data.dart';
import '../consts/app_colors.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import 'login_screen.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import 'record_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool useFirestore;

  const ProfileScreen({super.key, this.useFirestore = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController(
    text: MockData.patientName,
  );
  final TextEditingController _emailController = TextEditingController(
    text: MockData.patientEmail,
  );
  final TextEditingController _phoneController = TextEditingController(
    text: '064 123 4567',
  );
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.useFirestore) _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await AuthService.instance.getCurrentProfile();
      if (!mounted) return;
      setState(() {
        _nameController.text = user.name;
        _emailController.text = user.email;
        _phoneController.text = user.phone;
        MockData.signInPatient(user.name, user.email);
      });
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Profil nije moguće učitati.')),
      );
    } on UserProfileMissingException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil korisnika nije pronađen.')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ime i e-adresa ne mogu biti prazni.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (widget.useFirestore) {
        await AuthService.instance.updatePatientProfile(
          name: name,
          phone: _phoneController.text,
        );
      } else {
        await AuthService.instance.updatePatientName(name);
      }
      MockData.signInPatient(name, email);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Podaci su sačuvani.')));
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Nije moguće sačuvati profil u Firebaseu.',
          ),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Odjava nije uspjela.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Moj profil',
            subtitle: 'Vaši podaci su u sigurnim rukama.',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: AvatarCircle(name: MockData.patientName, size: 84),
                ),
                const SizedBox(height: 24),
                AppCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RecordScreen(
                          showBack: true,
                          useFirestore: widget.useFirestore,
                        ),
                      ),
                    );
                  },
                  child: const Row(
                    children: [
                      Icon(
                        Icons.folder_shared_rounded,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 12),
                      Expanded(child: Text('Moj karton', style: AppText.title)),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Ime i prezime',
                  hint: 'Ime i prezime',
                  icon: Icons.person_outline_rounded,
                  controller: _nameController,
                ),
                AppTextField(
                  label: 'E-adresa',
                  hint: 'ime@email.com',
                  icon: Icons.mail_outline_rounded,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  readOnly: true,
                ),
                AppTextField(
                  label: 'Telefon',
                  hint: '06x xxx xxxx',
                  icon: Icons.phone_outlined,
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sačuvajte izmene'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    side: const BorderSide(color: AppColors.warning),
                  ),
                  onPressed: _logout,
                  child: const Text('Odjavite se'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
