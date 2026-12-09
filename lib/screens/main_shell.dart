import 'package:flutter/material.dart';

import 'appoinntments_screen.dart';
import 'doctors_screen.dart';
import 'home_screen.dart';
import 'record_screen.dart';
import 'therapies_screen.dart';

class MainShell extends StatefulWidget {
  final bool useFirestore;

  const MainShell({super.key, this.useFirestore = false});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _goTo(int index) {
    if (index < 0 || index >= 5) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onGoTo: _goTo, useFirestore: widget.useFirestore),
          DoctorsScreen(useFirestore: widget.useFirestore),
          AppointmentsScreen(useFirestore: widget.useFirestore),
          RecordScreen(useFirestore: widget.useFirestore),
          TherapiesScreen(useFirestore: widget.useFirestore),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Početna',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded),
            label: 'Lekari',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event_rounded),
            label: 'Termini',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Karton',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Terapije',
          ),
        ],
      ),
    );
  }
}
