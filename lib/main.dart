import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'consts/app_theme.dart';
import 'firebase_options.dart';
import 'screens/onboarding_screen.dart';
import 'widgets/app_backdrop.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
      builder: (context, child) =>
          AppBackdrop(child: child ?? const SizedBox.shrink()),
      home: const OnboardingScreen(),
    );
  }
}
