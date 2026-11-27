import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/services/subscription_service.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_strings.dart';
import 'presentation/state/interview_provider.dart';
import 'presentation/state/coach_provider.dart';
import 'presentation/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment configuration
  await dotenv.load(fileName: ".env");

  // Initialize Supabase
  // Using fallbacks to prevent crash if .env is missing/empty during initial setup
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'https://placeholder.supabase.co',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'placeholder-key',
  );

  // Initialize RevenueCat
  await SubscriptionService().init();
  
  runApp(const MockRoundApp());
}

/// Main application widget
class MockRoundApp extends StatelessWidget {
  const MockRoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Apply Google Fonts globally
    final textTheme = GoogleFonts.interTextTheme(
      Theme.of(context).textTheme,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => InterviewProvider()),
        ChangeNotifierProvider(create: (_) => CoachProvider()),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme.copyWith(
          textTheme: textTheme,
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
