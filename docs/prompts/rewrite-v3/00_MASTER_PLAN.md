# 00_MASTER_PLAN.md — Drugph v3: Hospital Platform Migration (Dart/Flutter → TypeScript)

> **AI ทุกตัวต้องอ่านไฟล์นี้ให้จบก่อนเริ่ม Work Package (`RW-00` ถึง `RW-12` รวมถึง `RW-06R`, `RW-06T`)**
> **Oracle baseline:** repo `drugforPh` commit `f459a4f` (tag `oracle-v2-final`) — `flutter test --no-pub` = **1,254 tests passing**
> **Target repo ใหม่:** `c:\Users\turbo\drugph-platform` (git repo ใหม่ แยกจาก Flutter repo)

---

## 1. ทำไมต้องย้าย และทำไม "ไม่ใช่เพราะ Dart ช้า"

### 1.1 ข้อเท็จจริงเรื่องประสิทธิภาพ
* Dart บน Android/iOS คอมไพล์แบบ **AOT เป็น native ARM code** การคำนวณโดส (บวก ลบ คูณ หาร, `pow`, `exp`) ใช้เวลาระดับ **ไมโครวินาที** เปลี่ยนเป็นภาษาไหนก็ไม่ทำให้ผู้ใช้รู้สึกว่าเร็วขึ้น
* **เพราะฉะนั้น ห้ามใช้ "performance" เป็นเหตุผลในการตัดสินใจ** เหตุผลที่ต้องย้ายมีอยู่จริง แต่เป็นเรื่องสถาปัตยกรรม (ข้อ 1.2)

### 1.2 ช่องว่างที่ทำให้ Drugph v2 ยังใช้ในโรงพยาบาลจริงไม่ได้
| # | ช่องว่าง (จากการสำรวจโค้ด v2) | ผลกระทบในโรงพยาบาลจริง |
|---|---|---|
| G1 | **ไม่มี persistence:** log, patient session, ward list, cart อยู่ใน memory หมด (`HistoryService`, `PatientSession`, `PrescriptionCart`) | ปิดแอปแล้วหลักฐานการคำนวณหาย ใช้เป็นหลักฐานทางกฎหมาย (medico-legal) ไม่ได้ |
| G2 | **ไม่มี server / ไม่มีผู้ใช้:** ไม่รู้ว่าใครเป็นคนคำนวณ | ไม่ผ่านเกณฑ์ audit ของโรงพยาบาล และไม่ผ่าน PDPA accountability |
| G3 | **ข้อมูลยาถูก compile อยู่ในโค้ด Dart** (`lib/data/drugs/*.dart`, 123 ตัว) | ทุกครั้งที่ PTC (คณะกรรมการเภสัชกรรมและการบำบัด) แก้โดส ต้อง build แอปใหม่และแจกจ่ายใหม่ทุกเครื่อง |
| G4 | **Workstation ในโรงพยาบาลส่วนใหญ่เป็น PC Windows + browser** ส่วน Flutter Web วาดลง canvas | copy/paste order ลง HIS, Ctrl+F, screen reader และการพิมพ์ทำได้ไม่ดี โหลดครั้งแรกช้า ฝ่าย IT ไม่ชอบ |
| G5 | **เชื่อมกับ HIS ไม่ได้** (HOSxP ใช้ MySQL/MariaDB, กระทรวงฯ ขับเคลื่อน HL7 FHIR) | ต้องพิมพ์ข้อมูลผู้ป่วยซ้ำ ซึ่งเป็นแหล่งของ transcription error |
| G6 | **ใช้ IEEE-754 `double` และปัดเศษกระจายอยู่หลายไฟล์** (`toStringAsFixed`, `_fmt`, `roundHalfAwayFromZero`) | พฤติกรรมการปัดเศษที่ค่าครึ่ง (เช่น 1.005) ไม่สม่ำเสมอ และพิสูจน์ความถูกต้องต่อผู้ตรวจได้ยาก |

