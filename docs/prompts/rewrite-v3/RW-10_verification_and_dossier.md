# RW-10: Verification Workflow, Thai Dossier PDF & Traceability

> **Phase:** 5 (Clinical Governance & Dossier) | **Depends on:** RW-08 | **Estimated effort:** 2-3 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

Drugph v2 enforces strict clinical governance: no drug may display verified status without real human Pharmacist (`ภก.`/`ภ.`) + Physician (`ว.`) sign-off across 100% of its active regimens (`>= 80%` Core pilot gate), and any edit to regimen math automatically invalidates prior sign-offs. In v3, sign-offs move from static JSON to PostgreSQL (`regimen_signoffs` from RW-08) bound to `formularyVersion` + a SHA-256 regimen fingerprint, while the PDF dossier moves from Dart's `pdf` package (`ThaiFont.ttf`) to HTML -> Playwright Chromium with bundled `IBM Plex Sans Thai` for accurate Thai glyph shaping and line-breaking.

| Oracle / Existing File | Lines | Key Symbols & Purpose |
|---|---:|---|
| [generate_pharmacist_dossier_pdf.dart](file:///c:/Users/turbo/drugforPh/tool/generate_pharmacist_dossier_pdf.dart#L1-L1935) | 1,935 | CLI flags (`--tier`, `--batch`, `--batch-size`, `--out`, `--ledger`, `--sync-ledger`), 4 full-dossier sections + 5-drug batches, Thai `ภ.`/`ว.` boxes |
| [verify_clinical_governance.dart](file:///c:/Users/turbo/drugforPh/tool/verify_clinical_governance.dart#L1-L120) | 120 | 4-step CI governance gate (tier counts, Core ledger, NICU bands/ledger, HospitalProfile) |
| [verification_ledger_service.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/verification_ledger_service.dart#L1-L193) | 193 | `computeRegimenFingerprint`, `evaluateDrug`, `isRegimenVerified`, `evaluatePilotReleaseGate` (80% threshold) |
| [verification_ledger.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/verification_ledger.dart#L1-L169) | 169 | `DrugLedgerStatus`, `VerificationLedgerEntry`, `DrugVerificationSummary`, `PilotReleaseGateResult` |
| [schema_validator.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/schema_validator.dart#L397-L539) | 539 | `isValidThaiMedicalLicense` (`ภก./ภ./ว.`), `isValidIsoDate`, `isPlaceholderReviewer`, `validateLedgerEntry` |
| [pending_pharmacist_registry.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/pending_pharmacist_registry.dart#L1-L694) | 694 | `PendingPharmacistRegistry.allDecisions` (`DEC-PND-001`..`006`) |
| [drug.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/drug.dart#L373-L388) | 800 | `canonicalRegimenId` (`L373-388`) and `regimenIdAt` / `regimenIdFor` (`L775-796`) |
| [provenance.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/provenance.dart#L85-L89) | 91 | `VerificationStatus` enum (`verified`, `pendingReview`, `unverified`) |
| [verification_ledger.json](file:///c:/Users/turbo/drugforPh/assets/data/verification_ledger.json#L1-L869) | 869 | 96 Core regimens across 34 drugs (`0/34` signed — zero fake sign-offs) |
| [neonatal_verification_ledger.json](file:///c:/Users/turbo/drugforPh/assets/data/neonatal_verification_ledger.json#L1-L86) | 86 | 9 NICU regimens across 7 drugs (`0/9` signed) |
| [VERIFICATION_PROTOCOL.md](file:///c:/Users/turbo/drugforPh/docs/VERIFICATION_PROTOCOL.md#L1-L99) | 99 | 5-step SOP & 7 approved clinical textbook families |
| [CLINICAL_ADVISOR_PACK.md](file:///c:/Users/turbo/drugforPh/docs/clinical/CLINICAL_ADVISOR_PACK.md#L1-L68) | 68 | 30-min batch review rubric (`>= 28/34` Core gate) |

- **Existing TS baseline (`drugph-platform`):** `tools/dossier/src/index.ts`, `packages/schema/src/{enums,drug,formulary}.ts`, `packages/formulary/src/{canonical,catalog,loader}.ts`, `docs/{TRACEABILITY,DIVERGENCES}.md`.
- **Related v2 tests to port:** [`verification_ledger_test.dart`](file:///c:/Users/turbo/drugforPh/test/clinical/verification_ledger_test.dart#L1-L364) (7 cases), [`hospital_profile_config_test.dart`](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L529-L594) (fingerprint guard), [`neonatal_dose_band_test.dart`](file:///c:/Users/turbo/drugforPh/test/clinical/neonatal_dose_band_test.dart#L456-L524), [`dossier_pdf_and_checklist_test.dart`](file:///c:/Users/turbo/drugforPh/test/dossier_pdf_and_checklist_test.dart#L1-L119) (3 cases), [`challenger_phase2_empirical_test.dart`](file:///c:/Users/turbo/drugforPh/test/challenger_phase2_empirical_test.dart#L151-L185).
- **DEC-ids:** `DEC-PND-001`..`006`, open `DEC-RENAL-001/002`, `DEC-CAP-001`, `DEC-TITR-001`, `DEC-AKI-001`, ratified `DEC-OVERDOSE-001`, `DEC-ALLERGY-001`, `DEC-PED-AUDIENCE-001` (`00_MASTER_PLAN.md` §4.5).
- **Critical Gotchas:**
  1. **Do NOT break RW-02 formulary round-trip SHA-256:** `VerificationStatusSchema` (`["verified", "pendingReview", "unverified"]`) in `packages/schema/src/enums.ts` is parsed inside `DrugSchema` by `packages/formulary/src/loader.ts`. Keep `VerificationStatusSchema` untouched; add a dedicated `RegimenSignoffStatusSchema` (`["pendingReview", "pharmacistVerified", "physicianVerified", "active", "invalidated"]`) for PostgreSQL `regimen_signoffs` and API responses.
  2. **Fingerprint upgrade (FNV-1a -> SHA-256):** Dart v2 hashed 13 fields with 32-bit FNV-1a (`REG-XXXXXXXX`) and only `renalAdjustments?.length`. v3 must compute **SHA-256** over `canonicalizeJsonValue` of all clinical regimen fields (`limits`, `renalAdjustments`, `renalReplacementProtocols`, `phases`, `doseCap`, `population`, `reconstitution`, etc.) so *any* clinical change invalidates sign-off.
  3. **Formulary drug count:** Currently 119 drugs (`34` core, `85` extended, `0` referenceOnly) pending `RW-06R` (`123` with 4 archived specialty drugs). Do not hardcode `119` or `123` inside dossier rendering.
  4. **Strict validation:** Port `_thaiLicenseRegex` (`^(?:ภก\.|ภ\.|ว\.)\s*\d{4,6}$`), calendar-valid `YYYY-MM-DD` date check (reject `2026-02-30`), placeholder reviewer rejection, and `(Pending)` rejection in `sourceChecked`.

## 2. Goal

Implement the tamper-evident 4-stage clinical sign-off workflow (`pendingReview` -> `pharmacistVerified` -> `physicianVerified` -> `active`) in `@drugph/schema`, `@drugph/formulary`, and `@drugph/api` backed by PostgreSQL `regimen_signoffs`, `formularyVersion`, and SHA-256 regimen fingerprints. Port the Thai verification dossier generator to `@drugph/dossier` (`tools/dossier`) using HTML + Playwright Chromium + bundled `IBM Plex Sans Thai`, and automate `docs/TRACEABILITY.md` generation + CI governance checks.

## 3. Exact Files to Create / Touch

- **READ-ONLY (do NOT modify):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `c:\Users\turbo\drugforPh\tool\**`, `packages/parity/vectors/**`.
- **[NEW]** `c:\Users\turbo\drugph-platform\packages\schema\src\governance.ts` (and export from `packages\schema\src\index.ts`)
- **[NEW]** `c:\Users\turbo\drugph-platform\packages\formulary\src\governance.ts` and `governanceNode.ts` (export pure helpers from `src\index.ts`, SHA-256 fingerprint via `src\loader.ts` / `@drugph/formulary/node`)
- **[NEW]** `c:\Users\turbo\drugph-platform\apps\api\src\services\signoffService.ts`, `apps\api\src\routes\governance.ts`, `apps\api\src\routes\governance.test.ts` (wire `regimen_signoffs` table from RW-08)
- **[NEW]** `c:\Users\turbo\drugph-platform\tools\dossier\assets\fonts\` (`IBMPlexSansThai-{Regular,Medium,SemiBold,Bold}.ttf`, `IBMPlexMono-Regular.ttf` copied from `drugforPh/assets/fonts/`)
- **[NEW]** `c:\Users\turbo\drugph-platform\tools\dossier\src\{cli,template,pdfRenderer,ledgerSync,pendingDecisions}.ts`, `tools\dossier\src\{governance.test,cli.test}.ts`, update `tools\dossier\{package.json,src\index.ts}`
- **[NEW]** `c:\Users\turbo\drugph-platform\scripts\{verify-governance,generate-traceability}.ts`, update root `package.json` and `.github\workflows\ci.yml`
- **Update:** `c:\Users\turbo\drugph-platform\docs\TRACEABILITY.md` (auto-generated) and link `docs\DIVERGENCES.md`.

## 4. Implementation Steps

1. **Governance Schemas (`packages/schema/src/governance.ts`):**
   Define `.strict()` Zod schemas keeping `VerificationStatusSchema` unchanged:
   ```ts
   export const RegimenSignoffStatusSchema = z.enum([
     "pendingReview",
     "pharmacistVerified",
     "physicianVerified",
     "active",
     "invalidated",
   ]);
   export const SignoffStepInputSchema = z.object({
     drugId: z.string().min(1),
     regimenId: z.string().min(1),
     reviewerName: z.string().min(2),
     licenseNo: z.string().min(5),
     verifiedDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
     sourceChecked: z.string().min(3),
     notes: z.string().nullable().optional().default(null),
   }).strict();
   ```
   Also define `RegimenSignoffRecordSchema`, `PilotReleaseGateSchema`, and `PendingClinicalDecisionSchema`.
2. **SHA-256 Regimen Fingerprint & Gate Logic (`packages/formulary/src/`):**
   - Port `resolveRegimenIdAt(drug, index)` matching Dart `Drug.regimenIdAt` (`drug.dart` L775-784) and `canonicalRegimenFingerprintPayload(drugId, regimenId, regimen)` using `canonicalizeJsonValue`.
   - In `@drugph/formulary/node`, implement `computeRegimenFingerprintSha256(drugId, regimenId, regimen): string` returning 64-char hex SHA-256 via `node:crypto` over `encodeCanonicalJson(payload)`.
   - Port `isValidThaiMedicalLicense`, `isValidIsoCalendarDate` (strict UTC `Date` round-trip rejecting `2026-02-30`), `isPlaceholderReviewer`, `evaluateDrugSignoffSummary` (100% active regimens rule), and `evaluatePilotReleaseGate` (`>= 80%` Core threshold).
3. **API Sign-Off Workflow & Auto-Invalidation (`apps/api/src/`):**
   - Persist sign-offs in RW-08 `regimen_signoffs` table keyed by `(drugId, regimenId, formularyVersion, regimenFingerprintSha256)`.
   - State machine transitions:
     - `POST /api/v1/governance/signoffs/pharmacist` (RBAC: `pharmacist` or `admin`; requires valid `ภก.`/`ภ.` license): `pendingReview | invalidated` -> `pharmacistVerified`.
     - `POST /api/v1/governance/signoffs/physician` (RBAC: `physician` or `admin`; requires valid `ว.` license): `pharmacistVerified` -> `physicianVerified`, then immediately promotes to `active` when both signatures match current `(formularyVersion, regimenFingerprintSha256)` (or add explicit `POST .../activate` for PTC admin if RW-08 defines 2-step + activate).
     - `GET /api/v1/governance/status`: compares stored `(formularyVersion, regimenFingerprintSha256)` against live `FormularyCatalog`; any mismatch automatically reports `invalidated` (effective `pendingReview` in UI) and triggers `isPilotReady: false` if Core coverage drops `< 80%`.
     - Write every sign-off/invalidation event into RW-08 append-only `audit_log`.
4. **Thai HTML -> Playwright Chromium PDF Dossier (`tools/dossier/`):**
   - Port all CLI flags from `generate_pharmacist_dossier_pdf.dart` (`--help`, `--tier core|extended|all`, `--batch <n|all>`, `--batch-size <1..20>`, `--out <path>`, `--ledger <path>`, `--sync-ledger`) plus `--neonatal` support.
   - Build self-contained HTML/CSS template embedding `@font-face` data URIs / local file URLs for `IBM Plex Sans Thai` + `IBM Plex Mono`, A4 print CSS (`@page { size: A4; margin: 14mm; }`, `break-inside: avoid`, `word-break: normal; overflow-wrap: anywhere` for clean Thai line-breaking).
   - Port all 4 full-dossier sections (Cover + 8 textbooks + metrics, 14 High-Alert Monographs, General Formulary table, 6 `DEC-PND-001..006` appendix cards, Final `ภ.`/`ว.` certification page -> `review/Clinical_Verification_Dossier.pdf`) and 5-drug batch mode (`review/batches/Clinical_Verification_Batch_XX_<tier>.pdf`).
   - Add Playwright dependency in `tools/dossier/package.json` using headless Chromium `page.pdf({ format: 'A4', printBackground: true })`.
5. **Traceability Auto-Generator & CI Governance Gate (`scripts/`):**
   - `scripts/generate-traceability.ts`: reads `packages/parity/vectors/manifest.json` + `*.jsonl` (`fn` counts), parses `packages/parity/src/rw*.parity.test.ts` & `docs/DIVERGENCES.md`, and deterministically updates `docs/TRACEABILITY.md` (preserving RW-00..RW-12 status table, updating vector/function counts and `DIVERGENCES.md` links).
   - `scripts/verify-governance.ts`: ports `tool/verify_clinical_governance.dart` checks (catalog tier counts, zero fake sign-offs in seed ledgers, SHA-256 fingerprint validation, 9 NICU band zero-gap check via `NeonatalBandValidator`, traceability drift check `--check`). Wire into root `package.json` and `.github/workflows/ci.yml`.
6. **Tests:**
   - Port all cases from `verification_ledger_test.dart`, `hospital_profile_config_test.dart` (fingerprint guard), and `dossier_pdf_and_checklist_test.dart` into Vitest.
   - Add `fast-check` property test proving any single mutation to dose/limit/frequency/renal tier produces a distinct SHA-256 fingerprint and auto-invalidates sign-off.
   - Add RBAC Fastify injection tests (pharmacist cannot sign `ว.` step; physician cannot bypass `ภก.` step; modified formulary drug invalidates `active` -> `invalidated`).
   - Add `@drugph/dossier` CLI smoke test generating a non-empty A4 PDF (`%PDF-` header, `%%EOF` footer, `> 50 KB`) and `--sync-ledger` check.

## 5. Acceptance Criteria

- [ ] `RegimenSignoffStatusSchema` enforces `pendingReview` -> `pharmacistVerified` -> `physicianVerified` -> `active` (+ `invalidated`) without breaking `RW-02` `DrugSchema` round-trip SHA-256 (`119/119` or `123/123` drugs).
- [ ] Editing any clinical regimen field changes its SHA-256 fingerprint and invalidates sign-off automatically (`>= 10` unit + `fast-check` property tests passing).
- [ ] Sign-off API enforces RBAC (`pharmacist` vs `physician`), valid Thai `ภก.`/`ภ.`/`ว.` license format, calendar-valid `YYYY-MM-DD`, and rejects placeholder names (`>= 8` API integration tests passing).
- [ ] `tools/dossier` generates valid non-empty Thai PDFs (`%PDF-` ... `%%EOF`) in both full (`review/Clinical_Verification_Dossier.pdf`) and 5-drug batch modes using bundled `IBM Plex Sans Thai` via Playwright Chromium.
- [ ] `scripts/generate-traceability.ts` keeps `docs/TRACEABILITY.md` synced with `packages/parity/vectors/` and `docs/DIVERGENCES.md` (`--check` passes in CI).
- [ ] `pnpm.cmd verify`, `pnpm.cmd governance:verify`, and `pnpm.cmd dossier --tier core --batch 1` exit 0 with zero ESLint/typecheck errors.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd --filter @drugph/schema typecheck
pnpm.cmd --filter @drugph/formulary test
pnpm.cmd --filter @drugph/api test
pnpm.cmd --filter @drugph/dossier test
pnpm.cmd dossier
pnpm.cmd dossier -- --tier core --batch 1 --batch-size 5
pnpm.cmd governance:verify
pnpm.cmd traceability:generate -- --check
pnpm.cmd verify
```

## 7. Forbidden Actions

- **NEVER** pre-populate fake `verified` sign-offs, fake `ภก.`/`ว.` license numbers, or `active` statuses in seed data or generated ledgers (`WP-13` anti-hallucination rule).
- **NEVER** mutate `VerificationStatusSchema` inside `DrugSchema` in a way that breaks RW-02 canonical formulary hashes.
- **NEVER** allow physician sign-off (`ว.`) to skip prior pharmacist verification (`ภก.`/`ภ.`) or allow unprivileged users to sign off regimens.
- **NEVER** render dossier PDFs by fetching remote Google Fonts CDN at runtime (breaks air-gapped requirement).
- **NEVER** alter golden vectors or modify `c:\Users\turbo\drugforPh\lib\**` or `assets\**`, and never use `any` or `as` casts on clinical records.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)

````text
คุณคือ Senior TypeScript & Clinical Governance Engineer สำหรับระบบ Drugph v3 (`c:\Users\turbo\drugph-platform`)

## ไฟล์ที่ต้องอ่านก่อนเริ่มงาน (ห้ามข้าม)
1. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md` (กฎข้อ 4.1-4.6, Type Safety 4.4, DEC-ids)
2. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-10_verification_and_dossier.md` (สเปกของ RW-10)
3. `c:\Users\turbo\drugforPh\AGENTS.md` (กฎเหล็ก 5 ข้อ)
4. ไฟล์ Oracle (READ-ONLY): `tool/generate_pharmacist_dossier_pdf.dart`, `tool/verify_clinical_governance.dart`, `lib/core/domain/verification_ledger_service.dart`, `lib/core/validators/schema_validator.dart` (L397-539), `lib/core/domain/pending_pharmacist_registry.dart`
5. โค้ด TS เดิมใน `packages/schema`, `packages/formulary`, `apps/api`, `tools/dossier` และ `docs/TRACEABILITY.md`

## เป้าหมายและขั้นตอนโดยย่อ
1. เพิ่ม `RegimenSignoffStatusSchema` (`pendingReview` -> `pharmacistVerified` -> `physicianVerified` -> `active` + `invalidated`) ใน `packages/schema` โดยคง `VerificationStatusSchema` เดิมไว้เพื่อไม่ให้ canonical hash ของ RW-02 พัง
2. พอร์ต SHA-256 regimen fingerprint (`canonicalizeJsonValue`) และตัวตรวจใบอนุญาตไทย (`ภก./ภ./ว.`), ปฏิทิน ISO, placeholder และ Pilot Gate (`>= 80%` Core + 100% active regimens)
3. สร้าง API endpoints สำหรับเภสัชกรและแพทย์พร้อม RBAC + auto-invalidation เมื่อสูตรยาเปลี่ยน + บันทึก `audit_log`
4. พัฒนา `@drugph/dossier` (`tools/dossier`) แบบ HTML -> Playwright Chromium PDF พร้อมฝังฟอนต์ `IBM Plex Sans Thai` แบบ offline รองรับ `--tier`, `--batch`, `--batch-size`, `--sync-ledger`, `--out` และกล่องลงนาม `ภ.`/`ว.`
5. สร้าง `scripts/generate-traceability.ts` อัปเดต `docs/TRACEABILITY.md` (เชื่อม `docs/DIVERGENCES.md`) และ `scripts/verify-governance.ts` พร้อมเขียน unit (`fast-check`), RBAC API tests และ dossier CLI smoke test (`%PDF-` ... `%%EOF`)

## กฎเหล็กที่ห้ามละเมิด
- ใช้ `pnpm.cmd` เท่านั้นใน PowerShell (ห้ามใช้ `pnpm` ตรงๆ)
- Parity gate & Port != Improve: ห้ามแก้ golden vectors หรือเปลี่ยนพฤติกรรมสูตรคำนวณ/ข้อมูลยา และห้ามแก้ `drugforPh/lib/` หรือ `assets/`
- Numeric policy, Non-blocking overdose & `notAssessed`: ปัดเศษผ่าน `numeric/round.ts` เท่านั้น, ห้ามซ่อนตัวเลข Overdose, ห้ามตีความ `notAssessed` เป็นค่าปกติ
- Type safety: ห้ามใช้ `any`, `@ts-ignore`, `!` หรือ `as` cast กับข้อมูลคลินิก (ใช้ Zod `.parse`)
- ห้ามใส่ข้อมูลรับรองปลอม (`verified: true` หรือเลข `ภก./ว.` ปลอม) และห้ามดึงฟอนต์จากอินเทอร์เน็ต

## เงื่อนไขที่ต้องหยุดถามผู้ใช้
- Schema ของ `regimen_signoffs` หรือ RBAC roles ใน RW-08 ต่างจากสเปกนี้
- พบความไม่ตรงกันของสูตร/parity แบบ (b)/(c) หรือ `TODO(clinical-source)`

## Definition of Done
- รันคำสั่งใน Section 6 ด้วย `pnpm.cmd` ครบทุกคำสั่งจนผ่าน 100% และแปะ output จริงทั้งหมดในคำตอบสุดท้าย
````
