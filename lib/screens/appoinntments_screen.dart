import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/appointment.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/status_chip.dart';

class AppointmentsScreen extends StatefulWidget {
  final bool useFirestore;

  const AppointmentsScreen({super.key, this.useFirestore = false});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _tab = 0;

  Future<bool> _rateDoctor(Appointment appointment, int stars) async {
    final doctorUid = appointment.doctorUid;
    final appointmentId = appointment.id;
    if (doctorUid == null || appointmentId == null) return false;

    try {
      await ClinicDataService.instance.rateDoctor(
        doctorUid: doctorUid,
        appointmentId: appointmentId,
        stars: stars,
      );
      if (!mounted) return false;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Ocena je sačuvana.')));
      return true;
    } on FirebaseException catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Ocena nije sačuvana.')),
      );
      return false;
    } on StateError catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return false;
    }
  }

  Future<void> _cancel(Appointment appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Da li želite da otkažete pregled?'),
        content: const Text(
          'Ovaj termin će postati dostupan drugim pacijentima.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Zadržite termin'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Da, otkažite pregled',
              style: TextStyle(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (widget.useFirestore) {
          await ClinicDataService.instance.cancelAppointment(appointment);
        } else {
          setState(() => MockData.appointments.remove(appointment));
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Termin je otkazan.')));
      } on FirebaseException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Otkazivanje nije uspjelo.')),
        );
      } on StateError catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useFirestore) {
      return StreamBuilder<List<Appointment>>(
        stream: ClinicDataService.instance.watchPatientAppointments(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildContent(
              const [],
              showUpcoming: _tab == 0,
              error: 'Nije moguće učitati termine.',
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return _buildContent(snapshot.data!, showUpcoming: _tab == 0);
        },
      );
    }

    final showUpcoming = _tab == 0;
    return _buildContent(MockData.appointments, showUpcoming: showUpcoming);
  }

  Widget _buildContent(
    List<Appointment> appointments, {
    required bool showUpcoming,
    String? error,
  }) {
    final now = DateTime.now();
    final items = appointments.where((appointment) {
      if (appointment.status == 'Otkazano') return !showUpcoming;
      final isUpcoming =
          appointment.scheduledAt?.isAfter(now) ?? appointment.upcoming;
      return isUpcoming == showUpcoming;
    }).toList();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: 'Moji termini',
            subtitle: 'Svi vaši pregledi na jednom mestu.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedTabs(
                  labels: const ['Predstojeći', 'Prethodni'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 20),
                if (error != null)
                  Center(child: Text(error, style: AppText.muted))
                else if (items.isEmpty)
                  _buildEmpty(showUpcoming),
                ...items.map(_buildCard),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(bool upcoming) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.event_busy_rounded,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              upcoming
                  ? 'Nemate zakazanih pregleda.'
                  : 'Još nema prethodnih pregleda.',
              style: AppText.title,
            ),
            const SizedBox(height: 4),
            const Text(
              'Kada budete spremni, tu smo za vas.',
              style: AppText.muted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(Appointment a) {
    final isUpcoming =
        a.status != 'Otkazano' &&
        (a.scheduledAt?.isAfter(DateTime.now()) ?? a.upcoming);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarCircle(name: a.doctorName, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.doctorName, style: AppText.title),
                      Text(a.title, style: AppText.muted),
                    ],
                  ),
                ),
                StatusChip(
                  text: a.status,
                  color: isUpcoming ? AppColors.primary : AppColors.textMuted,
                  softColor: isUpcoming
                      ? AppColors.primarySoft
                      : AppColors.border,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.event_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text('${a.dateLabel} · ${a.time}', style: AppText.body),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              a.paymentStatus == 'paid' ? 'Plaćanje u ordinaciji evidentirano' : 'Plaćanje se obavlja u ordinaciji · uplata još nije evidentirana',
              style: AppText.muted,
            ),
            if (a.paymentStatus == 'paid' && a.paymentMethod != null)
              Text(
                a.paymentMethod == 'cash'
                    ? 'Način plaćanja: gotovina'
                    : 'Način plaćanja: kartica u ordinaciji',
                style: AppText.muted,
              ),
            const SizedBox(height: 14),
            if (isUpcoming)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                  minimumSize: const Size(double.infinity, 46),
                ),
                onPressed: () => _cancel(a),
                child: const Text('Otkažite pregled'),
              )
            else
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nalaz je dostupan u vašem kartonu.'),
                    ),
                  );
                },
                child: const Text('Pogledajte nalaz →'),
              ),
            if (widget.useFirestore &&
                a.status != 'Otkazano' &&
                a.scheduledAt != null &&
                a.scheduledAt!.isBefore(DateTime.now()) &&
                a.doctorUid != null &&
                a.id != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: StreamBuilder<int?>(
                  stream: ClinicDataService.instance.watchPatientDoctorRating(
                    a.doctorUid!,
                  ),
                  builder: (context, snapshot) => _DoctorRatingControl(
                    rating: snapshot.data,
                    onRate: (stars) => _rateDoctor(a, stars),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DoctorRatingControl extends StatefulWidget {
  final int? rating;
  final Future<bool> Function(int stars) onRate;

  const _DoctorRatingControl({required this.rating, required this.onRate});

  @override
  State<_DoctorRatingControl> createState() => _DoctorRatingControlState();
}

class _DoctorRatingControlState extends State<_DoctorRatingControl> {
  int? _selectedRating;
  bool _isSaving = false;

  Future<void> _rate(int stars) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final saved = await widget.onRate(stars);
    if (!mounted) return;
    setState(() {
      _selectedRating = saved ? stars : widget.rating;
      _isSaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentRating = _selectedRating ?? widget.rating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          currentRating == null
              ? 'Ocenite pregled'
              : 'Vaša ocena · $currentRating/5',
          style: AppText.label,
        ),
        Row(
          children: List.generate(5, (index) {
            final stars = index + 1;
            return IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 40),
              onPressed: _isSaving ? null : () => _rate(stars),
              icon: Icon(
                stars <= (currentRating ?? 0)
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: const Color(0xFFF5A623),
              ),
            );
          }),
        ),
      ],
    );
  }
}
