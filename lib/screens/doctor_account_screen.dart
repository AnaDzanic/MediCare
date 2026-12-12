import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/clinic_data_service.dart';
import '../models/doctor.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';

class DoctorAccountScreen extends StatefulWidget {
  final bool showBack;
  final Widget? bottomNavigationBar;

  const DoctorAccountScreen({
    super.key,
    this.showBack = true,
    this.bottomNavigationBar,
  });

  @override
  State<DoctorAccountScreen> createState() => _DoctorAccountScreenState();
}

class _DoctorAccountScreenState extends State<DoctorAccountScreen> {
  final TextEditingController _specialtyController = TextEditingController();
  final TextEditingController _clinicController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _aboutController = TextEditingController();
  final TextEditingController _yearsController = TextEditingController();

  String _doctorName = '';
  String _imageAsset = '';
  String _workHours = '';
  double _rating = 0;
  int _reviews = 0;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _specialtyController.dispose();
    _clinicController.dispose();
    _cityController.dispose();
    _aboutController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await AuthService.instance.getCurrentProfile();
      final data = await ClinicDataService.instance.readDoctorProfile();
      if (data == null) {
        throw StateError('Profil lekara nije pronađen.');
      }
      final uid = user.uid;
      if (uid == null) throw StateError('Nedostaje Firebase nalog lekara.');

      final doctor = Doctor.fromFirestore(uid, data);
      if (!mounted) return;
      setState(() {
        _doctorName = user.name;
        _specialtyController.text = doctor.specialty;
        _clinicController.text = doctor.clinic;
        _cityController.text = doctor.city;
        _aboutController.text = doctor.about;
        _yearsController.text = doctor.years == 0 ? '' : '${doctor.years}';
        _imageAsset = doctor.imageAsset;
        _workHours = doctor.workHours;
        _rating = doctor.rating;
        _reviews = doctor.reviews;
        _isLoading = false;
      });
    } on FirebaseException catch (error) {
      _showMessage(error.message ?? 'Profil lekara nije moguće učitati.');
      if (mounted) setState(() => _isLoading = false);
    } on StateError catch (error) {
      _showMessage(error.message);
      if (mounted) setState(() => _isLoading = false);
    } on FormatException catch (error) {
      _showMessage(error.message);
      if (mounted) setState(() => _isLoading = false);
    } on UserProfileMissingException {
      _showMessage('Profil korisnika nije pronađen.');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    final years = int.tryParse(_yearsController.text.trim());
    if (_specialtyController.text.trim().isEmpty ||
        _clinicController.text.trim().isEmpty ||
        _cityController.text.trim().isEmpty ||
        _aboutController.text.trim().isEmpty ||
        years == null ||
        years < 0) {
      _showMessage(
        'Unesite specijalnost, ordinaciju, grad, opis i ispravan broj godina iskustva.',
      );
      return;
    }
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      await ClinicDataService.instance.saveDoctorProfile(
        Doctor(
          name: _doctorName,
          imageAsset: _imageAsset,
          specialty: _specialtyController.text,
          clinic: _clinicController.text,
          city: _cityController.text,
          about: _aboutController.text,
          workHours: '',
          rating: 0,
          reviews: 0,
          years: years,
          slots: const [],
        ),
      );
      _showMessage('Profil je sačuvan.');
    } on FirebaseException catch (error) {
      _showMessage(error.message ?? 'Profil nije moguće sačuvati.');
    } on StateError catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
      bottomNavigationBar: widget.bottomNavigationBar,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Moj profil',
            subtitle: 'Uredite informacije koje pacijenti vide.',
            showBack: widget.showBack,
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Column(
                      children: [
                        AvatarCircle(
                          name: _doctorName,
                          size: 112,
                          imageAsset: _imageAsset,
                        ),
                        const SizedBox(height: 10),
                        Text(_doctorName, style: AppText.title),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '★ ${_rating.toStringAsFixed(1).replaceAll('.', ',')}'
                          ' · $_reviews ocena',
                          style: AppText.title,
                        ),
                        if (_workHours.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Radno vreme: $_workHours',
                            style: AppText.muted,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Specijalnost',
                    hint: 'Specijalnost',
                    icon: Icons.medical_services_outlined,
                    controller: _specialtyController,
                    required: true,
                  ),
                  AppTextField(
                    label: 'Ordinacija',
                    hint: 'Naziv ordinacije',
                    icon: Icons.local_hospital_outlined,
                    controller: _clinicController,
                    required: true,
                  ),
                  AppTextField(
                    label: 'Grad',
                    hint: 'Grad',
                    icon: Icons.location_on_outlined,
                    controller: _cityController,
                    required: true,
                  ),
                  AppTextField(
                    label: 'Godine iskustva',
                    hint: 'Broj godina',
                    icon: Icons.work_history_outlined,
                    controller: _yearsController,
                    keyboardType: TextInputType.number,
                    required: true,
                  ),
                  AppTextField(
                    label: 'O lekaru',
                    hint: 'Predstavite svoje iskustvo i pristup pacijentima',
                    icon: Icons.description_outlined,
                    controller: _aboutController,
                    maxLines: 4,
                    required: true,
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
                        : const Text('Sačuvajte profil'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
