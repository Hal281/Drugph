import '../models/drug.dart';
import '../models/hospital_profile.dart';
import '../models/unit.dart';
import 'high_alert_registry.dart';

/// Active hospital configuration & formulary override resolver (WP-15).
class HospitalProfileService {
  const HospitalProfileService._();

  static HospitalProfile _activeProfile = HospitalProfile.standardDefault;

  static HospitalProfile get activeProfile => _activeProfile;

  static void setActiveProfile(HospitalProfile profile) {
    _activeProfile = profile;
  }

  static void loadFromJsonString(String rawJson) {
    _activeProfile = HospitalProfile.parseJsonString(rawJson);
  }

  static void resetToDefault() {
    _activeProfile = HospitalProfile.standardDefault;
  }

  static HighAlertOverride? get activeHighAlertOverride =>
      _activeProfile.hasHighAlertOverrides
          ? _activeProfile.highAlertOverride
          : null;

  static bool isHighAlert(String drugId, {DoseRoute? route}) =>
      HighAlertRegistry.isHighAlert(
        drugId,
        route: route,
        hospitalOverride: activeHighAlertOverride,
      );

  /// Route-aware High-Alert resolution respecting hospital overrides first and
  /// preserving baseline [HighAlertRegistry] / [Drug.isHighAlert] behavior
  /// when no hospital override applies to [drug].
  static bool isHighAlertRegimen(Drug drug, DoseRoute route) {
    final override = activeHighAlertOverride;
    final id = drug.id.trim().toLowerCase();
    if (override != null &&
        (override.removedDrugIds.contains(id) ||
            override.addedDrugIds.contains(id) ||
            override.routeOverrides.containsKey(id))) {
      return HighAlertRegistry.isHighAlert(
        drug.id,
        route: route,
        hospitalOverride: override,
      );
    }
    return HighAlertRegistry.entryFor(drug.id) != null
        ? HighAlertRegistry.isHighAlert(drug.id, route: route)
        : drug.isHighAlert;
  }

  static bool isDrugHighAlertInCatalog(Drug drug) =>
      HighAlertRegistry.isDrugHighAlertInCatalog(
        drug,
        hospitalOverride: activeHighAlertOverride,
      );

  /// Resolves available oral liquid concentrations for [drug]/[regimen].
  /// Returns stocked concentrations when configured by the active hospital.
  static List<OralLiquidConcentration>? resolveLiquidConcentrations(
    Drug drug,
    DosingRegimen regimen,
  ) {
    if (!regimen.hasLiquidConcentrations) return null;
    final stocked = _activeProfile.oralLiquidsForDrug(drug.id);
    if (stocked != null && stocked.isNotEmpty) {
      return stocked;
    }
    return regimen.liquidConcentrations;
  }

  static OralLiquidConcentration? defaultLiquidConcentrationFor(
    Drug drug,
    DosingRegimen regimen,
  ) {
    final list = resolveLiquidConcentrations(drug, regimen);
    if (list == null || list.isEmpty) return null;
    for (final c in list) {
      if (c.isDefault) return c;
    }
    return list.first;
  }

  /// Resolves IV reconstituted concentration (`mg/mL`) respecting hospital
  /// pharmacy overrides when defined.
  static double? resolveIvReconstitutionMgPerMl(
    Drug drug,
    DosingRegimen regimen,
  ) {
    if (regimen.effectiveReconstitutionMgPerMl == null) return null;
    return _activeProfile.ivConcentrationForDrug(drug.id) ??
        regimen.effectiveReconstitutionMgPerMl;
  }
}
