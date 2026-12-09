import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =================== COLORS ===================
class AppColors {
  static const primary = Color(0xFF3B4CE8);
  static const primaryLight = Color(0xFF6B7FFF);
  static const primaryDark = Color(0xFF2535C8);
  static const accent = Color(0xFFF5A623);
  static const success = Color(0xFF4CAF50);
  static const warning = Color(0xFFFF9800);
  static const error = Color(0xFFF44336);
  static const info = Color(0xFF2196F3);
  static const background = Color(0xFFF5F7FF);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);

  static const List<Color> avatarColors = [
    Color(0xFF3B4CE8),
    Color(0xFF9C27B0),
    Color(0xFF009688),
    Color(0xFFFF5722),
    Color(0xFF607D8B),
    Color(0xFFE91E63),
    Color(0xFF00BCD4),
    Color(0xFF8BC34A),
  ];
}

// =================== TEXT STYLES ===================
class AppTextStyles {
  static const String fontFamily = 'Roboto';

  static const TextStyle heading1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const TextStyle heading2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle heading3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.surface,
    letterSpacing: 0.5,
  );
}

// =================== APP CONSTANTS ===================
class AppConstants {
  static const String appName = 'E-Raport SDIT Ibnu Yunsi';
  static const String schoolName = 'SDIT Ibnu Yunsi';
  static const String schoolAddress = 'Jl H. A. H. Hasan Lk 4 Binjai barat';

  // Role constants
  static const String roleGuru = 'guru';
  static const String roleAdmin = 'admin';
  static const String roleOrtu = 'ortu';

  // Default values (synchronous — used directly in UI)
  static const String defaultTahunAjaran = '2025/2026';
  static const String defaultSemester = 'Ganjil';
  static const String defaultKepalaSekolah = 'Dr. H. Ahmad Zainuddin, M.Pd';
  static const String defaultNipKepsek = '197001011995011001';

  // ===== Synchronous static getters (safe to use in const/non-async contexts) =====
  // These are updated at runtime via saveSettings; use the async versions
  // (getTahunAjaran, getSemester) when you need the latest persisted value.
  static String tahunAjaran = defaultTahunAjaran;
  static String semester = defaultSemester;
  static String kepalaSekolah = defaultKepalaSekolah;
  static String nipKepsek = defaultNipKepsek;

  // SharedPreferences keys
  static const String keyTahunAjaran = 'tahun_ajaran';
  static const String keySemester = 'semester';
  static const String keySchoolName = 'school_name';
  static const String keySchoolAddress = 'school_address';
  static const String keyKepalaSekolah = 'kepala_sekolah';
  static const String keyNipKepsek = 'nip_kepsek';

  // ===== Async getters (from SharedPreferences) =====
  static Future<String> getTahunAjaran() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(keyTahunAjaran) ?? defaultTahunAjaran;
    tahunAjaran = v; // also update sync field
    return v;
  }

  static Future<String> getSemester() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(keySemester) ?? defaultSemester;
    semester = v;
    return v;
  }

  static Future<String> getKepalaSekolah() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(keyKepalaSekolah) ?? defaultKepalaSekolah;
    kepalaSekolah = v;
    return v;
  }

  static Future<String> getNipKepsek() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(keyNipKepsek) ?? defaultNipKepsek;
    nipKepsek = v;
    return v;
  }

  static Future<String> getDynamicSchoolAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keySchoolAddress) ?? schoolAddress;
  }

  /// Load all settings from SharedPreferences into sync fields (call at app start).
  static Future<void> loadSettings() async {
    await getTahunAjaran();
    await getSemester();
    await getKepalaSekolah();
    await getNipKepsek();
  }

  /// Persist settings from API response into SharedPreferences.
  static Future<void> saveSettings(Map<String, String> settings) async {
    final prefs = await SharedPreferences.getInstance();
    if (settings.containsKey('tahun_ajaran')) {
      await prefs.setString(keyTahunAjaran, settings['tahun_ajaran']!);
      tahunAjaran = settings['tahun_ajaran']!;
    }
    if (settings.containsKey('semester')) {
      await prefs.setString(keySemester, settings['semester']!);
      semester = settings['semester']!;
    }
    if (settings.containsKey('school_name')) {
      await prefs.setString(keySchoolName, settings['school_name']!);
    }
    if (settings.containsKey('school_address')) {
      await prefs.setString(keySchoolAddress, settings['school_address']!);
    }
    if (settings.containsKey('kepala_sekolah')) {
      await prefs.setString(keyKepalaSekolah, settings['kepala_sekolah']!);
      kepalaSekolah = settings['kepala_sekolah']!;
    }
    if (settings.containsKey('nip_kepsek')) {
      await prefs.setString(keyNipKepsek, settings['nip_kepsek']!);
      nipKepsek = settings['nip_kepsek']!;
    }
  }
}
