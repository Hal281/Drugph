# RW-06R: Parity Hardening & Full Catalog Export (123 Drugs)

> **Phase:** 2R (Parity Hardening) | **Depends on:** RW-06 (merged to main) | **Estimated effort:** 2-3 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

After RW-06 (`0.6.0-rw06`, `1,972 / 2,056` asserted vectors), four structural parity gaps remain: (1) only `DrugDatabase.allDrugs` (`119`) was exported, omitting `archivedSpecialtyDrugs` (`4`: `carboplatin`, `methotrexate`, `tacrolimus`, `mycophenolate` — leaving `doseRules.ts` `carboplatin_severe_renal_advisory` untested against formulary data); (2) `36 / 96` functions in `01`–`04` have `<= 3` vectors (plus several pure exported functions with `0` direct vectors); (3) `05_safety_engine.jsonl` (`84` vectors) is not asserted by any parity test and lacks direct vectors for `TherapeuticDuplicationService`, `ClinicalInteractionRegistry`, `AllergyService`, and `HighAlertRegistry`; and (4) rounded/practical numeric fields (`roundedDose`, `volumeMl`, `teaspoons`, `vialDrawVolumeMl`, `dripRateDropsPerMin`, `roundToNearestStrength`, `roundHalfAwayFromZero`, neonatal practical fields) use `expectClose(1e-9)` instead of exact equality (`toBe`), and no search golden suite exists ahead of RW-09.

