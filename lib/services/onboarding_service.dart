import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan apakah onboarding sudah pernah dilihat.
/// Onboarding hanya muncul saat PERTAMA KALI aplikasi dibuka
/// (sesuai catatan desain: "Muncul saat pertama kali membuka aplikasi").
class OnboardingService {
  OnboardingService._();

  static const String _key = 'onboarding_seen';

  static Future<bool> isSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {
      // Abaikan: paling buruk onboarding muncul lagi di pembukaan berikutnya.
    }
  }
}
