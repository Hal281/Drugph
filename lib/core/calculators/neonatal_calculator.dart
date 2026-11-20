// WP-14: Pure, deterministic neonatal dose calculator.
//
// * Matches exactly one [NeonatalDoseBand] for a [NeonatalPatientInput].
// * Never blocks or hides a computed dose (AGENTS.md Rule 5) — it only refuses
//   to guess when a REQUIRED input is missing or out of the neonatal scope.
// * Reuses the 0.01 mL rounding and `< 0.05 mL` micro-volume rule from
//   [TransparentDosageCalculator] (MEMORY.md Bug 6 pattern).
// * Renal equations (Bedside Schwartz / Cockcroft-Gault) are intentionally NOT
//   used for neonates (< 28 days).

import '../models/neonatal_dose_band.dart';
import 'transparent_dosage_calculator.dart';

/// Why a neonatal dose could not be matched.
enum NeonatalNotApplicableReason {
  pnaOutOfNeonatalScope,
  invalidWeight,
  missingGestationalAge,
  invalidGestationalAge,
  missingBirthWeight,
  noMatchingBand,
  ambiguousBands;

  String get messageTh => switch (this) {
        NeonatalNotApplicableReason.pnaOutOfNeonatalScope =>
          'อายุหลังคลอด (PNA) อยู่นอกช่วงทารกแรกเกิด 0–28 วัน — ใช้ขนาดยาเด็กตามปกติหรือปรึกษาเภสัชกร NICU',
        NeonatalNotApplicableReason.invalidWeight =>
          'น้ำหนักไม่อยู่ในช่วงที่รองรับ (0.4–6.0 kg)',
        NeonatalNotApplicableReason.missingGestationalAge =>
          'ยานี้แบ่งช่วงขนาดยาตามอายุครรภ์ (GA/PMA) — กรุณาระบุอายุครรภ์เมื่อแรกเกิด',
        NeonatalNotApplicableReason.invalidGestationalAge =>
          'อายุครรภ์ไม่อยู่ในช่วงที่รองรับ (22–44 สัปดาห์)',
        NeonatalNotApplicableReason.missingBirthWeight =>
          'ยานี้แบ่งช่วงขนาดยาตามน้ำหนักแรกเกิด — กรุณาระบุน้ำหนักแรกเกิด',
        NeonatalNotApplicableReason.noMatchingBand =>
          'ไม่พบช่วงขนาดยาที่ตรงกับผู้ป่วยในตาราง — ปรึกษาเภสัชกร NICU',
        NeonatalNotApplicableReason.ambiguousBands =>
          'ตารางขนาดยามีช่วงซ้อนทับกัน — ข้อมูลผิดพลาด ปรึกษาเภสัชกร NICU',
      };
}

/// Volume to draw up for a given stock concentration.
class NeonatalVolumeResult {
  final double concentrationMgPerMl;
  final double exactVolumeMl;

  /// Rounded to 0.01 mL (round half away from zero).
  final double practicalVolumeMl;
  final String dispensingDevice;

  /// `true` when the exact volume is below 0.05 mL (requires dilution).
  final bool requiresDilution;

  const NeonatalVolumeResult({
    required this.concentrationMgPerMl,
    required this.exactVolumeMl,
    required this.practicalVolumeMl,
    required this.dispensingDevice,
    required this.requiresDilution,
  });
}

sealed class NeonatalDoseOutcome {
  const NeonatalDoseOutcome();
}

final class NeonatalDoseMatched extends NeonatalDoseOutcome {
  final NeonatalRegimen regimen;
  final NeonatalDoseBand band;
  final NeonatalPatientInput input;

  /// Dosing weight actually used (current weight).
  final double dosingWeightKg;

  /// Exact dose (unrounded) for the lower bound of the dose range.
  final double exactDoseMin;

  /// Exact dose (unrounded) for the upper bound; `null` for a fixed dose.
  final double? exactDoseMax;

  /// Dose rounded to 0.01 (round half away from zero) for display.
  final double doseMin;
  final double? doseMax;

  /// Volume for [doseMin] (and [doseMax]) when a concentration is supplied.
  final NeonatalVolumeResult? volumeMin;
  final NeonatalVolumeResult? volumeMax;

  const NeonatalDoseMatched({
    required this.regimen,
    required this.band,
    required this.input,
    required this.dosingWeightKg,
    required this.exactDoseMin,
    required this.exactDoseMax,
    required this.doseMin,
    required this.doseMax,
    required this.volumeMin,
    required this.volumeMax,
  });

  bool get requiresDilution =>
      (volumeMin?.requiresDilution ?? false) ||
      (volumeMax?.requiresDilution ?? false);
}

