import 'package:flutter/material.dart';

import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/page_header.dart';

class WorkingHoursScreen extends StatefulWidget {
  const WorkingHoursScreen({super.key});

  @override
  State<WorkingHoursScreen> createState() => _WorkingHoursScreenState();
}

class _WorkingHoursScreenState extends State<WorkingHoursScreen> {
  final List<String> _days = const [
    'Ponedeljak',
    'Utorak',
    'Sreda',
    'Četvrtak',
    'Petak',
    'Subota',
    'Nedelja',
  ];

  final List<bool> _enabled = [true, true, true, true, true, false, false];
  final List<TimeOfDay> _start = List.filled(
    7,
    const TimeOfDay(hour: 8, minute: 0),
  );
  final List<TimeOfDay> _end = List.filled(
    7,
    const TimeOfDay(hour: 16, minute: 0),
  );

  String _format(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _pick(int dayIndex, bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start[dayIndex] : _end[dayIndex],
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start[dayIndex] = picked;
      } else {
        _end[dayIndex] = picked;
      }
    });
  }

  void _save() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Radno vreme je sačuvano.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Radno vreme',
            subtitle: 'Pacijenti mogu da zakažu termin samo u ovim satima.',
            showBack: true,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              children: [
                ...List.generate(_days.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(_days[i], style: AppText.title),
                              ),
                              Switch(
                                value: _enabled[i],
                                activeThumbColor: AppColors.primary,
                                onChanged: (value) =>
                                    setState(() => _enabled[i] = value),
                              ),
                            ],
                          ),
                          if (_enabled[i])
                            Row(
                              children: [
                                Expanded(
                                  child: _TimeBox(
                                    label: 'Od',
                                    value: _format(_start[i]),
                                    onTap: () => _pick(i, true),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _TimeBox(
                                    label: 'Do',
                                    value: _format(_end[i]),
                                    onTap: () => _pick(i, false),
                                  ),
                                ),
                              ],
                            )
                          else
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text('Ne radi', style: AppText.muted),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Sačuvajte radno vreme'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimeBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppText.muted),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