| Oracle Dart File | Lines | Key Symbols & Line Ranges |
|---|---:|---|
| [drug_database.dart](file:///c:/Users/turbo/drugforPh/lib/data/drug_database.dart#L30-L142) | 142 | `allDrugs` (119, `#L34-L50`), `archivedSpecialtyDrugs` (4, `#L55-L58`), `allCatalogDrugs` (123, `#L62-L65`), `findById` (`#L80-L88`), `search`/`searchDetailed` (`#L107-L122`), `searchAllCatalogDetailed` (`#L126-L136`) |
| [chemotherapy.dart](file:///c:/Users/turbo/drugforPh/lib/data/drugs/chemotherapy.dart#L3-L140) | 141 | `carboplatin` (`#L4-L73`, `carboplatin_severe_renal_advisory` `#L15-L58`), `methotrexate` (`#L74-L139`) |
| [nephrology.dart](file:///c:/Users/turbo/drugforPh/lib/data/drugs/nephrology.dart#L168-L233) | 233 | `immunosuppressants`: `tacrolimus` (`#L169-L209`), `mycophenolate` (`#L210-L232`) |
| [drug_tier_registry.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/drug_tier_registry.dart#L4-L81) | 81 | `coreDrugIds` (34), `referenceOnlyDrugIds` (4), `extended` (85) |
| [drug_search_engine.dart](file:///c:/Users/turbo/drugforPh/lib/data/drug_search_engine.dart#L22-L1004) | 1004 | `MatchedReasonType` 10-tier weights (`#L22-L62`), `DrugSearchIndex.search` (`#L295-L704`), `normalize` (`#L736-L741`), `calculateLevenshtein` (`#L749-L811`), `_clinicalIndicationSynonyms` (`#L815-L910`), `_thaiCategoryMap`/`_thaiDrugClassMap` (`#L913-L1003`) |
| [unit_converter.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/unit_converter.dart#L14-L280) | 280 | `UnitConverter` conversions, `mlToTeaspoons` (`#L52-L57`), `formatTeaspoons` (`#L70-L77`), `dosesPerDay` (`#L210-L279`) |
| [bsa_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/bsa_calculator.dart#L23-L122) | 122 | `mosteller` (`#L34`), `dubois` (`#L48`), `haycock` (`#L66`), `_validateInputs` (`#L100-L121`: `<=0`, `>300`, `>500`) |
| [weight_based_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/weight_based_calculator.dart#L20-L226) | 226 | `idealBodyWeight` (10 kg floor `#L50-L52`), `adjustedBodyWeight` (`#L70-L95`), `isObese` (`1.2×IBW`), `calvertFormula` (GFR cap `125.0`, `#L211-L225`) |
| [renal_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/renal_calculator.dart#L42-L306) | 306 | `selectCockcroftGaultWeight` (`#L59-L121`), `cockcroftGault` (`#L148-L181`), `bedsideSchwartz` (`#L195-L214`), `ckdEpi2021` (`age < 18` throw `#L245`) |
| [child_pugh_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/child_pugh_calculator.dart#L137-L306) | 306 | `scoreBilirubin` (`2.0`/`3.0`), `scoreAlbumin` (`3.5`/`2.8`), `scoreInr` (`1.7`/`2.3`), `classifyScore` (`6`/`9`), `_validateInputs` (`#L275-L305`) |
| [dose_rounder.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/dose_rounder.dart#L17-L75) | 75 | `roundToNearestStrength` (`#L26-L74`: `step = smallest/2`, `toStringAsFixed(4)`, `maxDeviation + 1e-9`) |
| [dose_checker.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/dose_checker.dart#L19-L277) | 277 | `checkDose`, `checkInfusionRate`, `checkRenalAdjustment`, `highAlertWarning` |
| [iv_rate_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/iv_rate_calculator.dart#L18-L369) | 369 | `calculateInfusionMlPerHour` (`#L25-L81`), `dripRateDropsPerMin` (`#L122-L138`), `vialsCount` (`#L185-L198`), `vialDrawVolume`, unit-rate converters |
| [transparent_dosage_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/transparent_dosage_calculator.dart#L21-L528) | 528 | `calculate` (`#L28-L482`), `roundHalfAwayFromZero` (`#L487-L497`, `1e-12` eps), `recommendDispensingDevice` (`#L500-L512`) |
| [tdm_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/tdm_calculator.dart#L19-L655) | 810 | `VancomycinVdModel`, `generateSteadyStateProfile`, `analyzeTwoPointSawchukZaske`, `evaluateHartfordNomogram` (`6–14 hr` `#L559-L654`) |
| [specialized_dosing_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/specialized_dosing_calculator.dart#L12-L1027) | 1027 | `evaluateVancomycinAuc`, `evaluateHartfordNomogram`, `evaluatePhenytoin` (Winter-Tozer `CrCl<20` vs Sheiner-Tozer), `checkNtiSafety`, `calculateVasoactiveInfusion` |
| [neonatal_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart#L112-L322) | 322 | `microVolumeThresholdMl = 0.05` (`#L116`), `calculate` (`#L136-L184`), `validateInput` (`#L200-L225`), `NeonatalBandValidator` (`#L237-L322`) |
| [pharmacist_calculator.dart](file:///c:/Users/turbo/drugforPh/lib/core/calculators/pharmacist_calculator.dart#L19-L1727) | 1727 | `calculateDose` (`#L24-L1476`: referenceOnly gate `#L38-L57`, RRT `#L421-L484`, SCr `#L507-L597`, rounding/IV `#L1107-L1354`), `verifyOrder` (`#L1479-L1726`) |
| [safety_check_engine.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/safety_check_engine.dart#L44-L858) | 858 | `evaluateAllergiesDetailed`, `evaluateDrugInteractionsDetailed`, `_isAsciiTypoMatch` (`len >= 6`, `lev <= 1`, same 1st char `#L799-L807`) |
| [therapeutic_duplication.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/therapeutic_duplication.dart#L7-L451) | 451 | `TherapeuticDuplicationService.checkDuplication` (17 classes `#L7-L257`), `ClinicalInteractionRegistry.checkInteractions` (9 DDI pairs `#L260-L451`) |
| [allergy.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/allergy.dart#L52-L631) | 631 | `_allergenSynonymMap` (`#L56-L203`), `_moleculeClassMap` (`#L221-L277`), `evaluateAllergies` (`#L336-L630`) |
| [high_alert_registry.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/high_alert_registry.dart#L44-L355) | 355 | `ismpAcuteCare2024` (28 route-aware entries `#L66-L275`), `isHighAlert` (`#L300-L324`), `narrowTherapeuticIndexDrugIds` (11 `#L51-L63`) |

- **Clinical Decisions (`DECISIONS.md`):** `DEC-OVERDOSE-001`, `DEC-PED-AUDIENCE-001`, `DEC-ALLERGY-001`, `DEC-AKI-001`, `DEC-RENAL-001`, `DEC-RENAL-002`, `DEC-CAP-001`, `DEC-TITR-001`.
- **Related v2 Tests:** `test/drug_list_curation_test.dart`, `test/data/drug_search_test.dart`, `test/challenger_m2_duplication_safety_test.dart`, `test/therapeutic_duplication_and_ddi_test.dart`, `test/core/empirical_adversarial_p3_test.dart`, `test/core/challenger_m13_oracle_test.dart`.
- **Verified Gotchas:**
  1. **Catalog count is 123 (`119` active + `4` archived):** `Drug` in Dart has no `archivedSpecialty` field; membership is determined solely by `DrugDatabase.allDrugs` vs `DrugDatabase.archivedSpecialtyDrugs`.
  2. **`DoseRounder` & rounding ties:** `num.toStringAsFixed` in Dart uses IEEE-754 binary float rounding (`1.005` -> `"1.00"`), whereas `TransparentDosageCalculator.roundHalfAwayFromZero` adds `1e-12` epsilon, and `DoseRounder` uses `.round()` + `toStringAsFixed(4)`. Include tie probes (`0.125`, `2.675`, `1.005`, `-0.125`, `x.5`).
  3. **Rounded vs raw-division fields:** `roundedDose` (`DoseRounder`), `vialsNeeded` (`Math.ceil`), `TransparentDosageCalculator.{roundHalfAwayFromZero, practical_volume_ml, raw_unclipped_practical_volume_ml}`, and `NeonatalCalculator.{doseMin, doseMax, volumeMin.practicalVolumeMl, volumeMax.practicalVolumeMl}` are explicitly rounded/integer. Conversely, in `PharmacistCalculator` (`#L1225-L1324`), `volumeMl`, `teaspoons`, `vialDrawVolumeMl`, and `dripRateDropsPerMin` are IEEE-754 float64 divisions (`doseMg / conc`, `volumeMl / 5.0`, `(volumeMl * dropFactor) / timeMinutes`). Tightening these to `.toBe` works when both V8 and Dart VM share identical arithmetic, EXCEPT if a `bsaBased`/`gfrBased` unrounded path (`roundedDose === null`) differs by 1 ULP from `Math.pow`/`Math.sqrt` (`libm`); if that occurs on any new vector, **STOP and classify** per `00_MASTER_PLAN.md §4.2` rather than loosening tolerances silently.
  4. **`parity.test.ts` coupling:** `packages/parity/src/parity.test.ts:42-43` currently hardcodes `drugDatabaseCount === 119` and `manifest.files.length === 6`; `packages/formulary/src/index.ts:5` hardcodes `EXPECTED_FORMULARY_DRUG_COUNT = 119`.
  5. **Search exclusion:** `DrugSearchEngine` itself has no archive filter; `DrugDatabase.search` passes `allDrugs` (119), while `searchAllCatalogDetailed` passes `allCatalogDrugs` (123).

## 2. Goal

Upgrade the formulary pipeline to export and validate all **123** `DrugDatabase.allCatalogDrugs` (with `catalogStatus: "active" | "archivedSpecialty"` and `FormularyCatalog.activeDrugs()`), deepen the Oracle golden vector suites so **every pure calculator function has >= 25 vectors**, `05_safety_engine.jsonl` has **>= 300 vectors** (fully asserted in parity), `06_pharmacist_orchestrator.jsonl` has **>= 3,000 vectors** across all 123 drugs, and `07_search.jsonl` has **>= 150 vectors** for RW-09, enforce coverage with `vectorCoverage.test.ts`, tighten rounded/display parity assertions to exact `toBe`, and run the entire parity suite with per-vector failure reporting in **< 60 s**.

## 3. Exact Files to Create / Touch

- **READ-ONLY (DO NOT MODIFY):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `c:\Users\turbo\drugforPh\test\**`
- **Target repo (`c:\Users\turbo\drugph-platform`):**
  - `packages/schema/src/enums.ts` (add `CatalogStatusSchema = z.enum(["active", "archivedSpecialty"])`)
  - `packages/schema/src/drug.ts` & `packages/schema/src/index.ts` (add `catalogStatus: CatalogStatusSchema` to `DrugSchema` and export type)
  - `tools/formulary-exporter/export_formulary.dart` (iterate `DrugDatabase.allCatalogDrugs`, serialize `catalogStatus`, update counts to 123)
  - `packages/formulary/src/catalog.ts`, `packages/formulary/src/index.ts`, `packages/formulary/src/index.test.ts` (`EXPECTED_FORMULARY_DRUG_COUNT = 123`, `activeDrugs()`, `archivedSpecialtyDrugs()`, `listDrugs()` over 123, `findDrugById()` over all 123, tier assertions `34 core / 85 extended / 4 referenceOnly`)
  - `packages/formulary/data/drugs/{carboplatin,methotrexate,tacrolimus,mycophenolate}.json` [NEW], `packages/formulary/data/drugs/*.json` (re-exported with `catalogStatus`), `packages/formulary/data/manifest.json`
  - `tools/oracle-exporter/src/canonical_json.dart` (add deterministic seeded PRNG helper, e.g. `math.Random(0x52573036)` / fixed seed `20261130`, zero `Random()` without seed)
  - `tools/oracle-exporter/src/{unit_and_body,renal_and_hepatic,dosing_iv,tdm_specialized_neonatal,safety,pharmacist_orchestrator}_vectors.dart`
  - [NEW] `tools/oracle-exporter/src/search_vectors.dart` & `tools/oracle-exporter/export_vectors.dart` (emit `07_search.jsonl`, set `drugDatabaseCount = DrugDatabase.allCatalogDrugs.length`)
  - `packages/parity/vectors/{01_unit_and_body,02_renal_and_hepatic,03_dosing_and_iv,04_tdm_specialized_neonatal,05_safety_engine,06_pharmacist_orchestrator}.jsonl`, [NEW] `packages/parity/vectors/07_search.jsonl`, `packages/parity/vectors/manifest.json`
  - `packages/parity/src/{parity.test.ts,rw03.parity.test.ts,rw04.parity.test.ts,rw05.parity.test.ts,rw06.parity.test.ts}`
  - [NEW] `packages/parity/src/rw05_safety.parity.test.ts` (asserts all `>= 300` vectors in `05_safety_engine.jsonl`)
  - [NEW] `packages/parity/src/vectorCoverage.test.ts`
  - `docs/TRACEABILITY.md` (update `formularyVersion`, `123` drugs, vector counts per suite/fn, RW-06R status) and `docs/DIVERGENCES.md` (only if class (b)/(c) discovered)

## 4. Implementation Steps

1. **Schema & 123-Drug Formulary Export (`@drugph/schema`, `@drugph/formulary`, `export_formulary.dart`):**
   - Add `CatalogStatusSchema = z.enum(["active", "archivedSpecialty"])` in `packages/schema/src/enums.ts` and `catalogStatus: CatalogStatusSchema` to `DrugSchema` in `packages/schema/src/drug.ts`.
   - In `tools/formulary-exporter/export_formulary.dart`, build an `activeIds` set from `DrugDatabase.allDrugs`, iterate `DrugDatabase.allCatalogDrugs` sorted by `id`, and emit `'catalogStatus': activeIds.contains(d.id) ? 'active' : 'archivedSpecialty'`.
   - In `packages/formulary/src/catalog.ts`, add `activeDrugs(): readonly Drug[]` (`this.drugs.filter(d => d.catalogStatus === "active")`, returning 119) and `archivedSpecialtyDrugs(): readonly Drug[]` (returning 4); keep `findDrugById(id)` searching all 123 drugs and `listDrugs()` returning all 123 drugs. Update `EXPECTED_FORMULARY_DRUG_COUNT = 123` in `packages/formulary/src/index.ts` and assert `34` core / `85` extended / `4` referenceOnly / `119` active / `4` archived in `packages/formulary/src/index.test.ts`.
2. **Deterministic Seeded PRNG & Pure Calculator Deepening (`01`–`04`, `>= 25` vectors/fn):**
   - In `tools/oracle-exporter/src/canonical_json.dart`, add a fixed-seed PRNG wrapper (`SeededRng(20261130)`) with helper `range(min, max)`.
   - Enumerate all Dart branches (`+-epsilon` around every cutoff, invalid/non-finite inputs, and rounding ties `0.125`, `2.675`, `1.005`, `-0.125`, `x.5`, `0.045`, `0.055`) plus seeded clinical-range draws so **every** pure calculator function in `01`–`04` (including all 36 existing `<= 3`-vector functions and missing pure exports like `BsaCalculator.{mosteller,dubois,haycock}`, `TdmCalculator.{calculateVd, calculateAminoglycosideVd, generateSteadyStateProfile}`, `SpecializedDosingCalculator.{calculateDevineIbw, calculateAdjBw04, selectAminoglycosideDosingWeight, selectWeightForSpecialPopulations, getStandardConcentrationMcgPerMl, recommendVancomycinDoseForTargetAuc, calculatePhenytoinDoseForTargetCss}`, `NeonatalCalculator.{validateInput, matchingBands, volumeFor, matchBand}`, `InputValidator.validatePatientInputs`, `checkPopulationApplicability`, `DrugOntology`, `DrugTierRegistry`) has **`>= 25` vectors**.
   - Key branch boundaries to include: `idealBodyWeight` `60.0 in` (`152.4 cm`) & `10 kg` floor; `isObese` `1.20×IBW +- 1e-4`; `calvertFormula` `GFR 125.0 +- 1e-4`; `ckdEpi2021` `age 17/18`, `scr 0.7/0.9 +- 1e-4`; `ChildPugh` `2.0/3.0`, `2.8/3.5`, `1.7/2.3`, scores `5,6,7,9,10,15`; `DoseRounder` exact-match vs half-step vs `maxDeviation +- 1e-6`, tie `x.5`, unsplittable; `roundHalfAwayFromZero` ties; `recommendDispensingDevice` `1.0/5.0/10.0/20.0 +- 0.01`; `Hartford` `6.0/14.0 hr +- 0.01` & Amikacin `/2`; `Phenytoin` `CrCl 20 +- 0.1`, `alb 3.5/10.0 +- 0.1`, `dose >= Vmax`; `Neonatal` `PNA 0/7/8/28/29`, `GA 22/34/35/44`, `weight 0.4/1.2/2.0/6.0`, `<0.05 mL`.
3. **Safety Suite Expansion (`05_safety_engine.jsonl`, `>= 300` vectors) & Parity Wiring:**
   - Extend `tools/oracle-exporter/src/safety_vectors.dart` to `>= 300` vectors covering:
     - `SafetyCheckEngine`: Levenshtein ASCII typo boundary (`len = 5` e.g. `"sulfa"`/`"morph"` rejected vs `len = 6` e.g. `"amoxil"`/`"penici"` vs mismatched first char), stop words, non-finite inputs, unassessed states, max dose & renal alerts.
     - `TherapeuticDuplicationService.checkDuplication`: all **17** duplication classes (positive pairs + negative cross-class controls + identical self-match).
     - `ClinicalInteractionRegistry.checkInteractions`: all **9** DDI pairs tested in **both directions** (`A` with active `B`, and `B` with active `A`) + non-interacting controls (e.g. `Azithromycin + Rosuvastatin`).
     - `AllergyService.evaluateAllergies`: EN/TH/brand synonym matrix (e.g. `Ponstan`, `Voltaren`, `พาราเซตามอล`, `เอ็นเสด`, `Amoxicillin 500mg`), direct molecule (`hard`), intra-class (`hard`), inter-class cross-reactivity (`soft`), unrecognized (`info`), NKDA/empty.
     - `HighAlertRegistry.isHighAlert`: route-aware positive/negative probes across all **28** ISMP entries (e.g. `epinephrine` IV/IO true vs IM false, `midazolam` IV/PO true vs IM false, `potassium_chloride` IV true vs PO false, `carboplatin` & `methotrexate` all true).
   - Create `packages/parity/src/rw05_safety.parity.test.ts` asserting 100% of `05_safety_engine.jsonl` against `SafetyCheckEngine`, `TherapeuticDuplicationService`, `ClinicalInteractionRegistry`, `AllergyService`, and `HighAlertRegistry`.
4. **Orchestrator Deepening (`06_pharmacist_orchestrator.jsonl`, `>= 3,000` vectors):**
   - Update `tools/oracle-exporter/src/pharmacist_orchestrator_vectors.dart` to iterate **`DrugDatabase.allCatalogDrugs`** (**123** drugs, including `carboplatin` `calvert` + `carboplatin_severe_renal_advisory`, `methotrexate` weekly banner, `tacrolimus`, `mycophenolate`).
   - Run **every drug × every regimen index × >= 14 clinical archetypes**: (1) `neonate` (`0.02y, 3.2kg`), (2) `infant_3kg` (`0.2y, 3kg`), (3) `infant_10kg` (`0.8y, 10kg`), (4) `child_20kg` (`6y, 20kg`), (5) `adolescent` (`14y, 50kg`), (6) `adult_50kg`, (7) `adult_70kg`, (8) `obese_120kg` (`>=120% IBW`), (9) `elderly_low_scr` (`78y, SCr 0.4`), (10) `crcl_lt10`, (11) `crcl_10_30`, (12) `crcl_30_60`, (13) `crcl_gt90`, (14) `aki_unstable_scr`, (15) `missing_scr_not_assessed`, (16) `rrt_ihd`/`rrt_crrt`/`rrt_capd`, (17) `allergy_profiles` (`direct`, `class`, `cross`, `notAssessed`), plus `verifyOrder` probes -> **`>= 3,000` vectors**.
5. **Search Suite Export (`07_search.jsonl`, `>= 150` vectors, asserted in RW-09):**
   - Create `tools/oracle-exporter/src/search_vectors.dart` calling `DrugDatabase.searchDetailed` (active 119) and `DrugDatabase.searchAllCatalogDetailed` (123) across `>= 150` queries: exact generic, exact brand, prefix generic/brand, Thai name, substring, drug class/TH category, clinical indication synonyms, fuzzy Levenshtein (`dist 1, 2, 3`, `len 3 vs 4`), empty/whitespace, regex metacharacters, `categoryFilter`, `limit`, and archived exclusion (`carboplatin`, `methotrexate`, `tacrolimus`, `mycophenolate` absent from `searchDetailed`, present in `searchAllCatalogDetailed`). Expected payload: `{ rankedIds, topScore, topMatchedType }`.
   - Register `07_search.jsonl` in `export_vectors.dart` and `vectors/manifest.json`; update `packages/parity/src/parity.test.ts` (`files` length `7`, `drugDatabaseCount = 123`); note in `parity.test.ts` that `07_search.jsonl` execution parity is deferred to RW-09 (`describe.todo`).
6. **Coverage Gate, Exact `toBe` Tightening, & Per-Vector Failure Reporting:**
   - Create `packages/parity/src/vectorCoverage.test.ts` loading `vectors/manifest.json` and asserting minimum counts per `fn` (`>= 25` for every pure calculator function, `>= 3,000` for `06_pharmacist_orchestrator`, `>= 300` for `05_safety_engine`, `>= 150` for `07_search`).
   - In `rw03`–`rw06.parity.test.ts`, replace `expectClose` with `expect(actual).toBe(expected)` on rounded/integer/display fields: `DoseRounder.roundToNearestStrength`, `TransparentDosageCalculator.roundHalfAwayFromZero`, `practical_volume_ml`, `raw_unclipped_practical_volume_ml`, `NeonatalCalculator` `doseMin`/`doseMax`/`practicalVolumeMl`, `PharmacistCalculator` `roundedDose`, `volumeMl`, `teaspoons`, `vialsNeeded`, `vialDrawVolumeMl`, `dripRateDropsPerMin`, `infusionResult.dripRateDropsPerMin`, and all string/display fields; keep raw continuous values (`bsaM2`, `crclMlMin`, `eGfrMlMin`, `ibwKg`, `adjBwKg`, `calculatedDose`, `dailyDose`, `auc24`, PK concentrations) at `expectClose(..., 1e-9)`.
   - Refactor `rw03`–`rw06` & `rw05_safety` loops into `it.each` or per-drug / per-function `describe` + `it` blocks including `vec.id` in test titles and failure messages, verifying total `pnpm.cmd test:parity` execution stays **< 60 s**.
7. **Determinism & Divergence Audit:**
   - Export both formulary and vectors twice (`pnpm.cmd formulary:export` & `pnpm.cmd oracle:export`) and assert **identical SHA-256** across runs.
   - Classify any mismatch strictly per `00_MASTER_PLAN.md §4.2` (`(a)` fix TS, `(b)`/`(c)` record `DIV-xxx` in `docs/DIVERGENCES.md` and **STOP** to ask user). Update `docs/TRACEABILITY.md` with new `formularyVersion`, `123` drugs, and per-function vector counts.

## 5. Acceptance Criteria

- [ ] `DrugDatabase.allCatalogDrugs` (**123** drugs: `119` `active` + `4` `archivedSpecialty`) exported to `packages/formulary/data/` with `catalogStatus`, lossless canonical JSON round-trip SHA-256 verified, and `EXPECTED_FORMULARY_DRUG_COUNT = 123`.
- [ ] `FormularyCatalog.activeDrugs()` returns 119 active drugs; `findDrugById()` resolves all 123 drugs (including `carboplatin`, `methotrexate`, `tacrolimus`, `mycophenolate`).
- [ ] Every pure calculator function has `>= 25` golden vectors; `05_safety_engine.jsonl` has `>= 300` vectors (100% asserted); `06_pharmacist_orchestrator.jsonl` has `>= 3,000` vectors (100% asserted across all 123 drugs); `07_search.jsonl` has `>= 150` vectors.
- [ ] `packages/parity/src/vectorCoverage.test.ts` enforces all minimum counts and passes.
- [ ] Rounded/display fields (`roundedDose`, `volumeMl`, `teaspoons`, `vialsNeeded`, `vialDrawVolumeMl`, `dripRateDropsPerMin`, `roundToNearestStrength`, `roundHalfAwayFromZero`, `practical_volume_ml`, neonatal `doseMin`/`doseMax`/`practicalVolumeMl`, and all strings) pass exact `.toBe` assertions; raw continuous fields pass `expectClose(..., 1e-9)`.
- [ ] Failures report exact `vec.id`; `pnpm.cmd test:parity` completes in `< 60 s`.
- [ ] Running `pnpm.cmd formulary:export` and `pnpm.cmd oracle:export` twice produces identical SHA-256 checksums in `manifest.json`.
- [ ] `pnpm.cmd verify` passes 100%, `docs/TRACEABILITY.md` is updated with new `formularyVersion`, and `git -C c:\Users\turbo\drugforPh diff oracle-v2-final -- lib assets` is empty.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd formulary:export
pnpm.cmd oracle:export
# Determinism proof: capture manifest SHA-256s, re-export, and verify identical hashes
(Get-FileHash packages/formulary/data/manifest.json, packages/parity/vectors/manifest.json).Hash
pnpm.cmd formulary:export
pnpm.cmd oracle:export
(Get-FileHash packages/formulary/data/manifest.json, packages/parity/vectors/manifest.json).Hash
pnpm.cmd test:parity
pnpm.cmd verify
git -C c:\Users\turbo\drugforPh diff oracle-v2-final -- lib assets
```

## 7. Forbidden Actions

- **NEVER** modify `c:\Users\turbo\drugforPh\lib\`, `assets\`, or `test\`.
- **NEVER** hand-edit golden vector `.jsonl` files or drug `.json` files — generate them exclusively via `pnpm.cmd oracle:export` and `pnpm.cmd formulary:export`.
- **NEVER** use unseeded `Random()` in `tools/oracle-exporter/` or `Math.random()` / `Date` in `packages/engine/`.
- **NEVER** call `Math.round`, `.toFixed`, or `.toPrecision` outside `packages/engine/src/numeric/round.ts`, or use `any` / `@ts-ignore` / `!` / clinical `as` casts.
- **NEVER** suppress a parity failure by loosening tolerances or modifying Oracle expectations; stop and ask on class `(b)` or `(c)` mismatches (`00_MASTER_PLAN.md §4.2`).

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)

````text
คุณคือ Senior TypeScript/Clinical Software Engineer ที่รับผิดชอบงาน RW-06R: Parity Hardening & Full Catalog Export (123 Drugs) ใน repo `c:\Users\turbo\drugph-platform`

ก่อนเริ่มแก้ไขโค้ด ให้คุณอ่านไฟล์ต่อไปนี้ให้ครบ:
1. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md` (กฎเหล็ก §4.1-4.6)
2. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-06R_parity_hardening.md`
3. `c:\Users\turbo\drugforPh\AGENTS.md`
4. Oracle Dart (READ-ONLY): `lib/data/drug_database.dart`, `lib/data/drugs/{chemotherapy,nephrology}.dart`, `lib/data/drug_search_engine.dart`, `lib/core/calculators/*.dart`, `lib/core/validators/safety_check_engine.dart`, `lib/core/models/{therapeutic_duplication,allergy}.dart`, `lib/core/domain/high_alert_registry.dart`
5. TS & Exporters ใน `drugph-platform`: `tools/formulary-exporter/export_formulary.dart`, `tools/oracle-exporter/{export_vectors.dart,src/*.dart}`, `packages/schema/src/{drug,enums}.ts`, `packages/formulary/src/{catalog,index,loader}.ts`, `packages/parity/src/{parity.test.ts,rw03..rw06.parity.test.ts}`, `docs/TRACEABILITY.md`

เป้าหมาย: ขยายการ export ให้ครบทั้ง 123 ยา (`allCatalogDrugs`: 119 `active` + 4 `archivedSpecialty`) พร้อม `catalogStatus` และ `activeDrugs()`, เพิ่ม golden vectors จนทุก pure calculator มี >= 25 vectors (รวม branch +-epsilon, seeded PRNG, rounding ties), `05_safety_engine.jsonl` >= 300 vectors พร้อม parity test จริง, `06_pharmacist_orchestrator.jsonl` >= 3,000 vectors, `07_search.jsonl` >= 150 vectors (สำหรับ RW-09), สร้าง `vectorCoverage.test.ts`, เปลี่ยน rounded/display fields เป็น `toBe`, และรัน `pnpm.cmd test:parity` ให้จบใน < 60 วินาที

กฎห้ามละเมิด:
- Port != Improve; ห้ามแก้ `c:\Users\turbo\drugforPh\lib` หรือ `assets`; ห้ามแก้ไฟล์ `.jsonl`/`.json` ด้วยมือ
- ใช้ `pnpm.cmd` เท่านั้นใน PowerShell (ห้ามพิมพ์ `pnpm` เปล่า)
- ห้าม `any`, `!`, `@ts-ignore`, ห้าม `Math.round`/`.toFixed`/`.toPrecision` นอก `round.ts`
- Parity Gate: continuous ใช้ `expectClose(1e-9)`, rounded/display ใช้ `toBe`, `notAssessed` ห้ามตีความเป็นปกติ, Overdose ต้อง non-blocking

ลำดับงานโดยย่อ:
1. เพิ่ม `CatalogStatusSchema` ใน `@drugph/schema` + อัปเดต `export_formulary.dart` (123 ยา) + เพิ่ม `activeDrugs()` ใน `FormularyCatalog`
2. เพิ่ม seeded PRNG + ขยาย vectors ใน `01`–`04` (>= 25/fn), `05` (>= 300 + 17 dup + 9 DDI สองทิศ + allergy matrix + Levenshtein 5 vs 6 + 28 route-aware HAD), `06` (>= 3,000 จาก 123 ยา x >= 14 archetypes), `07_search.jsonl` (>= 150)
3. สร้าง `rw05_safety.parity.test.ts` และ `vectorCoverage.test.ts` + ปรับ `rw03..rw06` เป็น `toBe` บนค่าที่ปัดเศษ/แสดงผล + `it.each`/per-drug `describe`
4. รัน export 2 รอบพิสูจน์ SHA-256 ตรงกัน, อัปเดต `docs/TRACEABILITY.md`

เงื่อนไขหยุดถามผู้ใช้ทันที:
- พบ parity mismatch ประเภท (b) ข้อผิดพลาดใน Oracle หรือ (c) ความต่างจาก 1-ULP `libm` บน unrounded division fields (`volumeMl`/`teaspoons`/`vialDrawVolumeMl`/`dripRateDropsPerMin`) เมื่อเปลี่ยนเป็น `toBe` — ให้บันทึกลง `docs/DIVERGENCES.md` และหยุดถาม

Definition of Done: รันคำสั่งทั้งหมดใน Section 6 ด้วย `pnpm.cmd` (`formulary:export`, `oracle:export` 2 รอบเทียบ hash, `test:parity`, `verify`, `git diff oracle-v2-final -- lib assets`) แล้วแสดง output จริงทั้งหมดในคำตอบ
````
