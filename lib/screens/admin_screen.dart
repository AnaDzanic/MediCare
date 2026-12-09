import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/clinic_data_service.dart';
import '../models/app_user.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/segmented_tabs.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  final Stream<List<AppUser>>? usersStream;

  const AdminScreen({super.key, this.usersStream});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;
  bool _isMigrating = false;
  late final Stream<List<AppUser>> _usersStream;

  @override
  void initState() {
    super.initState();
    _usersStream = widget.usersStream ?? AuthService.instance.watchUsers();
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
                      labels: const ['Svi korisnici', 'Lekari'],
                      selected: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 20),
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
                    const Text(
                      'Dodavanje i dodjela uloga ljekarima i administratorima rade se kroz Firebase Console.',
                      style: AppText.muted,
                    ),
                    const SizedBox(height: 12),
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
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
