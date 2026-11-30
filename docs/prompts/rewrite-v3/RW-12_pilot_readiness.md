# RW-12: Shadow-Mode Hospital Pilot, PDPA & SaMD Regulatory Readiness

> **Phase:** 6 (Hospital Pilot & Regulatory Readiness) | **Depends on:** RW-11 | **Estimated effort:** 2 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

Drugph v2 already shipped foundational hospital pilot, PDPA, and Thai FDA SaMD documentation under WP-15 (`07de6a3`) and clinical advisor workflows under WP-13 (`CLINICAL_ADVISOR_PACK.md`). RW-12 adapts and extends those exact documents for the on-premise TypeScript platform (`apps/api` + PostgreSQL `audit_log` + `regimen_signoffs`) so a Thai hospital Pharmacy & Therapeutics Committee (PTC) and Data Protection Officer (DPO) can execute a **safe parallel shadow-mode pilot** without replacing standard double-check workflows or making premature regulatory claims.

| Oracle / Existing File | Lines | Key Symbols & Purpose |
|---|---:|---|
| [HOSPITAL_PILOT_KIT.md](file:///c:/Users/turbo/drugforPh/docs/startup/HOSPITAL_PILOT_KIT.md#L1-L122) | 122 | Medscape comparison, 5-min ward demo, UAT form, KPIs (`>= 40%` TTD, `100%` near-miss), `HospitalProfile`, 8-wk pilot |
| [PRIVACY_AND_SAMD_CHECKLIST.md](file:///c:/Users/turbo/drugforPh/docs/startup/PRIVACY_AND_SAMD_CHECKLIST.md#L1-L54) | 54 | PDPA B.E. 2562 notice template, Thai FDA SaMD status disclaimer, Medical Device Act B.E. 2551, 5 hard-stop gates |
| [WP-15_startup_readiness.md](file:///c:/Users/turbo/drugforPh/docs/prompts/feedback-v2/WP-15_startup_readiness.md#L1-L48) | 48 | Hospital customization scope & legal non-claim guardrails |
| [CLINICAL_ADVISOR_PACK.md](file:///c:/Users/turbo/drugforPh/docs/clinical/CLINICAL_ADVISOR_PACK.md#L1-L68) | 68 | `>= 80%` Core gate (`>= 28/34` drugs), 30-min batch review rubric, `DEC-PND-001`..`006` |
| [VERIFICATION_PROTOCOL.md](file:///c:/Users/turbo/drugforPh/docs/VERIFICATION_PROTOCOL.md#L1-L99) | 99 | 7 approved clinical textbooks & 5-step verification SOP |
| [QA_PREP.md](file:///c:/Users/turbo/drugforPh/docs/06-presentation/QA_PREP.md#L73-L80) | 80 | Phases 4-6 pilot/NICU/SaMD release gates |
| [calculation_log.dart](file:///c:/Users/turbo/drugforPh/lib/core/audit/calculation_log.dart#L267-L393) | 411 | `isIncidentCandidate`, `exportAnonymizedJsonList`, 17-column `exportAnonymizedCsv` |
| [pii_sanitizer.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart#L1-L152) | 152 | `pseudonymizePatientId` (`ANON-XXXXXXXX`), Thai CID/HN/phone/name stripping |
| [hospital_profile.dart](file:///c:/Users/turbo/drugforPh/lib/core/models/hospital_profile.dart#L1-L265) | 265 | `HospitalProfile`, `StockedConcentrations`, `HighAlertOverride` |
| [default_hospital_profile.json](file:///c:/Users/turbo/drugforPh/assets/data/hospitals/default_hospital_profile.json#L1-L16) | 16 | Baseline Thai hospital profile JSON (`1.0.0`) |

- **Related v2 tests to reference:** [`hospital_profile_config_test.dart`](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L323-L466) (PII stripping & anonymized audit CSV/JSON exports).
- **DEC-ids & Master Plan:** `DEC-OVERDOSE-001`, `DEC-PED-AUDIENCE-001`, `DEC-ALLERGY-001`, `DEC-AKI-001`, `DEC-RENAL-001/002`, `DEC-CAP-001`, `DEC-TITR-001`, `DEC-PND-001`..`006`; `00_MASTER_PLAN.md` §7 (human-only tasks) & §8 (shadow mode & unverified banner).
- **Critical Gotchas:**
  1. **Zero false SaMD claims:** `PRIVACY_AND_SAMD_CHECKLIST.md` L3-4 explicitly records that Drugph **has NOT yet received SaMD approval or an exemption letter from the Thai FDA (อย.)**. Do NOT add any legal claim beyond `00_MASTER_PLAN.md` §7 (Thai Medical Device Act B.E. 2551, amended B.E. 2562 + pre-submission consultation with Thai FDA Medical Device Control Division) and `PRIVACY_AND_SAMD_CHECKLIST.md`.
  2. **Shadow-mode strictness:** Drugph runs strictly alongside existing hospital verification (`HOSPITAL_PILOT_KIT.md` L117); clinicians MUST complete standard hospital calculation/double-check first and never act solely on unverified regimens.
  3. **PDPA reconciliation exports:** `scripts/shadow-reconcile.ts` must compare pharmacist shadow logs against `audit_log` using pseudonymized case IDs (`ANON-XXXXXXXX`) and reject/redact any accidental Thai 13-digit CID, HN, phone, or patient name before producing PTC summary reports.
  4. **Explicit AI vs Human separation:** AI drafts operational docs, checklists, manuals, and reconciliation scripts; ONLY authorized humans can approve PTC pilots, consult Thai FDA, sign DPIA/DPA, adjudicate `DIV-xxx` / `DEC-PND-*`, or sign `ภ.`/`ว.` regimens.

## 2. Goal

Port and upgrade the WP-15 hospital pilot, Thai user training, PDPA/DPIA, and Thai FDA SaMD readiness pack into `drugph-platform` tailored to the on-premise Fastify/PostgreSQL architecture. Deliver an automated shadow-mode audit reconciliation script (`scripts/shadow-reconcile.ts`), quantitative go/no-go and clinical rollback protocols, and a crystal-clear boundary separating AI-producible artifacts from mandatory human-only regulatory and clinical sign-offs.

## 3. Exact Files to Create / Touch

- **READ-ONLY (do NOT modify):** `c:\Users\turbo\drugforPh\docs\**`, `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `packages/parity/vectors/**`.
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\pilot\SHADOW_MODE_PROTOCOL.md` (shadow workflow, 8-wk cadence ported from `HOSPITAL_PILOT_KIT.md`, discrepancy triage, quantitative go/no-go, clinical incident & rollback plan)
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\pilot\USER_MANUAL_TH.md` (Thai end-user guide for physicians & clinical pharmacists)
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\pilot\TRAINING_CHECKLIST.md` (5-min ward demo script, UAT Likert form, staff competency checklist)
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\pilot\HUMAN_ONLY_GATES.md` (explicit separation of AI deliverables vs mandatory human approvals)
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\regulatory\SAMD_READINESS_CHECKLIST.md` (ported/adapted from `PRIVACY_AND_SAMD_CHECKLIST.md`)
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\regulatory\PDPA_DPIA_CHECKLIST.md` (PDPA B.E. 2562 on-prem controls, privacy notice template, DPIA table, DPO sign-off block)
- **[NEW]** `c:\Users\turbo\drugph-platform\scripts\shadow-reconcile.ts` and `scripts\shadow-reconcile.test.ts`
- **Update:** `c:\Users\turbo\drugph-platform\package.json` (`pilot:reconcile` script), `docs\TRACEABILITY.md` (via `pnpm.cmd traceability:generate`).

## 4. Implementation Steps

1. **Shadow-Mode Pilot Protocol, Go/No-Go & Rollback (`docs/pilot/SHADOW_MODE_PROTOCOL.md`):**
   - Port the 8-week schedule from `HOSPITAL_PILOT_KIT.md` §6 (`Weeks 1-2` HospitalProfile onboarding, ledger/sign-off sync, PDPA notice; `Weeks 3-6` ward shadow pilot; `Weeks 7-8` PTC executive review).
   - Define parallel shadow workflow: pharmacist performs standard hospital verification first, records manual dose/alerts in a pseudonymized shadow sheet (`ANON-*`), then runs Drugph (`apps/web`) and logs the Server `auditLogId`.
   - Define discrepancy cadence & escalation: daily reconciliation during Weeks 1–2, twice-weekly in Weeks 3–6. Classify Severity-1 (wrong rounded dose, missing hard-block, missing severe DDI/allergy, silent failure) -> immediate ward freeze + rollback to standard paper/HIS workflow within 1 hour + clinical incident log + `DIV-xxx` opening within 24 hours.
   - Specify quantitative Go/No-Go exit criteria (all required before advancing beyond shadow mode): `0` unresolved Severity-1 discrepancies; `>= 80%` Core drugs (`>= 28/34`) and `100%` active NICU ward drugs `active` in `regimen_signoffs`; `>= 95%` `HospitalProfile` stocked concentration & HAD match; `>= 40%` Time-to-Dose reduction (target `< 30 s/case`); `100%` near-miss catch rate on PTC benchmark scenarios; UAT mean `>= 4.0/5.0`; verified Postgres backup/restore drill within 7 days.
2. **Thai User Manual & Training Pack (`docs/pilot/USER_MANUAL_TH.md`, `TRAINING_CHECKLIST.md`):**
   - Author clear Thai clinical instructions covering: login & RBAC roles, `AssessmentState` (`notAssessed` ≠ normal / NKDA), Rule 5 Non-Blocking Overdose banner, `DEC-PED-AUDIENCE-001` hard-block + 1-tap switch, `DEC-AKI-001` override reason capture, `EvidencePanel` monograph verification, Prescription Cart DDI/duplication alerts, unverified-drug amber banner (`00_MASTER_PLAN.md` §8), and Clear Patient Session.
   - Port the 5-minute ward demo script and 6-item Likert UAT form from `HOSPITAL_PILOT_KIT.md` §2–§3 into `TRAINING_CHECKLIST.md`, adding sign-off lines for trainer & trainee.
3. **SaMD & PDPA/DPIA Checklists (`docs/regulatory/`):**
   - Port `PRIVACY_AND_SAMD_CHECKLIST.md` into `SAMD_READINESS_CHECKLIST.md`: explain deterministic engine (`packages/engine`), `TRACEABILITY.md`, `DIVERGENCES.md`, and audit trail; map pre-submission consultation packet for **Thai FDA Medical Device Control Division (กองควบคุมเครื่องมือแพทย์ อย.)** under the **Thai Medical Device Act B.E. 2551 (amended B.E. 2562)** and IEC 62304 / ISO 14971 lifecycle artifacts — explicitly stating no SaMD approval/exemption has been granted yet.
   - Author `PDPA_DPIA_CHECKLIST.md` under **PDPA B.E. 2562**: contrast on-prem PostgreSQL `audit_log` retention & RBAC (server-side v3) vs zero-cloud outbound policy (`AI_CONSULTANT_ENABLED=false`), include the Thai/English Privacy Notice template, DPIA risk matrix, and formal DPO sign-off section.
4. **Human-Only Gate Matrix (`docs/pilot/HUMAN_ONLY_GATES.md`):**
   - Create an unambiguous 2-column boundary table separating **AI-Producible Deliverables** (docs, schemas, reconciliation CLI, anonymized exports, technical hardening checklists) from **Mandatory Human-Only Gates** (`00_MASTER_PLAN.md` §7): PTC formal pilot authorization & `HospitalProfile` approval, Thai FDA Medical Device Control Division pre-submission consultation, Hospital DPO DPIA/DPA sign-off, `ภ.`/`ว.` clinical verification in `regimen_signoffs` + Dossier PDF, and clinical resolution of `DIV-xxx` / `DEC-PND-001`..`006`.
5. **Shadow-Mode Reconciliation Tool (`scripts/shadow-reconcile.ts` + `.test.ts`):**
   - Implement a pure TypeScript CLI matching anonymized `audit_log` JSON export (from `apps/api`) against a shadow-pilot CSV (`caseToken, drugId, regimenId, manualDose, manualAlerts, observedDurationSec`) and outputting a Markdown + JSON summary: total cases, Severity-1/2/3 discrepancy list, Time-to-Dose stats, and go/no-go readiness indicator.
   - Enforce PII guard reusing `PiiSanitizer` regex patterns (reject or redact Thai 13-digit CID, `HN`, Thai phone, or `patientName` keys) and write unit tests covering exact match, Severity-1 dose mismatch escalation, and PII rejection.

## 5. Acceptance Criteria

- [ ] `docs/pilot/SHADOW_MODE_PROTOCOL.md`, `USER_MANUAL_TH.md`, `TRAINING_CHECKLIST.md`, and `HUMAN_ONLY_GATES.md` are complete and traceable to `HOSPITAL_PILOT_KIT.md` and `00_MASTER_PLAN.md` §7–§8.
- [ ] `docs/regulatory/SAMD_READINESS_CHECKLIST.md` and `PDPA_DPIA_CHECKLIST.md` accurately port `PRIVACY_AND_SAMD_CHECKLIST.md`, explicitly state pre-submission Thai FDA consultation status, and make zero unsupported legal claims.
- [ ] Mandatory human-only approvals (PTC, Thai FDA, DPO, `ภ.`/`ว.` sign-offs, `DIV-xxx`) are clearly marked `[HUMAN SIGN-OFF REQUIRED]` with zero pre-filled signatures.
- [ ] `scripts/shadow-reconcile.ts` and `scripts/shadow-reconcile.test.ts` pass (`>= 6` unit tests covering exact reconciliation, Severity-1 escalation, KPI calculation, and PII rejection).
- [ ] `pnpm.cmd verify`, `pnpm.cmd governance:verify`, and `pnpm.cmd traceability:generate -- --check` pass after all updates.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd test:guardrails
npx vitest run scripts/shadow-reconcile.test.ts
pnpm.cmd traceability:generate -- --check
pnpm.cmd governance:verify
pnpm.cmd verify
```

## 7. Forbidden Actions

- **NEVER** state or imply that Drugph has Thai FDA SaMD approval, clearance, or exemption without an official written determination document.
- **NEVER** instruct clinicians to bypass or discontinue standard hospital double-checks during shadow-mode pilot.
- **NEVER** pre-sign or auto-complete human-only gates (PTC, DPO, Thai FDA, `ภ.`/`ว.`, `DIV-xxx`).
- **NEVER** allow raw patient PII (`patientName`, `HN`, Thai 13-digit CID, phone) in shadow reconciliation outputs.
- **NEVER** modify `c:\Users\turbo\drugforPh\docs\**`, `lib\**`, `assets\**`, or golden vectors.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)

````text
คุณคือ Senior Clinical Implementation & Regulatory Readiness Lead สำหรับระบบ Drugph v3 (`c:\Users\turbo\drugph-platform`)

## ไฟล์ที่ต้องอ่านก่อนเริ่มงาน (ห้ามข้าม)
1. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md` (เน้น §4.1-4.6, §5, §7 งานที่มนุษย์ต้องทำเอง, §8 Shadow mode)
2. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-12_pilot_readiness.md` (สเปกของ RW-12)
3. `c:\Users\turbo\drugforPh\AGENTS.md` (กฎเหล็ก 5 ข้อ)
4. เอกสารและโค้ดใน `drugforPh` (READ-ONLY): `docs/startup/HOSPITAL_PILOT_KIT.md`, `docs/startup/PRIVACY_AND_SAMD_CHECKLIST.md`, `docs/prompts/feedback-v2/WP-15_startup_readiness.md`, `docs/clinical/CLINICAL_ADVISOR_PACK.md`, `docs/VERIFICATION_PROTOCOL.md`, `lib/core/validators/pii_sanitizer.dart`, `lib/core/audit/calculation_log.dart`

## เป้าหมายและขั้นตอนโดยย่อ
1. พอร์ตและปรับปรุง `docs/pilot/SHADOW_MODE_PROTOCOL.md`: ระเบียบการทดสอบแบบคู่ขนาน (ห้ามแทนที่ double-check ของโรงพยาบาล), รอบตรวจ discrepancy, เกณฑ์ Go/No-Go เชิงปริมาณ และแผนแจ้งเหตุ/rollback ทางคลินิก
2. สร้าง `docs/pilot/USER_MANUAL_TH.md` และ `TRAINING_CHECKLIST.md`: คู่มือภาษาไทย (เน้น `notAssessed`, Overdose Rule 5, `DEC-PED-AUDIENCE-001`, `EvidencePanel`, แถบเตือนยาที่ยังไม่รับรอง) + สคริปต์ demo 5 นาทีและแบบประเมิน UAT
3. สร้าง `docs/regulatory/SAMD_READINESS_CHECKLIST.md` และ `PDPA_DPIA_CHECKLIST.md`: อ้างอิง พ.ร.บ.เครื่องมือแพทย์ พ.ศ. 2551 (แก้ไข 2562) และการขอคำปรึกษากองควบคุมเครื่องมือแพทย์ อย. (pre-submission consultation) รวมถึง PDPA พ.ร.บ. 2562 / DPIA สำหรับ on-prem server
4. สร้าง `docs/pilot/HUMAN_ONLY_GATES.md`: แยกชัดระหว่างสิ่งที่ AI สร้างได้กับสิ่งที่ต้องรอมนุษย์อนุมัติ/ลงนาม (PTC, อย., DPO, ภ./ว., `DIV-xxx`)
5. สร้าง `scripts/shadow-reconcile.ts` + `scripts/shadow-reconcile.test.ts` เทียบ anonymized `audit_log` กับใบบันทึกเภสัชกร คำนวณ KPI และตรวจจับ/บล็อก PII

## กฎเหล็กที่ห้ามละเมิด
- ใช้ `pnpm.cmd` เท่านั้นใน PowerShell
- ห้ามอ้างว่าผ่านการรับรองหรือยกเว้น SaMD จาก อย. แล้ว และห้ามใส่ความเห็นทางกฎหมายนอกเหนือจากเอกสารอ้างอิง
- Parity gate, Port != Improve, Non-blocking overdose & `notAssessed`: ห้ามแก้ golden vectors หรือสูตรยา, ห้ามแนะนำให้ปิดการแสดงตัวเลข Overdose หรือตีความ `notAssessed` เป็นค่าปกติ
- Type safety & Privacy: ห้ามใช้ `any` หรือ `as` cast, ห้ามลงนามแทน PTC/DPO/ภ./ว., ห้ามส่งออก PII และห้ามแก้ไฟล์ใน `drugforPh`

## เงื่อนไขที่ต้องหยุดถามผู้ใช้
- ต้องตัดสินใจเชิงนโยบายโรงพยาบาล, เกณฑ์ Go/No-Go เฉพาะ ward หรือรูปแบบ audit export จาก RW-08/RW-11 ไม่ตรงตามสเปก

## Definition of Done
- รันคำสั่งใน Section 6 ด้วย `pnpm.cmd` ผ่านทั้งหมด 100% และแสดงผลลัพธ์จริงทั้งหมดในคำตอบสุดท้าย
````
