import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/mock_data.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';
import 'login_screen.dart';
import 'prescription_screen.dart';
import 'working_hours_screen.dart';

class DoctorDashboardScreen extends StatelessWidget {
  final String? doctorName;

  const DoctorDashboardScreen({super.key, this.doctorName});

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthService.instance.signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Odjava nije uspjela.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = MockData.schedule;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Dobro jutro,\n${doctorName ?? MockData.doctorName}',
            subtitle: 'Četvrtak, 12. novembar',
            trailing: HeaderIconButton(
              icon: Icons.logout_rounded,
              onTap: () => _logout(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: '${schedule.length}',
                        label: 'pregleda danas',
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: _StatCard(value: '2', label: 'pacijenta čekaju'),
                    ),
                  ],
                ),
                const SectionTitle('Danas · 12. novembar'),
                ...schedule.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PrescriptionScreen(patientName: item.patient),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              item.time,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          AvatarCircle(name: item.patient, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.patient, style: AppText.title),
                                Text(item.reason, style: AppText.muted),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WorkingHoursScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.schedule_rounded),
                  label: const Text('Radno vreme i dostupnost'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          Text(label, style: AppText.muted),
        ],
      ),
    );
  }
}
