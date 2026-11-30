# RW-11: Security Hardening, E2E Suite & Air-Gapped On-Prem Deployment

> **Phase:** 6 (Hardening & On-Prem Deployment) | **Depends on:** RW-06T, RW-09, RW-10 | **Estimated effort:** 2-3 days | **MVP:** ✅
> Read `00_MASTER_PLAN.md` first. Oracle = `drugforPh` tag `oracle-v2-final`.

## 1. Context & Oracle Source Reference

Gaps `G1`–`G6` (`00_MASTER_PLAN.md` §1.2) and `§3.2` ("On-prem first") require Drugph v3 to run wholly inside a hospital intranet with zero patient data leaving the premises, deterministic auditability, and verifiable integrity across browser and server. RW-11 hardens `@drugph/api` and `@drugph/web` against OWASP ASVS L2, locks supply-chain provenance (`--frozen-lockfile`, `pnpm.cmd audit`, CycloneDX SBOM), proves clinical safety invariants end-to-end with Playwright against live PostgreSQL + Fastify + built Vite UI, and delivers an air-gapped Docker Compose bundle with hospital-CA TLS and tested backup/restore drills.

| Oracle / Existing File | Lines | Key Symbols & Purpose |
|---|---:|---|
| [calculation_log.dart](file:///c:/Users/turbo/drugforPh/lib/core/audit/calculation_log.dart#L79-L393) | 411 | `CalculationLog` audit schema, `warningOverridden` requires justification, `isIncidentCandidate`, PDPA CSV/JSON |
| [pii_sanitizer.dart](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart#L1-L152) | 152 | `sensitiveInputKeys` (17 keys), Thai CID/HN/phone redaction, `pseudonymizePatientId` (`ANON-XXXXXXXX`) |
| [hospital_profile_service.dart](file:///c:/Users/turbo/drugforPh/lib/core/domain/hospital_profile_service.dart#L1-L101) | 101 | Per-hospital HAD & stocked concentration resolution |
| [default_hospital_profile.json](file:///c:/Users/turbo/drugforPh/assets/data/hospitals/default_hospital_profile.json#L1-L16) | 16 | Baseline hospital JSON schema (`1.0.0`) |
| [PRIVACY_AND_SAMD_CHECKLIST.md](file:///c:/Users/turbo/drugforPh/docs/startup/PRIVACY_AND_SAMD_CHECKLIST.md#L1-L54) | 54 | Zero-cloud PHI, encryption at rest/in transit, access control audit requirements |
| [hospital_profile_config_test.dart](file:///c:/Users/turbo/drugforPh/test/clinical/hospital_profile_config_test.dart#L323-L466) | 894 | PII sanitizer & anonymized incident audit test cases |

- **Existing TS baseline (`drugph-platform`):** `package.json`, `pnpm-lock.yaml`, `.github/workflows/ci.yml`, `packages/engine/src/index.ts` (`ENGINE_VERSION`), `packages/formulary/data/manifest.json` (`formularyVersion`), `apps/api/src/index.ts`, `apps/web/src/index.ts`.
- **DEC-ids & Rules:** `DEC-OVERDOSE-001` (non-blocking overdose), `DEC-PED-AUDIENCE-001` (audience hard-block + 1-tap switch), `DEC-ALLERGY-001`, `DEC-AKI-001` (override requires reason), `00_MASTER_PLAN.md` §3.2 (version check, on-prem first, AI off by default) and §6 DoD (air-gapped `docker compose up`, backup/restore, audit hash-chain).
- **Critical Gotchas:**
  1. **Air-gapped runtime constraints:** Hospital servers have zero internet access. `IBM Plex Sans Thai` must be self-hosted inside `apps/web` (copied from `drugforPh/assets/fonts/`), Docker images exported via `docker save` / loaded via `docker load`, and zero CDN calls allowed in CSP.
  2. **Strict CSP vs Vite build:** Avoid `'unsafe-inline'` in `script-src`; configure Vite / Fastify headers so React assets, service worker (PWA), and fonts load strictly from `'self'`.
  3. **Version handshake (`00_MASTER_PLAN.md` §3.2):** `apps/api` must reject requests whose `engineVersion` or `formularyVersion` mismatches server state (`409` `VERSION_MISMATCH`), log both versions in every `audit_log` row, and expose both in `/healthz`, `/readyz`, and `apps/web` footer.
  4. **PII in structured logs:** Pino redaction MUST strip `authorization`, `cookie`, `password`, `patientName`, `hospitalNumber`, `cid`, and `allergies` raw text from HTTP logs (patient identifiers reside only in DB/audit per hospital policy, never leaked to stdout logs).
  5. **Windows PowerShell & LF endings:** Always use `pnpm.cmd` in PowerShell; keep `deploy/scripts/*.sh` as LF via `.gitattributes` so Linux containers execute backups/restores cleanly, and include a Windows Server deployment guide (`Docker Engine / WSL2` + hospital firewall + Task Scheduler).

## 2. Goal

Harden `@drugph/api` and `@drugph/web` to OWASP ASVS L2 standards with strict CSP, structured Pino logging, `/healthz` + `/readyz` probes, pinned lockfile verification, `pnpm.cmd audit`, and CycloneDX SBOM output. Validate all critical clinical safety and RBAC flows end-to-end via Playwright against live PostgreSQL + Fastify + built `apps/web`, and package an air-gapped Docker Compose stack (`postgres:16`, `api`, `web` with hospital-CA TLS) with a verified backup/restore drill and Windows Server runbook.

## 3. Exact Files to Create / Touch

- **READ-ONLY (do NOT modify):** `c:\Users\turbo\drugforPh\lib\**`, `c:\Users\turbo\drugforPh\assets\**`, `packages/parity/vectors/**`.
- **[NEW]** `c:\Users\turbo\drugph-platform\apps\api\src\routes\health.ts` (`/healthz`, `/readyz`)
- **[NEW]** `c:\Users\turbo\drugph-platform\apps\api\src\plugins\{securityHeaders,rateLimit,logger}.ts` (CSP, HSTS, rate limits, Pino redaction)
- **[NEW]** `c:\Users\turbo\drugph-platform\apps\web\public\fonts\` (self-hosted `IBMPlexSansThai` & `IBMPlexMono` fonts) and footer version component verification
- **[NEW]** `c:\Users\turbo\drugph-platform\apps\web\e2e\{playwright.config,clinical-safety.spec,auth-rbac.spec,audit-version.spec}.ts`
- **[NEW]** `c:\Users\turbo\drugph-platform\deploy\{docker-compose.yml,Caddyfile,Dockerfile.api,Dockerfile.web,.env.example,WINDOWS_SERVER_DEPLOYMENT.md}`
- **[NEW]** `c:\Users\turbo\drugph-platform\deploy\scripts\{airgap-export.ps1,airgap-load.ps1,backup-pg.sh,restore-drill.sh}`
- **[NEW]** `c:\Users\turbo\drugph-platform\docs\security\OWASP_ASVS_L2_CHECKLIST.md` & `scripts\security-check.ts`
- **Update:** `c:\Users\turbo\drugph-platform\package.json` (`test:e2e`, `security:audit`, `sbom`, `security:check`), `.github\workflows\ci.yml`, `.gitattributes` (enforce LF on `deploy/**/*.sh`).

## 4. Implementation Steps

1. **API Hardening, Probes & Release Versioning (`apps/api/src/`):**
   - Implement `/healthz` (fast liveness: returns `{ status: "ok", service: "drugph-api", engineVersion, formularyVersion }`) and `/readyz` (runs `SELECT 1` on PostgreSQL + verifies `FormularyCatalog` hash + confirms `AI_CONSULTANT_ENABLED === "false"` unless explicitly opted in; returns `503` if degraded).
   - Register security headers (`Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'; font-src 'self'; img-src 'self' data:; connect-src 'self'; object-src 'none'; frame-ancestors 'none'; base-uri 'self'`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Strict-Transport-Security` when TLS enabled) and route-scoped rate limits (strict on `/auth/login`).
   - Configure Pino JSON logging with explicit `redact` list for credentials and PII (`*.password`, `*.patientName`, `*.hospitalNumber`, `*.cid`, `req.headers.authorization`, `req.headers.cookie`), stamping `engineVersion` and `formularyVersion` on startup and errors.
   - Verify server rejects mismatched `engineVersion`/`formularyVersion` headers/body on `/calculate` with HTTP `409` and records both versions on every `audit_log` row.
2. **Supply-Chain Pinning, Audit & CycloneDX SBOM:**
   - Enforce `pnpm.cmd install --frozen-lockfile` in CI and Docker builds; configure `pnpm.cmd audit --audit-level=high` and CycloneDX JSON SBOM generation (`artifacts/sbom.cdx.json`) via pinned `@cyclonedx/cdxgen` (or lockfile-based CycloneDX generator).
   - Author `docs/security/OWASP_ASVS_L2_CHECKLIST.md` (covering V2 Auth, V3 Session, V4 Access Control, V5 Validation/Zod, V7 Error/Logging, V8 Data Protection, V14 Config/Headers) + `scripts/security-check.ts` verifying headers, CSP absence of `'unsafe-inline'`/`'unsafe-eval'`, unauthenticated route denial (`401`), and zero PII in sample API logs.
3. **Cross-Stack Playwright E2E Suite (`apps/web/e2e/`):**
   - Boot live `postgres:16`, run Drizzle migrations + seed test users, start built `apps/api` and built `apps/web` (`vite preview` or Caddy container). Assert **zero outbound network requests** outside `localhost`/`127.0.0.1` and **zero CSP console errors**.
   - Required E2E specs:
     - `DEC-OVERDOSE-001`: Trigger overdose -> verify red/orange banner AND visible `calculatedDose` + `roundedDose` (never hidden/blocked).
     - `DEC-PED-AUDIENCE-001`: Select mismatched audience regimen -> verify hard block + 1-tap switch button restores age-appropriate regimen.
     - `DEC-AKI-001` & `DEC-ALLERGY-001`: Unstable SCr + renal drug requires justification before override; penicillin allergy blocks amoxicillin; cross-reactivity warns soft.
     - Audit & Versioning: Submit calculation -> verify server `audit_log` row stores `engineVersion`, `formularyVersion`, and valid hash-chain; simulate stale client `formularyVersion` -> UI shows reload prompt on `409`.
     - UI Footer & RBAC: Footer shows `ENGINE_VERSION` + `formularyVersion`; non-pharmacist role receives `403` on sign-off endpoint.
4. **Docker Compose & Hospital-CA TLS (`deploy/`):**
   - Author multi-stage `Dockerfile.api` and `Dockerfile.web` (serving built static bundle + self-hosted fonts via Caddy or nginx).
   - `deploy/docker-compose.yml`: services `postgres` (`postgres:16-alpine`, internal network only, named volume + healthcheck), `api` (`AI_CONSULTANT_ENABLED=false`, non-root user, `read_only: true` rootfs where feasible), `web` (Caddy/nginx TLS proxy terminating HTTPS with mounted hospital CA / server cert `/etc/certs/` and proxying `/api/*` -> `api`).
5. **Air-Gapped Bundle, Backup/Restore Drill & Windows Server Notes:**
   - `deploy/scripts/airgap-export.ps1`: builds tagged images (`drugph-api`, `drugph-web`, `postgres:16-alpine`), runs `docker save` -> `.tar`, writes `SHA256SUMS.txt` + copies compose/Caddy/docs into `dist/airgap-bundle/`.
   - `deploy/scripts/airgap-load.ps1`: verifies SHA-256 checksums, runs `docker load -i ...`, validates `.env`, and boots `docker compose up -d`.
   - `deploy/scripts/backup-pg.sh` & `restore-drill.sh`: `pg_dump -Fc` with SHA-256 manifest, followed by automated restore into a temporary database verifying table counts (`users`, `audit_log`, `regimen_signoffs`, `formulary_versions`) and running the RW-08 hash-chain verification check.
   - `deploy/WINDOWS_SERVER_DEPLOYMENT.md`: document Windows Server 2022 setup (Docker/WSL2 vs Linux VM host, Windows Defender Firewall ports `443` only, hospital root CA installation on workstations, scheduled backup task, air-gapped upgrade path).

## 5. Acceptance Criteria

- [ ] `docs/security/OWASP_ASVS_L2_CHECKLIST.md` has every ASVS L2 control mapped to code/tests and `scripts/security-check.ts` passes.
- [ ] `pnpm.cmd audit --audit-level=high` exits 0 (or documented accepted dev-only exceptions) and CycloneDX SBOM JSON is generated cleanly from `pnpm-lock.yaml`.
- [ ] Strict CSP header verified (`no unsafe-inline`, `no unsafe-eval`, `frame-ancestors 'none'`) with 0 CSP violations during full E2E run.
- [ ] Playwright E2E suite (`>= 10` cross-stack tests) passes against live Postgres + Fastify + built `apps/web`, proving Overdose Rule 5, `DEC-PED-AUDIENCE-001`, audit hash-chain, version mismatch `409`, and zero external network calls.
- [ ] `/healthz` and `/readyz` return `200` with `ENGINE_VERSION` and `formularyVersion`; UI footer and every `audit_log` row expose both versions.
- [ ] `docker compose config` validates cleanly; air-gap `docker save`/`load` scripts and `backup-pg.sh` + `restore-drill.sh` pass end-to-end verification.

## 6. Automated Verification Commands

```powershell
cd c:\Users\turbo\drugph-platform
pnpm.cmd install --frozen-lockfile
pnpm.cmd audit --audit-level=high
pnpm.cmd sbom
pnpm.cmd security:check
pnpm.cmd test:e2e
docker compose -f deploy/docker-compose.yml config -q
pnpm.cmd verify
```

## 7. Forbidden Actions

- **NEVER** enable cloud AI (`AI_CONSULTANT_ENABLED=true`) or add external analytics/CDN/Google Fonts links in production defaults (`00_MASTER_PLAN.md` §3.2).
- **NEVER** weaken CSP with `'unsafe-inline'` or `'unsafe-eval'` or expose PostgreSQL port `5432` externally in `deploy/docker-compose.yml`.
- **NEVER** print patient identifiers (`patientName`, `hospitalNumber`, `cid`) or secrets in structured logs.
- **NEVER** claim backup readiness without running `restore-drill.sh` and verifying audit hash-chain integrity on the restored DB.
- **NEVER** modify `c:\Users\turbo\drugforPh\lib\**`, `assets\**`, or golden vectors.

## 8. 🤖 Prompt for AI (คัดลอกทั้งบล็อกไปวางในแชตใหม่)

````text
คุณคือ Senior DevSecOps & Full-Stack Engineer สำหรับระบบ Drugph v3 (`c:\Users\turbo\drugph-platform`)

## ไฟล์ที่ต้องอ่านก่อนเริ่มงาน (ห้ามข้าม)
1. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\00_MASTER_PLAN.md` (เน้น §1.2, §3.2 On-prem first, §4.1-4.6, §6 DoD)
2. `c:\Users\turbo\drugforPh\docs\prompts\rewrite-v3\RW-11_hardening_and_deployment.md` (สเปกของ RW-11)
3. `c:\Users\turbo\drugforPh\AGENTS.md` (กฎเหล็ก 5 ข้อ)
4. ไฟล์ Oracle (READ-ONLY): `lib/core/validators/pii_sanitizer.dart`, `lib/core/audit/calculation_log.dart`, `docs/startup/PRIVACY_AND_SAMD_CHECKLIST.md`
5. โค้ด `apps/api`, `apps/web`, `packages/engine/src/index.ts`, `packages/formulary/data/manifest.json` และ `package.json`

## เป้าหมายและขั้นตอนโดยย่อ
1. Hardening `apps/api` และ `apps/web`: ใส่ OWASP ASVS L2 security headers + strict CSP (ห้าม `unsafe-inline`/`unsafe-eval`), rate limiting, Pino structured JSON logging ที่ redact PII/credentials, endpoint `/healthz` และ `/readyz`
2. Version handshake: ตรวจ `ENGINE_VERSION` + `formularyVersion` ทุก request (mismatch คืน `409`) พร้อมแสดงที่ UI footer และทุกแถวใน `audit_log`
3. Supply chain: ตรวจ `--frozen-lockfile`, รัน `pnpm.cmd audit`, สร้าง CycloneDX SBOM และเขียน `docs/security/OWASP_ASVS_L2_CHECKLIST.md` + `scripts/security-check.ts`
4. สร้าง Playwright E2E suite เต็ม stack (`apps/web/e2e/`) กับ PostgreSQL + Fastify + built `apps/web` ทดสอบ Rule 5 Overdose, `DEC-PED-AUDIENCE-001` 1-tap switch, AKI override, RBAC, audit hash-chain และต้องไม่ยิง network ออกนอก localhost
5. จัดทำ `deploy/` Docker Compose (`postgres:16`, `api`, `web` ผ่าน Caddy/nginx พร้อม hospital-CA TLS), สคริปต์ air-gapped `docker save`/`docker load`, `pg_dump` + `restore-drill.sh` และคู่มือ Windows Server

## กฎเหล็กที่ห้ามละเมิด
- ใช้ `pnpm.cmd` เท่านั้นใน PowerShell และใช้ `--frozen-lockfile`
- ปิด cloud AI (`AI_CONSULTANT_ENABLED=false`) เป็นค่าเริ่มต้น ห้ามส่ง PII หรือยิง request ออกนอกโรงพยาบาล
- Parity gate, Non-blocking overdose & `notAssessed`: ห้ามแก้ golden vectors, ห้ามปิด/ซ่อนตัวเลข Overdose, ห้ามตีความ `notAssessed` เป็นค่าปกติ, ปัดเศษผ่าน `numeric/round.ts` เท่านั้น
- Type safety: ห้ามใช้ `any`, `@ts-ignore`, `!` หรือ `as` cast กับข้อมูลคลินิก และห้ามแก้ไฟล์ใน `drugforPh`

## เงื่อนไขที่ต้องหยุดถามผู้ใช้
- โครงสร้าง auth/audit/migrations ใน RW-08 หรือ UI selectors/routes ใน RW-09 ต่างจากที่อ้างอิงใน RW-11
- พบ vulnerability ระดับ high/critical ที่กระทบ production runtime หรือต้องเปลี่ยน CSP policy

## Definition of Done
- รันคำสั่ง Section 6 ด้วย `pnpm.cmd` ผ่านทั้งหมด (รวม E2E และ `restore-drill.sh`) และแสดง output จริงในคำตอบสุดท้าย
````
