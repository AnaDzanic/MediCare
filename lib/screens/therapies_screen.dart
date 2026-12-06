import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../models/therapy.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';

class TherapiesScreen extends StatefulWidget {
  const TherapiesScreen({super.key});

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

  void _markTaken(Therapy therapy) {
    setState(() {
      therapy.taken = true;
      therapy.takenAt = _nowText();
    });
  }

  void _undo(Therapy therapy) {
    setState(() {
      therapy.taken = false;
      therapy.takenAt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final therapies = MockData.therapies;
    final dates = _lastSevenDays();
    final weekDoses = MockData.weekDoses;
    final dailyTotal = therapies.length;
    final weekTotal = weekDoses.length * dailyTotal;
    final weekTaken = weekDoses.fold<int>(
      0,
      (sum, doses) => sum + doses.clamp(0, dailyTotal).toInt(),
    );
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
                if (therapies.isEmpty)
                  _buildNoTherapies()
                else
                  _buildChart(
                    weekDoses,
                    dailyTotal,
                    dates,
                    weekTaken,
                    weekTotal,
                    percent,
                  ),
                if (therapies.isNotEmpty) ...[
                  const SectionTitle('Današnji raspored'),
                  ...therapies.map(_buildTherapyCard),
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

  Widget _buildNoTherapies() {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.medication_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Terapija nije dodeljena', style: AppText.title),
                const SizedBox(height: 2),
                Text(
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
    int dailyTotal,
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
                final takenToday = doses[i].clamp(0, dailyTotal).toInt();
                final missed = dailyTotal - takenToday;
                final takenHeight = 56 * takenToday / dailyTotal;
                final missedHeight = 56 * missed / dailyTotal;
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
                    '${therapy.instruction} · ${therapy.time}',
                    style: AppText.muted,
                  ),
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
