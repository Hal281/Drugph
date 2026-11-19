// ============================================================
// Drug Dosage Calculator — Patient Data Model
// ============================================================
// Immutable patient record for pharmacokinetic calculations.
// All measurements use SI / standard clinical units.
//
// DISCLAIMER: SaMD prototype — not for clinical use.
// ============================================================

import 'unit.dart';
import 'population_criteria.dart';
import 'renal_replacement_mode.dart';

/// Immutable patient data for dose calculations.
///
/// Standard units:
/// - Weight: kilograms (kg)
/// - Height: centimeters (cm)
/// - Serum creatinine: mg/dL
/// - Creatinine clearance: mL/min
/// - eGFR: mL/min/1.73 m²
class Patient {
  /// Body weight in kilograms.
  final double weightKg;

  /// Height in centimeters.
  final double heightCm;

  /// Age in completed years.
  final int ageYears;

  /// Additional months of age (for pediatric patients < 2 years).
  final int? ageMonths;

  /// Biological sex — required for CrCl, IBW, and some drug formulas.
  final Sex sex;

  /// Whether the patient is currently pregnant (D4).
  final bool isPregnant;

  /// Hepatic impairment classification, if assessed (D4).
  final ChildPughClass? hepaticImpairment;

  /// Serum creatinine in mg/dL.
  /// Required for Cockcroft-Gault and CKD-EPI calculations.
  final double? serumCreatinineMgDl;

  /// Pre-calculated creatinine clearance in mL/min.
  /// If provided, calculators may use this instead of re-calculating.
  final double? creatinineClearanceMlMin;

  /// Pre-calculated eGFR in mL/min/1.73 m².
  final double? eGfrMlMinPer173m2;

  /// Whether the serum creatinine is stable (important for Cockcroft-Gault validity).
  final bool isScrStable;

  /// List of drug IDs the patient is currently taking (for the dashboard).
  final List<String> activeDrugIds;

  /// List of drug names or classes the patient is allergic to.
  final List<String> allergies;

  /// Optional patient name for display.
  final String? patientName;

  /// Optional Hospital Number (HN) for identification.
  final String? hospitalNumber;

  /// Unique internal ID for managing lists.
  final String id;

  /// Active Renal Replacement Therapy (RRT) modality (M1).
  final RenalReplacementMode renalReplacementMode;

  /// Postnatal Age (PNA) in completed days since birth (WP-14 neonatal module).
  /// Only meaningful for neonates; `null` when not entered.
  final int? postnatalAgeDays;

  /// Gestational Age (GA) at birth in completed weeks (WP-14 neonatal module).
  final int? gestationalAgeWeeks;

  /// Birth weight in kilograms (WP-14 neonatal module).
  final double? birthWeightKg;

  /// Convenience alias for [patientName].
  String? get name => patientName;

  /// Convenience alias for [hospitalNumber].
  String? get hn => hospitalNumber;

  /// Effective hepatic classification, defaulting to [ChildPughClass.notAssessed] when omitted (F8, WP-02).
  ChildPughClass get hepaticClass =>
      hepaticImpairment ?? ChildPughClass.notAssessed;

  /// Whether hepatic status has been explicitly assessed (Normal or Child-Pugh A/B/C).
  bool get isHepaticAssessed => hepaticClass != ChildPughClass.notAssessed;

  const Patient({
    required this.id,
    this.patientName,
    this.hospitalNumber,
    required this.weightKg,
    required this.heightCm,
    required this.ageYears,
    this.ageMonths,
    required this.sex,
    this.isPregnant = false,
    this.hepaticImpairment,
    this.renalReplacementMode = RenalReplacementMode.none,
    this.serumCreatinineMgDl,
    this.creatinineClearanceMlMin,
    this.eGfrMlMinPer173m2,
    required this.isScrStable,
    this.activeDrugIds = const [],
    this.allergies = const [],
    this.postnatalAgeDays,
    this.gestationalAgeWeeks,
    this.birthWeightKg,
  });

  // ---- Derived properties ----

  /// Height converted to inches (for IBW calculation).
  double get heightInches => heightCm / 2.54;

  /// Whether this patient is pediatric (< 18 years).
  bool get isPediatric => ageYears < 18;

  /// Whether this patient is neonatal (≤ 28 days PNA, or < 1 month when PNA is not entered).
  bool get isNeonatal {
    if (ageYears != 0) return false;
    final pna = postnatalAgeDays;
    if (pna != null) return pna >= 0 && pna <= 28;
    return ageMonths == null || ageMonths! < 1;
  }

  /// Postmenstrual Age (PMA) in completed weeks = GA (completed weeks) + PNA ~/ 7.
  /// Returns `null` when GA or PNA is missing.
  int? get postmenstrualAgeWeeks {
    final ga = gestationalAgeWeeks;
    final pna = postnatalAgeDays;
    if (ga == null || pna == null) return null;
    return ga + (pna ~/ 7);
  }