### 1.3 หลักฐานว่า "เขียนใหม่โดยไม่มี parity test = อันตราย"
โปรเจกต์ `C:\Users\turbo\caldrugreal` (Next.js) เคยลองพอร์ตยา 15 ตัวจาก v2 มาแล้ว **ไม่มี test เลยสักตัว** และตรวจพบ bug การคำนวณอย่างน้อย 4 จุด:
1. `doseChecker.ts` `roundToNearestStrength` ปัดเป็นพหุคูณของ `smallest/2` ได้ 162.5 mg สำหรับเม็ด `[325, 500, 650, 1000]`
2. `weight.ts` เกณฑ์อ้วนไม่ตรงกันเอง (`isObese` ใช้ 1.2×IBW แต่ `getCrClDosingWeight` ใช้ 1.25×IBW)
3. `pharmacistEngine.ts` `getDosesPerDay` ของ `q4h-q6h prn` ได้ 6 ครั้ง/วัน และนำ `continuousRateMin` ของ norepinephrine (titrated) ไปคำนวณเป็น single dose
4. `PatientCard.tsx` อายุเด็กถูกเขียนทับด้วย stale state

➡️ **แผนนี้จึงยึด Dart engine v2 เป็น "Oracle" (คำตอบอ้างอิง)** และ TypeScript engine ทุกฟังก์ชันต้องให้ผลตรงกับ Oracle บน golden vectors หลายพันชุดก่อน merge ทุกครั้ง **ห้ามพอร์ตจาก caldrugreal**

---

## 2. การตัดสินใจเรื่อง Stack (ADR-001)

### 2.1 ตัวเลือกที่พิจารณา
| เกณฑ์ | **A. TypeScript full-stack** ✅ | B. Kotlin (JVM + Android) | C. C# / .NET | D. คง Dart + เพิ่ม Dart server |
|---|---|---|---|---|
| ใช้ engine ตัวเดียวกันทั้ง browser และ server | ✅ (package เดียว) | ⚠️ Kotlin/JS, Wasm ยังไม่นิ่ง | ⚠️ Blazor | ✅ |
| Web UI สำหรับ PC ในโรงพยาบาล | ✅ ดีที่สุด (DOM จริง, a11y) | ❌ ต้องเขียน JS แยก | ⚠️ Blazor | ❌ Flutter Web (canvas) |
| ระบบ type ป้องกัน invalid state | ✅ discriminated union + zod | ✅ sealed class | ✅ | ✅ sealed class |
| Decimal | ⚠️ ต้องใช้ `decimal.js` | ✅ `BigDecimal` | ✅ `decimal` ในตัวภาษา | ⚠️ package `decimal` |
| Ecosystem FHIR/Auth | ✅ ดี | ✅ ดีที่สุด (HAPI FHIR) | ✅ ดี (Firely) | ❌ เล็ก |
| AI เขียนโค้ดได้แม่น (ปริมาณข้อมูลฝึก) | ✅ สูงที่สุด | ดี | ดี | ปานกลาง |
| ทีมเดียว/คนเดียว ภายในช่วงปิดเทอม | ✅ ภาษาเดียวทั้ง stack | ❌ 2 ภาษา | ⚠️ | ✅ แต่ไม่แก้ G4 |

### 2.2 ข้อสรุป
**เลือก A: TypeScript full-stack** (strict mode สูงสุด + zod สำหรับ validate ข้อมูลตอน runtime + `decimal.js` สำหรับการปัดเศษและแปลงหน่วย)
* **ข้อแลก:** TypeScript ไม่มี decimal ในตัว เราจะชดเชยด้วยนโยบายตัวเลข (ข้อ 4.3) และ lint rule ที่ห้ามปัดเศษนอกโมดูลกลาง
* **ทางเลือกสำรอง:** ถ้าในอนาคตต้องการแอป Android native ที่ทำงาน offline เต็มรูปแบบ ให้เปิด ADR ใหม่พิจารณา Kotlin Multiplatform ส่วนระหว่างนี้ใช้ **PWA** (ติดตั้งบนมือถือได้และทำงาน offline ได้)
* **Flutter app v2 ไม่ทิ้ง:** freeze ไว้เป็น (1) ผลงานที่ส่งอาจารย์ และ (2) Oracle สำหรับ parity test

---

## 3. สถาปัตยกรรมเป้าหมาย

