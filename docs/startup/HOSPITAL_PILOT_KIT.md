# HOSPITAL_PILOT_KIT.md — Drugph Hospital Evaluation & PTC Outreach Kit (`WP-15`)

> **กลุ่มเป้าหมาย:** คณะกรรมการเภสัชกรรมและการบำบัด (PTC — Pharmacy & Therapeutics Committee), หัวหน้ากลุ่มงานเภสัชกรรม, เภสัชกรคลินิกประจำหอผู้ป่วย และแพทย์ประจำบ้าน / กุมารแพทย์  
> **เงื่อนไขก่อนเริ่ม Pilot จริงบนหอผู้ป่วย:** ต้องผ่าน Clinical Verification Gate ใน [`WP-13`](file:///c:/Users/turbo/drugforPh/docs/clinical/CLINICAL_ADVISOR_PACK.md) ($\ge 80\%$ Core Drugs) และ [`PRIVACY_AND_SAMD_CHECKLIST.md`](file:///c:/Users/turbo/drugforPh/docs/startup/PRIVACY_AND_SAMD_CHECKLIST.md) ก่อน

---

## 1. One-Page Pitch: Drugph vs Medscape (สำหรับผู้บริหารโรงพยาบาล & กรรมการ PTC)

| ประเด็นเทียบ | Medscape (General Reference) | Drugph (Hospital Clinical Pharmacy Engine) |
| :--- | :--- | :--- |
| **การคำนวณขนาดยาเด็ก / ทารกแรกเกิด** | แสดงช่วงข้อความ (เช่น `50 mg/kg/day`) ผู้ใช้ต้องเปิดตารางแล้วกดเครื่องคิดเลขแยกเอง เสี่ยงพลาดหน่วย `mg ↔ mL` และช่วง `GA / PNA / PMA` | **คำนวณอัตโนมัติจบในหน้าเดียว** จาก `mg/kg` $\rightarrow$ ขนาดยาต่อครั้ง + ปริมาตรเป็น `mL` / ช้อนชา (`0.01 mL` ในทารกแรกเกิด + เตือน `< 0.05 mL` dilution) พร้อม [`NeonatalCalculator`](file:///c:/Users/turbo/drugforPh/lib/core/calculators/neonatal_calculator.dart) |
| **ความเข้มข้นยาที่มีจริงในคลังโรงพยาบาล** | แสดงค่ากลางจากสหรัฐฯ ซึ่งอาจไม่ตรงกับความเข้มข้นน้ำเชื่อมหรือ Vial ที่โรงพยาบาลไทยจัดซื้อ | **กำหนดตามคลังของแต่ละโรงพยาบาลได้** ผ่าน [`HospitalProfile`](file:///c:/Users/turbo/drugforPh/lib/core/models/hospital_profile.dart) (เช่น บังคับเฉพาะ `Amoxicillin 125 mg/5 mL` หรือความเข้มข้นหลังผสมยาฉีด IV ประจำ รพ.) |
| **บัญชี High-Alert Drug (HAD)** | ไม่มีระบบบัญชี HAD ที่สอดคล้องกับเกณฑ์เฉพาะของโรงพยาบาลไทยและเส้นทางการให้ยา | ยึด **ISMP Acute Care 2024 แบบ Route-Aware** (แยกป้าย `HAD` กับ `NTI/TDM`) **และรองรับรายการ HAD เพิ่ม/ลดเฉพาะโรงพยาบาล** (`high_alert_overrides`) |
| **การตรวจสอบยาตีกัน & ยาซ้ำซ้อน** | เช็กเฉพาะตอนเปิดหน้า Interaction แยก เสี่ยงดูไม่ครบเมื่อสั่งยาหลายตัว | ตรวจจับ **Therapeutic Duplication (5 คู่ข้อห้ามเด็ดขาด)** และจัดอันดับ **DDI ตามความถี่ในเวชปฏิบัติจริง** (`Common` ขึ้นก่อน `Less Common`) ในตะกร้ายาเดียว |
| **ภาวะฉุกเฉิน & นโยบายความปลอดภัย (Rule 5)** | แสดงค่าอ้างอิงคงที่ | **Non-Blocking Overdose Policy:** เตือนสีแดงเด่นชัดเมื่อเกิน Max Dose แต่ **ไม่บล็อกตัวเลข** เพื่อรองรับภาวะฉุกเฉินของแพทย์ พร้อมบันทึกความโปร่งใส (`ClinicalBreakdownSection`) และสูตรไต **Winter 2012 Auto-Weight CG / Bedside Schwartz** |
| **ความเป็นส่วนตัว (PDPA) & Audit Trail** | พึ่งพาการเชื่อมต่ออินเทอร์เน็ตและบัญชีผู้ใช้ต่างประเทศ | **Offline-First & Zero-PII-by-Default** ไม่บังคับกรอกชื่อ/HN และส่งออก **Anonymized Incident Audit (CSV / JSON / PDF)** เพื่อนำเข้าที่ประชุม PTC ได้ทันที |

---

## 2. 5-Minute Live Ward Demo Script (บทสาธิต 5 นาที)

1. **นาทีที่ 1 — เคสผู้ป่วยเด็ก + ความเข้มข้นเฉพาะโรงพยาบาล (`Amoxicillin`):**
   - เปิดผู้ป่วยเด็ก `15 kg, อายุ 4 ปี` $\rightarrow$ ชี้ให้เห็นป้ายสมการ **`Bedside Schwartz`** และช่องเลือกความเข้มข้น `125 mg/5 mL` vs `250 mg/5 mL` (ซึ่งปรับให้เหลือเฉพาะขวดที่ รพ. สต็อกจริงได้ผ่าน `HospitalProfile`) และป้ายคำเตือน **รอเภสัชกรลงนาม / ข้อมูลตำรา** ใน [`ClinicalEvidenceSheet`](file:///c:/Users/turbo/drugforPh/lib/ui/widgets/clinical_evidence_sheet.dart)
2. **นาทีที่ 2 — การจัดอันดับหน้าคำนวณ & IV Compatibility:**
   - เปิด `Vancomycin` $\rightarrow$ ชี้ให้เห็นลำดับ: **ข้อบ่งใช้ $\rightarrow$ Therapeutic Dose (`mL` แจกแจงสูตรทุกขั้น) $\rightarrow$ Common & Serious Side Effects $\rightarrow$ Compact IV Chips (`NSS ✓ / D5W ✓ / ห้ามผสม LRS`)**
3. **นาทีที่ 3 — เคสทารกแรกเกิด NICU (`Gentamicin` + Micro-volume):**
   - กรอกผู้ป่วยอายุ `0 ปี 0 เดือน`, `PNA 5 วัน`, `GA 28 สัปดาห์`, `1.5 kg` $\rightarrow$ แสดงการล็อกปิด `Bedside Schwartz / CG` อัตโนมัติ พร้อมเลือกช่วง band `PMA ≤ 29 wk • PNA 0–7 d` (`5 mg/kg q48h = 7.5 mg`) และเตือนสีแดง **`< 0.05 mL dilution alert`** เมื่อความเข้มข้นเข้มข้นเกินไป
4. **นาทีที่ 4 — ตะกร้ายา & การดักจับ DDI + ยาซ้ำซ้อน:**
   - เพิ่ม `Warfarin` + `Amoxicillin` + `Ibuprofen` + `Naproxen` $\rightarrow$ แสดงการดักจับ **Dual NSAIDs** และ **Amoxicillin + Warfarin** พร้อมปุ่มรับทราบคำเตือน
5. **นาทีที่ 5 — ความปลอดภัย PDPA & รายงานอุบัติการณ์สำหรับ PTC:**
   - เปิด `PatientEditDialog` แสดง Zero-PII-by-Default + ปุ่มล้างข้อมูล และแสดงตัวอย่าง **Anonymized Incident CSV/JSON** ที่แปลง `patientId` เป็น `ANON-XXXXXXXX`

---

## 3. Pharmacist UAT Evaluation Form (แบบประเมินผลทดลองใช้สำหรับเภสัชกร / แพทย์)

*วันที่ประเมิน: `____/____/______` | โรงพยาบาล / หอผู้ป่วย: `________________` | บทบาท: `[ ] เภสัชกร  [ ] แพทย์`*

| เกณฑ์การประเมิน (1 = ปรับปรุงมาก, 5 = ดีเยี่ยม) | 1 | 2 | 3 | 4 | 5 | ข้อเสนอแนะเพิ่มเติม |
| :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| 1. ความเร็วในการเข้าถึงขนาดยาและปริมาตร `mL` เทียบกับเครื่องมือเดิม | [ ] | [ ] | [ ] | [ ] | [ ] | |
| 2. ความชัดเจนของลำดับข้อมูล (ข้อบ่งใช้ $\rightarrow$ โดส $\rightarrow$ อาการข้างเคียง $\rightarrow$ IV Diluent) | [ ] | [ ] | [ ] | [ ] | [ ] | |
| 3. ความน่าเชื่อถือของการอ้างอิงตำรา (`Drug Information Handbook`, `Sanford`, `RDU`) | [ ] | [ ] | [ ] | [ ] | [ ] | |
| 4. ความถูกต้องของรายการ HAD และความเข้มข้นยาเทียบกับคลังของโรงพยาบาล | [ ] | [ ] | [ ] | [ ] | [ ] | |
| 5. ประโยชน์ของโหมดทารกแรกเกิด (`PNA/GA/PMA`) และการเตือน `< 0.05 mL` | [ ] | [ ] | [ ] | [ ] | [ ] | |
| 6. ความสบายใจด้าน PDPA (ไม่ต้องกรอกชื่อ/HN) และปุ่มล้างข้อมูล | [ ] | [ ] | [ ] | [ ] | [ ] | |

---

## 4. Target Pilot KPIs (ตัวชี้วัดความสำเร็จช่วง Pilot 4–8 สัปดาห์)

| หมวด KPI | ตัวชี้วัด | เกณฑ์เป้าหมายช่วง Pilot | วิธีการเก็บข้อมูล |
| :--- | :--- | :---: | :--- |
| **ประสิทธิภาพ (Efficiency)** | **เวลาเฉลี่ยในการคำนวณขนาดยาเด็ก / ปรับไต (`Time-to-Dose`)** | ลดลง **$\ge 40\%$** (เหลือ **$< 30$ วินาที/เคส**) เทียบกับการเปิดตาราง + กดเครื่องคิดเลข | จับเวลาเปรียบเทียบในสถานการณ์จำลอง / UAT Scenario |
| **ความปลอดภัย (Safety)** | **อัตราการตรวจพบ Near-Miss** (เช่น Overdose, Dual NSAIDs, ช่วง PNA/PMA ผิด, $< 0.05\text{ mL}$) | ตรวจจับได้ **100%** ในชุด Case Benchmark ของ PTC รพ. | Export **Anonymized Incident Log (CSV/JSON)** ประจำสัปดาห์ |
| **ความสอดคล้องคลังยา** | **Hospital Concentration & HAD Match Rate** | **$\ge 95\%$** ของ Core Formulary ตรงตามคลัง รพ. ผ่าน `HospitalProfile` JSON | ตรวจทาน JSON ร่วมกับเภสัชกรคลังยา |
| **การยอมรับ (Adoption)** | **System Usability Score (SUS) / Retention หลังสัปดาห์ที่ 4** | คะแนนเฉลี่ย **$\ge 4.0 / 5.0$** และอัตราใช้งานต่อเนื่อง $\ge 70\%$ | แบบประเมิน UAT สัปดาห์ที่ 2 และ 4 |

---

## 5. Hospital Onboarding Config Guide (`HospitalProfile` JSON Schema)

แต่ละโรงพยาบาลสามารถปรับค่าเฉพาะของตนเองโดยไม่ต้องแก้ซอร์สโค้ดหลัก เพียงกำหนดไฟล์ `HospitalProfile` ตามตัวอย่าง Schema ด้านล่าง (ดูไฟล์ตั้งต้นที่ [`default_hospital_profile.json`](file:///c:/Users/turbo/drugforPh/assets/data/hospitals/default_hospital_profile.json)):

```json
{
  "schema_version": "1.0.0",
  "hospital_id": "th_demo_hospital_01",
  "hospital_name_en": "Demo Provincial Hospital",
  "hospital_name_th": "โรงพยาบาลตัวอย่าง (นำร่อง)",
  "high_alert_overrides": {
    "added_drug_ids": ["ceftriaxone"],
    "removed_drug_ids": [],
    "route_overrides": {
      "ceftriaxone": ["iv", "ivInfusion", "ivPush"]
    }
  },
  "stocked_concentrations": {
    "oral_liquids": {
      "amoxicillin": [
        {
          "label": "125 mg / 5 mL (25 mg/mL)",
          "amount_mg": 125.0,
          "per_volume_ml": 5.0,
          "brand_or_form": "Hospital Suspension Stock",
          "citation": "Hospital Pharmacy Formulary Stock",
          "is_default": true
        }
      ]
    },
    "iv_vial_concentrations_mg_per_ml": {
      "vancomycin": 25.0
    }
  },
  "protocol_urls": [
    {
      "id": "heparin_nomogram_slot",
      "title_en": "Institutional Heparin IV Nomogram",
      "title_th": "แนวทางปรับอัตราหยดยา Heparin ประจำโรงพยาบาล (Protocol Slot)",
      "category": "anticoagulation",
      "url": "https://intranet.hospital.local/protocols/heparin-nomogram.pdf"
    }
  ]
}
```

---

## 6. Thai Hospital PTC Outreach & Pilot Pricing Playbook

1. **กลยุทธ์เข้าสู่โรงพยาบาล (Hospital Wedge Strategy):**
   - **กลุ่มเป้าหมายนำร่อง:** โรงพยาบาลชุมชนขนาดใหญ่ (F1/F2), โรงพยาบาลทั่วไป (รพท.) และหอผู้ป่วยกุมารเวชกรรม / NICU / ICU ที่มีอัตราการเตรียมยาเด็กและ High-Alert Drugs สูง
   - **ผู้สนับสนุนหลักภายใน (Internal Champion):** หัวหน้ากลุ่มงานเภสัชกรรมและเภสัชกรคลินิกประจำหอผู้ป่วย (ซึ่งเป็นผู้ได้ประโยชน์โดยตรงจากการลดเวลาคำนวณและได้ Anonymized Incident Report เข้าที่ประชุม PTC)
2. **โครงสร้างโปรแกรมทดลองใช้ (Pilot Structure — 8 สัปดาห์):**
   - *สัปดาห์ 1–2 (Onboarding & Verification):* ผูก `HospitalProfile` ตามคลังยา รพ. + ตรวจสอบ `verification_ledger.json` ร่วมกับเภสัชกร รพ. + ทำ PDPA Notice Review
   - *สัปดาห์ 3–6 (Ward Shadow / Sandbox Pilot):* ทดลองใช้คู่ขนานกับวิธีเดิม (ห้ามใช้ทดแทนการทวนสอบมาตรฐานจนกว่าจะได้ผล อย.) พร้อมเก็บ UAT & Anonymized Incident Metrics
   - *สัปดาห์ 7–8 (PTC Executive Review):* นำเสนอรายงาน **Time-to-Dose & Near-Miss Summary** ต่อคณะกรรมการ PTC เพื่อประกอบการตัดสินใจจัดซื้อ/ขยายผล
3. **แนวทางโมเดลราคาสำหรับโรงพยาบาล (Indicative Tiering — ปรับตามขนาด รพ. และข้อกำหนดจัดซื้อภาครัฐ):**
   - **Phase 0 (Clinical Advisory Co-Design Pilot):** ทดลองใช้ไม่มีค่าใช้จ่าย 8 สัปดาห์สำหรับโรงพยาบาลพันธมิตรที่ช่วยตรวจรับรองทางคลินิกและร่วมประเมิน KPI
   - **Hospital Site License (รายปี / รายเตียง):** คิดค่าบริการเป็นแพ็กเกจรายโรงพยาบาล รวมบริการจัดทำ Custom `HospitalProfile` JSON (อัปเดตคลังยา + HAD + Protocol Links ประจำปี) และ Quarterly PTC Anonymized Incident Reporting Pack
   - **Enterprise / Provincial Network:** รองรับการทำมาตรฐานกลางระดับเขตสุขภาพหรือเครือข่ายโรงพยาบาลเอกชน
