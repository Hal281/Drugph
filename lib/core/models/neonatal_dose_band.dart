// WP-14: Neonatal Dosing Module — pure value types for PNA / GA / PMA / weight bands.
//
// Boundary semantics (documented in docs/clinical/NEONATAL_FORMULARY_PROTOCOL.md):
// * Ages are integers in COMPLETED units (PNA = completed days, GA/PMA = completed
//   weeks). Integer ranges are INCLUSIVE on both ends, so `0–7` followed by `8–28`
//   leaves zero integer gaps.
// * Weight is continuous. Each weight bound declares explicitly whether it is
//   inclusive, so `< 1.2`, `1.2–2.0`, `> 2.0` can be expressed with zero gaps and
//   zero overlaps at the decimal boundaries.

/// Neonatal scope used by the module: PNA 0–28 days inclusive.
class NeonatalScope {
  const NeonatalScope._();

  /// Minimum PNA (day of birth).
  static const int minPnaDays = 0;

  /// Maximum PNA covered by neonatal tables (Neofax / Red Book `≤ 28 days`).
  static const int maxPnaDays = 28;

  /// Plausible gestational age range accepted for input (completed weeks).
  static const int minGaWeeks = 22;
  static const int maxGaWeeks = 44;

  /// Plausible neonatal weight range accepted for input (kg).
  /// Lower bound mirrors `InputValidator.minNeonatalWeightKg` (0.4 kg).
  static const double minWeightKg = 0.4;
  static const double maxWeightKg = 6.0;
}

/// Inclusive integer range `[min, max]`. A `null` bound is unbounded.
class NeonatalIntRange {
  final int? min;
  final int? max;

  const NeonatalIntRange({this.min, this.max});

  bool contains(int value) =>
      (min == null || value >= min!) && (max == null || value <= max!);

  /// Human readable label, e.g. `≤ 29`, `30–34`, `≥ 35`.
  String label(String unit) {
    if (min == null && max == null) return 'all';
    if (min == null) return '≤ $max $unit';
    if (max == null) return '≥ $min $unit';
    if (min == max) return '$min $unit';
    return '$min–$max $unit';
  }
}

/// Continuous weight range with explicit inclusivity on each bound.
class NeonatalWeightRange {
  final double? minKg;
  final bool minInclusive;
  final double? maxKg;
  final bool maxInclusive;

  const NeonatalWeightRange({
    this.minKg,
    this.minInclusive = true,
    this.maxKg,
    this.maxInclusive = false,
  });

  bool contains(double weightKg) {
    final lo = minKg;
    final hi = maxKg;
    if (lo != null) {
      if (minInclusive ? weightKg < lo : weightKg <= lo) return false;
    }
    if (hi != null) {
      if (maxInclusive ? weightKg > hi : weightKg >= hi) return false;
    }
    return true;
  }

  String get label {
    final lo = minKg;
    final hi = maxKg;
    if (lo == null && hi == null) return 'all';
    if (lo == null) return '${maxInclusive ? '≤' : '<'} $hi kg';
    if (hi == null) return '${minInclusive ? '≥' : '>'} $lo kg';
    return '$lo–$hi kg';
  }
}

/// Which maturity axes a neonatal regimen's bands are keyed on (per source table).
enum NeonatalAgeMode {
  /// Single band over PNA only (e.g. caffeine citrate, phenobarbital).
  pnaOnly,

  /// Gestational age at birth + PNA (e.g. AAP Red Book ampicillin).
  gestationalAgeAndPna,

  /// Postmenstrual age (GA + PNA) + PNA (e.g. Neofax gentamicin / vancomycin).
  postmenstrualAgeAndPna,

  /// Weight bands + PNA (e.g. `< 1.2 kg`, `1.2–2.0 kg`, `> 2.0 kg`).
  weightAndPna;

  /// Whether this mode needs the gestational age to be entered.
  bool get requiresGestationalAge =>
      this == NeonatalAgeMode.gestationalAgeAndPna ||
      this == NeonatalAgeMode.postmenstrualAgeAndPna;

  String get labelEn => switch (this) {
        NeonatalAgeMode.pnaOnly => 'PNA',
        NeonatalAgeMode.gestationalAgeAndPna => 'GA + PNA',
        NeonatalAgeMode.postmenstrualAgeAndPna => 'PMA + PNA',
        NeonatalAgeMode.weightAndPna => 'Weight + PNA',
      };
}

/// Which weight a weight-band regimen is keyed on.
enum NeonatalWeightBasis { currentWeight, birthWeight }

/// Pending vs verified state of a neonatal regimen (derived from the WP-13 ledger).
enum NeonatalVerificationStatus { pendingPharmacistVerification, verified }

