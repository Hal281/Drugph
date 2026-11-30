# RW-08: Backend API, Auth/RBAC, Authoritative Recomputation & Hash-Chained Audit

> **Phase:** 4 (Backend API & Audit) | **Depends on:** RW-07 | **Estimated effort:** 4-5 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

Drugph v2 lacked server-side persistence, user accountability, and tamper-evident medico-legal audit trails (`00_MASTER_PLAN.md` §1.2 gaps `G1`–`G3`). `RW-08` implements the on-premise Fastify + `fastify-type-provider-zod` + Drizzle ORM + PostgreSQL 16 service in `@drugph/api`, re-executing every saved dose calculation server-side with `@drugph/engine` (`ENGINE_VERSION`) against the active content-hashed `@drugph/formulary` manifest while enforcing PDPA pseudonymization (`HMAC-SHA256`) and an append-only hash-chained audit ledger.

| Artifact | Purpose & Key Symbols | Link / Line Count |
|---|---|---|
| `pii_sanitizer.dart` | `PiiSanitizeResult`, `PiiSanitizer` (`sensitiveInputKeys`, 5 PII regexes, `sanitizePromptText`, `sanitizeMap`, `pseudonymizePatientId`) | [pii_sanitizer.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart#L1-L152) (152 lines) |
| `calculation_log.dart` | `CalculationInputs`, `CalculationLog` (`toJson`, `toAnonymizedJson`, `exportAnonymizedJsonList`, `exportAnonymizedCsv`, `isIncidentCandidate`) | [calculation_log.dart](file:///c:/Users/turbo/drugforPh/lib/core/audit/calculation_log.dart#L1-L411) (411 lines) |
| `history_service.dart` | `HistoryService` in-memory singleton (`G1` gap replaced by PostgreSQL) | [history_service.dart](file:///c:/Users/turbo/drugforPh/lib/data/history_service.dart#L1-L30) (30 lines) |
| `history_screen.dart` | Incident filter, anonymized CSV preview dialog (`#L34-L99`), governance card (`#L101-L240`) | [history_screen.dart](file:///c:/Users/turbo/drugforPh/lib/ui/history_screen.dart#L1-L805) (805 lines) |
| `hospital_profile_config_test.dart` | `PiiSanitizer` & `CalculationLog` anonymization/CSV/incident tests to port | [hospital_profile_config_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L323-L465) (894 lines) |
| `apps/api/src/index.ts` | `@drugph/api` skeleton (`getApiReadiness`) & unit test | [index.ts](file:///c:/Users/turbo/drugph-platform/apps/api/src/index.ts#L1-L27) (27 lines) |
| `packages/engine/src/index.ts` | `ENGINE_VERSION`, `PharmacistCalculator`, `SafetyCheckEngine` | [index.ts](file:///c:/Users/turbo/drugph-platform/packages/engine/src/index.ts#L1-L182) (182 lines) |
| `packages/formulary/src/` | `loadFormularyCatalog`, `loadFormularyManifest`, `encodeCanonicalJson`, `FormularyCatalog` | [loader.ts](file:///c:/Users/turbo/drugph-platform/packages/formulary/src/loader.ts#L1-L176) (176 lines) |

- **Relevant Clinical Decisions:** `DEC-OVERDOSE-001` (server returns unmasked `calculatedDose`/`roundedDose` on overdose), `DEC-AKI-001` (unstable SCr hard lock overridable via `POST /api/calculate/:id/override` with mandatory clinical reason), `DEC-PED-AUDIENCE-001`, `DEC-ALLERGY-001`.
- **Gotchas Found While Inspecting Dart & TS:**
  1. **FNV-1a → HMAC-SHA256 upgrade:** Dart `PiiSanitizer.pseudonymizePatientId` (`#L65-L75`) uses unkeyed 32-bit FNV-1a (`ANON-XXXXXXXX`), which can be dictionary-reversed over bounded hospital HN ranges. Server persistence MUST use `HMAC-SHA256(PII_HMAC_SECRET, normalizedHn)` (`ANON-NONE` when blank), while porting all `sanitizePromptText`/`sanitizeMap` regex rules verbatim.
  2. **Oracle CSV & History quirks:** `CalculationLog.exportAnonymizedCsv` (`#L341-L393`) outputs 17 RFC-4180 columns (`status`: `BLOCKED | WARNING | OK | ERROR`). Note `history_screen.dart#L425` accidentally double-reversed `HistoryService().logs` and `#L620` read `inputs['scr']`; return newest-first (`ORDER BY created_at DESC, seq DESC`) and expose `serumCreatinineMgDl` cleanly.
  3. **Canonical hash-chain serialization:** Reuse `encodeCanonicalJson` from `@drugph/formulary` (`canonical.ts#L41-L43`) so hashes are deterministic. Serialize `audit_log` writes with `pg_advisory_xact_lock` inside the DB transaction so concurrent writes never fork `prev_hash`.
  4. **Repo ESLint rules:** `eslint.config.mjs#L57-L70` forbids `any`, `!`, `@ts-ignore`, `Math.round()`, `.toFixed()`, and `.toPrecision()` across `apps/api`.

## 2. Goal

Deliver the `@drugph/api` HTTP service using Fastify, `fastify-type-provider-zod`, Drizzle ORM, and PostgreSQL 16 with 5-role RBAC authentication, version-checked authoritative recomputation (`409 Conflict` on mismatch), PDPA `HMAC-SHA256` pseudonymization/redaction, and a trigger-protected SHA-256 hash-chained `audit_log` verified by Vitest + Postgres integration tests.

## 3. Exact Files to Create / Touch

- **READ-ONLY (Do NOT modify):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `packages/engine\**`, `packages/parity\**`, `packages/formulary/data/**`.
- [MODIFY] `c:\Users\turbo\drugph-platform\apps\api\package.json` — add `fastify`, `fastify-type-provider-zod`, `@fastify/cookie`, `@fastify/helmet`, `@fastify/rate-limit`, `drizzle-orm`, `postgres`, `argon2`, `pino`; devDeps `drizzle-kit`, `@testcontainers/postgresql`.
- [MODIFY] `c:\Users\turbo\drugph-platform\apps\api\src\index.ts` & `index.test.ts` — preserve `getApiReadiness()` and export `buildApp()`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\drizzle.config.ts` & `drizzle/0000_init.sql` (schema + append-only PL/pgSQL trigger).
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\env.ts` — strict Zod env parser (`DATABASE_URL`, `PII_HMAC_SECRET`, `COOKIE_SECRET`, `CSRF_SECRET`, `NODE_ENV`, `PORT`).
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\db\schema.ts`, `client.ts`, `seed.ts` — tables `roles`, `users`, `sessions`, `formulary_versions`, `calculations`, `audit_log`, `regimen_signoffs`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\security\pii.ts` & `auth.ts` — `PiiSanitizer` port, `HMAC-SHA256` HN pseudonymizer, `argon2id`, cookies, CSRF, rate limit, RBAC guard.
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\audit\hashChain.ts` — canonical SHA-256 chain writer, verifier, and RFC-4180 CSV serializer.
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\routes\auth.ts`, `formulary.ts`, `calculate.ts`, `audit.ts` & `src\app.ts`.
- [NEW] `c:\Users\turbo\drugph-platform\apps\api\src\__tests__\pii.test.ts`, `auth-rbac.test.ts`, `calculate-audit.integration.test.ts`.
- [MODIFY] `c:\Users\turbo\drugph-platform\docs\TRACEABILITY.md` — document RW-08 coverage.

## 4. Implementation Steps

1. **Bootstrap packages & strict config (`env.ts`, `package.json`):** Configure Zod-validated runtime secrets (`PII_HMAC_SECRET >= 32` chars) and Fastify Pino logger with `redact` paths (`req.headers.authorization`, `req.headers.cookie`, `*.password`, `*.patientName`, `*.hospitalNumber`, `*.hn`, `*.cid`).
2. **Create Drizzle schema & triggers (`db/schema.ts`, `drizzle/0000_init.sql`):**
   - `roles` (`id` PK in `"physician" | "pharmacist" | "nurse_view" | "formulary_admin" | "auditor"`), `users` (`id`, `username`, `displayName`, `licenseNo`, `roleId` FK, `passwordHash` argon2id, `isActive`), `sessions` (`tokenHash` PK, `userId` FK, `csrfToken`, `expiresAt`, `revokedAt`), `formulary_versions` (`versionSha256` PK, `schemaVersion`, `oracleCommit`, `oracleTag`, `drugCount`, `neonatalRegimenCount`, `isActive`), `calculations`, `audit_log` (`seq` bigserial, `prevHash` 64-hex, `hash` 64-hex), `regimen_signoffs` (prepared for RW-10 with `drugId`, `canonicalRegimenId`, `formularyVersion`, `regimenFingerprint`, `status`, `reviewerLicense`, `approverLicense`, `signedAt`).
   - Attach PostgreSQL trigger `reject_audit_mutation()` (`BEFORE UPDATE OR DELETE`) on `audit_log` and `calculations` raising an exception so DB-level immutability holds even outside app routes.
3. **Implement PDPA sanitizer & HMAC pseudonymizer (`security/pii.ts`):**
   - Port `PiiSanitizer.sanitizePromptText`, `sanitizeMap`, `SENSITIVE_INPUT_KEYS`, and all 5 regexes from `pii_sanitizer.dart`.
   - Pseudonymize `hospitalNumber` using `HMAC-SHA256`; strip `patientName` and `hospitalNumber` from stored `sanitizedInputs`.
4. **Implement Auth, Sessions, CSRF & RBAC (`security/auth.ts`):**
   - Verify passwords via `argon2id`; issue `httpOnly; Secure; SameSite=Strict` session cookies; attach `@fastify/helmet` and `@fastify/rate-limit` on `POST /api/auth/login`.
   - Enforce `X-CSRF-Token` on all mutating cookie-authenticated endpoints (except login).
   - Enforce RBAC: `POST /api/calculate` and `POST /api/calculate/:id/override` allow `physician | pharmacist` (`nurse_view` is read-only); `GET /api/audit` and `GET /api/audit/verify-chain` require `auditor`.
5. **Implement Formulary, Calculate, Override & Audit routes (`routes/*.ts`):**
   - `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me`.
   - `GET /api/formulary/current` (returns active `formularyVersion`, `engineVersion: ENGINE_VERSION`, counts).
   - `GET /api/drugs` (default excludes `archivedSpecialty`/`referenceOnly`) & `GET /api/drugs/:id` (resolves `archivedSpecialty` too; `404` if missing).
   - `POST /api/calculate`: validates `PatientSchema` + `drugId` + `canonicalRegimenId` + client `engineVersion`/`formularyVersion`; returns **`409 Conflict`** (`VERSION_MISMATCH`) if either version mismatches; recomputes with `PharmacistCalculator.calculateDose` (preserving overdose `calculatedDose`/`roundedDose` per `DEC-OVERDOSE-001`), stores calculation + `audit_log` entry atomically.
   - `POST /api/calculate/:id/override`: requires sanitized non-empty `clinicalReason` (`DEC-AKI-001` / overdose override), appends `override` row to `audit_log`.
   - `GET /api/audit` (auditor-only, PDPA-safe JSON or 17-column RFC-4180 CSV) & `GET /api/audit/verify-chain` (verifies genesis + `prev_hash` + SHA-256 across all rows).

```ts
export interface CalculateAuditPayload {
  readonly prevHash: string; // "0".repeat(64) for genesis
  readonly eventType: "calculation" | "override" | "login" | "logout" | "formulary_activate";
  readonly actorUserId: string;
  readonly calculationId: string | null;
  readonly patientPseudonym: string; // "ANON-NONE" | "HMAC-..."
  readonly payload: Readonly<Record<string, unknown>>;
  readonly createdAtIso: string;
}
```

6. **Write Tests with Windows Docker Fallback:**
   - Port `PiiSanitizer` & `CalculationLog` CSV/incident tests from `hospital_profile_config_test.dart#L323-L465`.
   - Use `@testcontainers/postgresql` (`postgres:16-alpine`), falling back automatically to `process.env.TEST_DATABASE_URL` when Docker Desktop is unavailable on Windows (never silently pass if neither Docker nor local Postgres 16 is reachable — fail loudly with actionable setup instructions).

## 5. Acceptance Criteria

- [ ] All 7 tables + PostgreSQL `UPDATE`/`DELETE` rejection trigger exist in migrations and Drizzle schema; `regimen_signoffs` is ready for `RW-10`.
- [ ] All 10 routes use strict Zod schemas via `fastify-type-provider-zod`; zero `any`, `!`, `@ts-ignore`, `.toFixed()`, or `Math.round()`.
- [ ] `POST /api/calculate` recomputes via `PharmacistCalculator.calculateDose`, rejects version mismatches with `409 Conflict`, and preserves unmasked overdose numbers (`DEC-OVERDOSE-001`).
- [ ] `POST /api/calculate/:id/override` enforces mandatory clinical reason (`DEC-AKI-001`); raw `patientName`/`hospitalNumber` never appear in Postgres or Pino logs.
- [ ] `GET /api/audit/verify-chain` verifies full `encodeCanonicalJson` SHA-256 linkage and detects row tampering.
- [ ] `>= 25` Vitest unit + Postgres integration tests and `pnpm.cmd verify` pass 100%.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd --filter @drugph/api typecheck
pnpm.cmd --filter @drugph/api lint
pnpm.cmd --filter @drugph/api test
pnpm.cmd verify
```

## 7. Forbidden Actions

- Do NOT trust client-supplied `DosageResult` numbers or skip `engineVersion`/`formularyVersion` `409` verification.
- Do NOT store raw HN, patient name, Thai CID, or phone numbers in PostgreSQL or log them via Pino.
- Do NOT mask or omit `calculatedDose`/`roundedDose` on overdose (`DEC-OVERDOSE-001`).
- Do NOT allow `UPDATE` or `DELETE` on `audit_log` or `calculations`; overrides append new audit entries.
- Do NOT modify `c:\Users\turbo\drugforPh\lib\`, `assets\`, `packages/engine`, `packages/formulary/data`, or golden vectors; ALWAYS use `pnpm.cmd` in PowerShell.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)
````text
คุณคือ Senior TypeScript/Clinical Backend Engineer ที่เชี่ยวชาญ Fastify, Drizzle ORM, PostgreSQL 16 และระบบความปลอดภัยทางการแพทย์ (PDPA / SaMD Audit)

ก่อนเขียนโค้ด ให้เปิดอ่านไฟล์เหล่านี้ให้ครบ:
1. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md
2. c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-08_api_backend.md
3. c:\Users\turbo\drugforPh\AGENTS.md
4. Oracle Dart: lib/core/validators/pii_sanitizer.dart, lib/core/audit/calculation_log.dart, lib/data/history_service.dart
5. TS existing: apps/api/src/index.ts, packages/engine/src/index.ts, packages/formulary/src/{loader,canonical,catalog}.ts

เป้าหมาย (RW-08):
สร้าง backend API ใน apps/api (@drugph/api) ด้วย Fastify + fastify-type-provider-zod + Drizzle ORM + PostgreSQL 16 ให้ครบทุกตาราง (users, roles, sessions, formulary_versions, calculations, audit_log, regimen_signoffs) และ 10 endpoints (/api/auth/*, /api/formulary/current, /api/drugs, /api/drugs/:id, /api/calculate, /api/calculate/:id/override, /api/audit, /api/audit/verify-chain)

กฎเหล็กที่ห้ามละเมิด:
- Parity & Authoritative Engine: Server ต้องคำนวณโดสซ้ำด้วย PharmacistCalculator.calculateDose จาก @drugph/engine เสมอ ห้ามเชื่อผลจาก client และต้องเช็ก engineVersion + formularyVersion ถ้าไม่ตรงให้คืน 409 Conflict
- Non-Blocking Overdose (DEC-OVERDOSE-001): ห้ามซ่อน calculatedDose/roundedDose แม้เกิด overdose; DEC-AKI-001 ต้องบังคับ clinicalReason เมื่อ override
- PDPA Zero-PII: ห้ามเก็บ patientName/HN ดิบใน DB หรือ Pino logs ให้ pseudonymize ด้วย HMAC-SHA256 และพอร์ต PiiSanitizer regexes จาก Dart
- Append-only Audit: สร้าง PostgreSQL trigger ป้องกัน UPDATE/DELETE บน audit_log และผูก prev_hash + SHA-256 canonical JSON hash-chain
- Type Safety & Numeric Policy: ห้ามใช้ any, !, @ts-ignore, .toFixed(), Math.round(); ห้ามแก้ไข drugforPh หรือ golden vectors; ใช้ pnpm.cmd เสมอใน PowerShell

ขั้นตอนโดยย่อ:
1. สร้าง branch rw-08-api-backend และเพิ่ม dependencies ใน apps/api/package.json
2. ออกแบบ Drizzle schema + SQL migration พร้อม trigger ป้องกันแก้ไข audit_log/calculations
3. พอร์ต PiiSanitizer + HMAC-SHA256 + auth (argon2id, httpOnly; Secure; SameSite=Strict cookie, CSRF, rate-limit, @fastify/helmet, RBAC)
4. พัฒนา routes ทั้งหมด, canonical SHA-256 hash chain + CSV export และพอร์ตเทสต์จาก hospital_profile_config_test.dart
5. เขียน integration tests ด้วย Vitest + Testcontainers (รองรับ TEST_DATABASE_URL fallback บน Windows หากไม่มี Docker)
6. อัปเดต docs/TRACEABILITY.md

เงื่อนไขหยุดถามผู้ใช้:
หากพบความไม่สอดคล้องใน schema/engine ที่กระทบผลทางคลินิก หรือไม่มีทั้ง Docker และ PostgreSQL 16 ให้หยุดแจ้งผู้ใช้ทันที

นิยามของเสร็จ (Definition of Done):
รันคำสั่งใน Section 6 (ใช้ pnpm.cmd) ทั้งหมดให้ผ่าน 100% และแนบผลรันจริงในคำตอบ
````
