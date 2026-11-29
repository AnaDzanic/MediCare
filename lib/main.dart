import 'package:flutter/material.dart';
import 'package:medicare/screens/doctor_dashboard_screen.dart';

import 'consts/app_theme.dart';

void main() {
  runApp(const MediCareApp());
}

class MediCareApp extends StatelessWidget {
  const MediCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const DoctorDashboardScreen(),
    );
  }
}