```mermaid
flowchart LR
  subgraph Client["Hospital Workstation / Mobile (PWA)"]
    WEB["apps/web<br/>Vite + React + TS"]
    ENG1["packages/engine<br/>(instant preview)"]
    WEB --> ENG1
  end
  subgraph Server["On-prem Hospital Server (Docker Compose)"]
    API["apps/api<br/>Fastify + zod"]
    ENG2["packages/engine<br/>(authoritative recompute)"]
    DB[("PostgreSQL<br/>users, audit_log,<br/>formulary_versions")]
    API --> ENG2
    API --> DB
  end
  FORM["packages/formulary<br/>JSON drug data + zod schema<br/>content-hash = formularyVersion"]
  WEB -- "HTTPS JSON" --> API
  FORM --> ENG1
  FORM --> ENG2
  ORACLE["drugforPh v2 (Dart)<br/>tag oracle-v2-final"] -. "golden vectors<br/>+ formulary export" .-> FORM
  ORACLE -. "parity tests" .-> ENG2
  HIS["HIS (HOSxP / FHIR)<br/>— Backlog —"] -. "future adapter" .-> API
```

### 3.1 โครงสร้าง Monorepo (`c:\Users\turbo\drugph-platform`)
```
drugph-platform/
├── packages/
│   ├── schema/      # zod schemas: Drug, DosingRegimen, Patient, DosageResult, Alert … (single source of types)
│   ├── formulary/   # data/drugs/<id>.json (1 ไฟล์ต่อ 1 ยา) + loader + content hash
│   ├── engine/      # pure TS: numeric/, calculators/, safety/, orchestrator/  — ZERO I/O
│   └── parity/      # golden vectors (JSONL) จาก Dart oracle + test runner
├── apps/
│   ├── api/         # Fastify + Drizzle + PostgreSQL: auth, RBAC, /calculate, audit log, formulary versions
│   └── web/         # Vite + React + TanStack Router/Query + Tailwind + shadcn/ui, TH/EN, PWA
├── tools/
│   └── dossier/     # Clinical Verification Dossier PDF (HTML → Chromium PDF รองรับการตัดคำภาษาไทย)
├── docs/            # ADR/, DIVERGENCES.md, TRACEABILITY.md, prompts/ (สำเนาของ pack นี้)
└── .github/workflows/ci.yml
```

> [!NOTE]
> **Actual layout (as built in RW-00..RW-06):**
> * **Dart exporters** อยู่ใน `drugph-platform/tools/oracle-exporter/` (`export_vectors.dart`, `src/*_vectors.dart`, `src/canonical_json.dart`) และ `drugph-platform/tools/formulary-exporter/export_formulary.dart` (รันผ่าน `pnpm.cmd oracle:export` และ `pnpm.cmd formulary:export` โดยใช้ `drugforPh/.dart_tool/package_config.json`; ห้ามแก้ไข `drugforPh/lib` และ `assets/`)
> * **Engine (`packages/engine/src/`):** แบ่งเป็น `numeric/` (`round.ts`, `units.ts`), `calculators/`, `domain/` (`allergyService.ts`, `interactionService.ts`, `highAlertRegistry.ts`, `drugOntology.ts`, `doseRules.ts`, `frequencyHelpers.ts`), `validators/` (`inputValidator.ts`, `safetyCheckEngine.ts`), `orchestrator/` (`pharmacistCalculator.ts` 1,967 บรรทัด) และ `safety/` (สำหรับ `evaluateCart` ใน RW-07)
> * **Formulary (`packages/formulary/data/`):** `drugs/*.json`, `manifest.json`, `neonatal_regimens.json`, `verified_drug_knowledge_base.json`
> * **Golden vectors:** เก็บใน `packages/parity/vectors/01..07_*.jsonl` (ไม่ใช้ `golden/`) พร้อม test `packages/parity/src/rw03..rw07.parity.test.ts`

### 3.2 หลักการออกแบบ
1. **Dependency rule:** `schema` ← `formulary` ← `engine` ← `api`/`web` (ห้ามชี้ย้อนกลับ) ส่วน `engine` ห้ามมี I/O, `Date.now()`, `Math.random()` หรือ logging
2. **Engine รันได้ 2 ที่:** web ใช้คำนวณ preview แบบทันทีระหว่างพิมพ์ และ server **คำนวณซ้ำ** ตอนกด "บันทึก/ยืนยัน" แล้วเก็บผลจาก server ลง audit log โดย request ต้องแนบ `engineVersion` + `formularyVersion` ถ้าไม่ตรงกับ server ให้ปฏิเสธพร้อมแจ้งให้ reload
3. **ข้อมูลยาเป็น data ไม่ใช่ code:** แก้ JSON แล้ว CI validate ด้วย zod และคำนวณ hash ใหม่ จากนั้น publish เป็น formulary version ใหม่ใน DB **ไม่ต้อง build แอปใหม่**
4. **On-prem first:** ข้อมูลผู้ป่วยไม่ออกนอกโรงพยาบาล (PDPA) ส่วน AI consultant ที่เรียก cloud **ปิดเป็นค่าเริ่มต้น**

