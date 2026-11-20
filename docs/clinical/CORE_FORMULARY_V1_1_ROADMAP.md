# CORE_FORMULARY_V1_1_ROADMAP.md — แผนขยายบัญชียาหลัก Core Formulary V1.1 (Pediatric & NICU Expansion)

> **สถานะปัจจุบัน:** Pre-Staged & Schema-Verified ใน [`lib/core/domain/core_formulary_v1_1_candidates.dart`](file:///c:/Users/turbo/drugforPh/lib/core/domain/core_formulary_v1_1_candidates.dart)  
> **เหตุผลทางวิศวกรรม:** คงจำนวนยาใน `DrugDatabase` ไว้ที่ `123` ตัว (`34` Core / `85` Extended / `4` ReferenceOnly) เพื่อให้ชุดเอกสารลงนามเภสัชกร V1 (`Batch 01`–`Batch 07`, `96` Core regimens ใน [`assets/data/verification_ledger.json`](file:///c:/Users/turbo/drugforPh/assets/data/verification_ledger.json)) ไม่คลาดเคลื่อนระหว่างรอบตรวจรับรอง และพร้อมโปรโมตเข้าสู่ `DrugDatabase` ทันทีที่ปิดรอบลงนาม V1

---

## 1. รายชื่อยาในชุด Core Formulary V1.1 (6 รายการ / 13 Regimens)

| ลำดับ | `drug_id` | ชื่อสามัญ (ชื่อไทย) | กลุ่มยา | ข้อบ่งใช้และสูตรที่เตรียมไว้ (`CoreFormularyV11Candidates`) | ตำราอ้างอิงหลัก |
| :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `cloxacillin` | Cloxacillin (คลอกซาซิลลิน) | Anti-staphylococcal Penicillin | • Adult PO SSTI: `500 mg q6h` (max `4,000 mg/day`)<br>• Pediatric PO SSTI: `50–100 mg/kg/day ÷ q6h` (`12.5–25 mg/kg/dose`, max `500 mg/dose`, syrup `125 mg/5 mL`)<br>• Pediatric IV Severe MSSA / Osteomyelitis: `100–200 mg/kg/day ÷ q6h` (`25–50 mg/kg/dose`, max `2,000 mg/dose`) | The Sanford Guide 2024 / Lexicomp Pediatric & Neonatal Dosage Handbook / บัญชียาหลักแห่งชาติ |
| 2 | `oseltamivir` | Oseltamivir (โอเซลทามิเวียร์) | Neuraminidase Inhibitor (Antiviral) | • Adult PO Influenza A/B: `75 mg q12h × 5 days` (Renal CrCl `31–60`: `30 mg q12h`; CrCl `10–30`: `30 mg q24h`)<br>• Pediatric PO Influenza A/B: `2–3 mg/kg/dose q12h` (max `75 mg/dose`, suspension `30 mg/5 mL = 6 mg/mL`) | The Sanford Guide 2024 / AAP Red Book 32nd Ed. / แนวทางกรมการแพทย์ กระทรวงสาธารณสุข |
| 3 | `ampicillin` | Ampicillin (แอมพิซิลลิน) | Aminopenicillin | • Pediatric IV Sepsis: `100–200 mg/kg/day ÷ q6h` (`25–50 mg/kg/dose`, max `2,000 mg/dose`)<br>• Pediatric IV Bacterial Meningitis: `300–400 mg/kg/day ÷ q6h` (`75–100 mg/kg/dose`, max `3,000 mg/dose`)<br>*(ทารกแรกเกิด `< 28 วัน` เชื่อมกับ [`NeonatalFormulary`](file:///c:/Users/turbo/drugforPh/lib/core/domain/neonatal_formulary.dart))* | AAP Red Book 32nd Ed. / NeoFax / The Sanford Guide 2024 |
| 4 | `cefotaxime` | Cefotaxime (เซโฟแทกซีม) | 3rd-Gen Cephalosporin | • Pediatric IV Sepsis: `150–200 mg/kg/day ÷ q8h` (`50 mg/kg/dose`, max `2,000 mg/dose`)<br>• Pediatric IV Bacterial Meningitis: `225–300 mg/kg/day ÷ q6h` (`75 mg/kg/dose`, max `3,000 mg/dose`)<br>*(ทารกแรกเกิด `< 28 วัน` เชื่อมกับ [`NeonatalFormulary`](file:///c:/Users/turbo/drugforPh/lib/core/domain/neonatal_formulary.dart))* | NeoFax / AAP Red Book 32nd Ed. / The Sanford Guide 2024 |
| 5 | `caffeine_citrate` | Caffeine citrate (คาเฟอีน ซิเตรต) | Methylxanthine (Respiratory) | • Apnea of Prematurity Loading: `20 mg/kg IV once` (as Caffeine Citrate salt = `10 mg/kg` Caffeine Base)<br>• Apnea of Prematurity Maintenance: `5–10 mg/kg/day PO/IV q24h` (oral solution `20 mg/mL`) | NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook |
| 6 | `phenobarbital` | Phenobarbital (ฟีโนบาร์บิทัล) | Barbiturate Anticonvulsant | • Neonatal/Pediatric Seizure Loading: `15–20 mg/kg IV once` (max `1,000 mg`, rate `<= 30 mg/min`)<br>• Maintenance: `3–5 mg/kg/day PO/IV q24h` (requires TDM) | NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook |

---

## 2. ขั้นตอนการโปรโมตเข้าสู่ `DrugDatabase` (V1.1 Promotion Protocol)

1. ปิดรอบการลงนามรับรอง Core Formulary V1 (`>= 28/34` Core drugs ใน [`assets/data/verification_ledger.json`](file:///c:/Users/turbo/drugforPh/assets/data/verification_ledger.json))
2. ส่งตารางยาทั้ง 6 รายการในเอกสารนี้ให้เภสัชกรคลินิก (`ภก.`) และกุมารแพทย์ (`ว.`) ตรวจรับรองเป็น **Batch 08 (Core V1.1 Expansion)**
3. ย้ายรายการยาใน `CoreFormularyV11Candidates.candidates` เข้าสู่ `lib/data/drugs/antibiotics.dart`, `respiratory.dart`, และ `neurological.dart` พร้อมรัน `dart run tool/generate_pharmacist_dossier_pdf.dart --sync-ledger` และ `dart run tool/verify_clinical_governance.dart`
