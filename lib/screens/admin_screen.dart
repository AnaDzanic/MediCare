import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/clinic_data_service.dart';
import '../models/appointment.dart';
import '../models/app_user.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/segmented_tabs.dart';
import 'add_user_screen.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  final Stream<List<AppUser>>? usersStream;
  final Stream<List<Appointment>>? appointmentsStream;

  const AdminScreen({super.key, this.usersStream, this.appointmentsStream});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;
  bool _isMigrating = false;
  bool _isBackfillingSlots = false;
  bool _isRecordingPayment = false;
  late final Stream<List<AppUser>> _usersStream;
  late final Stream<List<Appointment>> _appointmentsStream =
      widget.appointmentsStream ??
      ClinicDataService.instance.watchAllAppointments();

  @override
  void initState() {
    super.initState();
    _usersStream = widget.usersStream ?? AuthService.instance.watchUsers();
  }

  Future<void> _recordPayment(Appointment appointment) async {
    final method = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Evidentirati uplatu?'),
        content: const Text(
          'Označi uplatu kao obavljenu u ordinaciji. Ova aplikacija ne naplaćuje online.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('cash'),
            child: const Text('Gotovina'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('card'),
            child: const Text('Kartica u ordinaciji'),
          ),
        ],
      ),
    );
    if (method == null || !mounted) return;

    setState(() => _isRecordingPayment = true);
    try {
      await ClinicDataService.instance.recordAppointmentPayment(
        appointment: appointment,
        method: method,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Uplata je evidentirana.')));
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Uplata nije mogla biti evidentirana.',
          ),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isRecordingPayment = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Odjava nije uspjela.')),
      );
    }
  }

  Future<void> _migrateDemoData(List<AppUser> users) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Prebaciti demo podatke?'),
        content: const Text(
          'Postojeći probni nalazi, terapije, termini i profili ljekara '
          'biće upisani u Firestore. Ova akcija može da se pokrene samo jednom.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Prebaci podatke'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMigrating = true);
    try {
      final count = await ClinicDataService.instance.migrateDemoData(users);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Prebačeno je $count demo zapisa u Firestore.')),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Demo podaci nisu mogli biti prebačeni.',
          ),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isMigrating = false);
    }
  }

  Future<void> _backfillAppointmentSlots() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ažurirati zauzete termine?'),
        content: const Text(
          'Označi postojeće buduće termine kao zauzete kako ih drugi pacijenti '
          'ne bi mogli ponovo rezervisati. Može se bezbedno pokrenuti više puta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ažuriraj termine'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBackfillingSlots = true);
    try {
      final count = await ClinicDataService.instance
          .backfillBookedAppointmentSlots();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Označeno je $count zauzetih termina.')),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Zauzeti termini nisu mogli biti ažurirani.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBackfillingSlots = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<AppUser>>(
        stream: _usersStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                PageHeader(
                  title: 'Administracija',
                  subtitle: 'Pregled korisnika iz Firebase baze',
                  trailing: HeaderIconButton(
                    icon: Icons.logout_rounded,
                    onTap: _logout,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Nije moguće učitati korisnike iz Firestore baze.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: AppText.muted,
                  ),
                ),
              ],
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!;
          final doctorCount = all
              .where((user) => user.role == UserRole.doctor)
              .length;
          if (_tab == 2) {
            return _buildPaymentsPage(all.length, doctorCount);
          }
          final shown = _tab == 0
              ? all
              : all.where((user) => user.role == UserRole.doctor).toList();

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              PageHeader(
                title: 'Administracija',
                subtitle:
                    '${all.length} korisnika · $doctorCount lekara\nNalozi iz Firebase baze',
                trailing: HeaderIconButton(
                  icon: Icons.logout_rounded,
                  onTap: _logout,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedTabs(
                      labels: const ['Svi korisnici', 'Lekari', 'Plaćanja'],
                      selected: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 20),
                    if (_tab == 1) ...[
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AddUserScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Dodaj lekara'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (shown.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Center(
                          child: Text(
                            'Nema korisnika u Firebase bazi.',
                            style: AppText.muted,
                          ),
                        ),
                      ),
                    ...shown.map(
                      (user) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppCard(
                          child: Row(
                            children: [
                              AvatarCircle(name: user.name, size: 46),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user.name, style: AppText.title),
                                    Text(
                                      '${user.role.label} · ${user.email}',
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
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _isMigrating
                          ? null
                          : () => _migrateDemoData(all),
                      child: _isMigrating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Prebacite početne demo podatke'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _isBackfillingSlots
                          ? null
                          : _backfillAppointmentSlots,
                      child: _isBackfillingSlots
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Ažurirajte postojeće zauzete termine'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPaymentsPage(int userCount, int doctorCount) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Evidencija plaćanja',
            subtitle: 'Pregled uplata obavljenih u ordinaciji',
            trailing: HeaderIconButton(
              icon: Icons.logout_rounded,
              onTap: _logout,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedTabs(
                  labels: const ['Svi korisnici', 'Lekari', 'Plaćanja'],
                  selected: _tab,
                  onChanged: (index) => setState(() => _tab = index),
                ),
                const SizedBox(height: 12),
                Text(
                  '$userCount korisnika · $doctorCount lekara',
                  style: AppText.muted,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Evidencija je informativna: novac se ne naplaćuje kroz aplikaciju, a cene se ne čuvaju.',
                  style: AppText.muted,
                ),
                const SizedBox(height: 16),
                StreamBuilder<List<Appointment>>(
                  stream: _appointmentsStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        'Termini i uplate nisu učitani: ${snapshot.error}',
                        style: AppText.muted,
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.data!.isEmpty) {
                      return const Text(
                        'Još nema termina za prikaz.',
                        style: AppText.muted,
                      );
                    }
                    return Column(
                      children: snapshot.data!.map(_buildPaymentCard).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(Appointment appointment) {
    final paid = appointment.paymentStatus == 'paid';
    final paidAt = appointment.paidAt?.toLocal();
    final method = appointment.paymentMethod == 'cash'
        ? 'Gotovina'
        : appointment.paymentMethod == 'card'
        ? 'Kartica u ordinaciji'
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(appointment.patientName ?? 'Pacijent', style: AppText.title),
            const SizedBox(height: 4),
            Text(
              '${appointment.doctorName} · ${appointment.dateLabel} · ${appointment.time}',
              style: AppText.muted,
            ),
            const SizedBox(height: 8),
            Text(
              paid
                  ? 'Plaćeno${method == null ? '' : ' · $method'}'
                  : 'Uplata nije evidentirana',
              style: AppText.body,
            ),
            if (paidAt != null)
              Text(
                'Evidentirano ${paidAt.day.toString().padLeft(2, '0')}.'
                '${paidAt.month.toString().padLeft(2, '0')}.'
                '${paidAt.year}. u '
                '${paidAt.hour.toString().padLeft(2, '0')}:'
                '${paidAt.minute.toString().padLeft(2, '0')}',
                style: AppText.muted,
              ),
            if (!paid)
              OutlinedButton(
                onPressed: _isRecordingPayment
                    ? null
                    : () => _recordPayment(appointment),
                child: const Text('Evidentiraj uplatu u ordinaciji'),
              ),
          ],
        ),
      ),
    );
  }
}
