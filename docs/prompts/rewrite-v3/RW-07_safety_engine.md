# RW-07: Safety Engine Parity, Cart Evaluation & Clinical Guarantees

> **Phase:** 3 (Safety Engine Parity & Guarantees) | **Depends on:** RW-06R | **Estimated effort:** 2 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference
`RW-06` (`8adea29`, `ENGINE_VERSION = "0.6.0-rw06"`) ported core domain registries (`AllergyService`, `TherapeuticDuplicationService`, `ClinicalInteractionRegistry`, `HighAlertRegistry`, `DrugOntology`, `DrugTierRegistry`), `InputValidator`, and `SafetyCheckEngine` (`1,972` parity vectors passing across `RW-03`–`RW-06`). However, `packages/parity/vectors/05_safety_engine.jsonl` (`84` vectors currently, expanding to `>= 300` in `RW-06R`) is **not yet asserted**, several v2 safety/governance modules remain unported (`PiiSanitizer`, `HospitalProfileService` + hospital/ISMP JSON assets, `SchemaValidator`, pure `PrescriptionCart` evaluation, `InputValidator.validateDose`/`validatePositive`, `HighAlertOverride`/`isDrugHighAlertInCatalog`/`isNarrowTherapeuticIndex`), and there is no dedicated clinical-guarantee regression suite.

