import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/record_entry.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';

class RecordScreen extends StatelessWidget {
  final bool showBack;
  final bool useFirestore;
  final String? patientUid;

  const RecordScreen({
    super.key,
    this.showBack = false,
    this.useFirestore = false,
    this.patientUid,
  });

  @override
  Widget build(BuildContext context) {
    if (useFirestore) {
      final uid = patientUid ?? ClinicDataService.instance.currentUid;
      return StreamBuilder<List<RecordEntry>>(
        stream: ClinicDataService.instance.watchRecords(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildPage(
              context,
              const [],
              error: 'Nije moguće učitati zdravstveni karton.',
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return _buildPage(context, snapshot.data!);
        },
      );
    }

    return _buildPage(context, MockData.records);
  }

  Widget _buildPage(
    BuildContext context,
    List<RecordEntry> records, {
    String? error,
  }) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Moj zdravstveni karton',
            subtitle: error ?? 'Vaša zdravstvena priča.',
            showBack: showBack,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  child: Row(
                    children: [
                      AvatarCircle(name: MockData.patientName, size: 56),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(MockData.patientName, style: AppText.title),
                            SizedBox(height: 2),
                            Text('Rođena 14. 6. 1992.', style: AppText.muted),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Vaša istorija nege'),
                if (error != null)
                  Text(error, style: AppText.muted)
                else if (records.isEmpty)
                  const Text(
                    'Još nema nalaza u vašem kartonu.',
                    style: AppText.muted,
                  ),
                ...List.generate(records.length, (i) {
                  final entry = records[i];
                  final isLast = i == records.length - 1;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 20,
                          child: Column(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                margin: const EdgeInsets.only(top: 6),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: AppColors.border,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.date,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(entry.diagnosis, style: AppText.title),
                                  const SizedBox(height: 6),
                                  Text(entry.note, style: AppText.body),
                                  if (entry.followUpSpecialty.isNotEmpty ||
                                      entry.followUpAt != null ||
                                      entry
                                          .followUpRecommendation
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Kontrolni pregled',
                                      style: AppText.label,
                                    ),
                                    if (entry.followUpSpecialty.isNotEmpty)
                                      Text(
                                        'Specijalnost: ${entry.followUpSpecialty}',
                                        style: AppText.muted,
                                      ),
                                    if (entry.followUpAt != null)
                                      Text(
                                        'Preporučena kontrola: '
                                        '${entry.followUpAt!.day.toString().padLeft(2, '0')}.'
                                        '${entry.followUpAt!.month.toString().padLeft(2, '0')}.'
                                        '${entry.followUpAt!.year}.',
                                        style: AppText.muted,
                                      ),
                                    if (entry.followUpRecommendation.isNotEmpty)
                                      Text(
                                        'Dodatna preporuka: '
                                        '${entry.followUpRecommendation}',
                                        style: AppText.muted,
                                      ),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(
                                    '${entry.doctorName} · Beleška lekara',
                                    style: AppText.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
