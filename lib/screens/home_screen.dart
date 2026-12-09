import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/therapy.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/doctor_card.dart';
import '../widgets/gradient_header.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_title.dart';
import 'profile_screen.dart';
import 'doctor_profile_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int) onGoTo;
  final bool useFirestore;

  const HomeScreen({
    super.key,
    required this.onGoTo,
    this.useFirestore = false,
  });

  @override
  Widget build(BuildContext context) {
    if (useFirestore) {
      return StreamBuilder<List<Therapy>>(
        stream: ClinicDataService.instance.watchTherapies(
          ClinicDataService.instance.currentUid,
        ),
        builder: (context, therapySnapshot) {
          if (therapySnapshot.hasError) {
            return _buildHome(
              context,
              const [],
              const [],
              doctors: const [],
              error: 'Terapije nisu učitane.',
            );
          }
          if (!therapySnapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return StreamBuilder<List<Appointment>>(
            stream: ClinicDataService.instance.watchPatientAppointments(),
            builder: (context, appointmentSnapshot) {
              if (appointmentSnapshot.hasError) {
                return _buildHome(
                  context,
                  therapySnapshot.data!,
                  const [],
                  doctors: const [],
                  error: 'Termini nisu učitani.',
                );
              }
              if (!appointmentSnapshot.hasData) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return StreamBuilder<List<Doctor>>(
                stream: ClinicDataService.instance.watchDoctors(),
                builder: (context, doctorSnapshot) {
                  if (!doctorSnapshot.hasData) {
                    if (doctorSnapshot.hasError) {
                      return _buildHome(
                        context,
                        therapySnapshot.data!,
                        appointmentSnapshot.data!,
                        doctors: const [],
                      );
                    }
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return _buildHome(
                    context,
                    therapySnapshot.data!,
                    appointmentSnapshot.data!,
                    doctors: doctorSnapshot.data!,
                  );
                },
              );
            },
          );
        },
      );
    }

    return _buildHome(
      context,
      MockData.therapies,
      MockData.appointments,
      doctors: MockData.doctors,
    );
  }

  Widget _buildHome(
    BuildContext context,
    List<Therapy> therapies,
    List<Appointment> appointments, {
    required List<Doctor> doctors,
    String? error,
  }) {
    final today = DateUtils.dateOnly(DateTime.now());
    final todaysTherapies = therapies.where((therapy) {
      final start = therapy.startAt;
      final end = therapy.endAt;
      if (start != null && today.isBefore(DateUtils.dateOnly(start))) {
        return false;
      }
      if (end != null && !today.isBefore(DateUtils.dateOnly(end))) {
        return false;
      }
      return true;
    }).toList();
    final taken = todaysTherapies.where((therapy) => therapy.taken).length;
    final total = todaysTherapies.length;
    final progress = total == 0 ? 0.0 : taken / total;
    final percent = (progress * 100).round();

    final notTaken = todaysTherapies
        .where((therapy) => !therapy.taken)
        .toList();
    final upcoming = appointments.where((a) => a.upcoming).toList();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Vaš MediCare nalog',
                            style: AppText.onGradientBody,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Zdravo, ${MockData.patientName.split(' ').first} 👋',
                            style: AppText.onGradientTitle,
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProfileScreen(useFirestore: useFirestore),
                          ),
                        );
                      },
                      child: AvatarCircle(name: MockData.patientName, size: 46),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildNextAppointment(upcoming),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Danas za vaše zdravlje',
                  actionText: 'Sve →',
                  onAction: () => onGoTo(4),
                ),
                AppCard(
                  onTap: () => onGoTo(4),
                  child: todaysTherapies.isEmpty
                      ? Row(
                          children: [
                            Icon(
                              Icons.medication_outlined,
                              color: error == null
                                  ? AppColors.primary
                                  : AppColors.warning,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                error ?? 'Terapija nije dodeljena.',
                                style: AppText.title,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            ProgressRing(value: progress, label: '$percent%'),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$taken od $total doze',
                                    style: AppText.title,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    notTaken.isEmpty
                                        ? 'Sve doze su uzete. Bravo! ✓'
                                        : 'Sledeća doza u ${notTaken.first.time}',
                                    style: AppText.muted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.event_available_rounded,
                        label: 'Zakažite\npregled',
                        onTap: () => onGoTo(1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.folder_shared_rounded,
                        label: 'Moj\nkarton',
                        onTap: () => onGoTo(3),
                      ),
                    ),
                  ],
                ),
                SectionTitle(
                  'Preporučeni za vas',
                  actionText: 'Svi →',
                  onAction: () => onGoTo(1),
                ),
                ...doctors
                    .take(2)
                    .map(
                      (doctor) => DoctorCard(
                        doctor: doctor,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DoctorProfileScreen(
                                doctor: doctor,
                                useFirestore: useFirestore,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextAppointment(List<Appointment> upcoming) {
    if (upcoming.isEmpty) {
      return AppCard(
        onTap: () => onGoTo(1),
        child: Row(
          children: const [
            Icon(Icons.event_busy_rounded, color: AppColors.primary),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nemate zakazanih pregleda. Zakažite novi.',
                style: AppText.body,
              ),
            ),
          ],
        ),
      );
    }

    final next = upcoming.first;
    return AppCard(
      onTap: () => onGoTo(2),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.event_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VAŠ SLEDEĆI PREGLED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${next.dateLabel} · ${next.time}', style: AppText.title),
                Text(
                  '${next.doctorName} · ${next.title}',
                  style: AppText.muted,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.label)),
        ],
      ),
    );
  }
}
