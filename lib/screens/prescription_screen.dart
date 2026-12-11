import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../models/record_entry.dart';
import '../models/therapy.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';

class PrescriptionScreen extends StatefulWidget {
  final String patientName;
  final String? patientUid;
  final String? doctorName;
  final bool useFirestore;

  const PrescriptionScreen({
    super.key,
    required this.patientName,
    this.patientUid,
    this.doctorName,
    this.useFirestore = false,
  });

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final TextEditingController _diagnosisController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _drugController = TextEditingController();
  final TextEditingController _doseController = TextEditingController();
  final TextEditingController _frequencyController = TextEditingController();
  final TextEditingController _routeController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _therapyDescriptionController =
      TextEditingController();
  final TextEditingController _followUpSpecialtyController =
      TextEditingController();
  final TextEditingController _followUpDateController = TextEditingController();
  final TextEditingController _followUpRecommendationController =
      TextEditingController();

  DateTime? _followUpAt;
  bool _isSaving = false;

  @override
  void dispose() {
    _diagnosisController.dispose();
    _noteController.dispose();
    _drugController.dispose();
    _doseController.dispose();
    _frequencyController.dispose();
    _routeController.dispose();
    _durationController.dispose();
    _therapyDescriptionController.dispose();
    _followUpSpecialtyController.dispose();
    _followUpDateController.dispose();
    _followUpRecommendationController.dispose();
    super.dispose();
  }

