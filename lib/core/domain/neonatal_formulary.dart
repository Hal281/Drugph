// WP-14: Starter NICU neonatal formulary (PNA 0–28 days).
//
// SAFETY STATUS: every regimen below is PENDING_PHARMACIST_VERIFICATION.
// Values were transcribed from the cited primary source and cross-checked
// against publicly available reproductions of the same tables. They MUST be
// re-checked line-by-line against the printed NeoFax / Lexicomp Pediatric &
// Neonatal Dosage Handbook / the hospital's Thai NICU formulary by a NICU
// pharmacist and a neonatologist, and signed off in
// `assets/data/neonatal_verification_ledger.json` before the "verified" state
// can be shown. See docs/clinical/NEONATAL_FORMULARY_PROTOCOL.md.

import '../models/neonatal_dose_band.dart';
import '../models/verification_ledger.dart';
import '../validators/schema_validator.dart';

class NeonatalFormulary {
  const NeonatalFormulary._();

  static const String _neofax =
      'NeoFax (Micromedex) neonatal drug monograph — dosing chart by PMA/PNA';
  static const String _redBook =
      'AAP Red Book: 2021–2024 Report of the Committee on Infectious Diseases (32nd ed.) — Antibacterial drugs for neonates';
  static const String _lexiPeds =
      'Lexicomp Pediatric & Neonatal Dosage Handbook (Taketomo) — neonatal dosing section';
  static const String _thaiFormulary =
      'Thai hospital NICU formulary / คู่มือการใช้ยาในทารกแรกเกิดของโรงพยาบาล (เทียบโดยเภสัชกร NICU ขณะลงนาม)';

  /// Shared NeoFax PMA/PNA interval structure used by cefotaxime & vancomycin.
  static const NeonatalIntRange _pmaLe29 = NeonatalIntRange(max: 29);
  static const NeonatalIntRange _pma30to36 = NeonatalIntRange(min: 30, max: 36);
  static const NeonatalIntRange _pma37to44 = NeonatalIntRange(min: 37, max: 44);
  static const NeonatalIntRange _pmaGe45 = NeonatalIntRange(min: 45);
  static const NeonatalIntRange _pnaAll = NeonatalIntRange(min: 0, max: 28);

  static const List<NeonatalRegimen> regimens = [
    // ---------------------------------------------------------------- Ampicillin
    NeonatalRegimen(
      drugId: 'ampicillin',
      regimenId: 'neonatal__ampicillin_bacteremia_ga_pna',
      drugNameEn: 'Ampicillin',
      drugNameTh: 'แอมพิซิลลิน',
      indicationEn: 'Neonatal sepsis / bacteremia (without meningitis)',
      indicationTh: 'ภาวะติดเชื้อในกระแสเลือดทารกแรกเกิด (ไม่มีเยื่อหุ้มสมองอักเสบ)',
      route: 'IV',
      ageMode: NeonatalAgeMode.gestationalAgeAndPna,
      primaryCitation: _redBook,
      crossCheckSources: [_neofax, _lexiPeds, _thaiFormulary],
      notesTh: [
        'ตารางนี้ใช้กับ bacteremia เท่านั้น — Meningitis / GBS meningitis ใช้ขนาดยาสูงกว่า (ห้ามใช้ตารางนี้)',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'ampicillin_ga_le34_pna_0_7',
          gaWeeks: NeonatalIntRange(max: 34),
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'ampicillin_ga_le34_pna_8_28',
          gaWeeks: NeonatalIntRange(max: 34),
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 75,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'ampicillin_ga_ge35_pna_0_28',
          gaWeeks: NeonatalIntRange(min: 35),
          pnaDays: _pnaAll,
          dosePerKg: 50,
          intervalHours: 8,
        ),
      ],
    ),

