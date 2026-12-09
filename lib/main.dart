import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/constants.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_guru_screen.dart';
import 'screens/dashboard_admin_screen.dart';
import 'screens/dashboard_ortu_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  final role = prefs.getString('role');

  // Load persisted settings into sync fields at startup
  await AppConstants.loadSettings();

  runApp(EraportApp(initialToken: token, initialRole: role));
}

class EraportApp extends StatelessWidget {
  final String? initialToken;
  final String? initialRole;

  const EraportApp({super.key, this.initialToken, this.initialRole});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        fontFamily: AppTextStyles.fontFamily,
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primary.withOpacity(0.12),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600);
            }
            return const TextStyle(color: AppColors.textSecondary, fontSize: 11);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: AppColors.primary);
            }
            return const IconThemeData(color: AppColors.textSecondary);
          }),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
        ),
      ),
      home: _resolveHome(),
    );
  }

  Widget _resolveHome() {
    if (initialToken == null || initialToken!.isEmpty) {
      return const LoginScreen();
    }
    switch (initialRole) {
      case AppConstants.roleAdmin:
        return const DashboardAdminScreen();
      case AppConstants.roleOrtu:
        return const DashboardOrtuScreen(); // loads user internally
      default:
        return const DashboardGuruScreen(); // loads user internally
    }
  }
}
