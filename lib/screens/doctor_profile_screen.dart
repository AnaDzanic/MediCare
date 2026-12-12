import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/choice_box.dart';
import '../widgets/page_header.dart';
import '../widgets/section_title.dart';
import 'booking_success_screen.dart';

class DoctorProfileScreen extends StatefulWidget {
  final Doctor doctor;
  final bool useFirestore;

  const DoctorProfileScreen({
    super.key,
    required this.doctor,
    this.useFirestore = false,
  });

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  static const List<String> _dayNames = [
    'Ponedeljak',
    'Utorak',
    'Sreda',
    'Četvrtak',
    'Petak',
    'Subota',
    'Nedelja',
  ];
  static const List<String> _months = [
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

  final List<DateTime> _days = List.generate(
    7,
    (i) => DateTime.now().add(Duration(days: i)),
  );

  // ignore: unused_element
  String _fullDate(DateTime d) => '${d.day}. ${_months[d.month - 1]}';

  int _dayIndex = 0;
  String? _slot;
  bool _isBooking = false;

  List<String> _availableSlots(Set<String> bookedSlotIds) {
    final doctor = widget.doctor;
    Iterable<String> slots = doctor.slots;
    if (doctor.availability.isNotEmpty) {
      final dayName = _dayNames[_days[_dayIndex].weekday - 1];
      final dayAvailability = doctor.availability.where(
        (day) => day['day'] == dayName && day['enabled'] == true,
      );
      if (dayAvailability.isEmpty) return const [];
      final availability = dayAvailability.first;
      final start = _minutes(availability['start'] as String?);
      final end = _minutes(availability['end'] as String?);
      if (start == null || end == null) return const [];
      slots = slots.where((slot) {
        final time = _minutes(slot);
        return time != null && time >= start && time < end;
      });
    }

    final isToday = DateUtils.isSameDay(_days[_dayIndex], DateTime.now());
    final currentMinutes = TimeOfDay.now().hour * 60 + TimeOfDay.now().minute;
    return slots.where((slot) {
      final time = _minutes(slot);
      if (time == null || (isToday && time <= currentMinutes)) return false;
      final parts = slot.split(':');
      final scheduledAt = DateTime(
        _days[_dayIndex].year,
        _days[_dayIndex].month,
        _days[_dayIndex].day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      return !bookedSlotIds.contains(ClinicDataService.slotIdFor(scheduledAt));
    }).toList();
  }

  Set<String> _mockBookedSlotIds() {
    return MockData.appointments
        .where(
          (appointment) =>
              appointment.upcoming &&
              appointment.status != 'Otkazano' &&
              ((widget.doctor.uid != null &&
                      appointment.doctorUid == widget.doctor.uid) ||
                  appointment.doctorName == widget.doctor.name),
        )
        .map((appointment) => appointment.scheduledAt)
        .whereType<DateTime>()
        .map(ClinicDataService.slotIdFor)
        .toSet();
  }

  int? _minutes(String? time) {
    if (time == null) return null;
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  Future<void> _confirm() async {
    final selectedDay = _days[_dayIndex];
    final timeParts = _slot!.split(':');
    final scheduledAt = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day,
      int.parse(timeParts[0]),
      int.parse(timeParts[1]),
    );
    final appointment = Appointment(
      scheduledAt: scheduledAt,
      doctorName: widget.doctor.name,
      title: '${widget.doctor.specialty} – pregled',
      dateLabel: _fullDate(selectedDay),
      time: _slot!,
      upcoming: true,
      status: 'Potvrđeno',
    );

    if (_isBooking) return;
    setState(() => _isBooking = true);
    try {
      if (widget.useFirestore) {
        await ClinicDataService.instance.bookAppointment(
          doctor: widget.doctor,
          appointment: appointment,
          patientName: MockData.patientName,
        );
      } else {
        MockData.appointments.add(appointment);
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(appointment: appointment),
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Firebase je odbio zakazivanje. Proveri da li su objavljena najnovija Firestore pravila i da li profil pacijenta ima ulogu patient, a izabrani lekar doctor. Detalji: ${error.message ?? error.code}'
          : error.message ?? 'Termin nije sačuvan.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorUid = widget.doctor.uid;
    if (widget.useFirestore && doctorUid != null) {
      return StreamBuilder<Set<String>>(
        stream: ClinicDataService.instance.watchDoctorBookedSlots(doctorUid),
        builder: (context, snapshot) => _buildProfile(
          context,
          snapshot.data ?? const {},
          slotsLoading: !snapshot.hasData && !snapshot.hasError,
          slotsError: snapshot.hasError
              ? 'Zauzeti termini nisu mogli biti učitani. Pokušajte ponovo.'
              : null,
        ),
      );
    }

    return _buildProfile(context, _mockBookedSlotIds());
  }

  Widget _buildProfile(
    BuildContext context,
    Set<String> bookedSlotIds, {
    bool slotsLoading = false,
    String? slotsError,
  }) {
    final doctor = widget.doctor;
    final availableSlots = _availableSlots(bookedSlotIds);

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: doctor.name,
            subtitle: '${doctor.specialty} · ${doctor.clinic}',
            showBack: true,
            bottom: Row(
              children: [
                AvatarCircle(
                  name: doctor.name,
                  size: 56,
                  imageAsset: doctor.imageAsset,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '${doctor.reviews == 0 ? 'Još nema ocena' : '★ ${doctor.ratingText} · ${doctor.reviews} ocena'}\n'
                    '${doctor.years} god. iskustva · ${doctor.city}',
                    style: AppText.onGradientBody,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('O lekaru'),
                Text(doctor.about, style: AppText.body),
                const SizedBox(height: 16),
                AppCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Radno vreme', style: AppText.label),
                            const SizedBox(height: 2),
                            Text(doctor.workHours, style: AppText.muted),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Izaberite termin'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_days.length, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceBox(
                          label:
                              '${_dayNames[_days[i].weekday - 1]}\n${_days[i].day}. ${_months[_days[i].month - 1].substring(0, 3)}',
                          selected: _dayIndex == i,
                          onTap: () => setState(() {
                            _dayIndex = i;
                            _slot = null;
                          }),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Slobodni termini', style: AppText.label),
                const SizedBox(height: 10),
                if (slotsLoading)
                  const Center(child: CircularProgressIndicator())
                else if (slotsError != null)
                  Text(slotsError, style: AppText.muted)
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableSlots.map((slot) {
                      return ChoiceBox(
                        label: slot,
                        selected: _slot == slot,
                        onTap: () => setState(() => _slot = slot),
                      );
                    }).toList(),
                  ),
                if (!slotsLoading &&
                    slotsError == null &&
                    availableSlots.isEmpty)
                  const Text(
                    'Nema slobodnih termina u radno vreme za ovaj dan.',
                    style: AppText.muted,
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: ElevatedButton(
            onPressed:
                _slot == null ||
                    _isBooking ||
                    slotsLoading ||
                    slotsError != null ||
                    !availableSlots.contains(_slot)
                ? null
                : _confirm,
            child: Text(
              _isBooking
                  ? 'Čuvanje termina…'
                  : _slot == null
                  ? 'Izaberite vreme termina'
                  : 'Potvrdite termin · $_slot',
            ),
          ),
        ),
      ),
    );
  }
}
