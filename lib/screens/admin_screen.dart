import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../models/app_user.dart';
import '../consts/app_colors.dart';
import '../consts/app_text.dart';
import '../widgets/app_card.dart';
import '../widgets/avatar_circle.dart';
import '../widgets/page_header.dart';
import '../widgets/segmented_tabs.dart';
import 'add_user_screen.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _remove(AppUser user) {
    setState(() => MockData.users.remove(user));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✓ Nalog ${user.name} je uklonjen.')),
    );
  }

  Future<void> _add() async {
    final result = await Navigator.of(
      context,
    ).push<AppUser>(MaterialPageRoute(builder: (_) => const AddUserScreen()));
    if (result != null && mounted) {
      setState(() => MockData.users.add(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = MockData.users;
    final doctorCount = all.where((u) => u.role == UserRole.doctor).length;
    final shown = _tab == 0
        ? all
        : all.where((u) => u.role == UserRole.doctor).toList();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Administracija',
            subtitle:
                '${all.length} korisnika · $doctorCount lekara\nAktivni nalozi u sistemu MediCare',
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
                      child: Text('Nema korisnika.', style: AppText.muted),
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
                          IconButton(
                            onPressed: () => _remove(user),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _add,
                  child: const Text('+ Dodajte korisnika'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