  Future<void> _selectFollowUpDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _followUpAt ?? today.add(const Duration(days: 30)),
      firstDate: today,
      lastDate: DateTime(today.year + 5),
      helpText: 'Izaberite datum kontrolnog pregleda',
    );
    if (selectedDate == null || !mounted) return;

    setState(() {
      _followUpAt = DateUtils.dateOnly(selectedDate);
      _followUpDateController.text =
          '${selectedDate.day.toString().padLeft(2, '0')}.'
          '${selectedDate.month.toString().padLeft(2, '0')}.'
          '${selectedDate.year}.';
    });
  }

  Future<void> _save() async {
    final durationDays = int.tryParse(_durationController.text.trim());
    final missingFields = <String>[
      if (_diagnosisController.text.trim().isEmpty) 'dijagnozu',
      if (_drugController.text.trim().isEmpty) 'naziv leka',
      if (_doseController.text.trim().isEmpty) 'dozu',
      if (_frequencyController.text.trim().isEmpty) 'učestalost',
      if (_routeController.text.trim().isEmpty) 'način primene',
      if (durationDays == null || durationDays < 1) 'trajanje terapije',
      if (_therapyDescriptionController.text.trim().isEmpty) 'opis terapije',
      if (_followUpSpecialtyController.text.trim().isEmpty)
        'specijalnost za kontrolu',
      if (_followUpAt == null) 'datum kontrolnog pregleda',
      if (_followUpRecommendationController.text.trim().isEmpty)
        'dodatnu preporuku',
    ];
    if (missingFields.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Popunite obavezna polja: ${missingFields.join(', ')}.',
          ),
        ),
      );
      return;
    }

    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (widget.useFirestore) {
        final patientUid = widget.patientUid;
        if (patientUid == null) {
          throw StateError('Nedostaje Firebase nalog pacijenta.');
        }
        await ClinicDataService.instance.savePrescription(
          patientUid: patientUid,
          doctorName: widget.doctorName ?? MockData.doctorName,
          diagnosis: _diagnosisController.text,
          note: _noteController.text,
          therapyName: _drugController.text,
          dose: _doseController.text,
          frequency: _frequencyController.text,
          administrationRoute: _routeController.text,
          durationDays: durationDays!,
          therapyDescription: _therapyDescriptionController.text,
          time: '08:00',
          followUpSpecialty: _followUpSpecialtyController.text,
          followUpAt: _followUpAt!,
          followUpRecommendation: _followUpRecommendationController.text,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nalaz i terapija su sačuvani u kartonu pacijenta ${widget.patientName}.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message ?? 'Nalaz i terapija nisu sačuvani.'),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } on ArgumentError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message?.toString() ?? 'Proverite unos.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useFirestore) {
      final patientUid = widget.patientUid;
      if (patientUid == null) {
        return _buildScreen(
          const [],
          const [],
          error: 'Nedostaje Firebase nalog pacijenta.',
        );
      }
      return StreamBuilder<List<RecordEntry>>(
        stream: ClinicDataService.instance.watchRecords(patientUid),
        builder: (context, recordsSnapshot) {
          if (recordsSnapshot.hasError) {
            return _buildScreen(
              const [],
              const [],
              error: 'Nije moguće učitati istoriju pacijenta.',
            );
          }
          if (!recordsSnapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return StreamBuilder<List<Therapy>>(
            stream: ClinicDataService.instance.watchTherapies(patientUid),
            builder: (context, therapiesSnapshot) {
              if (therapiesSnapshot.hasError) {
                return _buildScreen(
                  recordsSnapshot.data!,
                  const [],
                  error: 'Nije moguće učitati terapije pacijenta.',
                );
              }
              if (!therapiesSnapshot.hasData) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return _buildScreen(
                recordsSnapshot.data!,
                therapiesSnapshot.data!,
              );
            },
          );
        },
      );
    }

    final records = MockData.recordsForPatient(widget.patientName);
    final therapies = MockData.therapiesForPatient(widget.patientName);
    return _buildScreen(records, therapies);
  }

  Widget _buildScreen(
    List<RecordEntry> records,
    List<Therapy> therapies, {
    String? error,
  }) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Nalaz i terapija',
            subtitle: error ?? 'Pacijent: ${widget.patientName}',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Prethodna istorija pacijenta'),
                if (error != null)
                  Text(error, style: AppText.muted)
                else if (records.isEmpty && therapies.isEmpty)
                  const AppCard(
                    child: Text(
                      'Za ovog pacijenta još nema evidentirane istorije bolesti ni terapije.',
                      style: AppText.muted,
                    ),
                  ),
                ...records.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(record.date, style: AppText.muted),
                          const SizedBox(height: 6),
                          Text(record.diagnosis, style: AppText.title),
                          const SizedBox(height: 6),
                          Text(record.note, style: AppText.body),
                          if (record.followUpSpecialty.isNotEmpty ||
                              record.followUpAt != null ||
                              record.followUpRecommendation.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Kontrolni pregled',
                              style: AppText.label,
                            ),
                            if (record.followUpSpecialty.isNotEmpty)
                              Text(
                                'Specijalnost: ${record.followUpSpecialty}',
                                style: AppText.muted,
                              ),
                            if (record.followUpAt != null)
                              Text(
                                'Preporučena kontrola: '
                                '${record.followUpAt!.day.toString().padLeft(2, '0')}.'
                                '${record.followUpAt!.month.toString().padLeft(2, '0')}.'
                                '${record.followUpAt!.year}.',
                                style: AppText.muted,
                              ),
                            if (record.followUpRecommendation.isNotEmpty)
                              Text(
                                'Dodatna preporuka: '
                                '${record.followUpRecommendation}',
                                style: AppText.muted,
                              ),
                          ],
                          const SizedBox(height: 8),
                          Text(record.doctorName, style: AppText.muted),
                        ],
                      ),
                    ),
                  ),
                ),
                if (therapies.isNotEmpty) ...[
                  const SectionTitle('Terapije u evidenciji'),
                  ...therapies.map(
                    (therapy) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.medication_rounded,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(therapy.name, style: AppText.title),
                                  const SizedBox(height: 2),
                                  Text(
                                    therapy.dose.isEmpty
                                        ? '${therapy.instruction} · ${therapy.time}'
                                        : '${therapy.dose} · ${therapy.frequency} · '
                                              '${therapy.administrationRoute}',
                                    style: AppText.muted,
                                  ),
                                  if (therapy.durationDays != null ||
                                      therapy.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    if (therapy.durationDays != null)
                                      Text(
                                        'Trajanje: ${therapy.durationDays} dana',
                                        style: AppText.muted,
                                      ),
                                    if (therapy.description.isNotEmpty)
                                      Text(
                                        therapy.description,
                                        style: AppText.muted,
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SectionTitle('Dijagnoza'),
                AppTextField(
                  label: 'Dijagnoza',
                  hint: 'npr. I10 · Esencijalna hipertenzija',
                  icon: Icons.assignment_outlined,
                  controller: _diagnosisController,
                  required: true,
                ),
                AppTextField(
                  label: 'Beleška lekara',
                  hint: 'Kratka beleška o pregledu',
                  icon: Icons.edit_note_rounded,
                  maxLines: 3,
                  controller: _noteController,
                ),
                const SectionTitle('Propisana terapija'),
                AppTextField(
                  label: 'Naziv leka',
                  hint: 'npr. Amlodipin',
                  icon: Icons.medication_outlined,
                  controller: _drugController,
                  required: true,
                ),
                AppTextField(
                  label: 'Doza',
                  hint: 'npr. 5 mg',
                  icon: Icons.scale_outlined,
                  controller: _doseController,
                  required: true,
                ),
                AppTextField(
                  label: 'Učestalost',
                  hint: 'Unesite koliko često se lek uzima',
                  icon: Icons.repeat_rounded,
                  controller: _frequencyController,
                  required: true,
                ),
                AppTextField(
                  label: 'Način primene',
                  hint: 'Unesite način primene leka',
                  icon: Icons.medication_liquid_outlined,
                  controller: _routeController,
                  required: true,
                ),
                AppTextField(
                  label: 'Trajanje terapije (dana)',
                  hint: 'Unesite broj dana',
                  icon: Icons.calendar_month_outlined,
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  required: true,
                ),
                AppTextField(
                  label: 'Opis terapije',
                  hint: 'Uputstva i napomene za pacijenta',
                  icon: Icons.description_outlined,
                  controller: _therapyDescriptionController,
                  maxLines: 3,
                  required: true,
                ),
                const SectionTitle('Kontrolni pregled'),
                AppTextField(
                  label: 'Specijalnost',
                  hint: 'Unesite specijalnost za kontrolu',
                  icon: Icons.medical_services_outlined,
                  controller: _followUpSpecialtyController,
                  required: true,
                ),
                AppTextField(
                  label: 'Preporučena kontrola',
                  hint: 'Izaberite datum',
                  icon: Icons.event_available_outlined,
                  controller: _followUpDateController,
                  readOnly: true,
                  onTap: _selectFollowUpDate,
                  required: true,
                ),
                AppTextField(
                  label: 'Dodatna preporuka',
                  hint: 'Unesite preporuku za kontrolni pregled',
                  icon: Icons.edit_note_rounded,
                  controller: _followUpRecommendationController,
                  maxLines: 3,
                  required: true,
                ),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Nalaz će biti vidljiv pacijentu u kartonu.',
                        style: AppText.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sačuvajte nalaz i terapiju'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