  /// Whether this patient is an infant (1–12 months).
  bool get isInfant =>
      ageYears == 0 && ageMonths != null && ageMonths! >= 1 && ageMonths! < 12;

  /// Whether this patient is geriatric (≥ 65 years).
  bool get isGeriatric => ageYears >= 65;

  /// Total age expressed in months.
  int get totalAgeMonths => (ageYears * 12) + (ageMonths ?? 0);

  // ---- Copy ----

  // Strictly typed sentinel constants for clearing nullable fields in copyWith without Object? or casts
  static const String _sentinelString = '\u0000__PATIENT_SENTINEL__\u0000';
  static const int _sentinelInt = -999999999;
  static const double _sentinelDouble = -999999999.0;
  static const Object _sentinelObject = Object();

  /// Creates a copy with selected fields replaced.
  /// Nullable fields can be explicitly cleared by passing `null`.
  Patient copyWith({
    String? id,
    String? patientName = _sentinelString,
    String? hospitalNumber = _sentinelString,
    double? weightKg,
    double? heightCm,
    int? ageYears,
    int? ageMonths = _sentinelInt,
    Sex? sex,
    bool? isPregnant,
    Object? hepaticImpairment = _sentinelObject,
    RenalReplacementMode? renalReplacementMode,
    double? serumCreatinineMgDl = _sentinelDouble,
    double? creatinineClearanceMlMin = _sentinelDouble,
    double? eGfrMlMinPer173m2 = _sentinelDouble,
    bool? isScrStable,
    List<String>? activeDrugIds,
    List<String>? allergies,
    int? postnatalAgeDays = _sentinelInt,
    int? gestationalAgeWeeks = _sentinelInt,
    double? birthWeightKg = _sentinelDouble,
  }) {
    return Patient(
      id: id ?? this.id,
      patientName: identical(patientName, _sentinelString)
          ? this.patientName
          : patientName,
      hospitalNumber: identical(hospitalNumber, _sentinelString)
          ? this.hospitalNumber
          : hospitalNumber,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      ageYears: ageYears ?? this.ageYears,
      ageMonths: ageMonths == _sentinelInt ? this.ageMonths : ageMonths,
      sex: sex ?? this.sex,
      isPregnant: isPregnant ?? this.isPregnant,
      hepaticImpairment: identical(hepaticImpairment, _sentinelObject)
          ? this.hepaticImpairment
          : (hepaticImpairment as ChildPughClass?),
      renalReplacementMode:
          renalReplacementMode ?? this.renalReplacementMode,
      serumCreatinineMgDl: serumCreatinineMgDl == _sentinelDouble
          ? this.serumCreatinineMgDl
          : serumCreatinineMgDl,
      creatinineClearanceMlMin: creatinineClearanceMlMin == _sentinelDouble
          ? this.creatinineClearanceMlMin
          : creatinineClearanceMlMin,
      eGfrMlMinPer173m2: eGfrMlMinPer173m2 == _sentinelDouble
          ? this.eGfrMlMinPer173m2
          : eGfrMlMinPer173m2,
      isScrStable: isScrStable ?? this.isScrStable,
      activeDrugIds: activeDrugIds ?? this.activeDrugIds,
      allergies: allergies ?? this.allergies,
      postnatalAgeDays: postnatalAgeDays == _sentinelInt
          ? this.postnatalAgeDays
          : postnatalAgeDays,
      gestationalAgeWeeks: gestationalAgeWeeks == _sentinelInt
          ? this.gestationalAgeWeeks
          : gestationalAgeWeeks,
      birthWeightKg:
          birthWeightKg == _sentinelDouble ? this.birthWeightKg : birthWeightKg,
    );
  }

  @override
  String toString() {
    final nameStr = patientName != null ? 'Name: [REDACTED], ' : '';
    final hnStr = hospitalNumber != null ? 'HN: [REDACTED], ' : '';
    final allergyStr =
        allergies.isNotEmpty ? 'Allergies: [REDACTED (${allergies.length})], ' : '';
    final pregStr = isPregnant ? 'pregnant, ' : '';
    final rrtStr = renalReplacementMode != RenalReplacementMode.none
        ? ', RRT: ${renalReplacementMode.badgeEn}'
        : '';
    return 'Patient($nameStr$hnStr$allergyStr$pregStr'
        'wt: ${weightKg}kg, ht: ${heightCm}cm, '
        'age: $ageYears y${ageMonths != null ? " ${ageMonths}m" : ""}, '
        'sex: ${sex.nameEn}'
        '${serumCreatinineMgDl != null ? ", SCr: $serumCreatinineMgDl" : ""}$rrtStr)';
  }
}