    // ---------------------------------------------------------------- Gentamicin
    NeonatalRegimen(
      drugId: 'gentamicin',
      regimenId: 'neonatal__gentamicin_extended_interval_pma_pna',
      drugNameEn: 'Gentamicin',
      drugNameTh: 'เจนตามัยซิน',
      indicationEn: 'Neonatal sepsis (extended-interval dosing)',
      indicationTh: 'ภาวะติดเชื้อในทารกแรกเกิด (ให้แบบ extended interval)',
      route: 'IV',
      ageMode: NeonatalAgeMode.postmenstrualAgeAndPna,
      primaryCitation: _neofax,
      crossCheckSources: [_redBook, _lexiPeds, _thaiFormulary],
      notesTh: [
        'ยา Narrow Therapeutic Index — ต้องติดตามระดับยา (TDM) และการทำงานของไตตามแนวทางของโรงพยาบาล',
        'AAP Red Book ใช้ตารางที่ต่างจาก NeoFax (แบ่งตาม GA) — รอเภสัชกร NICU ตัดสินแหล่งอ้างอิงหลัก (NEO-PND-001)',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'gentamicin_pma_le29_pna_0_7',
          pmaWeeks: _pmaLe29,
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 5,
          intervalHours: 48,
        ),
        NeonatalDoseBand(
          id: 'gentamicin_pma_le29_pna_8_28',
          pmaWeeks: _pmaLe29,
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 4,
          intervalHours: 36,
        ),
        NeonatalDoseBand(
          id: 'gentamicin_pma_30_34_pna_0_7',
          pmaWeeks: NeonatalIntRange(min: 30, max: 34),
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 4.5,
          intervalHours: 36,
        ),
        NeonatalDoseBand(
          id: 'gentamicin_pma_30_34_pna_8_28',
          pmaWeeks: NeonatalIntRange(min: 30, max: 34),
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 4,
          intervalHours: 24,
        ),
        NeonatalDoseBand(
          id: 'gentamicin_pma_ge35_pna_0_28',
          pmaWeeks: NeonatalIntRange(min: 35),
          pnaDays: _pnaAll,
          dosePerKg: 4,
          intervalHours: 24,
        ),
      ],
    ),

    // ---------------------------------------------------------------- Vancomycin
    NeonatalRegimen(
      drugId: 'vancomycin',
      regimenId: 'neonatal__vancomycin_pma_pna',
      drugNameEn: 'Vancomycin',
      drugNameTh: 'แวนโคมัยซิน',
      indicationEn: 'Neonatal Gram-positive infection (empiric intermittent dosing)',
      indicationTh: 'การติดเชื้อแบคทีเรียแกรมบวกในทารกแรกเกิด (ขนาดเริ่มต้นแบบ intermittent)',
      route: 'IV (infuse ≥ 60 min)',
      ageMode: NeonatalAgeMode.postmenstrualAgeAndPna,
      primaryCitation: _neofax,
      crossCheckSources: [_redBook, _lexiPeds, _thaiFormulary],
      notesTh: [
        '10 mg/kg สำหรับ bacteremia, 15 mg/kg สำหรับ meningitis (ตาม NeoFax)',
        'ต้องติดตามระดับยา (trough / AUC) — NeoFax ฉบับใหม่และ Red Book ใช้ตารางตามค่า SCr; รอเภสัชกร NICU ตัดสิน (NEO-PND-002)',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'vancomycin_pma_le29_pna_0_14',
          pmaWeeks: _pmaLe29,
          pnaDays: NeonatalIntRange(min: 0, max: 14),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 18,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_le29_pna_15_28',
          pmaWeeks: _pmaLe29,
          pnaDays: NeonatalIntRange(min: 15, max: 28),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_30_36_pna_0_14',
          pmaWeeks: _pma30to36,
          pnaDays: NeonatalIntRange(min: 0, max: 14),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_30_36_pna_15_28',
          pmaWeeks: _pma30to36,
          pnaDays: NeonatalIntRange(min: 15, max: 28),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 8,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_37_44_pna_0_7',
          pmaWeeks: _pma37to44,
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_37_44_pna_8_28',
          pmaWeeks: _pma37to44,
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 8,
        ),
        NeonatalDoseBand(
          id: 'vancomycin_pma_ge45_pna_0_28',
          pmaWeeks: _pmaGe45,
          pnaDays: _pnaAll,
          dosePerKg: 10,
          dosePerKgMax: 15,
          intervalHours: 6,
        ),
      ],
    ),

    // ---------------------------------------------------------------- Cefotaxime
    NeonatalRegimen(
      drugId: 'cefotaxime',
      regimenId: 'neonatal__cefotaxime_pma_pna',
      drugNameEn: 'Cefotaxime',
      drugNameTh: 'เซโฟแทกซีม',
      indicationEn: 'Neonatal sepsis (Gram-negative coverage)',
      indicationTh: 'ภาวะติดเชื้อในทารกแรกเกิด (ครอบคลุมเชื้อแกรมลบ)',
      route: 'IV',
      ageMode: NeonatalAgeMode.postmenstrualAgeAndPna,
      primaryCitation: _neofax,
      crossCheckSources: [_redBook, _lexiPeds, _thaiFormulary],
      notesTh: [
        'Meningitis อาจต้องใช้ช่วงห่างที่สั้นลงตามตำรา — ให้เภสัชกร NICU ยืนยันก่อนใช้',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'cefotaxime_pma_le29_pna_0_28',
          pmaWeeks: _pmaLe29,
          pnaDays: _pnaAll,
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'cefotaxime_pma_30_36_pna_0_14',
          pmaWeeks: _pma30to36,
          pnaDays: NeonatalIntRange(min: 0, max: 14),
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'cefotaxime_pma_30_36_pna_15_28',
          pmaWeeks: _pma30to36,
          pnaDays: NeonatalIntRange(min: 15, max: 28),
          dosePerKg: 50,
          intervalHours: 8,
        ),
        NeonatalDoseBand(
          id: 'cefotaxime_pma_37_44_pna_0_7',
          pmaWeeks: _pma37to44,
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'cefotaxime_pma_37_44_pna_8_28',
          pmaWeeks: _pma37to44,
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 50,
          intervalHours: 8,
        ),
        NeonatalDoseBand(
          id: 'cefotaxime_pma_ge45_pna_0_28',
          pmaWeeks: _pmaGe45,
          pnaDays: _pnaAll,
          dosePerKg: 50,
          intervalHours: 6,
        ),
      ],
    ),

    // --------------------------------------------------------------- Ceftazidime
    NeonatalRegimen(
      drugId: 'ceftazidime',
      regimenId: 'neonatal__ceftazidime_weight_pna',
      drugNameEn: 'Ceftazidime',
      drugNameTh: 'เซฟตาซิดีม',
      indicationEn:
          'Neonatal sepsis / Gram-negative & Pseudomonas coverage (weight + PNA stratification)',
      indicationTh:
          'ภาวะติดเชื้อในทารกแรกเกิด / ครอบคลุมเชื้อแกรมลบและ Pseudomonas (แบ่งตามน้ำหนักและ PNA)',
      route: 'IV',
      ageMode: NeonatalAgeMode.weightAndPna,
      weightBasis: NeonatalWeightBasis.currentWeight,
      primaryCitation: _lexiPeds,
      crossCheckSources: [_neofax, _redBook, _thaiFormulary],
      notesTh: [
        'แบ่งช่วงตามน้ำหนัก (< 1.2 kg, 1.2–2.0 kg, > 2.0 kg) และอายุหลังคลอด (0–7 วัน vs 8–28 วัน) — รอเภสัชกร NICU เทียบยืนยันกับตาราง PMA/PNA ของโรงพยาบาล',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'ceftazidime_wt_lt1p2_pna_0_28',
          weightKg: NeonatalWeightRange(maxKg: 1.2, maxInclusive: false),
          pnaDays: _pnaAll,
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'ceftazidime_wt_1p2_2p0_pna_0_7',
          weightKg: NeonatalWeightRange(
            minKg: 1.2,
            minInclusive: true,
            maxKg: 2.0,
            maxInclusive: true,
          ),
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'ceftazidime_wt_1p2_2p0_pna_8_28',
          weightKg: NeonatalWeightRange(
            minKg: 1.2,
            minInclusive: true,
            maxKg: 2.0,
            maxInclusive: true,
          ),
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 50,
          intervalHours: 8,
        ),
        NeonatalDoseBand(
          id: 'ceftazidime_wt_gt2p0_pna_0_7',
          weightKg: NeonatalWeightRange(minKg: 2.0, minInclusive: false),
          pnaDays: NeonatalIntRange(min: 0, max: 7),
          dosePerKg: 50,
          intervalHours: 12,
        ),
        NeonatalDoseBand(
          id: 'ceftazidime_wt_gt2p0_pna_8_28',
          weightKg: NeonatalWeightRange(minKg: 2.0, minInclusive: false),
          pnaDays: NeonatalIntRange(min: 8, max: 28),
          dosePerKg: 50,
          intervalHours: 8,
        ),
      ],
    ),

    // ---------------------------------------------------------- Caffeine citrate
    NeonatalRegimen(
      drugId: 'caffeine_citrate',
      regimenId: 'neonatal__caffeine_citrate_loading',
      drugNameEn: 'Caffeine citrate',
      drugNameTh: 'คาเฟอีนซิเตรต',
      indicationEn: 'Apnea of prematurity — loading dose',
      indicationTh: 'ภาวะหยุดหายใจในทารกคลอดก่อนกำหนด — ขนาดยาเริ่มต้น (Loading)',
      route: 'IV (over 30 min) or PO',
      ageMode: NeonatalAgeMode.pnaOnly,
      primaryCitation:
          'US FDA prescribing information — Caffeine Citrate (Cafcit) injection/oral solution',
      crossCheckSources: [_neofax, _lexiPeds, _thaiFormulary],
      doseBasisNoteTh:
          'ขนาดยาคิดเป็น mg ของ caffeine citrate (caffeine citrate 20 mg = caffeine base 10 mg)',
      notesTh: [
        'ฉลาก FDA ศึกษาในทารกอายุครรภ์ 28 ถึง < 33 สัปดาห์',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'caffeine_citrate_loading_all',
          pnaDays: _pnaAll,
          dosePerKg: 20,
        ),
      ],
    ),
    NeonatalRegimen(
      drugId: 'caffeine_citrate',
      regimenId: 'neonatal__caffeine_citrate_maintenance',
      drugNameEn: 'Caffeine citrate',
      drugNameTh: 'คาเฟอีนซิเตรต',
      indicationEn: 'Apnea of prematurity — maintenance (start 24 h after loading)',
      indicationTh: 'ภาวะหยุดหายใจในทารกคลอดก่อนกำหนด — ขนาดยาต่อเนื่อง (เริ่ม 24 ชม. หลัง Loading)',
      route: 'IV or PO',
      ageMode: NeonatalAgeMode.pnaOnly,
      primaryCitation:
          'US FDA prescribing information — Caffeine Citrate (Cafcit) injection/oral solution',
      crossCheckSources: [_neofax, _lexiPeds, _thaiFormulary],
      doseBasisNoteTh:
          'ขนาดยาคิดเป็น mg ของ caffeine citrate (caffeine citrate 5 mg = caffeine base 2.5 mg)',
      notesTh: [
        'ฉลาก FDA กำหนด 5 mg/kg วันละครั้ง — การปรับเพิ่มตาม NeoFax ต้องให้แพทย์/เภสัชกรตัดสิน',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'caffeine_citrate_maintenance_all',
          pnaDays: _pnaAll,
          dosePerKg: 5,
          intervalHours: 24,
        ),
      ],
    ),

    // -------------------------------------------------------------- Phenobarbital
    NeonatalRegimen(
      drugId: 'phenobarbital',
      regimenId: 'neonatal__phenobarbital_loading',
      drugNameEn: 'Phenobarbital',
      drugNameTh: 'ฟีโนบาร์บิทาล',
      indicationEn: 'Neonatal seizures — loading dose',
      indicationTh: 'ภาวะชักในทารกแรกเกิด — ขนาดยาเริ่มต้น (Loading)',
      route: 'IV (slow infusion)',
      ageMode: NeonatalAgeMode.pnaOnly,
      primaryCitation: _neofax,
      crossCheckSources: [_lexiPeds, _thaiFormulary],
      notesTh: [
        'เฝ้าระวังภาวะกดการหายใจและความดันโลหิตต่ำระหว่างให้ยา',
        'การให้ loading ซ้ำเมื่อยังชักต้องอยู่ในดุลยพินิจแพทย์และเภสัชกร',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'phenobarbital_loading_all',
          pnaDays: _pnaAll,
          dosePerKg: 20,
        ),
      ],
    ),
    NeonatalRegimen(
      drugId: 'phenobarbital',
      regimenId: 'neonatal__phenobarbital_maintenance',
      drugNameEn: 'Phenobarbital',
      drugNameTh: 'ฟีโนบาร์บิทาล',
      indicationEn: 'Neonatal seizures — maintenance (start 12–24 h after loading)',
      indicationTh: 'ภาวะชักในทารกแรกเกิด — ขนาดยาต่อเนื่อง (เริ่ม 12–24 ชม. หลัง Loading)',
      route: 'IV or PO',
      ageMode: NeonatalAgeMode.pnaOnly,
      primaryCitation: _neofax,
      crossCheckSources: [_lexiPeds, _thaiFormulary],
      notesTh: [
        'ติดตามระดับยาในเลือด (TDM) ตามแนวทางของโรงพยาบาล',
      ],
      bands: [
        NeonatalDoseBand(
          id: 'phenobarbital_maintenance_all',
          pnaDays: _pnaAll,
          dosePerKg: 3,
          dosePerKgMax: 4,
          intervalHours: 24,
        ),
      ],
    ),
  ];

  /// Neonatal regimens for a drug id (case-insensitive). Empty when none.
  static List<NeonatalRegimen> regimensForDrug(String drugId) {
    final key = drugId.trim().toLowerCase();
    return regimens.where((r) => r.drugId == key).toList(growable: false);
  }

  /// Whether the neonatal formulary has at least one regimen for [drugId].
  static bool hasDrug(String drugId) => regimensForDrug(drugId).isNotEmpty;

  /// Distinct drug ids in formulary order.
  static List<String> get drugIds {
    final seen = <String>{};
    return [
      for (final r in regimens)
        if (seen.add(r.drugId)) r.drugId,
    ];
  }

  // -------------------------------------------------------------------------
  // WP-13 sign-off ledger (separate asset from the Core ledger).
  // -------------------------------------------------------------------------

  static VerificationLedger _ledger = VerificationLedger.empty;

  static VerificationLedger get currentLedger => _ledger;

  static void loadLedger(VerificationLedger ledger) => _ledger = ledger;

  static void loadLedgerFromJsonString(String rawJson) =>
      _ledger = VerificationLedger.parseJsonString(rawJson);

  static void resetLedger() => _ledger = VerificationLedger.empty;

  /// A regimen counts as verified ONLY when its ledger entry exists, is marked
  /// `verified: true`, and passes every strict sign-off rule (non-placeholder
  /// reviewer, valid Thai license, valid ISO date, no `(Pending)` marker).
  static NeonatalVerificationStatus verificationStatus(
    NeonatalRegimen regimen, {
    VerificationLedger? ledger,
  }) {
    final entry =
        (ledger ?? _ledger).entryFor(regimen.drugId, regimen.regimenId);
    if (entry == null || !entry.verified) {
      return NeonatalVerificationStatus.pendingPharmacistVerification;
    }
    if (SchemaValidator.validateLedgerEntry(entry).isNotEmpty) {
      return NeonatalVerificationStatus.pendingPharmacistVerification;
    }
    return NeonatalVerificationStatus.verified;
  }
}
