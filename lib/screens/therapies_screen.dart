import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/therapy.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';

class TherapiesScreen extends StatefulWidget {
  final bool useFirestore;
  final String? patientUid;

  const TherapiesScreen({
    super.key,
    this.useFirestore = false,
    this.patientUid,
  });

  @override
  State<TherapiesScreen> createState() => _TherapiesScreenState();
}

class _TherapiesScreenState extends State<TherapiesScreen> {
  static const List<String> _monthNames = [
    'januar',
    'februar',
    'mart',
    'april',
    'maj',
    'jun',
    'jul',
    'avgust',
    'septembar',
    'oktobar',
    'novembar',
    'decembar',
  ];

  bool _remindersOn = true;

  List<DateTime> _lastSevenDays() {
    final today = DateUtils.dateOnly(DateTime.now());
    return List.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );
  }

  String _dateRangeLabel(List<DateTime> dates) {
    final first = dates.first;
    final last = dates.last;
    if (first.month == last.month && first.year == last.year) {
      return '${first.day}–${last.day}. ${_monthNames[last.month - 1]} ${last.year}';
    }
    return '${first.day}. ${_monthNames[first.month - 1]} – '
        '${last.day}. ${_monthNames[last.month - 1]} ${last.year}';
  }

  String _nowText() {
    final now = TimeOfDay.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _markTaken(Therapy therapy) async {
    try {
      if (widget.useFirestore) {
        await ClinicDataService.instance.updateTherapyTaken(
          patientUid:
              widget.patientUid ?? ClinicDataService.instance.currentUid,
          therapy: therapy,
          taken: true,
          takenAt: _nowText(),
        );
        return;
      }
      setState(() {
        therapy.taken = true;
        therapy.takenAt = _nowText();
      });
    } on FirebaseException catch (error) {
      _showError(error.message ?? 'Doza nije sačuvana.');
    } on StateError catch (error) {
      _showError(error.message);
    }
  }

  Future<void> _undo(Therapy therapy) async {
    try {
      if (widget.useFirestore) {
        await ClinicDataService.instance.updateTherapyTaken(
          patientUid:
              widget.patientUid ?? ClinicDataService.instance.currentUid,
          therapy: therapy,
          taken: false,
        );
        return;
      }
      setState(() {
        therapy.taken = false;
        therapy.takenAt = null;
      });
    } on FirebaseException catch (error) {
      _showError(error.message ?? 'Promjena doze nije sačuvana.');
    } on StateError catch (error) {
      _showError(error.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useFirestore) {
      final uid = widget.patientUid ?? ClinicDataService.instance.currentUid;
      return StreamBuilder<List<Therapy>>(
        stream: ClinicDataService.instance.watchTherapies(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildPage(const [], error: 'Nije moguće učitati terapije.');
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final dates = _lastSevenDays();
          return StreamBuilder<Map<String, int>>(
            stream: ClinicDataService.instance.watchDoseCounts(
              patientUid: uid,
              start: dates.first,
              end: dates.last.add(const Duration(days: 1)),
            ),
            builder: (context, doseSnapshot) {
              if (doseSnapshot.hasError) {
                return _buildPage(
                  snapshot.data!,
                  error: 'Nije moguće učitati istoriju uzetih doza.',
                );
              }
              if (!doseSnapshot.hasData) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return _buildPage(
                snapshot.data!,
                takenPerDay: dates.map((date) {
                  final key =
                      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  return doseSnapshot.data![key] ?? 0;
                }).toList(),
              );
            },
          );
        },
      );
    }

    return _buildPage(MockData.therapies);
  }

  bool _isActiveOn(Therapy therapy, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = therapy.startAt;
    final end = therapy.endAt;
    if (start != null &&
        day.isBefore(DateTime(start.year, start.month, start.day))) {
      return false;
    }
    if (end != null && !day.isBefore(DateTime(end.year, end.month, end.day))) {
      return false;
    }
    return true;
  }

  Widget _buildPage(
    List<Therapy> therapies, {
    String? error,
    List<int>? takenPerDay,
  }) {
    final dates = _lastSevenDays();
    final weekDoses = takenPerDay ?? MockData.weekDoses;
    final dailyTotals = dates
        .map(
          (date) =>
              therapies.where((therapy) => _isActiveOn(therapy, date)).length,
        )
        .toList();
    final activeToday = therapies
        .where((therapy) => _isActiveOn(therapy, DateTime.now()))
        .toList();
    final weekTotal = dailyTotals.fold<int>(0, (sum, count) => sum + count);
    final weekTaken = List.generate(weekDoses.length, (index) {
      return weekDoses[index].clamp(0, dailyTotals[index]).toInt();
    }).fold<int>(0, (sum, doses) => sum + doses);
    final percent = weekTotal == 0 ? 0 : (weekTaken / weekTotal * 100).round();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Moje terapije',
            subtitle: 'Dan po dan. Sve bliže zdravlju.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Poslednjih 7 dana'),
                if (error != null)
                  _buildNoTherapies(error: error)
                else if (therapies.isEmpty)
                  _buildNoTherapies()
                else
                  _buildChart(
                    weekDoses,
                    dailyTotals,
                    dates,
                    weekTaken,
                    weekTotal,
                    percent,
                  ),
                if (therapies.isNotEmpty) ...[
                  const SectionTitle('Današnji raspored'),
                  if (activeToday.isEmpty)
                    const Text(
                      'Trenutno nemate aktivnih terapija.',
                      style: AppText.muted,
                    ),
                  ...activeToday.map(_buildTherapyCard),
                ],
                const SizedBox(height: 4),
                AppCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Podsetnici za lekove', style: AppText.label),
                            SizedBox(height: 2),
                            Text(
                              'Podsetnici su vidljivi samo vama.',
                              style: AppText.muted,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _remindersOn,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _remindersOn = value),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoTherapies({String? error}) {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.medication_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error == null
                      ? 'Terapija nije dodeljena'
                      : 'Terapije nisu učitane',
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(
                  error ??
                      'Kada vam lekar propiše terapiju, biće prikazana ovde.',
                  style: AppText.muted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(
    List<int> doses,
    List<int> dailyTotals,
    List<DateTime> dates,
    int taken,
    int total,
    int percent,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(_dateRangeLabel(dates), style: AppText.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(doses.length, (i) {
                final dailyTotal = dailyTotals[i];
                final takenToday = doses[i].clamp(0, dailyTotal).toInt();
                final missed = dailyTotal - takenToday;
                final takenHeight = dailyTotal == 0
                    ? 0.0
                    : 56 * takenToday / dailyTotal;
                final missedHeight = dailyTotal == 0
                    ? 0.0
                    : 56 * missed / dailyTotal;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 28,
                      height: 56,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (missed > 0)
                            Container(
                              width: 28,
                              height: missedHeight,
                              decoration: BoxDecoration(
                                color: AppColors.warning,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          if (takenToday > 0)
                            Container(
                              width: 28,
                              height: takenHeight,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${dates[i].day}', style: AppText.muted),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Ukupno $total planiranih doza · uzeto $taken · preostalo ${total - taken}',
            style: AppText.muted,
          ),
        ],
      ),
    );
  }

  Widget _buildTherapyCard(Therapy therapy) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: therapy.taken
                    ? AppColors.successSoft
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.medication_rounded,
                color: therapy.taken ? AppColors.success : AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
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
                              '${therapy.administrationRoute} · ${therapy.time}',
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
                      Text(therapy.description, style: AppText.muted),
                  ],
                  if (therapy.taken)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Uzeto u ${therapy.takenAt}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (therapy.taken)
              GestureDetector(
                onTap: () => _undo(therapy),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 32,
                ),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(84, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () => _markTaken(therapy),
                child: const Text('Uzeto'),
              ),
          ],
        ),
      ),
    );
  }
}
