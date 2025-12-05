import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/landing_screen.dart';
import 'screens/home_screen.dart';
import 'services/reminder_service.dart';
import 'services/speech_service.dart';
import 'services/tts_service.dart';
import 'states/med_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MedReminderApp());
}

class MedReminderApp extends StatelessWidget {
  const MedReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Create navigator key for reminder service
    final navigatorKey = GlobalKey<NavigatorState>();
    final reminderService = ReminderService();
    reminderService.setNavigatorKey(navigatorKey);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final medState = MedState();
            medState.initialize();
            return medState;
          },
        ),
        Provider(create: (_) => TtsService()..init()),
        ChangeNotifierProvider(create: (_) => SpeechService()..initialize()),
        Provider.value(value: reminderService),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Medication Assistant (Prototype)',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          scaffoldBackgroundColor: Colors.white,
          textTheme: const TextTheme(
            bodyLarge: TextStyle(fontSize: 22.0),
            bodyMedium: TextStyle(fontSize: 20.0),
            titleLarge: TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 72),
              textStyle: const TextStyle(fontSize: 22.0, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        home: const LandingScreen(),
      ),
    );
  }
}


