import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../widgets/app_text_field.dart';
import '../widgets/page_header.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _specialtyController = TextEditingController();
  final TextEditingController _clinicController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _aboutController = TextEditingController();
  final TextEditingController _workHoursController = TextEditingController();
  final TextEditingController _imageAssetController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _specialtyController.dispose();
    _clinicController.dispose();
    _cityController.dispose();
    _aboutController.dispose();
    _workHoursController.dispose();
    _imageAssetController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final specialty = _specialtyController.text.trim();
    final clinic = _clinicController.text.trim();
    final city = _cityController.text.trim();
    final about = _aboutController.text.trim();
    final workHours = _workHoursController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        specialty.isEmpty ||
        clinic.isEmpty ||
        city.isEmpty ||
        about.isEmpty ||
        workHours.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Popunite sva obavezna polja.')),
      );
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lozinka mora imati bar 6 znakova.')),
      );
      return;
    }
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      await AuthService.instance.registerDoctor(
        name: name,
        email: email,
        password: password,
        phone: _phoneController.text,
        specialty: specialty,
        clinic: clinic,
        city: city,
        about: about,
        workHours: workHours,
        imageAsset: _imageAssetController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nalog i profil lekara su napravljeni.')),
      );
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lekar nije sačuvan (${error.code}). '
            '${error.message ?? 'Provjerite Firebase pravila i autorizaciju.'}',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Novi lekar',
            subtitle: 'Napravite nalog i profil lekara.',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  label: 'Ime i prezime',
                  hint: 'Ana Petrović',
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
                AppTextField(
                  label: 'Telefon',
                  hint: '+381 64 123 4567',
                  icon: Icons.phone_outlined,
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                ),
                AppTextField(
                  label: 'Specijalnost',
                  hint: 'Kardiolog',
                  icon: Icons.medical_services_outlined,
                  controller: _specialtyController,
                ),
                AppTextField(
                  label: 'Ordinacija',
                  hint: 'MediCare centar',
                  icon: Icons.local_hospital_outlined,
                  controller: _clinicController,
                ),
                AppTextField(
                  label: 'Grad',
                  hint: 'Beograd',
                  icon: Icons.location_on_outlined,
                  controller: _cityController,
                ),
                AppTextField(
                  label: 'Radno vreme',
                  hint: 'Ponedeljak–Petak 09:00–16:00',
                  icon: Icons.schedule_rounded,
                  controller: _workHoursController,
                ),
                AppTextField(
                  label: 'Opis lekara',
                  hint: 'Kratka biografija i područje rada',
                  icon: Icons.description_outlined,
                  controller: _aboutController,
                  maxLines: 3,
                ),
                AppTextField(
                  label: 'Fotografija iz assets (opciono)',
                  hint: 'assets/images/doctors/ime-fajla.jpg',
                  icon: Icons.image_outlined,
                  controller: _imageAssetController,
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
                      : const Text('Dodajte lekara'),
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
