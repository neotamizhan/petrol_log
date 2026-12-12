import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'providers/records_provider.dart';
import 'services/storage_service.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The font ships in assets/fonts; the app never goes to the network for it.
  GoogleFonts.config.allowRuntimeFetching = false;

  final storageService = StorageService();
  await storageService.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => RecordsProvider(storageService)..init(),
      child: const VehicleLogbookApp(),
    ),
  );
}

class VehicleLogbookApp extends StatelessWidget {
  const VehicleLogbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RecordsProvider>(
      builder: (context, provider, child) {
        return MaterialApp(
          title: 'Vehicle Logbook',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: provider.themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
