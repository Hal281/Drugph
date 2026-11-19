import 'package:flutter/services.dart' show rootBundle;

import '../core/core.dart';

/// Loads `assets/data/verification_ledger.json` into [VerificationLedgerService].
class VerificationLedgerLoader {
  const VerificationLedgerLoader._();

  static const String assetPath = 'assets/data/verification_ledger.json';
  static const String neonatalAssetPath =
      'assets/data/neonatal_verification_ledger.json';
  static bool _hasAttemptedLoad = false;

  /// Loads and activates the Core and neonatal verification ledger JSON assets.
  ///
  /// Gracefully leaves ledgers untouched (failing closed as unverified) if an
  /// asset bundle is unavailable.
  static Future<void> ensureLoaded({bool forceReload = false}) async {
    if (_hasAttemptedLoad && !forceReload) return;
    _hasAttemptedLoad = true;
    try {
      final rawJson = await rootBundle.loadString(assetPath);
      VerificationLedgerService.loadFromJsonString(rawJson);
    } catch (_) {
      // Fail closed: empty ledger treats every drug/regimen as unverified.
    }
    try {
      final rawNeonatal = await rootBundle.loadString(neonatalAssetPath);
      NeonatalFormulary.loadLedgerFromJsonString(rawNeonatal);
    } catch (_) {
      // Fail closed: empty ledger treats every neonatal regimen as unverified.
    }
  }
}