| Oracle Module / Asset (`drugforPh`) | Lines | Key Symbols | TS Status |
|---|---:|---|---|
| [safety_check_engine.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/safety_check_engine.dart#L1-L858) | 858 | `SafetyCheckEngine`, `AllergyEvaluationOutput`, `DdiEvaluationOutput` | Ported (`validators/safetyCheckEngine.ts`); parity unasserted |
| [input_validator.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/input_validator.dart#L1-L241) | 241 | `InputValidator`, `ValidationResult`, `validateDose`, `validatePositive` | `validatePatientInputs` ported; `validateDose`/`validatePositive` missing |
| [pii_sanitizer.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart#L1-L152) | 152 | `PiiSanitizer`, `PiiSanitizeResult`, `pseudonymizePatientId`, `sanitizePromptText`, `sanitizeMap` | Unported |
| [schema_validator.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/schema_validator.dart#L1-L539) | 539 | `SchemaValidator`, `validateKnowledgeBase`, `validateVerificationLedger`, `isValidThaiMedicalLicense` | Unported |
| [allergy.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/allergy.dart#L1-L631) | 631 | `AllergyService`, `AllergyAlert` | Ported (`domain/allergyService.ts`) |
| [therapeutic_duplication.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/therapeutic_duplication.dart#L1-L451) | 451 | `TherapeuticDuplicationService`, `ClinicalInteractionRegistry` | Ported (`domain/interactionService.ts`) |
| [interaction.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/interaction.dart#L1-L79) | 79 | `DrugInteraction`, `InteractionSeverity`, `InteractionFrequency` | Ported (`schema/src/drug.ts`, `enums.ts`) |
| [high_alert_registry.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/high_alert_registry.dart#L1-L355) | 355 | `HighAlertRegistry`, `HighAlertOverride`, `isDrugHighAlertInCatalog`, `isNarrowTherapeuticIndex` | Partial (`domain/highAlertRegistry.ts`); override/catalog/NTI helpers missing |
| [hospital_profile_service.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/hospital_profile_service.dart#L1-L101) & [hospital_profile.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/hospital_profile.dart#L1-L265) | 101 / 265 | `HospitalProfile`, `HospitalProfileService`, `StockedConcentrations`, `HospitalProtocolLink` | Unported |
| [prescription_cart.dart](file:///c:/Users/turbo/drugforPh/lib/data/prescription_cart.dart#L1-L270) | 270 | `PrescriptionCart.evaluateAlerts`, `CartAlertItem`, `CartAlertCategory` | Unported |
| [drug_tier_registry.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/drug_tier_registry.dart#L1-L81) & [drug_ontology.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/drug_ontology.dart#L1-L329) | 81 / 329 | `DrugTierRegistry`, `DrugOntology`, `resolveEffectiveDrugClass` | Ported (`domain/drugOntology.ts`) |
| [pharmacist_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/pharmacist_calculator.dart#L97-L505) | 1,727 | Audience gate (`L125-L159`), AKI `unstableScr` (`L486-L504`), overdose limits | Ported (`orchestrator/pharmacistCalculator.ts`) |
| [default_hospital_profile.json](file:///c:/Users/turbo/drugforPh/assets/data/hospitals/default_hospital_profile.json#L1-L16) & [ismp_acute_care.json](file:///c:/Users/turbo/drugforPh/assets/data/high_alert_lists/ismp_acute_care.json#L1-L204) | 16 / 204 | Baseline hospital profile & ISMP Acute Care 2024 list (28 entries) | Unported in `packages/formulary/data/` |

- **Clinical Policies:** `AGENTS.md` Rules 3–5; `DECISIONS.md`: `DEC-ALLERGY-001`, `DEC-AKI-001`, `DEC-PED-AUDIENCE-001`, `DEC-OVERDOSE-001`.
- **Related v2 Tests to Port:** [therapeutic_duplication_and_ddi_test.dart](file:///c:/Users/turbo/drugforPh/test/therapeutic_duplication_and_ddi_test.dart) (445 lines), [challenger_m2_duplication_safety_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_m2_duplication_safety_test.dart) (891 lines), [hospital_profile_config_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L32-L465) (894 lines), [high_alert_reclassification_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/high_alert_reclassification_test.dart#L13-L220) (269 lines), [ddi_and_citation_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/ddi_and_citation_test.dart#L20-L63) (149 lines), [schema_validation_test.dart](file:///c:/Users/turbo/drugforPh/test/schema_validation_test.dart) (317 lines), [verification_ledger_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/verification_ledger_test.dart#L53-L221) (364 lines), [golden_verification_test.dart](file:///c:/Users/turbo/drugforPh/test/golden_verification_test.dart#L469-L810) (810 lines), [audited_adjustments_and_ddi_test.dart](file:///c:/Users/turbo/drugforPh/test/core/audited_adjustments_and_ddi_test.dart) (362 lines), [empirical_adversarial_p3_test.dart](file:///c:/Users/turbo/drugforPh/test/core/empirical_adversarial_p3_test.dart#L685-L1096) (1,096 lines), [audited_engine_bugs_test.dart](file:///c:/Users/turbo/drugforPh/test/audited_engine_bugs_test.dart#L191-L583) (814 lines), [dose_capping_and_advisory_test.dart](file:///c:/Users/turbo/drugforPh/test/dose_capping_and_advisory_test.dart) (341 lines), [addendum_e_test.dart](file:///c:/Users/turbo/drugforPh/test/addendum_e_test.dart#L775-L840) (888 lines), [addendum_f_test.dart](file:///c:/Users/turbo/drugforPh/test/addendum_f_test.dart#L414-L530) (796 lines), [child_pugh_not_assessed_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/child_pugh_not_assessed_test.dart#L20-L130) (190 lines).
- **Verified Gotchas:**
  1. **ESLint bans `new Date()` in `packages/engine`** (`scripts/guardrails.test.ts`): `SchemaValidator.isValidIsoDate` MUST use pure Gregorian leap-year / month-day math (`y % 4 === 0 && y % 100 !== 0 || y % 400 === 0`) — never `new Date()`.
  2. **`PiiSanitizer` 32-bit FNV-1a:** Use `Math.imul(hash, 0x01000193) >>> 0` to match Dart `(hash * 0x01000193) & 0xFFFFFFFF` over UTF-8 bytes (`TextEncoder`).
  3. **`PrescriptionCart` severity sort:** Dart `InteractionSeverity.index` is `minor=0, moderate=1, major=2, contraindicated=3` and sorts `b.index.compareTo(a.index)` (highest severity first) after category rank (`allergy=0`, `therapeuticDuplication=1`, `common ddi=2`, `lessCommon ddi=3`). Never sort `InteractionSeverity` alphabetically.
  4. **`AllergyService` vs `SafetyCheckEngine`:** `AllergyService` applies `DEC-ALLERGY-001` (`hard` intra-class/`"NSAID"`, `soft` inter-class/specific-NSAID cross-reactivity, `info` unrecognized), whereas `SafetyCheckEngine` (VerifiedKB) emits `contraindicated` for every matched KB rule and restricts Levenshtein-1 typo match to ASCII `[a-z]+` with `length >= 6`, `|lenA - lenB| <= 1`, and identical first character.
  5. **`DEC-AKI-001` nuance:** `PharmacistCalculator` emits `hard` `unstableScr` (`isBlocked: true`) when `renalReplacementMode === "none"` and `!patient.isScrStable`, while still computing unadjusted `calculatedDose`/`roundedDose` (RRT bypasses `unstableScr`). Mandatory override justification lives on audit/override records (`CalculationLog.overrideJustification` / `ClinicalOverrideJustification`), not as a silent bypass inside `calculateDose`.
  6. **Stateless `HospitalProfileService`:** `packages/engine` is strictly pure (`00_MASTER_PLAN.md` §3.2); replace Dart's mutable `_activeProfile` with an explicit `profile: HospitalProfile = DEFAULT_HOSPITAL_PROFILE` parameter.

## 2. Goal
Assert **100% golden-vector parity** on the expanded `05_safety_engine.jsonl` (`>= 300` vectors from `RW-06R`) in `packages/parity/src/rw07.parity.test.ts`, port all remaining unported safety/governance utilities and assets (`PiiSanitizer`, stateless `HospitalProfileService` + `default_hospital_profile.json` & `ismp_acute_care.json`, `SchemaValidator`, pure `evaluateCart`, and missing `InputValidator`/`HighAlertRegistry` helpers) without rewriting existing domain registries, and establish `clinicalGuarantees.test.ts` + `safetyUtilities.test.ts` (`>= 45` new deterministic & `fast-check` tests) enforcing Rules 3–5 and `DEC-ALLERGY-001`, `DEC-AKI-001`, `DEC-PED-AUDIENCE-001`, `DEC-OVERDOSE-001`, and `notAssessed != NKDA`.

## 3. Exact Files to Create / Touch
- **READ-ONLY (never modify):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`. Do NOT move or rewrite `packages/engine/src/domain/{allergyService,interactionService,highAlertRegistry,drugOntology}.ts` or `packages/engine/src/validators/{safetyCheckEngine,inputValidator}.ts`.
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\schema\src\hospitalProfile.ts` (Zod schemas: `HospitalProfile`, `StockedConcentrations`, `HospitalProtocolLink`, `HighAlertOverride`, `HighAlertListAsset`)
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\schema\src\verificationLedger.ts` (Zod schemas: `VerificationLedger`, `VerificationLedgerEntry`, `DrugLedgerStatus`)
- `c:\Users\turbo\drugph-platform\packages\schema\src\index.ts` (re-export new schemas/types)
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\formulary\data\default_hospital_profile.json` & `ismp_acute_care.json` (synced verbatim from `drugforPh/assets/data/` via exporter or exact copy + SHA-256 check; keep `formularyVersion` drug+neonatal hash unchanged)
- `c:\Users\turbo\drugph-platform\packages\formulary\src\{loader,catalog,index,index.test}.ts` (pure parsers + Node loaders `loadDefaultHospitalProfile`, `loadIsmpAcuteCareList`)
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\piiSanitizer.ts`
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\hospitalProfile.ts` (stateless `HospitalProfileService`, `DEFAULT_HOSPITAL_PROFILE`, `isDrugHighAlertInCatalog`, `isNarrowTherapeuticIndex`, `validateDose`, `validatePositive`)
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\schemaValidator.ts`
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\evaluateCart.ts`
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\safetyUtilities.test.ts`
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\engine\src\safety\clinicalGuarantees.test.ts`
- `c:\Users\turbo\drugph-platform\packages\engine\src\index.ts` (export RW-07 symbols; bump `ENGINE_VERSION = "0.7.0-rw07"`)
- `[NEW]` `c:\Users\turbo\drugph-platform\packages\parity\src\rw07.parity.test.ts`
- `c:\Users\turbo\drugph-platform\docs\TRACEABILITY.md` (and `docs\DIVERGENCES.md` only if a Category `(b)`/`(c)` parity divergence arises)

## 4. Implementation Steps
1. **Verify `RW-06R` Baseline:** Create branch `rw-07-safety-engine`, verify `05_safety_engine.jsonl` has `>= 300` vectors, and confirm `SafetyCheckEngine.evaluateAllergiesDetailed` & `evaluateDrugInteractionsDetailed` in `validators/safetyCheckEngine.ts` match Dart behavior without modifying `safetyCheckEngine.ts`.
2. **Parity Gate (`packages/parity/src/rw07.parity.test.ts`):**
   - Load `05_safety_engine.jsonl` via `loadAllGoldenVectors(VECTORS_DIR)` and assert `vectors.length >= 300`.
   - Partition vectors by `fn` using `describe` / `it.each` blocks covering `SafetyCheckEngine.{validatePatientInputs, evaluateUnassessedInputs, evaluateAllergiesDetailed, evaluateDrugInteractionsDetailed, evaluateMaxDoseAlerts, evaluateRenalAlert}` plus all `RW-06R` domain safety vectors (`AllergyService`, `TherapeuticDuplicationService`, `ClinicalInteractionRegistry`, `HighAlertRegistry`, `InputValidator`). Assert `expectClose(..., 1e-9)` for floats, exact error throwing when `expected.ok === false`, and `TransparentSafetyAlertJsonSchema` / `DoseWarningSchema` parity.
3. **Governance Schemas & Formulary Assets (`packages/schema`, `packages/formulary`):**
   - Define `.strict()` Zod schemas for `HospitalProfile`, `HighAlertListAsset`, and `VerificationLedger`.
   - Sync `default_hospital_profile.json` and `ismp_acute_care.json` into `packages/formulary/data/`; add pure parsers + `loadDefaultHospitalProfile` / `loadIsmpAcuteCareList`; verify 28 ISMP 2024 entries match `HighAlertRegistry.ismpAcuteCare2024` in `packages/formulary/src/index.test.ts`.
4. **Port Remaining Pure Safety Utilities (`packages/engine/src/safety/`):**
   ```ts
   export interface CartAlertItem {
     readonly category: "allergy" | "therapeuticDuplication" | "ddi";
     readonly severity: InteractionSeverity;
     readonly frequency: InteractionFrequency;
     readonly messageEn: string;
     readonly messageTh: string;
     readonly source: string | null;
     readonly pairKey: string;
   }
   export function evaluateCart(input: {
     readonly drugs: readonly Drug[];
     readonly patient?: Patient | null;
   }): readonly CartAlertItem[];
   ```
   - `piiSanitizer.ts`: `pseudonymizePatientId(rawPatientId)` (UTF-8 FNV-1a), `sanitizePromptText(text, opts?)`, `sanitizeJsonValue(value)` dropping `SENSITIVE_INPUT_KEYS` while preserving clinical numerics/booleans.
   - `hospitalProfile.ts`: `DEFAULT_HOSPITAL_PROFILE`, `parseHospitalProfileJson`, `HospitalProfileService` (`isHighAlert`, `isHighAlertRegimen`, `isDrugHighAlertInCatalog`, `isNarrowTherapeuticIndex`, `resolveLiquidConcentrations`, `defaultLiquidConcentrationFor`, `resolveIvReconstitutionMgPerMl` taking optional `profile: HospitalProfile = DEFAULT_HOSPITAL_PROFILE`), plus `validateDose` & `validatePositive` (`input_validator.dart` L194–240).
   - `schemaValidator.ts`: `SchemaValidator` (`validateKnowledgeBase`, `validateDrugEntry`, `validateVerificationLedger`, `validateLedgerEntry`, `isValidThaiMedicalLicense`, pure `isValidIsoDate` without `new Date()`, `isPlaceholderReviewer`, `CANONICAL_RXCUI_BY_INGREDIENT`).
   - `evaluateCart.ts`: Pure port of `PrescriptionCart.evaluateAlerts` & `checkInteractions` (`formatCartWarnings`), sorting by category rank (`0..3`) then `InteractionSeverity` descending (`contraindicated > major > moderate > minor`).
   - Re-export all RW-07 modules from `packages/engine/src/index.ts` (`ENGINE_VERSION = "0.7.0-rw07"`).
5. **Ported Unit, Property (`fast-check`) & Clinical Guarantee Suites:**
   - `safetyUtilities.test.ts`: Port v2 unit tests for `PiiSanitizer`, `HospitalProfile` HAD/stocked overrides, `SchemaValidator` (all KB entries, RxCUI, renal gaps, DailyMed UUID `setid`, Thai license `^(?:ภก\.|ภ\.|ว\.)\s*\d{4,6}$`, leap-year calendar `2024-02-29` vs `2026-02-30`), `evaluateCart` DDI prevalence ranking, and `fast-check` properties (duplication/DDI symmetry, FNV-1a determinism + PII redaction invariants, short strings `len <= 5` never triggering Levenshtein-1 typo match).
   - `clinicalGuarantees.test.ts`: Explicit test blocks for:
     - **Rule 3:** Identical molecule duplication across 100% of formulary drugs + all 5 named same-class pairs (Dual NSAIDs, Dual RAS `ACEI+ARB`, Dual OACs `VKA/DOAC`, Dual Statins, Dual K-sparing) hard-blocked; zero false positives on valid combos (`Paracetamol+Ibuprofen`, `Furosemide+Spironolactone`, `Aspirin+Clopidogrel`, `Enalapril+Amlodipine`).
     - **Rule 4:** All 9 `ClinicalInteractionRegistry` pairs emit `severeInteractionAlert` with severity + mechanism/management text; every `drug.interactions` entry in the catalog and `drug_interactions` in `verified_drug_knowledge_base.json` has non-empty `severity`, `mechanism`, and `management`.
     - **`DEC-ALLERGY-001`:** Exact/intra-class `hard` (`Amoxicillin` -> `Amoxicillin`/`Ampicillin`), inter-class `soft` (`Penicillin` <-> `Cephalosporin`/`Carbapenem`, specific NSAID -> other NSAID), `"NSAID"`/`"เอ็นเสด"` `hard`, Levenshtein-1 `len >= 6` (`"amoxicilin"`, `"warfrin"`) vs `len <= 5` (`"in"`, `"sul"`, `"sulfa"` vs `"insulin"`).
     - **`notAssessed != NKDA`:** `AllergyAssessmentStatus = "notAssessed"` emits `unassessedInputNotice`; `TransparentCalculationInput` omitted status defaults to `"notAssessed"`; `Patient.hepaticImpairment = null` resolves to `"notAssessed"` (`hepaticNotAssessed`), never `"none"`.
     - **`DEC-AKI-001` / `DEC-PED-AUDIENCE-001` / `DEC-OVERDOSE-001`:** `!isScrStable` (`none`) hard-locks (`unstableScr`) while preserving unadjusted `calculatedDose` and override alternatives (RRT bypasses); adult/pediatric mismatches hard-block (`pediatricBlocked` / `populationMismatch`); overdose (`120 kg` Acyclovir, KB `150 mg/kg` Paracetamol) preserves `success: true`, `calculatedDose`, and `roundedDose` with hard/critical alerts.
6. **Update Traceability & Verify:** Update `docs/TRACEABILITY.md` (`RW-07` status and `05_safety_engine.jsonl` row) and run Section 6 commands.

## 5. Acceptance Criteria
- [ ] `packages/parity/src/rw07.parity.test.ts` passes **100%** of `05_safety_engine.jsonl` (`>= 300` golden vectors from `RW-06R`, `0` unapproved divergences).
- [ ] `PiiSanitizer`, stateless `HospitalProfileService` (+ `default_hospital_profile.json` & `ismp_acute_care.json`), `SchemaValidator`, `evaluateCart`, and missing `InputValidator`/`HighAlertRegistry` helpers are ported, exported in `packages/engine/src/index.ts`, and `ENGINE_VERSION` is `"0.7.0-rw07"`.
- [ ] `clinicalGuarantees.test.ts` and `safetyUtilities.test.ts` pass **`>= 45`** new deterministic unit & `fast-check` property tests covering Rules 3–5, `DEC-ALLERGY-001`, `notAssessed` vs NKDA, `DEC-AKI-001`, `DEC-PED-AUDIENCE-001`, and `DEC-OVERDOSE-001`.
- [ ] Existing `RW-03`–`RW-06` parity (`1,972`+ vectors) and all ESLint guardrails pass with `0` `any`, `0` `as` assertions, `0` `new Date()`/`Math.round`/`toFixed` violations in `packages/engine`.
- [ ] `docs/TRACEABILITY.md` updated and `pnpm.cmd verify` exits `0`.

## 6. Automated Verification Commands
```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd --filter @drugph/schema typecheck; pnpm.cmd --filter @drugph/schema lint; pnpm.cmd --filter @drugph/schema test
pnpm.cmd --filter @drugph/formulary typecheck; pnpm.cmd --filter @drugph/formulary lint; pnpm.cmd --filter @drugph/formulary test
pnpm.cmd --filter @drugph/engine typecheck; pnpm.cmd --filter @drugph/engine lint; pnpm.cmd --filter @drugph/engine test
pnpm.cmd --filter @drugph/parity typecheck; pnpm.cmd --filter @drugph/parity lint
pnpm.cmd test:parity
pnpm.cmd test:guardrails
pnpm.cmd verify
```

## 7. Forbidden Actions
- Do NOT modify `c:\Users\turbo\drugforPh\lib\**` or `c:\Users\turbo\drugforPh\assets\**` (READ-ONLY Oracle).
- Do NOT move or rewrite existing working domain registries (`allergyService.ts`, `interactionService.ts`, `highAlertRegistry.ts`, `drugOntology.ts`, `safetyCheckEngine.ts`, `inputValidator.ts`).
- Do NOT manually edit `packages/parity/vectors/*.jsonl` to make tests pass (`00_MASTER_PLAN.md` §4.2.4).
- Do NOT alter clinical thresholds, allergy/DDI rules, warning copy, or rounding (`Port ≠ Improve`, §4.1); log Category `(b)`/`(c)` mismatches to `docs/DIVERGENCES.md` and stop to ask.
- Do NOT coerce `notAssessed` allergy or `null` hepatic impairment to NKDA / `"none"`.
- Do NOT block, hide, or zero `calculatedDose`/`roundedDose` on overdose (`DEC-OVERDOSE-001`, Rule 5).
- Do NOT use `any`, `as` casts on clinical data, `!`, `new Date()`, `Math.round`, `toFixed`, `toPrecision`, or mutable global state in `packages/engine`.
- Do NOT run bare `pnpm` in PowerShell; always use `pnpm.cmd`.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)
````text
คุณคือ Senior TypeScript / Clinical Software Engineer ที่กำลังทำ Work Package RW-07 (Safety Engine Parity, Cart Evaluation & Clinical Guarantees) สำหรับโปรเจกต์ Drugph v3

ก่อนลงมือเขียนโค้ด ให้อ่านไฟล์เหล่านี้ให้ครบตามลำดับ:
1. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md (กติกาหลัก §4.1–4.6)
2. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-07_safety_engine.md (ไฟล์นี้)
3. c:\Users\turbo\drugforPh\AGENTS.md (กฎเหล็ก 5 ข้อ) และ DECISIONS.md (DEC-ALLERGY-001, DEC-AKI-001, DEC-PED-AUDIENCE-001, DEC-OVERDOSE-001)
4. ไฟล์ Oracle (READ-ONLY): pii_sanitizer.dart, schema_validator.dart, hospital_profile.dart, hospital_profile_service.dart, high_alert_registry.dart, prescription_cart.dart, safety_check_engine.dart, input_validator.dart และ test ที่ระบุใน Section 1
5. โค้ด TS ที่มีอยู่แล้วใน c:\Users\turbo\drugph-platform\packages\engine\src\{domain,validators,orchestrator} และ packages\parity\src\

เป้าหมาย: ทำให้ 05_safety_engine.jsonl (>= 300 vectors จาก RW-06R) ผ่าน parity 100% ใน packages/parity/src/rw07.parity.test.ts, พอร์ต utility ที่ยังขาด (PiiSanitizer, stateless HospitalProfileService + default_hospital_profile.json / ismp_acute_care.json, SchemaValidator, pure evaluateCart, validateDose/validatePositive, HighAlertOverride/catalog/NTI helpers) ลง packages/engine/src/safety/ และเพิ่ม safetyUtilities.test.ts + clinicalGuarantees.test.ts (>= 45 tests)

กฎเหล็กที่ห้ามละเมิด:
- Parity Gate & Port ≠ Improve: ห้ามแก้ golden vector และห้ามเปลี่ยนตัวเลข/เกณฑ์/ข้อความทางคลินิกจาก Oracle
- ห้ามย้ายหรือเขียนทับ domain registries เดิม (allergyService.ts, interactionService.ts, highAlertRegistry.ts, drugOntology.ts, safetyCheckEngine.ts, inputValidator.ts)
- Numeric & Guardrails: ปัดเศษผ่าน roundDecimal/formatDartDouble เท่านั้น, ห้ามใช้ any, as กับข้อมูลคลินิก, !, new Date(), Math.round, toFixed หรือ global mutable state ใน packages/engine (ใช้ Pure Gregorian math ใน isValidIsoDate และ Math.imul สำหรับ FNV-1a)
- Clinical Guarantees: ห้ามตีความ notAssessed เป็น NKDA/normal; Non-Blocking Overdose ต้องคง calculatedDose และ roundedDose เสมอ; Dual NSAIDs / Dual RAS / Dual OAC / Dual Statins / Dual K-sparing ต้อง hard-block 100%
- ใน PowerShell ต้องใช้ pnpm.cmd เสมอ (ห้ามใช้ pnpm ตรง ๆ เพราะ execution policy)

ขั้นตอนย่อ:
1. สร้าง branch rw-07-safety-engine และตรวจว่า 05_safety_engine.jsonl มี >= 300 vectors
2. สร้าง packages/parity/src/rw07.parity.test.ts (ใช้ it.each / describe แยกตาม fn)
3. เพิ่ม Zod schemas ใน packages/schema + โหลด default_hospital_profile.json และ ismp_acute_care.json ใน packages/formulary
4. พอร์ต piiSanitizer.ts, hospitalProfile.ts, schemaValidator.ts, evaluateCart.ts ลง packages/engine/src/safety/ และ export ใน index.ts (ENGINE_VERSION = "0.7.0-rw07")
5. เขียน safetyUtilities.test.ts (รวม fast-check) + clinicalGuarantees.test.ts และอัปเดต docs/TRACEABILITY.md

เงื่อนไขหยุดถาม (Stop & Ask):
- ถ้า parity ไม่ตรงแบบ (b) Oracle bug หรือ (c) intentional divergence → บันทึกลง docs/DIVERGENCES.md แล้วหยุดถามผู้ใช้ทันที
- ถ้า 05_safety_engine.jsonl ยังมี < 300 vectors (RW-06R ยังไม่เสร็จ) หรือพบ TODO(clinical-source) → หยุดถามผู้ใช้ก่อน

Definition of Done: รันคำสั่งใน Section 6 ทั้งหมดด้วย pnpm.cmd ใน c:\Users\turbo\drugph-platform, ผ่าน 100% พร้อมแนบผล output จริงทั้งหมดในรายงานสรุป
````