/// One row of a neonatal dosing table.
class NeonatalDoseBand {
  final String id;
  final NeonatalIntRange? pnaDays;
  final NeonatalIntRange? gaWeeks;
  final NeonatalIntRange? pmaWeeks;
  final NeonatalWeightRange? weightKg;

  /// Dose per kg (lower bound when a range is given).
  final double dosePerKg;

  /// Optional upper bound of the dose range per kg (e.g. vancomycin 10–15 mg/kg).
  final double? dosePerKgMax;

  /// Dose unit (e.g. `mg`).
  final String doseUnit;

  /// Dosing interval in hours; `null` means a single (loading) dose.
  final int? intervalHours;

  const NeonatalDoseBand({
    required this.id,
    this.pnaDays,
    this.gaWeeks,
    this.pmaWeeks,
    this.weightKg,
    required this.dosePerKg,
    this.dosePerKgMax,
    this.doseUnit = 'mg',
    this.intervalHours,
  });

  bool get isSingleDose => intervalHours == null;

  /// Pure matcher. Every axis that is `null` on the band matches any value.
  bool matches(NeonatalPatientInput input, NeonatalWeightBasis weightBasis) {
    final pna = pnaDays;
    if (pna != null && !pna.contains(input.postnatalAgeDays)) return false;

    final ga = gaWeeks;
    if (ga != null) {
      final value = input.gestationalAgeWeeks;
      if (value == null || !ga.contains(value)) return false;
    }

    final pma = pmaWeeks;
    if (pma != null) {
      final value = input.postmenstrualAgeWeeks;
      if (value == null || !pma.contains(value)) return false;
    }

    final wt = weightKg;
    if (wt != null) {
      final value = weightBasis == NeonatalWeightBasis.birthWeight
          ? input.birthWeightKg
          : input.currentWeightKg;
      if (value == null || !wt.contains(value)) return false;
    }
    return true;
  }

  /// Short label of the band criteria, e.g. `PMA ≤ 29 wk · PNA 0–7 d`.
  String get criteriaLabel {
    final parts = <String>[
      if (gaWeeks != null) 'GA ${gaWeeks!.label('wk')}',
      if (pmaWeeks != null) 'PMA ${pmaWeeks!.label('wk')}',
      if (weightKg != null) 'Wt ${weightKg!.label}',
      if (pnaDays != null) 'PNA ${pnaDays!.label('d')}',
    ];
    return parts.isEmpty ? 'All neonates' : parts.join(' · ');
  }

  /// Short label of the dose, e.g. `4 mg/kg q36h` or `20 mg/kg once`.
  String get doseLabel {
    final max = dosePerKgMax;
    final dose = max != null && max != dosePerKg
        ? '${_num(dosePerKg)}–${_num(max)}'
        : _num(dosePerKg);
    final interval = intervalHours == null ? 'once' : 'q${intervalHours}h';
    return '$dose $doseUnit/kg $interval';
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
}

/// A neonatal regimen = one source table for one drug/indication.
class NeonatalRegimen {
  final String drugId;
  final String regimenId;
  final String drugNameEn;
  final String drugNameTh;
  final String indicationEn;
  final String indicationTh;
  final String route;
  final NeonatalAgeMode ageMode;
  final NeonatalWeightBasis weightBasis;
  final List<NeonatalDoseBand> bands;

  /// Primary reference the table was transcribed from.
  final String primaryCitation;

  /// Additional references the NICU pharmacist must cross-check at sign-off.
  final List<String> crossCheckSources;

  /// Clinical notes shown with the result (Thai).
  final List<String> notesTh;

  /// Optional note about the dose basis (e.g. salt vs base).
  final String? doseBasisNoteTh;

  const NeonatalRegimen({
    required this.drugId,
    required this.regimenId,
    required this.drugNameEn,
    required this.drugNameTh,
    required this.indicationEn,
    required this.indicationTh,
    required this.route,
    required this.ageMode,
    this.weightBasis = NeonatalWeightBasis.currentWeight,
    required this.bands,
    required this.primaryCitation,
    this.crossCheckSources = const [],
    this.notesTh = const [],
    this.doseBasisNoteTh,
  });
}

/// Neonatal patient input. Ages are completed units.
class NeonatalPatientInput {
  final int postnatalAgeDays;
  final int? gestationalAgeWeeks;
  final double currentWeightKg;
  final double? birthWeightKg;

  const NeonatalPatientInput({
    required this.postnatalAgeDays,
    this.gestationalAgeWeeks,
    required this.currentWeightKg,
    this.birthWeightKg,
  });

  /// PMA (completed weeks) = GA (completed weeks) + PNA ~/ 7.
  int? get postmenstrualAgeWeeks {
    final ga = gestationalAgeWeeks;
    if (ga == null) return null;
    return ga + (postnatalAgeDays ~/ 7);
  }
}
