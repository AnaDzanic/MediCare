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
import '../widgets/segmented_tabs.dart';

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

  int _frequency = 0;
  int _duration = 1;
  bool _isSaving = false;
  @override
  void dispose() {
    _diagnosisController.dispose();
    _noteController.dispose();
    _drugController.dispose();
    _doseController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_diagnosisController.text.trim().isEmpty ||
        _drugController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite dijagnozu i naziv leka.')),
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
          instruction:
              '${_doseController.text.trim()} · ${_frequency + 1}× dnevno',
          time: '08:00',
          durationDays: const [7, 14, 30][_duration],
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
                                    '${therapy.instruction} · ${therapy.time}',
                                    style: AppText.muted,
                                  ),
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
                ),
                AppTextField(
                  label: 'Doza',
                  hint: 'npr. 5 mg',
                  icon: Icons.scale_outlined,
                  controller: _doseController,
                ),
                const Text('Učestalost', style: AppText.label),
                const SizedBox(height: 8),
                SegmentedTabs(
                  labels: const ['1× dnevno', '2× dnevno', '3× dnevno'],
                  selected: _frequency,
                  onChanged: (i) => setState(() => _frequency = i),
                ),
                const SizedBox(height: 16),
                const Text('Trajanje terapije', style: AppText.label),
                const SizedBox(height: 8),
                SegmentedTabs(
                  labels: const ['7 dana', '14 dana', '30 dana'],
                  selected: _duration,
                  onChanged: (i) => setState(() => _duration = i),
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
