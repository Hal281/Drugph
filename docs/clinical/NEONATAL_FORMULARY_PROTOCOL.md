# NEONATAL_FORMULARY_PROTOCOL.md — WP-14 Neonatal Dosing Protocol (`< 28 Days`)

> **Status:** 🔧 **Engine & 7-Drug Starter Formulary Implemented / ⏳ PENDING_PHARMACIST_VERIFICATION**  
> **Safety Gate:** ห้ามนำตารางขนาดยาทารกแรกเกิดไปใช้ทางคลินิกหรือปลดล็อกป้ายรับรอง จนกว่า **เภสัชกรคลินิกผู้เชี่ยวชาญด้านเด็ก/ทารกแรกเกิด (NICU Pharmacist)** และ **กุมารแพทย์ทารกแรกเกิด (Neonatologist)** จะตรวจเทียบกับตำราต้นฉบับของโรงพยาบาลและลงนามรับรองครบทุก Regimen ใน [`assets/data/neonatal_verification_ledger.json`](file:///c:/Users/turbo/drugforPh/assets/data/neonatal_verification_ledger.json)

---

## 1. วัตถุประสงค์และขอบเขต (Purpose & Clinical Scope)

ระบบคำนวณขนาดยาทารกแรกเกิดใน **Drugph (`WP-14`)** ออกแบบมาเพื่อแก้ Pain Point สำคัญที่เภสัชกรระบุในการใช้งานจริง (เทียบตารางช่วงอายุครรภ์และอายุหลังคลอดแทนการเปิดดู Medscape แล้วกดเครื่องคิดเลขแยก) โดยจำกัดขอบเขตที่รองรับอย่างชัดเจน:

| พารามิเตอร์ | ขอบเขตที่รองรับ | หมายเหตุ |
| :--- | :--- | :--- |
| **Postnatal Age (PNA)** | **`0 – 28` วัน** (Completed days, inclusive) | อายุหลังคลอด $\ge 29$ วัน $\rightarrow$ กลับไปใช้เกณฑ์ผู้ป่วยเด็ก/ทารกโต |
| **Gestational Age (GA)** | **`22 – 44` สัปดาห์** (Completed weeks, inclusive) | จำเป็นสำหรับยาที่ใช้แกน `GA + PNA` หรือ `PMA + PNA` |
| **Postmenstrual Age (PMA)** | **`GA + (PNA ~/ 7)`** (Completed weeks) | ตัวอย่าง: `GA 28 wk` + `PNA 14 d` = `PMA 30 wk` |
| **Weight Range** | **`0.40 – 6.00` kg** (Inclusive) | สอดคล้องกับ `InputValidator.minNeonatalWeightKg = 0.4` |

---

## 2. นิยามขอบเขตทางคณิตศาสตร์ (Mathematical Boundary Semantics — Zero Gaps / Zero Overlaps)

เพื่อให้ไม่เกิดช่องว่างรอยต่อ (boundary gap) หรือการจับคู่ซ้ำซ้อน (overlap) ที่ตัวเลขขอบ เช่น `PNA 7 vs 8 วัน`, `PMA 29 vs 30 สัปดาห์`, หรือ `1.19 vs 1.20 vs 2.00 kg` ระบบบังคับใช้กฎดังนี้ใน [`NeonatalIntRange`](file:///c:/Users/turbo/drugforPh/lib/core/models/neonatal_dose_band.dart), [`NeonatalWeightRange`](file:///c:/Users/turbo/drugforPh/lib/core/models/neonatal_dose_band.dart) และ [`NeonatalBandValidator`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart):

1. **ช่วงจำนวนเต็ม (Completed Age Bounds — `PNA`, `GA`, `PMA`):** ใช้ **ช่วงปิดทั้งสองฝั่ง (`[min, max]` inclusive)** เสมอ เช่น `0–7 d` ตามด้วย `8–28 d`, หรือ `≤ 29 wk` ตามด้วย `30–36 wk`, `37–44 wk`, `≥ 45 wk`
2. **ช่วงน้ำหนักต่อเนื่อง (`NeonatalWeightRange`):** ประกาศความรวมขอบแยกแต่ละฝั่ง (`minInclusive` / `maxInclusive`) อย่างชัดเจน เช่น:
   - `< 1.2 kg` (`maxKg: 1.2, maxInclusive: false`)
   - `1.2–2.0 kg` (`minKg: 1.2, minInclusive: true, maxKg: 2.0, maxInclusive: true`)
   - `> 2.0 kg` (`minKg: 2.0, minInclusive: false`)
3. **การตรวจ Exhaustive Sweep:** [`NeonatalBandValidator.validateRegimen`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) กวาดตรวจทุกค่า `(PNA 0..28, GA 22..44, Weight 0.40..6.00 ทีละ 0.01 kg)` ต้องจับคู่ได้ **1 band พอดี (`count == 1`)** ในทุกจุดโดยห้ามมีช่องว่างหรือการซ้อนทับ
4. **นโยบายไม่คาดเดาข้อมูลที่ขาด:** หากยาต้องใช้ `GA` หรือ `PMA` แต่ผู้ใช้ยังไม่กรอก `GA` ระบบ [`NeonatalCalculator.calculate`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) จะคืนค่า [`NeonatalDoseNotApplicable`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) แทนการเดาว่าเป็นทารกครบกำหนด (`term`)

---

## 3. รายการยา NICU ตั้งต้น (7 Drugs, 9 Regimens — `PENDING_PHARMACIST_VERIFICATION`)

รายการยาต่อไปนี้ใน [`NeonatalFormulary`](file:///c:/Users/turbo/drugforPh/lib/core/domain/neonatal_formulary.dart) ถูกบันทึกพร้อมอ้างอิงจากตำรามาตรฐานเพื่อใช้เป็นชุดตั้งต้นสำหรับให้เภสัชกร NICU และกุมารแพทย์ตรวจรับรองเทียบกับคู่มือโรงพยาบาลไทย:

| # | Drug / Regimen ID | Mode | โครงสร้าง Band & ขนาดยา | แหล่งอ้างอิงหลักที่ระบุ |
| :---: | :--- | :---: | :--- | :--- |
| 1 | **Ampicillin** (`neonatal__ampicillin_bacteremia_ga_pna`) | `GA + PNA` | Sepsis/bacteremia (ไม่รวม meningitis): `GA ≤ 34 wk` (`0–7d: 50 mg/kg q12h`, `8–28d: 75 mg/kg q12h`), `GA ≥ 35 wk` (`0–28d: 50 mg/kg q8h`) | AAP Red Book (32nd ed.) — Cross-check: NeoFax, Lexicomp Ped/Neo, Thai Hospital NICU Formulary |
| 2 | **Gentamicin** (`neonatal__gentamicin_extended_interval_pma_pna`) | `PMA + PNA` | Extended-interval: `PMA ≤ 29` (`0–7d: 5 mg/kg q48h`, `8–28d: 4 mg/kg q36h`), `PMA 30–34` (`0–7d: 4.5 mg/kg q36h`, `8–28d: 4 mg/kg q24h`), `PMA ≥ 35` (`4 mg/kg q24h`) | NeoFax (Micromedex) — Open decision **`NEO-PND-001`** |
| 3 | **Vancomycin** (`neonatal__vancomycin_pma_pna`) | `PMA + PNA` | Empiric intermittent `10–15 mg/kg/dose` (`PMA ≤ 29`: `0–14d q18h`, `15–28d q12h`; `30–36`: `0–14d q12h`, `15–28d q8h`; `37–44`: `0–7d q12h`, `8–28d q8h`; `≥ 45`: `q6h`) | NeoFax (Micromedex) — Open decision **`NEO-PND-002`** |
| 4 | **Cefotaxime** (`neonatal__cefotaxime_pma_pna`) | `PMA + PNA` | Sepsis `50 mg/kg/dose` (`PMA ≤ 29`: `q12h`; `30–36`: `0–14d q12h`, `15–28d q8h`; `37–44`: `0–7d q12h`, `8–28d q8h`; `≥ 45`: `q6h`) | NeoFax (Micromedex) |
| 5 | **Ceftazidime** (`neonatal__ceftazidime_weight_pna`) | `Weight + PNA` | `50 mg/kg/dose`: `< 1.2 kg` (`0–28d q12h`), `1.2–2.0 kg` (`0–7d q12h`, `8–28d q8h`), `> 2.0 kg` (`0–7d q12h`, `8–28d q8h`) | Lexicomp Pediatric & Neonatal Dosage Handbook |
| 6 | **Caffeine citrate** (`neonatal__caffeine_citrate_loading` & `_maintenance`) | `PNA` | Loading `20 mg/kg` (once, citrate salt) • Maintenance `5 mg/kg q24h` (citrate salt; `20 mg citrate = 10 mg base`) | US FDA Caffeine Citrate (Cafcit) Prescribing Information |
| 7 | **Phenobarbital** (`neonatal__phenobarbital_loading` & `_maintenance`) | `PNA` | Loading `20 mg/kg` IV slow infusion • Maintenance `3–4 mg/kg q24h` (เริ่ม 12–24 ชม. หลัง loading + TDM) | NeoFax (Micromedex) |

---

## 4. กฎความปลอดภัยที่ไม่สามารถผ่อนปรนได้ (Non-Negotiable Safety Gates)

1. **ปิดใช้งานสมการไตผู้ใหญ่และเด็ก (`Bedside Schwartz` & `Cockcroft-Gault` Disabled):**
   - สำหรับทารกแรกเกิด (`< 28 วัน`, `ageYears == 0`) ทั้ง [`PatientSession`](file:///c:/Users/turbo/drugforPh/lib/data/patient_session.dart), [`PatientEditDialog`](file:///c:/Users/turbo/drugforPh/lib/ui/widgets/patient_edit_dialog.dart), [`PharmacistCalculator`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/pharmacist_calculator.dart) และ [`NeonatalCalculator`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) **ห้ามคำนวณ** Bedside Schwartz หรือ Cockcroft-Gault โดยเด็ดขาด (`eGfrMlMinPer173m2` และ `creatinineClearanceMlMin` ต้องเป็น `null`)
2. **ความละเอียด `0.01 mL` และเตือน `< 0.05 mL` (Extemporaneous Dilution Alert):**
   - [`NeonatalCalculator.volumeFor`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) ใช้ `TransparentDosageCalculator.roundHalfAwayFromZero(..., 2)` และ `recommendDispensingDevice(...)` พร้อมติดธง `requiresDilution = exactVolumeMl < 0.05` เพื่อแสดงคำเตือนสีแดงบน [`NeonatalDosingCard`](file:///c:/Users/turbo/drugforPh/lib/ui/calculator/widgets/neonatal_dosing_card.dart)
3. **WP-13 Sign-Off Enforcement (`neonatal_verification_ledger.json`):**
   - [`NeonatalFormulary.verificationStatus`](file:///c:/Users/turbo/drugforPh/lib/core/domain/neonatal_formulary.dart) ตรวจ [`SchemaValidator.validateLedgerEntry`](file:///c:/Users/turbo/drugforPh/lib/core/validators/schema_validator.dart) (ห้ามชื่อ placeholder, ต้องมีเลข `ภก.` / `ภ.` / `ว.`, วันที่ ISO จริง, และลบคำว่า `(Pending)` ออก)
   - ทุกสถานะเริ่มต้นคือ `verified: false` ทำให้ [`NeonatalDosingCard`](file:///c:/Users/turbo/drugforPh/lib/ui/calculator/widgets/neonatal_dosing_card.dart) แสดงแถบเตือน `PENDING_PHARMACIST_VERIFICATION` ตลอดเวลาจนกว่าจะได้รับการลงนามจริง

---

## 5. ประเด็นรอเภสัชกร NICU และกุมารแพทย์ทารกแรกเกิดตัดสินใจ (Open NICU Decisions)

* **`NEO-PND-001` (Gentamicin — NeoFax PMA+PNA vs AAP Red Book GA+PNA / Extended vs Traditional TDM):** ปัจจุบันใช้ตาราง NeoFax Extended Interval (`4–5 mg/kg q24–48h`); เภสัชกร NICU ประจำโรงพยาบาลควรยืนยันว่าต้องการใช้เกณฑ์ NeoFax PMA+PNA หรือเกณฑ์ตาม GA ของ Red Book / คู่มือ NICU ศิริราช-รามาธิบดี
* **`NEO-PND-002` (Vancomycin — NeoFax PMA+PNA vs Serum Creatinine / AUC-Guided Regimen):** ตารางตั้งต้นใช้ NeoFax intermittent `10–15 mg/kg` ตาม `PMA + PNA` ก่อนผล `SCr` ออกหรือก่อนปรับด้วย AUC/Trough TDM ควรให้เภสัชกร NICU ยืนยันการเปลี่ยนเป็น SCr-stratified dosing เมื่อมีผลแล็บ
