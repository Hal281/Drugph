import 'package:flutter/services.dart' show rootBundle;

import '../core/core.dart';

/// Loads `assets/data/hospitals/default_hospital_profile.json` into
/// [HospitalProfileService] at startup (WP-15).
class HospitalProfileLoader {
  const HospitalProfileLoader._();

  static const String assetPath =
      'assets/data/hospitals/default_hospital_profile.json';
  static bool _hasAttemptedLoad = false;

  static Future<void> ensureLoaded({bool forceReload = false}) async {
    if (_hasAttemptedLoad && !forceReload) return;
    _hasAttemptedLoad = true;
    try {
      final rawJson = await rootBundle.loadString(assetPath);
      HospitalProfileService.loadFromJsonString(rawJson);
    } catch (_) {
      HospitalProfileService.resetToDefault();
    }
  }
}
