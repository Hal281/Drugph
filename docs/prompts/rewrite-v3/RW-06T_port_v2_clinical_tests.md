# RW-06T: Port v2 Clinical & Core Unit Test Suite (~796 In-Scope Cases)

> **Phase:** 2T (Clinical Test Port) | **Depends on:** RW-06 (can run in parallel with RW-06R) | **Estimated effort:** 3-4 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

After RW-06, `c:\Users\turbo\drugph-platform` has **44** Vitest tests (`26` unit tests in `schema`/`formulary`/`engine`, `10` in `parity`, `3` app skeletons, `5` ESLint guardrails), whereas `drugforPh` (`oracle-v2-final`, commit `f459a4f`) has **102** `*_test.dart` files (**1,008** static `test(` [`1,019` runtime] + **204** static `testWidgets(` [`236` runtime] = **1,212** static / **1,255** runtime; `flutter test` reports `1,254`). Porting the pure clinical, core math, safety, and formulary tests gives `packages/{engine,formulary,schema}` independent textbook-derived regression proof without coupling to golden-vector generation.

- **Reference Harnesses & Fixtures in `drugforPh/test/`:**
  - [pk_reference_engine.dart](file:///c:/Users/turbo/drugforPh/test/e2e/pk_reference_engine.dart#L1-L538) (538 lines) — independent PK-PD math oracle for `e2e_pkpd_modeling_test.dart`
  - [specialized_dosing_harness.dart](file:///c:/Users/turbo/drugforPh/test/e2e/specialized_dosing_harness.dart#L1-L454) (454 lines) — independent TDM/Vancomycin/Aminoglycoside/Phenytoin oracle for `e2e_specialized_dosing_test.dart`
  - [golden_test_cases.json](file:///c:/Users/turbo/drugforPh/test/golden/golden_test_cases.json) — 15 regression cases (`G-01`–`G-15`) loaded by `golden_verification_test.dart`
- **Clinical Decisions (`DECISIONS.md`):** `DEC-OVERDOSE-001`, `DEC-PED-AUDIENCE-001`, `DEC-ALLERGY-001`, `DEC-AKI-001`, `DEC-RENAL-001`, `DEC-RENAL-002`, `DEC-CAP-001`, `DEC-TITR-001`.
- **Scope Split Summary (102 Files = 1,008 `test(` + 204 `testWidgets(`):**
  - **IN SCOPE (`796` static `test(` / `807` runtime across `61` files):** pure unit/clinical/core/safety/formulary-data `test(` cases (`Batch A` 162, `Batch B` 154, `Batch C` 156, `Batch D` 161 [172 runtime], `Batch E` 163).
  - **DEFERRED / BACKLOG (`212` `test(` + `204` `testWidgets(`):** `testWidgets` (`204` static / `236` runtime) -> **RW-09**; `DrugSearchEngine`, `ClinicalOrderFormatter`, `CalculatorController`/`PatientSession`/`PrescriptionCart`/`InputRequirements`, `ClinicalCitationFormatter` (`82` `test(`) -> **RW-09**; `PdfReportGenerator`/Dossier/`VerificationLedger`/`PendingPharmacistRegistry` metadata/HospitalProfile (`40` `test(`) -> **RW-08/RW-10**; `PkSimulationEngine`/`PkSimulationController`/`PiiSanitizer`/Flutter PWA CI (`90` `test(`) -> **Backlog / RW-11**.

### Complete Dart Test Inventory (102 `*_test.dart` Files)

| Dart File (`test/...`) | `test(` | `testWidgets(` | Scope | TS Target File (`packages/...`) | Batch |
|---|---:|---:|---|---|---|
| [addendum_d_test.dart](file:///c:/Users/turbo/drugforPh/test/addendum_d_test.dart#L1-L412) | 17 | 0 | Yes (17) | `engine/src/orchestrator/addendumD.v2.test.ts` | Batch C |
| [addendum_e_test.dart](file:///c:/Users/turbo/drugforPh/test/addendum_e_test.dart#L1-L888) | 31 | 1 | Partial (31 T; TW->RW-09) | `engine/src/orchestrator/addendumE.v2.test.ts` | Batch C |
| [addendum_f_test.dart](file:///c:/Users/turbo/drugforPh/test/addendum_f_test.dart#L1-L796) | 33 | 0 | Partial (32; F5.1 PDF->RW-10) | `engine/src/orchestrator/addendumF.v2.test.ts` | Batch C |
| [adrenaline_clinical_calculation_test.dart](file:///c:/Users/turbo/drugforPh/test/adrenaline_clinical_calculation_test.dart#L1-L542) | 13 | 5 | Partial (13 T; TW->RW-09) | `engine/src/calculators/adrenalineClinical.v2.test.ts` | Batch D |
| [audited_engine_bugs_test.dart](file:///c:/Users/turbo/drugforPh/test/audited_engine_bugs_test.dart#L1-L814) | 27 | 0 | Yes (27) | `engine/src/orchestrator/auditedEngineBugs.v2.test.ts` | Batch C |
| [calculators_test.dart](file:///c:/Users/turbo/drugforPh/test/calculators_test.dart#L1-L194) | 7 | 0 | Yes (7) | `engine/src/calculators/calculators.v2.test.ts` | Batch A |
| [challenger_clinical_edge_cases_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_clinical_edge_cases_test.dart#L1-L430) | 14 | 0 | Yes (14) | `engine/src/orchestrator/challengerClinicalEdgeCases.v2.test.ts` | Batch D |
| [challenger_empirical_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_empirical_stress_test.dart#L1-L629) | 10 | 2 | No (Search/Controller->RW-09) | — | — |
| [challenger_m1_icu_search_adversarial_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_m1_icu_search_adversarial_test.dart#L1-L625) | 25 | 0 | Partial (23; 2 search->RW-09) | `engine/src/calculators/challengerM1IcuAndIv.v2.test.ts` | Batch D |
| [challenger_m1_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_m1_stress_test.dart#L1-L624) | 6 (9 rt) | 7 | Partial (6 [9 rt] T; TW->RW-09) | `engine/src/calculators/challengerM1Stress.v2.test.ts` | Batch D |
| [challenger_m16_adrenaline_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_m16_adrenaline_stress_test.dart#L1-L880) | 22 | 4 | Partial (22 T; TW->RW-09) | `engine/src/calculators/challengerM16AdrenalineStress.v2.test.ts` | Batch D |
| [challenger_m2_duplication_safety_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_m2_duplication_safety_test.dart#L1-L891) | 20 | 0 | Partial (19; 1 Cart->RW-09) | `engine/src/domain/challengerM2DuplicationSafety.v2.test.ts` | Batch E |
| [challenger_pending_invariants_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_pending_invariants_test.dart#L1-L220) | 6 | 0 | Partial (3 overdose; 3 PDF/reg->RW-10) | `engine/src/orchestrator/challengerPendingOverdoseInvariants.v2.test.ts` | Batch E |
| [challenger_phase2_empirical_test.dart](file:///c:/Users/turbo/drugforPh/test/challenger_phase2_empirical_test.dart#L1-L269) | 6 | 1 (7 rt) | Partial (4 data; 2 PDF->RW-10; TW->RW-09) | `formulary/src/challengerPhase2Empirical.v2.test.ts` | Batch E |
| [clinical/child_pugh_not_assessed_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/child_pugh_not_assessed_test.dart#L1-L190) | 2 | 1 | Partial (2 T engine; formatter/TW->RW-09) | `engine/src/orchestrator/childPughNotAssessed.v2.test.ts` | Batch E |
| [clinical/core_indications_coverage_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/core_indications_coverage_test.dart#L1-L123) | 3 | 0 | Yes (3) | `formulary/src/coreIndicationsCoverage.v2.test.ts` | Batch E |
| [clinical/ddi_and_citation_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/ddi_and_citation_test.dart#L1-L149) | 3 | 2 | No (Cart/Citation/TW->RW-09) | — | — |
| [clinical/drug_tier_system_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/drug_tier_system_test.dart#L1-L176) | 2 | 2 | Partial (2 T; TW->RW-09) | `formulary/src/drugTierSystem.v2.test.ts` | Batch E |
| [clinical/high_alert_reclassification_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/high_alert_reclassification_test.dart#L1-L269) | 4 | 1 | Partial (4 T; TW->RW-09) | `engine/src/domain/highAlertReclassification.v2.test.ts` | Batch E |
| [clinical/hospital_profile_config_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L1-L894) | 7 | 5 | No (Profile/PDF/PII->RW-08/10/Backlog) | — | — |
| [clinical/neonatal_dose_band_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/neonatal_dose_band_test.dart#L1-L666) | 7 | 2 | Partial (6; 1 ledger->RW-10; TW->RW-09) | `engine/src/calculators/neonatalDoseBand.v2.test.ts` | Batch B |
| [clinical/pediatric_feedback_v2_fixes_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/pediatric_feedback_v2_fixes_test.dart#L1-L639) | 10 | 4 | Partial (8; 1 fmt->RW-09; 1 PK->Backlog) | `engine/src/orchestrator/pediatricFeedbackV2Fixes.v2.test.ts` | Batch E |
| [clinical/pediatric_regimen_sweep_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/pediatric_regimen_sweep_test.dart#L1-L219) | 2 | 0 | Yes (2) | `engine/src/orchestrator/pediatricRegimenSweep.v2.test.ts` | Batch E |
| [clinical/verification_ledger_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/verification_ledger_test.dart#L1-L364) | 5 | 2 | No (Ledger/PDF->RW-10; TW->RW-09) | — | — |
| [clinical_enhancements_m1_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical_enhancements_m1_test.dart#L1-L333) | 10 | 1 | Partial (10 T; TW->RW-09) | `engine/src/orchestrator/clinicalEnhancementsM1.v2.test.ts` | Batch E |
| [clinical_evidence_monograph_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical_evidence_monograph_test.dart#L1-L130) | 1 | 2 | Partial (1 T; TW->RW-09) | `formulary/src/clinicalEvidenceMonograph.v2.test.ts` | Batch A |
| [clinical_evidence_sheet_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical_evidence_sheet_widget_test.dart#L1-L239) | 0 | 7 | No (Widget->RW-09) | — | — |
| [cockcroft_gault_renal_dosing_test.dart](file:///c:/Users/turbo/drugforPh/test/cockcroft_gault_renal_dosing_test.dart#L1-L287) | 3 | 2 | Partial (3 T; TW->RW-09) | `engine/src/calculators/cockcroftGaultRenalDosing.v2.test.ts` | Batch A |
| [core/adversarial_infusion_invertibility_test.dart](file:///c:/Users/turbo/drugforPh/test/core/adversarial_infusion_invertibility_test.dart#L1-L820) | 25 | 0 | Yes (25) | `engine/src/calculators/adversarialInfusionInvertibility.v2.test.ts` | Batch A |
| [core/adversarial_rrt_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/core/adversarial_rrt_stress_test.dart#L1-L562) | 15 (23 rt) | 0 | Partial (10 [18 rt]; 5 fmt->RW-09) | `engine/src/orchestrator/adversarialRrtStress.v2.test.ts` | Batch D |
| [core/audited_adjustments_and_ddi_test.dart](file:///c:/Users/turbo/drugforPh/test/core/audited_adjustments_and_ddi_test.dart#L1-L362) | 16 | 0 | Yes (16) | `engine/src/domain/auditedAdjustmentsAndDdi.v2.test.ts` | Batch E |
| [core/calc_core_audit_test.dart](file:///c:/Users/turbo/drugforPh/test/core/calc_core_audit_test.dart#L1-L418) | 21 | 0 | Partial (20; 1 fmt->RW-09) | `engine/src/calculators/calcCoreAudit.v2.test.ts` | Batch A |
| [core/calculation_subsystem_verification_test.dart](file:///c:/Users/turbo/drugforPh/test/core/calculation_subsystem_verification_test.dart#L1-L663) | 21 | 0 | Yes (21) | `engine/src/orchestrator/calculationSubsystemVerification.v2.test.ts` | Batch C |
| [core/calculator/iv_rate_calculator_test.dart](file:///c:/Users/turbo/drugforPh/test/core/calculator/iv_rate_calculator_test.dart#L1-L159) | 13 | 0 | Yes (13) | `engine/src/calculators/ivRate.v2.test.ts` | Batch A |
| [core/challenger_m1_2_adversarial_test.dart](file:///c:/Users/turbo/drugforPh/test/core/challenger_m1_2_adversarial_test.dart#L1-L416) | 8 | 0 | Yes (8; defer fmt sub-asserts->RW-09) | `engine/src/orchestrator/challengerM12Adversarial.v2.test.ts` | Batch D |
| [core/challenger_m12_invariants_test.dart](file:///c:/Users/turbo/drugforPh/test/core/challenger_m12_invariants_test.dart#L1-L850) | 17 | 0 | No (PKSim->Backlog) | — | — |
| [core/challenger_m12_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/core/challenger_m12_stress_test.dart#L1-L966) | 16 | 0 | No (PKSim->Backlog) | — | — |
| [core/challenger_m13_oracle_test.dart](file:///c:/Users/turbo/drugforPh/test/core/challenger_m13_oracle_test.dart#L1-L922) | 26 | 0 | Yes (26) | `engine/src/calculators/challengerM13Oracle.v2.test.ts` | Batch B |
| [core/challenger_m13_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/core/challenger_m13_stress_test.dart#L1-L910) | 30 | 0 | Yes (30) | `engine/src/calculators/challengerM13Stress.v2.test.ts` | Batch B |
| [core/child_pugh_calculator_test.dart](file:///c:/Users/turbo/drugforPh/test/core/child_pugh_calculator_test.dart#L1-L210) | 8 | 0 | Yes (8) | `engine/src/calculators/childPugh.v2.test.ts` | Batch A |
| [core/clinical_order_formatter_rrt_test.dart](file:///c:/Users/turbo/drugforPh/test/core/clinical_order_formatter_rrt_test.dart#L1-L131) | 4 | 0 | No (Formatter->RW-09) | — | — |
| [core/clinical_order_formatter_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/core/clinical_order_formatter_stress_test.dart#L1-L478) | 8 | 0 | No (Formatter->RW-09) | — | — |
| [core/clinical_order_formatter_test.dart](file:///c:/Users/turbo/drugforPh/test/core/clinical_order_formatter_test.dart#L1-L504) | 7 | 0 | No (Formatter->RW-09) | — | — |
| [core/continuous_infusion_pure_function_test.dart](file:///c:/Users/turbo/drugforPh/test/core/continuous_infusion_pure_function_test.dart#L1-L472) | 33 | 0 | Yes (33) | `engine/src/calculators/continuousInfusion.v2.test.ts` | Batch A |
| [core/empirical_adversarial_p3_test.dart](file:///c:/Users/turbo/drugforPh/test/core/empirical_adversarial_p3_test.dart#L1-L1096) | 57 | 0 | Yes (57; defer L743 fmt->RW-09) | `engine/src/orchestrator/empiricalAdversarialP3.v2.test.ts` | Batch D |
| [core/iv_diluent_compatibility_test.dart](file:///c:/Users/turbo/drugforPh/test/core/iv_diluent_compatibility_test.dart#L1-L132) | 2 | 0 | Yes (2) | `formulary/src/ivDiluentCompatibility.v2.test.ts` | Batch E |
| [core/pk_simulation_engine_test.dart](file:///c:/Users/turbo/drugforPh/test/core/pk_simulation_engine_test.dart#L1-L916) | 25 | 0 | No (PKSim->Backlog) | — | — |
| [core/renal_replacement_mode_test.dart](file:///c:/Users/turbo/drugforPh/test/core/renal_replacement_mode_test.dart#L1-L87) | 3 | 0 | Yes (3) | `schema/src/renalReplacementMode.v2.test.ts` | Batch A |
| [core/rrt_calculator_test.dart](file:///c:/Users/turbo/drugforPh/test/core/rrt_calculator_test.dart#L1-L263) | 8 | 0 | Yes (8) | `engine/src/orchestrator/rrtCalculator.v2.test.ts` | Batch D |
| [core/specialized_dosing_calculator_test.dart](file:///c:/Users/turbo/drugforPh/test/core/specialized_dosing_calculator_test.dart#L1-L822) | 42 | 0 | Yes (42) | `engine/src/calculators/specializedDosing.v2.test.ts` | Batch B |
| [core/unit_conversion_audit_test.dart](file:///c:/Users/turbo/drugforPh/test/core/unit_conversion_audit_test.dart#L1-L265) | 21 | 0 | Yes (21) | `engine/src/numeric/unitConversionAudit.v2.test.ts` | Batch A |
| [data/drug_search_test.dart](file:///c:/Users/turbo/drugforPh/test/data/drug_search_test.dart#L1-L537) | 36 | 0 | No (Search->RW-09) | — | — |
| [data/icu_drugs_test.dart](file:///c:/Users/turbo/drugforPh/test/data/icu_drugs_test.dart#L1-L158) | 5 | 0 | Yes (5) | `formulary/src/icuDrugs.v2.test.ts` | Batch E |
| [data_lint_test.dart](file:///c:/Users/turbo/drugforPh/test/data_lint_test.dart#L1-L303) | 9 | 0 | Yes (9) | `formulary/src/dataLint.v2.test.ts` | Batch E |
| [dose_capping_and_advisory_test.dart](file:///c:/Users/turbo/drugforPh/test/dose_capping_and_advisory_test.dart#L1-L341) | 11 | 0 | Yes (11) | `engine/src/orchestrator/doseCappingAndAdvisory.v2.test.ts` | Batch C |
| [dossier_pdf_and_checklist_test.dart](file:///c:/Users/turbo/drugforPh/test/dossier_pdf_and_checklist_test.dart#L1-L119) | 3 | 0 | No (PDF/Dossier->RW-10) | — | — |
| [drug_list_curation_test.dart](file:///c:/Users/turbo/drugforPh/test/drug_list_curation_test.dart#L1-L194) | 3 | 1 | Partial (3 T; search part/TW->RW-09) | `formulary/src/drugListCuration.v2.test.ts` | Batch E |
| [e2e/e2e_pkpd_modeling_test.dart](file:///c:/Users/turbo/drugforPh/test/e2e/e2e_pkpd_modeling_test.dart#L1-L537) | 18 | 0 | Yes (18) | `engine/src/calculators/e2ePkpdModeling.v2.test.ts` | Batch B |
| [e2e/e2e_specialized_dosing_test.dart](file:///c:/Users/turbo/drugforPh/test/e2e/e2e_specialized_dosing_test.dart#L1-L508) | 20 | 0 | Yes (20) | `engine/src/calculators/e2eSpecializedDosing.v2.test.ts` | Batch B |
| [engine_step3_test.dart](file:///c:/Users/turbo/drugforPh/test/engine_step3_test.dart#L1-L291) | 9 | 0 | Yes (9) | `engine/src/orchestrator/engineStep3.v2.test.ts` | Batch C |
| [engine_sweep_test.dart](file:///c:/Users/turbo/drugforPh/test/engine_sweep_test.dart#L1-L195) | 8 | 0 | Yes (8) | `engine/src/orchestrator/engineSweep.v2.test.ts` | Batch C |
| [engine_test.dart](file:///c:/Users/turbo/drugforPh/test/engine_test.dart#L1-L167) | 16 | 0 | Yes (16) | `engine/src/calculators/engineCore.v2.test.ts` | Batch A |
| [golden_verification_test.dart](file:///c:/Users/turbo/drugforPh/test/golden_verification_test.dart#L1-L810) | 8 | 0 | Yes (8) | `engine/src/calculators/goldenVerification.v2.test.ts` | Batch E |
| [high_alert_monograph_test.dart](file:///c:/Users/turbo/drugforPh/test/high_alert_monograph_test.dart#L1-L176) | 6 | 0 | Yes (6) | `formulary/src/highAlertMonograph.v2.test.ts` | Batch E |
| [iv_titration_unit_conversion_test.dart](file:///c:/Users/turbo/drugforPh/test/iv_titration_unit_conversion_test.dart#L1-L169) | 6 | 2 | Partial (6 T; TW->RW-09) | `engine/src/calculators/ivTitrationUnitConversion.v2.test.ts` | Batch A |
| [main_test.dart](file:///c:/Users/turbo/drugforPh/test/main_test.dart#L1-L12) | 0 | 1 | No (Widget->RW-09) | — | — |
| [models_test.dart](file:///c:/Users/turbo/drugforPh/test/models_test.dart#L1-L111) | 4 | 0 | Yes (4) | `schema/src/models.v2.test.ts` | Batch A |
| [multi_indication_regimens_test.dart](file:///c:/Users/turbo/drugforPh/test/multi_indication_regimens_test.dart#L1-L460) | 5 | 2 | Partial (5 T; ctrl line/TW->RW-09) | `engine/src/orchestrator/multiIndicationRegimens.v2.test.ts` | Batch E |
| [optional_inputs_fixed_dose_test.dart](file:///c:/Users/turbo/drugforPh/test/optional_inputs_fixed_dose_test.dart#L1-L242) | 3 | 3 | No (InputReq/Controller/TW->RW-09) | — | — |
| [patient_test.dart](file:///c:/Users/turbo/drugforPh/test/patient_test.dart#L1-L57) | 2 | 0 | Yes (2) | `schema/src/patient.v2.test.ts` | Batch A |
| [pdf_report_test.dart](file:///c:/Users/turbo/drugforPh/test/pdf_report_test.dart#L1-L114) | 3 | 0 | No (PDF->RW-10) | — | — |
| [pediatric_dosing_bug_test.dart](file:///c:/Users/turbo/drugforPh/test/pediatric_dosing_bug_test.dart#L1-L228) | 5 | 0 | Partial (4; 1 ctrl->RW-09) | `engine/src/orchestrator/pediatricDosingBug.v2.test.ts` | Batch E |
| [pending_pharmacist_registry_test.dart](file:///c:/Users/turbo/drugforPh/test/pending_pharmacist_registry_test.dart#L1-L462) | 19 | 0 | Partial (6 math; 13 registry->RW-10) | `engine/src/orchestrator/pendingBaselineInvariance.v2.test.ts` | Batch E |
| [pwa_offline_web_ci_test.dart](file:///c:/Users/turbo/drugforPh/test/pwa_offline_web_ci_test.dart#L1-L157) | 5 | 0 | No (Flutter PWA/AI env->RW-11/Backlog) | — | — |
| [schema_validation_test.dart](file:///c:/Users/turbo/drugforPh/test/schema_validation_test.dart#L1-L317) | 7 | 1 | Partial (7 T; TW->RW-09) | `formulary/src/schemaValidation.v2.test.ts` | Batch E |
| [tdm_calculator_test.dart](file:///c:/Users/turbo/drugforPh/test/tdm_calculator_test.dart#L1-L358) | 12 | 2 | Partial (12 T; TW->RW-09) | `engine/src/calculators/tdmCalculator.v2.test.ts` | Batch B |
| [therapeutic_duplication_and_ddi_test.dart](file:///c:/Users/turbo/drugforPh/test/therapeutic_duplication_and_ddi_test.dart#L1-L445) | 19 | 0 | Partial (18; 1 Cart->RW-09) | `engine/src/domain/therapeuticDuplicationAndDdi.v2.test.ts` | Batch E |
| [ui/adversarial_rrt_widget_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/adversarial_rrt_widget_stress_test.dart#L1-L185) | 0 | 3 | No (Widget->RW-09) | — | — |
| [ui/calculator_copy_buttons_adversarial_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_copy_buttons_adversarial_test.dart#L1-L413) | 0 | 5 | No (Widget->RW-09) | — | — |
| [ui/calculator_copy_buttons_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_copy_buttons_test.dart#L1-L268) | 0 | 2 | No (Widget->RW-09) | — | — |
| [ui/calculator_hierarchy_ux_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_hierarchy_ux_test.dart#L1-L286) | 0 | 6 | No (Widget->RW-09) | — | — |
| [ui/calculator_modular_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_modular_test.dart#L1-L796) | 0 | 12 | No (Widget->RW-09) | — | — |
| [ui/calculator_references_and_interactions_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_references_and_interactions_test.dart#L1-L58) | 0 | 2 | No (Widget->RW-09) | — | — |
| [ui/calculator_rrt_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/calculator_rrt_widget_test.dart#L1-L161) | 0 | 4 | No (Widget->RW-09) | — | — |
| [ui/challenger_dosing_invariants_m1_2_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_dosing_invariants_m1_2_test.dart#L1-L813) | 0 | 8 | No (Widget->RW-09) | — | — |
| [ui/challenger_m1_1_ui_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m1_1_ui_stress_test.dart#L1-L839) | 0 | 11 (37 rt) | No (Widget->RW-09) | — | — |
| [ui/challenger_m1_2_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m1_2_widget_test.dart#L1-L155) | 0 | 3 | No (Widget->RW-09) | — | — |
| [ui/challenger_m1_iter2_adversarial_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m1_iter2_adversarial_stress_test.dart#L1-L441) | 0 | 7 | No (Widget->RW-09) | — | — |
| [ui/challenger_m1_iter3_error_dialog_deep_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m1_iter3_error_dialog_deep_stress_test.dart#L1-L124) | 0 | 2 | No (Widget->RW-09) | — | — |
| [ui/challenger_m14_concurrency_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m14_concurrency_test.dart#L1-L649) | 13 | 0 | No (PK/Ctrl->Backlog/RW-09) | — | — |
| [ui/challenger_m14_stress_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/challenger_m14_stress_test.dart#L1-L1188) | 8 | 25 | No (PK/Widget->Backlog/RW-09) | — | — |
| [ui/clinical_header_alerts_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/clinical_header_alerts_test.dart#L1-L54) | 0 | 2 | No (Widget->RW-09) | — | — |
| [ui/clinical_precision_ux_feedback_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/clinical_precision_ux_feedback_test.dart#L1-L169) | 0 | 5 | No (Widget->RW-09) | — | — |
| [ui/clinical_search_bar_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/clinical_search_bar_widget_test.dart#L1-L173) | 0 | 5 | No (Widget->RW-09) | — | — |
| [ui/dosage_result_multi_phase_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/dosage_result_multi_phase_test.dart#L1-L203) | 0 | 3 | No (Widget->RW-09) | — | — |
| [ui/iv_titration_screen_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/iv_titration_screen_test.dart#L1-L165) | 0 | 5 | No (Widget->RW-09) | — | — |
| [ui/live_data_entry_remediation_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/live_data_entry_remediation_test.dart#L1-L278) | 0 | 6 | No (Widget->RW-09) | — | — |
| [ui/patient_profile_layout_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/patient_profile_layout_test.dart#L1-L95) | 0 | 2 | No (Widget->RW-09) | — | — |
| [ui/phase3_hepatic_and_diluent_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/phase3_hepatic_and_diluent_widget_test.dart#L1-L303) | 0 | 5 | No (Widget->RW-09) | — | — |
| [ui/pkpd_chart_widget_test.dart](file:///c:/Users/turbo/drugforPh/test/ui/pkpd_chart_widget_test.dart#L1-L800) | 6 | 12 | No (PK/Widget->Backlog/RW-09) | — | — |
| [verified_antimicrobial_drugs_test.dart](file:///c:/Users/turbo/drugforPh/test/verified_antimicrobial_drugs_test.dart#L1-L288) | 17 | 0 | Yes (17) | `engine/src/orchestrator/verifiedAntimicrobialDrugs.v2.test.ts` | Batch E |
| [verified_clinical_ui_test.dart](file:///c:/Users/turbo/drugforPh/test/verified_clinical_ui_test.dart#L1-L234) | 0 | 6 | No (Widget->RW-09) | — | — |
| **TOTAL (102 files)** | **1,008** (1,019 rt) | **204** (236 rt) | **796 in-scope** (807 rt) | **61 TS test files** | **5 Batches** |

## 2. Goal

Port **>= 95%** (**>= 757** of **796** static in-scope `test(` cases across **5** parallel batches `A`–`E`) of the v2 Dart clinical, core calculator, safety, and formulary unit tests into TypeScript Vitest files using literal textbook expected values from Dart, achieving **100%** pass rate under `pnpm.cmd verify` and full file-level accounting in `docs/TRACEABILITY.md`.

## 3. Exact Files to Create / Touch

- **READ-ONLY (DO NOT MODIFY):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `c:\Users\turbo\drugforPh\test\**`
- **Target repo (`c:\Users\turbo\drugph-platform`):**
  - **Batch A (`162` cases):** `packages/engine/src/calculators/{engineCore,calculators,childPugh,ivRate,continuousInfusion,adversarialInfusionInvertibility,ivTitrationUnitConversion,cockcroftGaultRenalDosing,calcCoreAudit}.v2.test.ts` [NEW], `packages/engine/src/numeric/unitConversionAudit.v2.test.ts` [NEW], `packages/schema/src/{renalReplacementMode,models,patient}.v2.test.ts` [NEW], `packages/formulary/src/clinicalEvidenceMonograph.v2.test.ts` [NEW]
  - **Batch B (`154` cases):** `packages/engine/src/calculators/__helpers__/{pkReferenceEngine,specializedDosingHarness}.ts` [NEW], `packages/engine/src/calculators/{tdmCalculator,specializedDosing,challengerM13Oracle,challengerM13Stress,e2ePkpdModeling,e2eSpecializedDosing,neonatalDoseBand}.v2.test.ts` [NEW]
  - **Batch C (`156` cases):** `packages/engine/src/orchestrator/{addendumD,addendumE,addendumF,auditedEngineBugs,calculationSubsystemVerification,engineStep3,engineSweep,doseCappingAndAdvisory}.v2.test.ts` [NEW]
  - **Batch D (`161` static / `172` runtime cases):** `packages/engine/src/orchestrator/{empiricalAdversarialP3,rrtCalculator,adversarialRrtStress,challengerM12Adversarial,challengerClinicalEdgeCases}.v2.test.ts` [NEW], `packages/engine/src/calculators/{challengerM1Stress,challengerM1IcuAndIv,adrenalineClinical,challengerM16AdrenalineStress}.v2.test.ts` [NEW]
  - **Batch E (`163` cases):** `packages/engine/src/domain/{auditedAdjustmentsAndDdi,therapeuticDuplicationAndDdi,challengerM2DuplicationSafety,highAlertReclassification}.v2.test.ts` [NEW], `packages/engine/src/orchestrator/{childPughNotAssessed,pediatricFeedbackV2Fixes,pediatricRegimenSweep,pediatricDosingBug,multiIndicationRegimens,verifiedAntimicrobialDrugs,clinicalEnhancementsM1,pendingBaselineInvariance,challengerPendingOverdoseInvariants}.v2.test.ts` [NEW], `packages/engine/src/calculators/goldenVerification.v2.test.ts` [NEW] + `__fixtures__/golden_test_cases.json` [NEW, verbatim copy from `drugforPh/test/golden/golden_test_cases.json`], `packages/formulary/src/{schemaValidation,challengerPhase2Empirical,dataLint,highAlertMonograph,coreIndicationsCoverage,drugTierSystem,drugListCuration,icuDrugs,ivDiluentCompatibility}.v2.test.ts` [NEW]
  - `docs/TRACEABILITY.md` (add `## 5. v2 Test Port (RW-06T)` table) and `docs/DIVERGENCES.md` (if any mismatch found)

## 4. Implementation Steps

1. **Enforce Porting Discipline (Zero Engine-Derived Expectations):**
   - Preserve original `describe('<dart file> :: <group>')` structure and original Thai/English `it(...)` test titles verbatim.
   - Copy every expected numeric constant, alert code, severity, boolean flag, and Thai/English string **literally** from the Dart test file (or `golden_test_cases.json` / independent ported reference harnesses in Batch B). **NEVER** compute expected values by calling `@drugph/engine`!
   - Use `expectClose(actual, expected, relTol)` (never `===` on floats) and obey ESLint (`eslint.config.mjs`: no `any`, no `!`, no `@ts-ignore`, and **no `Math.round`/`.toFixed`/`.toPrecision`** even in `*.test.ts` — use `roundDecimal` from `@drugph/engine` if formatting in a test).
2. **Execute Batches `A`–`E` (Parallelizable Across 5 Independent AI Chats):**
   - **Batch A (`162`):** Port numeric/body/renal/IV/schema tests. Note `test/core/calc_core_audit_test.dart:369` (`ClinicalOrderFormatter`) is deferred to RW-09 (`20/21` ported).
   - **Batch B (`154`):** First port `pk_reference_engine.dart` and `specialized_dosing_harness.dart` into `__helpers__/` as independent mathematical reference oracles (preserving their distinct formulas), then port all 7 TDM/Specialized/Neonatal suites (`6/7` in `neonatal_dose_band_test.dart`, deferring ledger test `#L456` to RW-10).
   - **Batch C (`156`):** Port `PharmacistCalculator` addendums D/E/F (`32/33` in `addendum_f_test.dart`, deferring `F5.1` PDF model `#L339`), `audited_engine_bugs_test.dart`, `calculation_subsystem_verification_test.dart`, `engine_step3_test.dart`, `engine_sweep_test.dart`, `dose_capping_and_advisory_test.dart`.
   - **Batch D (`161` / `172` runtime):** Port adversarial RRT (`10/15` static [`18/23` rt], deferring Dim 5 formatter `#L401-L522`), P3 stress (deferring single `formatHisOrder` assertion at `#L743`), Adrenaline/ICU (`23/25` in `challenger_m1_icu_search_adversarial_test.dart`, deferring 2 search tests).
   - **Batch E (`163`):** Port Duplication/DDI/High-Alert (`18/19` & `19/20`, deferring 1 `PrescriptionCart` each), pediatric sweeps, antimicrobials, `goldenVerification.v2.test.ts`, and formulary lint/monograph/curation suites. **Coordination note with RW-06R:** If Batch E runs before RW-06R merges, `drugListCuration.v2.test.ts` test 3 (`archivedSpecialtyDrugs` / `activeDrugs()`) and `123`-drug assertions in `dataLint.v2.test.ts` should run/finalize right after RW-06R merges (do not hardcode `119` if RW-06R is merged).
3. **Failure Triage Protocol (Zero Silent Expectation Edits):**
   - If a ported test fails, diagnose whether it is: (1) a test-harness mapping bug (e.g., `Patient` optional field defaults), (2) a genuine TS engine bug (`00_MASTER_PLAN.md §4.2 (a)` -> fix TS & ensure parity passes), or (3) a bug in Dart v2 (`§4.2 (b)` -> record `DIV-xxx` in `docs/DIVERGENCES.md` and **STOP** to ask user). **NEVER alter an expected value to force green.**
4. **Update `docs/TRACEABILITY.md` (`## 5. v2 Test Port`):**
   - Add per-file rows covering all 102 Dart test files: Dart file, static `test(` / `testWidgets(`, TS target file, ported `it(` count, deferred/skipped count + target WP (`RW-09`, `RW-10`, `RW-11`, `Backlog`), and total ported percentage (`>= 95%` of `796`).

## 5. Acceptance Criteria

- [ ] All 102 Dart test files accounted for in `docs/TRACEABILITY.md` (`## 5. v2 Test Port`) with exact per-file counts and skip reasons.
- [ ] `>= 757` (`>= 95%` of `796` in-scope static `test(` cases) ported into `*.v2.test.ts` files with original `describe('<dart file> :: <group>')` and Thai/English test names.
- [ ] Zero expected values derived by calling `@drugph/engine`; zero modified expectations vs Dart tests.
- [ ] Zero ESLint errors (`no-restricted-properties` for `Math.round`/`.toFixed`/`.toPrecision`, no `any`/`!`/`@ts-ignore`).
- [ ] `pnpm.cmd verify` passes 100%, and `git -C c:\Users\turbo\drugforPh diff oracle-v2-final -- lib assets test` is empty.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
# Count ported v2 test cases across packages
(Get-ChildItem -Recurse -Filter '*.v2.test.ts' packages | ForEach-Object { (Select-String -Path $_.FullName -Pattern '\bit\s*\(').Count } | Measure-Object -Sum).Sum
pnpm.cmd --filter @drugph/schema test
pnpm.cmd --filter @drugph/formulary test
pnpm.cmd --filter @drugph/engine test
pnpm.cmd verify
git -C c:\Users\turbo\drugforPh diff oracle-v2-final -- lib assets test
```

## 7. Forbidden Actions

- **NEVER** modify `c:\Users\turbo\drugforPh` (`lib/`, `assets/`, `test/`) or alter a Dart test expectation to make a failing TS test pass.
- **NEVER** derive expected values by calling `@drugph/engine` or copy logic from `caldrugreal`.
- **NEVER** use `Math.round`, `.toFixed`, `.toPrecision`, `any`, `!`, `@ts-ignore`, or raw `===` float equality in tests.
- **NEVER** silently skip an in-scope clinical test; any exclusion beyond the inventory above requires explicit justification in `docs/TRACEABILITY.md` and staying `>= 95%` (`>= 757 / 796`).

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)

````text
คุณคือ Senior TypeScript/Clinical QA Engineer ที่รับผิดชอบงาน RW-06T: Port v2 Clinical & Core Unit Tests (ระบุ Batch: [Batch A / Batch B / Batch C / Batch D / Batch E หรือ All Batches]) ใน repo `c:\Users\turbo\drugph-platform`

ก่อนเริ่มเขียนเทสต์ ให้คุณอ่านไฟล์ต่อไปนี้ให้ครบ:
1. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md` (กฎเหล็ก §4.1-4.6)
2. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-06T_port_v2_clinical_tests.md` (ตาราง inventory 102 ไฟล์ + Batch split)
3. `c:\Users\turbo\drugforPh\AGENTS.md`
4. ไฟล์ Dart `test/**/*_test.dart` ทั้งหมดใน Batch ที่ได้รับมอบหมาย (READ-ONLY) และไฟล์ TS ปลายทางใน `packages/{schema,formulary,engine}/src/`

เป้าหมาย: พอร์ต pure unit/clinical/core/safety/formulary tests จาก `drugforPh/test/` เข้าสู่ `*.v2.test.ts` (ใน Batch ที่รับผิดชอบ หรือรวม >= 95% = >= 757 จาก 796 in-scope cases เมื่อครบ 5 Batches) และอัปเดต `docs/TRACEABILITY.md`

กฎห้ามละเมิด:
- Port != Improve: คัดลอกค่า expected จาก Dart test ตรงตัวทุกตัวเลข/ข้อความ (ห้ามคำนวณ expected จาก `@drugph/engine` เด็ดขาด!)
- คงชื่อ `describe('<dart file> :: <group>')` และชื่อเทสต์ภาษาไทย/อังกฤษเดิมไว้ครบ
- ถ้าเทสต์ที่พอร์ตไม่ผ่าน = bug ใน TS หรือ harness mapping (ห้ามแก้ expected ให้เทสต์เขียว!); หากพบจุดที่สงสัยว่า Oracle ผิดให้บันทึก `DIV-xxx` และหยุดถามผู้ใช้
- ใช้ `expectClose` สำหรับ float, ห้าม `any`/`!`/`@ts-ignore`, ห้าม `Math.round`/`.toFixed`/`.toPrecision` แม้ในไฟล์ `.test.ts` (ESLint บังคับ)
- ใช้ `pnpm.cmd` เท่านั้นใน PowerShell; `notAssessed` ห้ามตีความเป็นปกติ; Overdose ต้อง non-blocking

ลำดับงานโดยย่อ:
1. ตรวจสอบไฟล์ Dart ทุกไฟล์ใน Batch ของคุณ (รวม `test/e2e/` reference harnesses ใน Batch B และ `golden_test_cases.json` ใน Batch E)
2. เขียนไฟล์ `*.v2.test.ts` ตาม target paths ใน Section 3 โดยคงทุก assertion (`calculatedDose`, `roundedDose`, warnings, hard/soft flags)
3. รัน Vitest เฉพาะ package และ `pnpm.cmd verify` ให้ผ่าน 100%
4. อัปเดต `docs/TRACEABILITY.md` ส่วน `## 5. v2 Test Port` ด้วยจำนวนจริงรายไฟล์และเหตุผลของรายการที่ defer ไป RW-09/RW-10/Backlog

เงื่อนไขหยุดถามผู้ใช้ทันที:
- พบความต่างระหว่าง TS engine กับ Dart test ที่ไม่สามารถแก้เป็น test harness mismatch ได้ หรือพบ clinical constant ใน Dart test ขัดแย้งกับ engine (คลาส (b)/(c) ตาม §4.2)

Definition of Done: รันคำสั่งทั้งหมดใน Section 6 ด้วย `pnpm.cmd` (นับ `*.v2.test.ts`, package tests, `pnpm.cmd verify`, `git diff oracle-v2-final -- lib assets test`) และแสดง output จริงทั้งหมดในคำตอบ
````