---

## 4. กฎเหล็กสำหรับ AI ทุกตัว (Migration Ironclad Rules)

> กฎเหล่านี้ **เพิ่มเติม** จาก [`AGENTS.md`](file:///c:/Users/turbo/drugforPh/AGENTS.md) (กฎเหล็ก 5 ข้อเดิมยังมีผลครบทุกข้อ)

### 4.1 Port ≠ Improve
1. **ห้ามเพิ่ม แก้ หรือ "ปรับปรุง" ข้อมูลทางคลินิกระหว่างพอร์ต** ทั้งโดส เกณฑ์ ข้อความเตือน และ citation ต้องตรงกับ Oracle ถ้าเห็นว่า Oracle ผิด → บันทึกลง `docs/DIVERGENCES.md` แล้ว **หยุดถามผู้ใช้** ห้ามแก้เอง
2. **ห้ามพิมพ์ข้อมูลยาใหม่ด้วยมือ** ข้อมูลยาทั้ง 123 ตัวต้องมาจาก Dart export tool (RW-02) เท่านั้น ห้ามให้ AI "อ่านไฟล์ Dart แล้วเขียน JSON เอง"
3. **ห้ามใช้ caldrugreal เป็นต้นแบบของ logic** (มี bug ตามข้อ 1.3) อ้างอิงได้เฉพาะไอเดีย UI

### 4.2 Parity Gate (ด่านบังคับ)
1. ทุกฟังก์ชันใน `packages/engine` ต้องมี golden vectors จาก Oracle และผ่าน `pnpm.cmd test:parity`
2. **เกณฑ์เทียบผล:**
   * ค่าต่อเนื่องดิบ (raw continuous) เช่น BSA, CrCl, AUC: ต่างกันได้ไม่เกิน **relative 1e-9** (เผื่อความต่างระดับ ulp ของ libm ใน Dart VM กับ V8)
   * ค่าที่ผ่านการปัดเศษหรือแสดงผล (`roundedDose`, mL, หยด/นาที, จำนวน vial): **ต้องตรงกันทุกตัวอักษร (exact string)**
   * Alerts: ชุดของ `{code, severity}` ต้องตรงกัน 100% (ข้อความเทียบแยก หลังผ่าน normalize ช่องว่าง)
   * Hard-block / non-blocking flags: ต้องตรงกัน 100%
3. ถ้าไม่ตรง ให้จัดเข้า 1 ใน 3 ประเภท: **(a) bug ใน TS** → แก้, **(b) bug ใน Oracle** → บันทึก `DIV-xxx` แล้วหยุดถามผู้ใช้, **(c) ความต่างที่ตั้งใจ** (เช่น การปัดเศษที่ค่าครึ่ง ข้อ 4.3) → บันทึก `DIV-xxx` พร้อมเหตุผลและรอ ภ./ว. ลงนาม
4. **ห้ามแก้ golden vector ให้ test ผ่านโดยเด็ดขาด** vector แก้ได้เฉพาะการรัน export tool ใหม่จาก Oracle tag เท่านั้น

### 4.3 นโยบายตัวเลข (Numeric Policy)
1. การคำนวณต่อเนื่อง (`pow`, `exp`, `sqrt`, `ln`) ใช้ `number` (float64 มีความละเอียด ~15–17 หลัก มากเกินความต้องการทางคลินิกหลายเท่า)
2. **การปัดเศษทั้งหมด** ต้องผ่าน `packages/engine/src/numeric/round.ts` ที่ใช้ `decimal.js` เท่านั้น ห้ามใช้ `Math.round`, `toFixed`, `toPrecision` นอกไฟล์นี้ (บังคับด้วย ESLint `no-restricted-syntax` / `no-restricted-properties`)
3. **การแปลงหน่วย** (g↔mg↔mcg, mg/dL↔µmol/L ×88.4, %w/v) ใช้ตารางอัตราส่วนคงที่ใน `numeric/units.ts` ไฟล์เดียว และมี property-based test ว่าแปลงไปกลับแล้ว (round-trip) ได้ค่าเดิม
4. **ข้อควรรู้ (Known divergence class):** Dart `toStringAsFixed` ปัดตามค่าฐานสองจริง (`1.005` → `"1.00"`) แต่ `decimal.js` ที่สร้างจาก string ได้ `1.01` ให้พอร์ตแบบ **bit-compatible กับ Oracle ก่อน** (โหมด `oracleCompat`) แล้วค่อยเปิด `DIV` ให้เภสัชกรตัดสินว่าจะเปลี่ยนเป็น decimal half-away-from-zero หรือไม่
5. ห้ามใช้ `===` เปรียบเทียบ float ใน test ให้ใช้ helper `expectClose(actual, expected, relTol)`

### 4.4 Type Safety (Matt Pocock standard)
* `tsconfig`: `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noImplicitOverride`, `noFallthroughCasesInSwitch`, `verbatimModuleSyntax`
* ESLint `typescript-eslint/strict-type-checked`: **ห้าม `any`**, ห้าม `as` cast กับข้อมูลทางคลินิก (ให้ใช้ zod `.parse`), ห้าม non-null `!`
* ใช้ **discriminated unions** แทน boolean หลายตัว เช่น `AssessmentState = {kind:'notAssessed'} | {kind:'assessed', value:…}` และ **ห้ามตีความ notAssessed เป็นค่าปกติหรือ NKDA**
* ใช้ branded types สำหรับหน่วย: `Mg`, `Mcg`, `Ml`, `Kg`, `MlPerMin` เพื่อไม่ให้เผลอบวก mg กับ mcg
* `switch` บน union ต้อง exhaustive (`assertNever`)

### 4.5 Clinical Policies ที่ต้องคงไว้ (จาก DECISIONS.md)
* `DEC-OVERDOSE-001` Non-blocking overdose: แสดง `calculatedDose`/`roundedDose` เสมอ พร้อมแถบแดง/ส้ม
* `DEC-PED-AUDIENCE-001` ใช้ regimen เด็กกับผู้ใหญ่ (หรือกลับกัน) = hard block พร้อมปุ่มสลับ 1 แตะ
* `DEC-ALLERGY-001` แพ้ตัวเดิมหรือ class เดียวกัน = hard, ข้าม class = soft, `"NSAID"` ทั้ง class = hard
* `DEC-AKI-001` SCr ไม่คงที่ + ยาขับทางไต = hard lock ที่ override ได้เมื่อบันทึกเหตุผล
* `DEC-RENAL-001/002`, `DEC-CAP-001`, `DEC-TITR-001` ยังเปิดอยู่ ห้าม auto-resolve
* ทุก regimen มี `VerificationStatus` (ค่าเริ่มต้น `pendingReview`) และเปิด monograph (`ClinicalEvidenceSheet` ↔ `EvidencePanel`) ได้จากหน้าคำนวณ

### 4.6 Workflow ต่อ 1 Work Package
1. อ่าน `00_MASTER_PLAN.md` → ไฟล์ `RW-xx` → ไฟล์ Dart ต้นทางที่ระบุไว้
2. ทำงานบน branch `rw-xx-<slug>` ให้ commit เล็ก ๆ และขึ้นต้น message ด้วย `RW-xx:`
3. ก่อนบอกว่าเสร็จ ต้องรันคำสั่งใน section 6 ของ RW ไฟล์นั้น **และแสดง output จริง** (ห้ามบอกว่า "ควรจะผ่าน") — **บน Windows ให้ใช้ `pnpm.cmd` แทน `pnpm` เสมอ** (PowerShell execution policy บล็อก `pnpm.ps1`)
4. อัปเดต `docs/TRACEABILITY.md` (ฟังก์ชัน Dart ↔ ฟังก์ชัน TS ↔ จำนวน vector ↔ สถานะ)
5. **หยุดถามผู้ใช้เมื่อ:** parity ไม่ตรงแบบ (b)/(c), เจอ `TODO(clinical-source)`, หรือต้องตัดสินใจเรื่องที่มีผลทางคลินิก

---

## 5. Work Packages และลำดับการทำงาน

```mermaid
flowchart TD
  RW00["RW-00 Bootstrap monorepo + guardrails"] --> RW01["RW-01 Oracle: golden vector export (Dart)"]
  RW00 --> RW02["RW-02 Formulary export + zod schema"]
  RW01 --> RW03["RW-03 Engine: numeric + body/renal"]
  RW02 --> RW03
  RW03 --> RW04["RW-04 Engine: dose check, rounding, IV, transparent"]
  RW04 --> RW05["RW-05 Engine: TDM, specialized, neonatal"]
  RW05 --> RW06["RW-06 Orchestrator (PharmacistCalculator)"]
  RW06 --> RW06R["RW-06R Parity hardening + 123 drugs"]
  RW06 --> RW06T["RW-06T Port v2 clinical tests"]
  RW06R --> RW07["RW-07 Safety engine + guarantees"]
  RW07 --> RW08["RW-08 API: auth, audit, formulary versions"]
  RW07 --> RW09["RW-09 Web UI + search"]
  RW08 --> RW09
  RW08 --> RW10["RW-10 Verification workflow + Dossier PDF"]
  RW09 --> RW11["RW-11 Hardening + deployment"]
  RW10 --> RW11
  RW06T --> RW11
  RW11 --> RW12["RW-12 Pilot readiness (shadow mode)"]
```

> **หมายเหตุตำแหน่งไฟล์:** สเปกของ `RW-00`–`RW-06` ที่รันจบ/รอ merge แล้วอยู่ใน `c:\Users\turbo\drugph-platform\docs\prompts/` ส่วน `RW-06R`, `RW-06T` และ `RW-07`–`RW-12` อยู่ในโฟลเดอร์นี้ (`drugforPh/docs/prompts/rewrite-v3/`)

| WP | ไฟล์ | สาระสำคัญ | สัปดาห์ (โดยประมาณ) | MVP? |
|---|---|---|---|---|
| RW-00 | `RW-00_bootstrap_monorepo.md` *(ใน platform)* | สร้าง repo, pnpm, tsconfig/ESLint strict, CI, tag Oracle | 1 | ✅ |
| RW-01 | `RW-01_oracle_golden_vectors.md` *(ใน platform)* | Dart tool export golden vectors (JSONL) | 1–2 | ✅ |
| RW-02 | `RW-02_formulary_export_and_schema.md` *(ใน platform)* | Dart → JSON + zod schema + round-trip proof | 2–3 | ✅ |
| RW-03 | `RW-03_engine_numeric_body_renal.md` *(ใน platform)* | round/units, BSA, weight, renal, Child-Pugh | 3–4 | ✅ |
| RW-04 | `RW-04_engine_dosing_and_iv.md` *(ใน platform)* | DoseChecker, DoseRounder, IV rate, Transparent calc | 4–5 | ✅ |
| RW-05 | `RW-05_engine_tdm_specialized_neonatal.md` *(ใน platform)* | TDM, Specialized dosing, Neonatal | 5–6 | ⚠️ บางส่วน |
| RW-06 | `RW-06_engine_pharmacist_orchestrator.md` *(ใน platform)* | PharmacistCalculator `calculateDose`/`verifyOrder` | 6–7 | ✅ |
| RW-06R | [RW-06R_parity_hardening.md](RW-06R_parity_hardening.md) | Export ครบ 123 ยา, เพิ่มความลึก vector + exact rounded check | 7 | ✅ |
| RW-06T | [RW-06T_port_v2_clinical_tests.md](RW-06T_port_v2_clinical_tests.md) | พอร์ต unit/clinical tests จาก v2 (อ้างอิงตำรา) | 7–8 | ✅ |
| RW-07 | [RW-07_safety_engine.md](RW-07_safety_engine.md) | Suite 05 parity + remaining safety ports + guarantee tests | 8 | ✅ |
| RW-08 | [RW-08_api_backend.md](RW-08_api_backend.md) | Fastify, Postgres, auth/RBAC, `/calculate`, audit hash-chain | 8–9 | ✅ |
| RW-09 | [RW-09_web_ui.md](RW-09_web_ui.md) | หน้าคำนวณ, Search, EvidencePanel, Overdose banner, Cart, TH/EN, a11y | 9–11 | ✅ |
| RW-10 | [RW-10_verification_and_dossier.md](RW-10_verification_and_dossier.md) | สถานะรับรอง, Dossier PDF ภาษาไทย, Traceability | 11 | ✅ |
| RW-11 | [RW-11_hardening_and_deployment.md](RW-11_hardening_and_deployment.md) | Security, E2E, Docker Compose, backup, monitoring | 11–12 | ✅ |
| RW-12 | [RW-12_pilot_readiness.md](RW-12_pilot_readiness.md) | Shadow mode, SaMD/PDPA checklist, คู่มือ | 12 | ✅ |

> [!IMPORTANT]
> **ประมาณการตามความจริง:** v2 มีโค้ด `lib/` ~54,000 บรรทัดและ test ~43,000 บรรทัด ถ้าทำวันละ 4–6 ชั่วโมงร่วมกับ AI **12 สัปดาห์คือกรอบที่ตึง** ถ้าเวลาไม่พอ ให้ตัด RW-05 ส่วน neonatal กับ PK simulator ออกไปไว้ใน Backlog ก่อน แต่ **ห้ามตัด parity gate**

### 5.1 Backlog (หลัง Pilot)
* แยก `orchestrator/pharmacistCalculator.ts` (1,967 บรรทัด) เป็น pipeline step functions ภายใต้ parity guard
* PK/PD simulator UI (`pk_simulation_engine.dart` 1,327 บรรทัด) ส่วน engine จะพอร์ตใน RW-05 หรือไม่ก็ได้
* AI Consultant (Gemini) ที่มี PII sanitizer และ feature flag ปิดเป็นค่าเริ่มต้น
* HIS adapter: อ่านข้อมูลผู้ป่วยจาก HOSxP (read-only) / FHIR `Patient`, `Observation` (SCr), `AllergyIntolerance`, `MedicationRequest`
* SSO (LDAP/AD หรือ OIDC ผ่าน Keycloak), Ward list, หน้าแก้ formulary สำหรับ admin พร้อม two-person approval

---

## 6. Definition of Done (ทั้งโครงการ)
- [ ] `pnpm.cmd -r typecheck && pnpm.cmd -r lint && pnpm.cmd -r test` ผ่าน และไม่มี `any`/`@ts-ignore`
- [ ] `pnpm.cmd test:parity` ผ่าน **100%** ของ golden vectors (ทุกความต่างอยู่ใน `DIVERGENCES.md` พร้อมสถานะ)
- [ ] Clinical test cases จาก v2 (~1,000 unit tests ส่วน `test/core`, `test/clinical`) ถูกพอร์ตหรือแทนด้วย vector ครบ ตามที่บันทึกใน `TRACEABILITY.md`
- [ ] ข้อมูลยา 123 ตัวผ่าน zod และ round-trip กับ Oracle ได้ hash ตรงกัน
- [ ] Overdose แสดงตัวเลขทุกกรณี (E2E test) และ hard-block ทุกจุดตรงกับ Oracle
- [ ] Audit log append-only + hash chain ตรวจ tamper ได้
- [ ] Deploy ด้วย `docker compose up` บนเครื่องที่ไม่มีอินเทอร์เน็ตได้ (air-gapped) และมี backup/restore ที่ทดสอบแล้ว
- [ ] Dossier PDF ภาษาไทยออกได้ พร้อมช่องลงนาม ภ./ว.

---

## 7. งานที่ "ผู้พัฒนา (มนุษย์)" ต้องทำเอง — AI ทำแทนไม่ได้
| งาน | เมื่อไร | หมายเหตุ |
|---|---|---|
| ตัดสินใจแต่ละ `DIV-xxx` ร่วมกับเภสัชกร | ระหว่าง RW-03 ถึง RW-07 | AI ห้ามตัดสินใจเอง |
| ให้เภสัชกร (ภ.) และแพทย์ (ว.) ลงนาม Dossier | หลัง RW-10 | ก่อน pilot |
| ขออนุมัติจาก PTC และฝ่าย IT ของโรงพยาบาล | ก่อน RW-12 | เรื่อง server, network, บัญชีผู้ใช้ |
| ประเมินว่าเข้าข่าย **SaMD** ตาม พ.ร.บ.เครื่องมือแพทย์ พ.ศ. 2551 (แก้ไข 2562) หรือไม่ และจัดระดับความเสี่ยง | ก่อนใช้จริงกับผู้ป่วย | ปรึกษากองควบคุมเครื่องมือแพทย์ อย. (pre-submission consultation) |
| DPIA / PDPA ร่วมกับ DPO ของโรงพยาบาล | ก่อน pilot | โดยเฉพาะถ้าเปิด AI ที่ใช้ cloud |
| ศึกษากรอบมาตรฐาน IEC 62304 (software lifecycle) และ ISO 14971 (risk management) | ต่อเนื่อง | ใช้เป็นโครงเอกสารตอนขาย/ขึ้นทะเบียน |

---

## 8. ความเสี่ยงและการรับมือ
| ความเสี่ยง | โอกาส | การรับมือ |
|---|---|---|
| AI พอร์ตสูตรผิดแบบเงียบ ๆ | สูง | Parity gate + ห้ามแก้ vector + property-based tests |
| ข้อมูลยาเพี้ยนระหว่างย้าย | กลาง | Export ด้วย tool จาก Oracle + canonical JSON hash ตรงกัน |
| ความต่างในการปัดเศษที่ค่าครึ่ง | สูง | โหมด `oracleCompat` + DIV ให้เภสัชกรตัดสิน |
| เวลาไม่พอในช่วงปิดเทอม | สูง | ทำ MVP ก่อน ตัด neonatal/PK/AI ไปไว้ใน Backlog |
| เปิดใช้จริงก่อนผ่านการรับรอง | กลาง | Shadow mode ใน RW-12 + แถบ "ยังไม่ผ่านการรับรอง" บน UI จนกว่าจะมีลายเซ็น |

---

## 9. วิธีใช้ Prompt Pack นี้ (สำหรับผู้พัฒนา)
1. เปิด AI chat ใหม่ **1 ห้องต่อ 1 RW** (context จะสะอาดและแม่นกว่า)
2. คัดลอกบล็อก **"🤖 Prompt for AI"** ที่ท้ายไฟล์ RW นั้นไปวาง
3. ระหว่างทำ ถ้า AI หยุดถามเรื่อง DIV หรือคลินิก ให้ตอบเองหรือปรึกษาเภสัชกร **ห้ามตอบว่า "แล้วแต่ AI"**
4. เมื่อ AI บอกว่าเสร็จ ให้รันคำสั่งใน section 6 ด้วยตัวเองอีกครั้ง แล้ว merge branch
5. อัปเดตตารางสถานะด้านล่าง

### สถานะ
| WP | สถานะ | Commit | หมายเหตุ |
|---|---|---|---|
| RW-00 | ✅ Merged | `cb2195a` | Bootstrap monorepo + guardrails (`oracle-v2-final` on `f459a4f`) |
| RW-01 | ✅ Merged | `a905d8e` | 2,056 golden vectors across 6 suites |
| RW-02 | ✅ Merged | `e94f652` | 119 active drugs + 9 neonatal regimens + Zod schemas |
| RW-03 | ✅ Merged | `fe3901d` | 549/549 parity (`unit_and_body` + `renal_and_hepatic`) |
| RW-04 | ✅ Merged | `dee9a47` | 110/110 parity (`dosing_and_iv`) |
| RW-05 | ✅ Merged | `88b5e45` | 146/146 parity (`tdm_specialized_neonatal`) |
| RW-06 | 🟡 Awaiting merge | `8adea29` | 1,167/1,167 parity (`pharmacist_orchestrator`); อยู่บน `rw-06-engine-pharmacist-orchestrator` |
| RW-06R | ⬜ Not started | | Parity hardening + 123 drugs (`allCatalogDrugs`) |
| RW-06T | ⬜ Not started | | Port v2 clinical/core unit tests |
| RW-07 | ⬜ Not started | | Safety engine suite 05 parity + remaining ports + guarantees |
| RW-08 | ⬜ Not started | | |
| RW-09 | ⬜ Not started | | |
| RW-10 | ⬜ Not started | | |
| RW-11 | ⬜ Not started | | |
| RW-12 | ⬜ Not started | | |