final class NeonatalDoseNotApplicable extends NeonatalDoseOutcome {
  final NeonatalNotApplicableReason reason;
  const NeonatalDoseNotApplicable(this.reason);
}

class NeonatalCalculator {
  const NeonatalCalculator._();

  /// Threshold under which a draw-up volume is considered unmeasurable.
  static const double microVolumeThresholdMl = 0.05;

  /// Returns every band of [regimen] that matches [input] (pure).
  static List<NeonatalDoseBand> matchingBands(
    NeonatalRegimen regimen,
    NeonatalPatientInput input,
  ) {
    return regimen.bands
        .where((b) => b.matches(input, regimen.weightBasis))
        .toList(growable: false);
  }

  /// Matches exactly one band (dose computed, no volume) or explains why not (pure).
  static NeonatalDoseOutcome matchBand(
    NeonatalRegimen regimen,
    NeonatalPatientInput input,
  ) =>
      calculate(regimen: regimen, input: input);

  /// Full calculation: band match + dose + optional draw-up volume (pure).
  static NeonatalDoseOutcome calculate({
    required NeonatalRegimen regimen,
    required NeonatalPatientInput input,
    double? concentrationMgPerMl,
  }) {
    final validation = validateInput(regimen, input);
    if (validation != null) return NeonatalDoseNotApplicable(validation);

    final matches = matchingBands(regimen, input);
    if (matches.isEmpty) {
      return const NeonatalDoseNotApplicable(
        NeonatalNotApplicableReason.noMatchingBand,
      );
    }
    if (matches.length > 1) {
      return const NeonatalDoseNotApplicable(
        NeonatalNotApplicableReason.ambiguousBands,
      );
    }

    final band = matches.single;
    final weight = input.currentWeightKg;
    final exactMin = band.dosePerKg * weight;
    final maxPerKg = band.dosePerKgMax;
    final exactMax =
        (maxPerKg != null && maxPerKg != band.dosePerKg) ? maxPerKg * weight : null;

    final conc = (concentrationMgPerMl != null &&
            concentrationMgPerMl.isFinite &&
            concentrationMgPerMl > 0)
        ? concentrationMgPerMl
        : null;

    return NeonatalDoseMatched(
      regimen: regimen,
      band: band,
      input: input,
      dosingWeightKg: weight,
      exactDoseMin: exactMin,
      exactDoseMax: exactMax,
      doseMin: TransparentDosageCalculator.roundHalfAwayFromZero(exactMin, 2),
      doseMax: exactMax == null
          ? null
          : TransparentDosageCalculator.roundHalfAwayFromZero(exactMax, 2),
      volumeMin: conc == null ? null : volumeFor(exactMin, conc),
      volumeMax:
          (conc == null || exactMax == null) ? null : volumeFor(exactMax, conc),
    );
  }

  /// Draw-up volume with 0.01 mL precision and `< 0.05 mL` dilution flag (pure).
  static NeonatalVolumeResult volumeFor(double doseMg, double concentrationMgPerMl) {
    final exact = doseMg / concentrationMgPerMl;
    final practical = TransparentDosageCalculator.roundHalfAwayFromZero(exact, 2);
    return NeonatalVolumeResult(
      concentrationMgPerMl: concentrationMgPerMl,
      exactVolumeMl: exact,
      practicalVolumeMl: practical,
      dispensingDevice: TransparentDosageCalculator.recommendDispensingDevice(practical),
      requiresDilution: exact < microVolumeThresholdMl,
    );
  }

  /// Input validation for a regimen; `null` when the input is usable (pure).
  static NeonatalNotApplicableReason? validateInput(
    NeonatalRegimen regimen,
    NeonatalPatientInput input,
  ) {
    final pna = input.postnatalAgeDays;
    if (pna < NeonatalScope.minPnaDays || pna > NeonatalScope.maxPnaDays) {
      return NeonatalNotApplicableReason.pnaOutOfNeonatalScope;
    }
    if (!_isValidWeight(input.currentWeightKg)) {
      return NeonatalNotApplicableReason.invalidWeight;
    }
    if (regimen.ageMode.requiresGestationalAge) {
      final ga = input.gestationalAgeWeeks;
      if (ga == null) return NeonatalNotApplicableReason.missingGestationalAge;
      if (ga < NeonatalScope.minGaWeeks || ga > NeonatalScope.maxGaWeeks) {
        return NeonatalNotApplicableReason.invalidGestationalAge;
      }
    }
    if (regimen.ageMode == NeonatalAgeMode.weightAndPna &&
        regimen.weightBasis == NeonatalWeightBasis.birthWeight) {
      final bw = input.birthWeightKg;
      if (bw == null) return NeonatalNotApplicableReason.missingBirthWeight;
      if (!_isValidWeight(bw)) return NeonatalNotApplicableReason.invalidWeight;
    }
    return null;
  }

