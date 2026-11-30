import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../consts/app_text.dart';
import '../widgets/app_text_field.dart';
import '../widgets/page_header.dart';
import '../widgets/segmented_tabs.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  int _roleIndex = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unesite ime i e-adresu.')));
      return;
    }

    final user = AppUser(
      name: _roleIndex == 1 && !name.startsWith('Dr') ? 'Dr $name' : name,
      email: email,
      role: _roleIndex == 0 ? UserRole.patient : UserRole.doctor,
    );

    Navigator.of(context).pop(user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Novi korisnik',
            subtitle: 'Dodajte pacijenta ili verifikovanog lekara.',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Uloga', style: AppText.label),
                const SizedBox(height: 8),
                SegmentedTabs(
                  labels: const ['Pacijent', 'Lekar'],
                  selected: _roleIndex,
                  onChanged: (i) => setState(() => _roleIndex = i),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Ime i prezime',
                  hint: 'Jovana Popović',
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
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Dodajte korisnika'),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Odustanite'),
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
