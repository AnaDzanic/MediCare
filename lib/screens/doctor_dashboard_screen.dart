import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/appointment.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';
import 'login_screen.dart';
import 'prescription_screen.dart';
import 'doctor_account_screen.dart';
import 'working_hours_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  final String? doctorName;
  final bool useFirestore;

  const DoctorDashboardScreen({
    super.key,
    this.doctorName,
    this.useFirestore = false,
  });

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int _selectedIndex = 0;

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
    if (widget.useFirestore && _selectedIndex == 1) {
      return DoctorAccountScreen(
        showBack: false,
        bottomNavigationBar: _navigationBar(),
      );
    }

    if (widget.useFirestore) {
      return StreamBuilder<List<Appointment>>(
        stream: ClinicDataService.instance.watchDoctorAppointments(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildPage(
              context,
              const [],
              error: 'Nije moguće učitati raspored.',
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

    return _buildDemoPage(context);
  }

  Widget _buildDemoPage(BuildContext context) {
    final schedule = MockData.schedule;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _header('Četvrtak, 12. novembar', context),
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
                      child: _scheduleRow(item.time, item.patient, item.reason),
                    ),
                  ),
                ),
                _workingHoursButton(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(
    BuildContext context,
    List<Appointment> appointments, {
    String? error,
  }) {
    final visible = appointments.where((item) => item.upcoming).toList();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _header('Raspored pregleda', context),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: '${visible.length}',
                        label: 'predstojećih pregleda',
                      ),
                    ),
                  ],
                ),
                const SectionTitle('Predstojeći pregledi'),
                if (error != null)
                  Text(error, style: AppText.muted)
                else if (visible.isEmpty)
                  const Text(
                    'Nemate predstojećih pregleda.',
                    style: AppText.muted,
                  ),
                ...visible.map(
                  (appointment) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      onTap: () {
                        final patientUid = appointment.patientUid;
                        if (patientUid == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Terminu nedostaje pacijent.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PrescriptionScreen(
                              patientName:
                                  appointment.patientName ?? 'Pacijent',
                              patientUid: patientUid,
                              doctorName:
                                  widget.doctorName ?? MockData.doctorName,
                              useFirestore: true,
                            ),
                          ),
                        );
                      },
                      child: _scheduleRow(
                        appointment.time,
                        appointment.patientName ?? 'Pacijent',
                        appointment.title,
                      ),
                    ),
                  ),
                ),
                _workingHoursButton(context),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.useFirestore ? _navigationBar() : null,
    );
  }

  PageHeader _header(String subtitle, BuildContext context) {
    return PageHeader(
      title: 'Dobro jutro,\n${widget.doctorName ?? MockData.doctorName}',
      subtitle: subtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeaderIconButton(
            icon: Icons.logout_rounded,
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }

  Widget _navigationBar() {
    return DoctorNavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) {
        setState(() => _selectedIndex = index);
      },
    );
  }

  Widget _scheduleRow(String time, String patient, String reason) {
    return Row(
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
            time,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 14),
        AvatarCircle(name: patient, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(patient, style: AppText.title),
              Text(reason, style: AppText.muted),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
      ],
    );
  }

  Widget _workingHoursButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                WorkingHoursScreen(useFirestore: widget.useFirestore),
          ),
        );
      },
      icon: const Icon(Icons.schedule_rounded),
      label: const Text('Radno vreme i dostupnost'),
    );
  }
}

class DoctorNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const DoctorNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month_rounded),
          label: 'Raspored',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Moj profil',
        ),
      ],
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