  static bool _isValidWeight(double w) =>
      w.isFinite && w >= NeonatalScope.minWeightKg && w <= NeonatalScope.maxWeightKg;
}

/// Structural + exhaustive-sweep validator for neonatal band tables (pure).
class NeonatalBandValidator {
  const NeonatalBandValidator._();

  /// Returns human-readable errors; empty list means the table has zero gaps,
  /// zero overlaps, valid doses, and only uses the axes its mode declares.
  static List<String> validateRegimen(NeonatalRegimen regimen) {
    final errors = <String>[];
    final tag = regimen.regimenId;

    if (regimen.bands.isEmpty) {
      errors.add('[$tag] has no bands.');
      return errors;
    }
    if (regimen.primaryCitation.trim().isEmpty) {
      errors.add('[$tag] missing primary citation.');
    }

    final seenIds = <String>{};
    for (final band in regimen.bands) {
      if (!seenIds.add(band.id)) errors.add('[$tag] duplicate band id ${band.id}.');
      if (!(band.dosePerKg > 0) || !band.dosePerKg.isFinite) {
        errors.add('[$tag:${band.id}] dosePerKg must be > 0.');
      }
      final max = band.dosePerKgMax;
      if (max != null && max < band.dosePerKg) {
        errors.add('[$tag:${band.id}] dosePerKgMax < dosePerKg.');
      }
      final interval = band.intervalHours;
      if (interval != null && interval <= 0) {
        errors.add('[$tag:${band.id}] intervalHours must be > 0.');
      }
      final usesGa = band.gaWeeks != null;
      final usesPma = band.pmaWeeks != null;
      final usesWt = band.weightKg != null;
      final allowed = switch (regimen.ageMode) {
        NeonatalAgeMode.pnaOnly => !usesGa && !usesPma && !usesWt,
        NeonatalAgeMode.gestationalAgeAndPna => !usesPma && !usesWt,
        NeonatalAgeMode.postmenstrualAgeAndPna => !usesGa && !usesWt,
        NeonatalAgeMode.weightAndPna => !usesGa && !usesPma,
      };
      if (!allowed) {
        errors.add('[$tag:${band.id}] uses an axis not declared by ${regimen.ageMode.name}.');
      }
    }

    // Exhaustive sweep: every reachable input must match EXACTLY one band.
    final gaValues = regimen.ageMode.requiresGestationalAge
        ? [for (var ga = NeonatalScope.minGaWeeks; ga <= NeonatalScope.maxGaWeeks; ga++) ga]
        : const <int?>[null];
    final weightValues = regimen.ageMode == NeonatalAgeMode.weightAndPna
        ? weightSweepValues()
        : const [1.0];

    var reported = 0;
    for (var pna = NeonatalScope.minPnaDays; pna <= NeonatalScope.maxPnaDays; pna++) {
      for (final ga in gaValues) {
        for (final w in weightValues) {
          final input = NeonatalPatientInput(
            postnatalAgeDays: pna,
            gestationalAgeWeeks: ga,
            currentWeightKg: w,
            birthWeightKg: w,
          );
          final count = NeonatalCalculator.matchingBands(regimen, input).length;
          if (count != 1 && reported < 20) {
            reported++;
            errors.add(
              '[$tag] ${count == 0 ? 'GAP' : 'OVERLAP ($count bands)'} at PNA $pna d'
              '${ga != null ? ', GA $ga wk, PMA ${input.postmenstrualAgeWeeks} wk' : ''}'
              '${regimen.ageMode == NeonatalAgeMode.weightAndPna ? ', weight $w kg' : ''}.',
            );
          }
        }
      }
    }
    return errors;
  }

  /// Validates a collection of neonatal regimens across the full PNA/GA/weight grid.
  static List<String> validateAll(Iterable<NeonatalRegimen> regimens) => [
        for (final r in regimens) ...validateRegimen(r),
      ];

  /// Weight sweep 0.40–6.00 kg in exact 0.01 kg steps (integer hundredths →
  /// correctly rounded doubles identical to decimal literals like `1.2`).
  static List<double> weightSweepValues() {
    final minH = (NeonatalScope.minWeightKg * 100).round();
    final maxH = (NeonatalScope.maxWeightKg * 100).round();
    return [for (var h = minH; h <= maxH; h++) h / 100];
  }
}
