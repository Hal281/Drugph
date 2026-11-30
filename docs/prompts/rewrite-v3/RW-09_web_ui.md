# RW-09: Drug Search Engine Parity & Clinical Web UI

> **Phase:** 4 (Web UI & Search) | **Depends on:** RW-07, RW-08 | **Estimated effort:** 5-7 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

Hospital PC workstations suffered from Flutter Web canvas limitations (`00_MASTER_PLAN.md` §1.2 `G4`), breaking copy-paste into HIS, screen readers, and browser ergonomics. `RW-09` ports the 10-tier `DrugSearchEngine` into `@drugph/formulary` (verified 100% against `07_search.jsonl`) and builds the React clinical workstation & offline-capable PWA in `@drugph/web` with dual client-preview / server-authoritative execution (`RW-08`).

| Artifact | Purpose & Key Symbols | Link / Line Count |
|---|---|---|
| `drug_search_engine.dart` | `MatchedReasonType` (10 tiers), `DrugSearchIndex`, `DrugSearchEngine` (`normalize`, `calculateLevenshtein`, synonyms, Thai maps) | [drug_search_engine.dart](file:///c:/Users/turbo/drugforPh/lib/data/drug_search_engine.dart#L1-L1004) (1,004 lines) |
| `drug_database.dart` | `allDrugs` vs `archivedSpecialtyDrugs` (`referenceOnly`), `findById`, `searchDetailed`, `searchAllCatalogDetailed` | [drug_database.dart](file:///c:/Users/turbo/drugforPh/lib/data/drug_database.dart#L33-L141) (142 lines) |
| `clinical_terms.dart`, `drug_class.dart`, `unit.dart` | `ClinicalTerms` constants (`FB-13`), `DrugClass.shortBadgeEn/Th` (`FB-15`), `DrugCategory` labels | [clinical_terms.dart](file:///c:/Users/turbo/drugforPh/lib/core/formatters/clinical_terms.dart#L1-L23) (23 lines) |
| `home_screen.dart` | Tier chips (`core`/`extended`/`all`), category filter, `ClinicalSearchBar`, desktop 2-pane (`>800px`) | [home_screen.dart](file:///c:/Users/turbo/drugforPh/lib/ui/home_screen.dart#L1-L1044) (1,044 lines) |
| `calculator_screen.dart` | Responsive split view (`>=960px`), 4 UI states, verification/tier/reference-only cards | [calculator_screen.dart](file:///c:/Users/turbo/drugforPh/lib/ui/calculator/calculator_screen.dart#L1-L757) (757 lines) |
| `dosage_result_card.dart` & `safety_alert_banner.dart` | Rule 5 `SafetyAlertBanner` (`calculator_overdose_banner`), unmasked `roundedDose`/`calculatedDose`, IV/liquid/multi-phase badges | [dosage_result_card.dart](file:///c:/Users/turbo/drugforPh/lib/ui/calculator/widgets/dosage_result_card.dart#L1-L1962) (1,962 lines) |
| `regimen_selector_section.dart` & `dosing_parameters_form.dart` | `regimen_audience_mismatch_banner` (`#L213`), 1-tap `regimen_audience_switch_button` (`#L246`), 5-state `ChildPughClass`, RRT selector | [regimen_selector_section.dart](file:///c:/Users/turbo/drugforPh/lib/ui/calculator/widgets/regimen_selector_section.dart#L165-L264) (624 lines) |
| `clinical_evidence_sheet.dart` | Responsive textbook monograph dialog/drawer (`initialSection: 'renal'|'hepatic'`, provenance stamp) | [clinical_evidence_sheet.dart](file:///c:/Users/turbo/drugforPh/lib/ui/widgets/clinical_evidence_sheet.dart#L1-L816) (816 lines) |
| `patient_edit_dialog.dart` & `child_pugh_sheet.dart` | Zero-PII-by-default toggle (`#L328`), neonatal fields (`#L218-L279`), Child-Pugh calculator | [patient_edit_dialog.dart](file:///c:/Users/turbo/drugforPh/lib/ui/widgets/patient_edit_dialog.dart#L1-L500) (500 lines) |
| `prescription_cart_screen.dart` & `prescription_cart.dart` | Multi-drug allergy/duplication/DDI split into `Common` vs collapsible `Less Common` (`FB-18`) | [prescription_cart_screen.dart](file:///c:/Users/turbo/drugforPh/lib/ui/prescription_cart_screen.dart#L1-L379) (379 lines) |
| `history_screen.dart` & `verified_clinical_calculator_screen.dart` | Audit log viewer + CSV export (`#L34-L99`); 3-state allergy (`notAssessed`/`nkdaConfirmed`/`hasAllergies` `#L128-L132, L387-L412`) | [history_screen.dart](file:///c:/Users/turbo/drugforPh/lib/ui/history_screen.dart#L1-L805) (805 lines) |
| `app_theme.dart` | `IBMPlexSansThai` + `IBMPlexMono`, semantic palette (`#0F766E`, `#DC2626`, `#D97706`, `#059669`) | [app_theme.dart](file:///c:/Users/turbo/drugforPh/lib/ui/theme/app_theme.dart#L1-L270) (270 lines) |
| TS targets (`catalog.ts`, `apps/web/src/index.ts`, `patient.ts`) | `FormularyCatalog`, `getWebClientMeta` (`notAssessed`), `PatientSchema` | [catalog.ts](file:///c:/Users/turbo/drugph-platform/packages/formulary/src/catalog.ts#L1-L97) (97 lines) |

- **v2 Tests to Port:** `test/data/drug_search_test.dart` (537 lines, 36 tests), `test/data/icu_drugs_test.dart` (158 lines), `test/ui/calculator_modular_test.dart` (796 lines, 12 `testWidgets`), `test/clinical/pediatric_feedback_v2_fixes_test.dart` (`#L515-L541`), `test/clinical/child_pugh_not_assessed_test.dart` (190 lines), `test/clinical/drug_tier_system_test.dart` (176 lines), `test/clinical/ddi_and_citation_test.dart` (149 lines), `test/clinical/verification_ledger_test.dart` (364 lines), `test/clinical_evidence_sheet_widget_test.dart` (239 lines), `test/ui/clinical_search_bar_widget_test.dart` (173 lines), `test/verified_clinical_ui_test.dart` (234 lines), `test/ui/challenger_m1_1_ui_stress_test.dart` (839 lines).
- **Gotchas Found While Inspecting Dart & TS:**
  1. **Package DAG boundary:** `eslint.config.mjs#L99-L125` forbids `@drugph/formulary` from importing `@drugph/engine` and forbids `as` assertions. `packages/formulary/src/search.ts` MUST hold its own `DrugCategory`/`DrugClass` EN/TH labels (`unit.dart#L120-L161`, `drug_class.dart#L2-L55`) rather than importing `@drugph/engine`.
  2. **Tie-breaking & archived filtering:** `DrugSearchIndex.search` breaks ties by UTF-16 code-unit order (`a < b ? -1 : a > b ? 1 : 0`), NOT `localeCompare`. Exclude `tier === "referenceOnly"` (`archivedSpecialty`) in default `search()` unless `{ includeArchived: true }` is passed, while `catalog.findDrugById(id)` always resolves them.
  3. **No `.toFixed()` in React UI:** Dart `DosageResultCard` called `.toStringAsFixed(2)`, but `eslint.config.mjs#L69` bans `.toFixed()` outside `packages/engine/src/numeric/round.ts`. Format every numeric UI output via `roundDecimal` / `formatDartDouble` from `@drugph/engine`.
  4. **`notAssessed` vs `NKDA`:** Dart `VerifiedClinicalCalculatorScreen#L50` defaulted `_nkdaConfirmed = true`, violating `00_MASTER_PLAN.md` §4.4. Web session state MUST initialize both `hepaticImpairment` (`ChildPughClass`) and allergy status (`AllergyAssessmentStatusSchema`: `"notAssessed" | "nkdaConfirmed" | "hasAllergies"`) to `"notAssessed"`, requiring explicit user action to confirm NKDA or Normal.

## 2. Goal

Port `DrugSearchEngine` into `@drugph/formulary` with 100% parity against `07_search.jsonl` (excluding `archivedSpecialty` from default search), and deliver the bilingual (TH/EN), WCAG AAA-compliant, offline-capable PWA web application in `@drugph/web` supporting instant browser previews, authoritative server saves (`409` handling), Rule 5 non-blocking overdose display, and 1-tap population switching.

## 3. Exact Files to Create / Touch

- **READ-ONLY (Do NOT modify):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `packages/engine\**`, `packages/formulary/data/**`, `apps/api\**`.
- [NEW] `c:\Users\turbo\drugph-platform\packages\formulary\src\search.ts` & `search.test.ts` — `DrugSearchEngine`, `DrugSearchIndex`, exported from `packages/formulary/src/index.ts`.
- [NEW] `c:\Users\turbo\drugph-platform\packages\parity\src\rw09_search.parity.test.ts` — 100% parity suite against `07_search.jsonl`.
- [MODIFY] `c:\Users\turbo\drugph-platform\apps\web\package.json` — add `react`, `react-dom`, `@tanstack/react-router`, `@tanstack/react-query`, `react-hook-form`, `@hookform/resolvers`, `lucide-react`, `@fontsource/ibm-plex-sans-thai`, `@fontsource/ibm-plex-mono`, `tailwindcss`, `vite`, `@vitejs/plugin-react`, `vite-plugin-pwa`, `@testing-library/react`, `@playwright/test`, `@axe-core/playwright`, `jsdom`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\vite.config.ts`, `index.html`, `playwright.config.ts`, `src/main.tsx`, `src/styles/tokens.css`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\src\i18n\dictionary.ts` — typed TH/EN dictionary porting `ClinicalTerms` + UI strings + exact `AGENTS.md` overdose warning text.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\src\api\client.ts` & `src\state\{patientSession,cartStore,offlineSync}.ts`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\src\routes\{__root,index,drugs.$drugId,cart,history,login}.tsx`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\src\components\`: `ClinicalSearchBar.tsx`, `DrugCatalogList.tsx`, `PatientBanner.tsx`, `PatientEditDialog.tsx`, `ChildPughModal.tsx`, `RegimenSelector.tsx`, `DosingParametersForm.tsx`, `SafetyAlertBanner.tsx`, `DosageResultCard.tsx`, `ClinicalBreakdown.tsx`, `IvDiluentCompatibilityCard.tsx`, `SideEffectsSummaryCard.tsx`, `EvidencePanel.tsx`, `VerificationBanner.tsx`, `OverrideReasonDialog.tsx`, `OfflineModeBanner.tsx`, `VersionMismatchModal.tsx`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\web\src\__tests__\*.test.tsx` & `apps\web\e2e\clinical.spec.ts`.
- [MODIFY] `c:\Users\turbo\drugph-platform\docs\TRACEABILITY.md` — record RW-09 search + UI coverage.

## 4. Implementation Steps

1. **Port `DrugSearchEngine` (`packages/formulary/src/search.ts`):**
   - Port `normalize`, regexes, `calculateLevenshtein` (`maxDistance = 2`, min len `4`), all 10 `MatchedReasonType` weights (`1000..50`), `_clinicalIndicationSynonyms` (10), `_thaiCategoryMap` (14), `_thaiDrugClassMap` (7), and UTF-16 tie-breaking. Exclude `tier === "referenceOnly"` unless `{ includeArchived: true }`.
   - Port `drug_search_test.dart` (36 tests) + `icu_drugs_test.dart` and verify 100% parity against `07_search.jsonl` in `packages/parity/src/rw09_search.parity.test.ts`.

```ts
export interface DrugSearchOptions {
  readonly categoryFilter?: DrugCategory | undefined;
  readonly limit?: number | undefined;
  readonly includeArchived?: boolean | undefined; // default false
}
export interface DrugSearchResult {
  readonly drug: Drug;
  readonly score: number;
  readonly matchedReasons: readonly MatchedReason[];
  readonly highlightTokens: readonly string[];
  readonly highlights: readonly TextMatchHighlight[];
}
```

2. **Scaffold Vite + React + TanStack Router/Query + Tailwind + shadcn/ui + PWA (`apps/web/`):**
   - Configure 8-pt spacing tokens, self-hosted `@fontsource/ibm-plex-sans-thai` + `@fontsource/ibm-plex-mono` (`tabular-nums`), and `vite-plugin-pwa`. When offline, display prominent `OfflineModeBanner` indicating **Preview-Only Mode** (local `@drugph/engine` works; server audit/save is disabled with queued-action warning).
3. **Map Oracle Screens/Widgets to React Components:**

| Dart Oracle Widget / Screen | Target React Component (`apps/web/src/`) | Key Parity Behaviors |
|---|---|---|
| `HomeScreen` + `ClinicalSearchBar` | `routes/index.tsx` + `ClinicalSearchBar.tsx` | Tier chips, 250ms debounce, highlight tokens, `>=48px` clear button |
| `CalculatorScreen` + `CalculatorController` | `routes/drugs.$drugId.tsx` | `>=960px` dual-pane vs mobile sticky bar, 4 UI states, instant preview |
| `SafetyAlertBanner` + `DosageResultCard` | `SafetyAlertBanner.tsx` + `DosageResultCard.tsx` | `DEC-OVERDOSE-001` exact TH banner; `calculatedDose` & `roundedDose` always visible |
| `RegimenSelectorSection` | `RegimenSelector.tsx` | `DEC-PED-AUDIENCE-001` hard-block + 1-tap audience switch button |
| `DosingParametersForm` + `PatientEditDialog` + `ChildPughCalculatorSheet` | `DosingParametersForm.tsx`, `PatientEditDialog.tsx`, `ChildPughModal.tsx` | Zero-PII default, explicit `notAssessed` vs `NKDA` / `Normal`, RRT selector |
| `ClinicalEvidenceSheet` + `_buildVerificationBanner` | `EvidencePanel.tsx` + `VerificationBanner.tsx` | Opens from every result; `#renal`/`#hepatic` scroll; `VerificationStatus` badge |
| `PrescriptionCartScreen` + `HistoryScreen` | `routes/cart.tsx` + `routes/history.tsx` | Common vs collapsed Less-Common DDIs; server audit + CSV view |

4. **Enforce Dual Execution & Error Recovery:**
   - Instant preview computes via `PharmacistCalculator.calculateDose`; clicking Save sends `POST /api/calculate` (`RW-08`) with `engineVersion` and `formularyVersion`. On `409 Conflict`, display `VersionMismatchModal` preserving unsaved inputs and offering one-click reload.
   - Support `POST /api/calculate/:id/override` via `OverrideReasonDialog` for `DEC-AKI-001` / overdose audit documentation.
5. **Testing (`Vitest` + `Playwright` + `@axe-core/playwright`):**
   - Port key `testWidgets` cases into Testing Library tests (`calculator_modular_test.dart`, `pediatric_feedback_v2_fixes_test.dart`, `child_pugh_not_assessed_test.dart`, `drug_tier_system_test.dart`, `ddi_and_citation_test.dart`, `verification_ledger_test.dart`, `clinical_evidence_sheet_widget_test.dart`, `verified_clinical_ui_test.dart`).
   - Run Playwright E2E verifying overdose visibility, 1-tap audience switch, `409` mismatch modal, `EvidencePanel`, `notAssessed` vs `NKDA`, offline preview banner, and `@axe-core/playwright` (0 critical/serious violations, `>= 48x48px` hit targets).

## 5. Acceptance Criteria

- [ ] `packages/formulary/src/search.ts` achieves **100%** parity on `07_search.jsonl` and passes `>= 36` ported search tests; default search hides `archivedSpecialty` while direct ID lookup resolves all 123 drugs.
- [ ] Overdose banner shows exact `AGENTS.md` Thai text with `calculatedDose` & `roundedDose` always visible (`DEC-OVERDOSE-001`).
- [ ] Audience mismatch shows hard-block + 1-tap switch (`DEC-PED-AUDIENCE-001`); `EvidencePanel` opens from every result; `notAssessed` never defaults to `NKDA` or `Normal`.
- [ ] Instant `@drugph/engine` preview + authoritative `POST /api/calculate` save with `409` handling and offline PWA preview-only banner work end-to-end.
- [ ] `>= 30` Vitest component tests, `>= 6` Playwright E2E tests, `@axe-core/playwright` accessibility gate, and `pnpm.cmd verify` pass 100%.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd --filter @drugph/formulary typecheck && pnpm.cmd --filter @drugph/formulary lint && pnpm.cmd --filter @drugph/formulary test
pnpm.cmd --filter @drugph/parity test:parity
pnpm.cmd --filter @drugph/web typecheck && pnpm.cmd --filter @drugph/web lint && pnpm.cmd --filter @drugph/web test
pnpm.cmd --filter @drugph/web exec playwright test
pnpm.cmd verify
```

## 7. Forbidden Actions

- Do NOT call `.toFixed()`, `.toPrecision()`, or `Math.round()` in `apps/web` or `packages/formulary`; always use `packages/engine/src/numeric/round.ts`.
- Do NOT import `@drugph/engine` in `packages/formulary` or use `as` assertions in `packages/formulary/src/` (`eslint.config.mjs`).
- Do NOT mask `calculatedDose`/`roundedDose` on overdose (`DEC-OVERDOSE-001`), coerce `notAssessed` to `NKDA`/`Normal`, or bypass `409` mismatch checks.
- Do NOT reference external CDN font/script URLs at runtime; bundle `@fontsource/*` for air-gapped hospitals.
- Do NOT modify `c:\Users\turbo\drugforPh\lib\`, `assets\`, or golden vectors; ALWAYS use `pnpm.cmd` in PowerShell.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)
````text
คุณคือ Senior TypeScript/React Clinical Frontend Engineer ที่เชี่ยวชาญ React, TanStack Router/Query, Tailwind, shadcn/ui, WCAG AAA Accessibility และ PWA

ก่อนเขียนโค้ด ให้เปิดอ่านไฟล์เหล่านี้ให้ครบ:
1. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md
2. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-09_web_ui.md
3. c:\Users\turbo\drugforPh\AGENTS.md
4. Oracle Dart: lib/data/drug_search_engine.dart, lib/core/formatters/clinical_terms.dart, lib/ui/calculator/{calculator_screen.dart,widgets/*}, lib/ui/widgets/{clinical_evidence_sheet.dart,patient_edit_dialog.dart,child_pugh_sheet.dart}, lib/ui/{home_screen.dart,prescription_cart_screen.dart,history_screen.dart}
5. TS existing: packages/formulary/src/catalog.ts, apps/web/src/index.ts, packages/schema/src/{patient,verifiedKb}.ts

เป้าหมาย (RW-09):
พอร์ต DrugSearchEngine ไปยัง packages/formulary/src/search.ts ให้ผ่าน parity 100% กับ 07_search.jsonl (ตัด archivedSpecialty จาก search ปกติ แต่ค้นด้วย ID ได้) และสร้าง Web UI + PWA ใน apps/web ด้วย Vite + React + TS + TanStack Router/Query + Tailwind + shadcn/ui + react-hook-form + zod

กฎเหล็กที่ห้ามละเมิด:
- Parity & Port ≠ Improve: คะแนน search 10 ระดับ, tie-breaking (UTF-16), Thai synonyms, Levenshtein (<=2, len>=4) ต้องตรงกับ Oracle 100%
- Numeric & ESLint: ห้ามใช้ .toFixed(), Math.round(), any, !, @ts-ignore ใน apps/web หรือ packages/formulary ให้จัดรูปแบบตัวเลขผ่าน roundDecimal/formatDartDouble จาก @drugph/engine เท่านั้น และห้าม packages/formulary import @drugph/engine
- Non-Blocking Overdose (DEC-OVERDOSE-001): แสดง calculatedDose + roundedDose เสมอ พร้อมแถบเตือนแดง/ส้มข้อความตรงตาม AGENTS.md
- DEC-PED-AUDIENCE-001: Hard-block พร้อมปุ่มสลับสูตรเด็ก/ผู้ใหญ่ 1 แตะ; เปิด EvidencePanel ได้ทุกผลคำนวณ; แยก notAssessed ออกจาก NKDA/Normal ชัดเจน
- Dual Execution & PWA: Preview ทันทีด้วย @drugph/engine + บันทึกจริงผ่าน POST /api/calculate (จัดการ 409 Conflict อย่างปลอดภัย) และเตือนโหมด Offline Preview-Only ชัดเจน ใช้ pnpm.cmd เสมอใน PowerShell

ขั้นตอนโดยย่อ:
1. สร้าง branch rw-09-web-ui พอร์ต DrugSearchEngine -> packages/formulary/src/search.ts และผ่าน parity 07_search.jsonl + test/data/drug_search_test.dart
2. ตั้งค่า Vite + Tailwind + shadcn/ui + bundled IBM Plex Sans Thai/Mono + PWA ใน apps/web
3. พอร์ต dictionary TH/EN (ClinicalTerms), Home/Catalog, Calculator (split view >=960px, 4 UI states, 48x48dp, WCAG AAA), EvidencePanel, Cart DDI, History/Audit, Patient/Child-Pugh modals
4. เขียน Vitest + Testing Library (พอร์ตเคส testWidgets สำคัญ), Playwright E2E และ @axe-core/playwright gate
5. อัปเดต docs/TRACEABILITY.md

เงื่อนไขหยุดถามผู้ใช้:
หาก 07_search.jsonl ยังไม่มีหรือ parity ไม่ตรงกับ Oracle (เช่น archivedSpecialty หรือ rank) ให้หยุดแจ้งผู้ใช้ทันที

นิยามของเสร็จ (Definition of Done):
รันคำสั่งใน Section 6 (ใช้ pnpm.cmd) ทั้งหมดรวม Playwright + axe-core และ pnpm.cmd verify ให้ผ่าน 100% พร้อมแนบผลรันจริง
````
