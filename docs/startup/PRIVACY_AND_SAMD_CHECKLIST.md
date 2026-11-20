# PRIVACY_AND_SAMD_CHECKLIST.md — PDPA & Thai FDA SaMD Readiness Checklist (`WP-15`)

> **สถานะเอกสาร:** 🔧 **Technical Safeguards Implemented / ⏳ Pending Formal Legal & Thai FDA Determination**  
> **คำชี้แจงสำคัญ:** เอกสารฉบับนี้แยกความรับผิดชอบระหว่าง **สิ่งที่ระบบซอฟต์แวร์ทำได้ในระดับเทคนิค (Technical Controls)** กับ **ขั้นตอนทางกฎหมายและการขออนุญาตจากสำนักงานคณะกรรมการอาหารและยา (อย. ประเทศไทย — Thai FDA) ก่อนเปิดจำหน่ายเชิงพาณิชย์จริง** แอปพลิเคชัน Drugph **ยังไม่ได้รับการรับรองหรือหนังสือยกเว้น Software as a Medical Device (SaMD) จาก อย.** ในขณะนี้

---

## 1. การแยกขอบเขต: สิ่งที่ทำเสร็จแล้วในโค้ด vs สิ่งที่ต้องดำเนินการทางกฎหมาย

| มิติ | สถานะเทคนิคในโค้ด (Implemented & Tested) | สถานะกฎหมาย / การกำกับดูแล (Required Before Commercial Sale) |
| :--- | :--- | :--- |
| **PDPA Zero-PII-by-Default** | • [`PatientEditDialog`](file:///c:/Users/turbo/drugforPh/lib/ui/widgets/patient_edit_dialog.dart) ซ่อนช่องชื่อผู้ป่วยและ HN เป็นค่าเริ่มต้น (`_includeOptionalIdentifiers = false`)<br>• แสดงประกาศข้อมูลเก็บในหน่วยความจำเครื่องเท่านั้น พร้อมปุ่มล้างข้อมูล (`patient_dialog_clear_session_button`) | • ต้องจัดทำ Privacy Notice / สัญญาประมวลผลข้อมูลส่วนบุคคล (DPA) กับโรงพยาบาลผู้ใช้งานในฐานะ **Data Controller / Data Processor** ตาม พ.ร.บ. คุ้มครองข้อมูลส่วนบุคคล พ.ศ. 2562 |
| **Zero-Cloud PHI Storage** | • [`PatientSession`](file:///c:/Users/turbo/drugforPh/lib/data/patient_session.dart) และ [`HistoryService`](file:///c:/Users/turbo/drugforPh/lib/data/history_service.dart) เก็บข้อมูลใน RAM ชั่วคราวเท่านั้น ไม่มี Cloud DB หรือ Telemetry ส่งออก | • หากในอนาคตเพิ่มการ Sync ขึ้น Server ของโรงพยาบาล ต้องจัดทำ DPIA (Data Protection Impact Assessment), Encryption-at-rest/in-transit, และ Access Control Audit |
| **AI Consultant Outbound Guard** | • [`AiConsultantScreen`](file:///c:/Users/turbo/drugforPh/lib/ui/ai_consultant_screen.dart) กรอง Prompt ผ่าน [`PiiSanitizer.sanitizePromptText`](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart) ก่อนเรียก Gemini API ทุกครั้ง (ตัดชื่อ, HN, เลขบัตรประชาชน 13 หลัก, เบอร์โทร) และแสดง SnackBar แจ้งเตือน<br>• โหมดคำนวณโดสหลักทำงาน Offline 100% ไม่พึ่ง AI | • หากโรงพยาบาลห้ามส่งข้อมูลใดๆ ออกภายนอกอินเทอร์เน็ต ควรปิดการใช้งานหรือตัดโมดูล AI Consultant ใน Build สำหรับโรงพยาบาล |
| **Anonymized Audit & Incident Export** | • [`CalculationLog`](file:///c:/Users/turbo/drugforPh/lib/core/audit/calculation_log.dart) (`exportAnonymizedJsonList`, `exportAnonymizedCsv`) และ [`PdfReportGenerator.buildIncidentReviewModel`](file:///c:/Users/turbo/drugforPh/lib/core/audit/pdf_report_generator.dart) ใช้ [`PiiSanitizer.pseudonymizePatientId`](file:///c:/Users/turbo/drugforPh/lib/core/validators/pii_sanitizer.dart) (FNV-1a hash `ANON-XXXXXXXX`) และลบ key อ่อนไหวก่อนส่งออก | • กำหนดนโยบายเก็บรักษา Audit Trail ภายในคณะกรรมการเภสัชกรรมและการบำบัด (PTC) และสิทธิ์เข้าถึงไฟล์ CSV/JSON/PDF |
| **Thai FDA SaMD Regulatory Status** | • แสดงคำเตือน Prototype / ไม่ใช่เครื่องมือวินิจฉัยหรือสั่งจ่ายแทนแพทย์, รักษานโยบาย Rule 5 Non-Blocking Overdose, และเปิดดู Reference Monograph ได้ทุกหน้า | • **ต้องยื่นปรึกษา / ขอคำวินิจฉัยการจัดประเภทเครื่องมือแพทย์ (Classification Determination)** ต่อกองควบคุมเครื่องมือแพทย์ (อย.) ก่อนจำหน่ายเชิงพาณิชย์ |

---

## 2. PDPA Privacy Notice Template (สำหรับโรงพยาบาลทดลองใช้งาน / Pilot Ward)

> **ประกาศความเป็นส่วนตัวสำหรับผู้ปฏิบัติงานทางการแพทย์ (Drugph Clinical Dosage Support Pilot)**
> 1. **วัตถุประสงค์:** แอปพลิเคชัน Drugph ใช้เพื่อช่วยคำนวณและตรวจสอบขนาดยาตามน้ำหนัก อายุ และค่าการทำงานของไตภายในหอผู้ป่วยนำร่อง
> 2. **หลักการลดข้อมูลส่วนบุคคลให้น้อยที่สุด (Data Minimization & Zero-PII):** ผู้ใช้งานสามารถคำนวณขนาดยาได้โดย **ไม่ต้องกรอกชื่อ-สกุลหรือเลข HN ของผู้ป่วย** ข้อมูลอายุ น้ำหนัก ส่วนสูง และค่า SCr ที่กรอกจะถูกประมวลผลแบบ **In-Memory Local Session** บนอุปกรณ์เท่านั้น และจะถูกลบเมื่อกด "ล้างข้อมูลผู้ป่วย" หรือปิดแอปพลิเคชัน
> 3. **ไม่มีการส่งข้อมูลผู้ป่วยไปยัง Cloud ภายนอก:** โมดูลคำนวณขนาดยาและตรวจสอบปฏิกิริยาระหว่างยาทำงานแบบออฟไลน์ทั้งหมด ไม่มีการส่งข้อมูลผู้ป่วยไปยังผู้พัฒนาหรือบุคคลภายนอก
> 4. **การใช้งานฟีเจอร์เสริม (หากเปิดใช้ AI Consultant):** ระบบจะทำการตัดชื่อ เลข HN เลขประจำตัวประชาชน และเบอร์โทรศัพท์ออกอัตโนมัติก่อนส่งคำถามด้านเภสัชวิทยา อย่างไรก็ตาม ผู้ใช้งาน **ต้องไม่ป้อนข้อมูลที่ระบุตัวตนผู้ป่วยได้** ลงในช่องสนทนา
> 5. **บันทึกรายงานอุบัติการณ์ทางยา (Anonymized Incident Audit):** ข้อมูลที่ส่งออกเพื่อการทบทวนความคลาดเคลื่อนทางยาโดยคณะกรรมการยาของโรงพยาบาลจะถูกแปลงรหัสผู้ป่วยเป็น Pseudonym (`ANON-XXXXXXXX`) และตัดคีย์ข้อมูลส่วนบุคคลออกก่อนการส่งออก

---

## 3. แผนปฏิบัติการด้านกฎระเบียบ Thai FDA SaMD (Pre-Commercial Action Plan)

ก่อนนำ Drugph ออกจำหน่ายจริงให้แก่โรงพยาบาล (เชิงพาณิชย์) ทีมผู้พัฒนาต้องดำเนินการตามขั้นตอนต่อไปนี้:

1. **จัดเตรียมคำอธิบายผลิตภัณฑ์ฉบับทางการ (Intended Use & Product Dossier):**
   - ระบุชัดเจนว่า Drugph เป็นระบบสนับสนุนการตัดสินใจทางคลินิก (**Clinical Decision Support / Dosing Reference Calculator**) ที่อ้างอิงตำรามาตรฐานและสูตรคำนวณเปิดเผย (Deterministic & Transparent Step-by-Step Formula) โดยแพทย์และเภสัชกรเป็นผู้ตัดสินใจขั้นสุดท้าย
   - แยกขอบเขตระหว่าง "Non-Device / Low-Risk CDS Reference" กับลักษณะที่เข้าข่าย **SaMD ตาม พ.ร.บ. เครื่องมือแพทย์ พ.ศ. 2551 และที่แก้ไขเพิ่มเติม** และหลักเกณฑ์การจัดระดับความเสี่ยง (Class 1–4 ตามประกาศกระทรวงสาธารณสุขเรื่องการจัดเครื่องมือแพทย์ตามระดับความเสี่ยง)
2. **ยื่นหารือกองควบคุมเครื่องมือแพทย์ สำนักงานคณะกรรมการอาหารและยา (อย.):**
   - ยื่นเอกสาร **ขอรับคำวินิจฉัยผลิตภัณฑ์ (Classification / Regulatory Status Consultation)** พร้อมสถาปัตยกรรมระบบ, Verification Ledger (`WP-13`), และเอกสารหลักฐานอ้างอิงตำรา
   - รอผลตอบรับเป็นลายลักษณ์อักษรจาก อย. ก่อนติดป้ายโฆษณาหรือขายเชิงพาณิชย์
3. **เตรียมระบบคุณภาพซอฟต์แวร์ทางการแพทย์ (QMS / Lifecycle Standard):**
   - จัดทำเอกสารเทียบเคียงมาตรฐาน **IEC 62304** (Medical Device Software Lifecycle), **ISO 14971** (Clinical Risk Management / FMEA จาก Zero-Regression + Non-blocking Rules), และ **ISO 13485** (กรณีผลวินิจฉัยจัดเป็น SaMD ที่ต้องขึ้นทะเบียน)
4. **ปิด Clinical Sign-Off Gate (`WP-13` & `WP-14`):**
   - ต้องผ่านเกณฑ์ Pilot Gate ($\ge 80\%$ Core Formulary ลงนามจริงโดย `ภก.` / `ว.`) และตาราง NICU ลงนามครบก่อนทดสอบในโรงพยาบาลจริง แม้ในรูปแบบการวิจัย/UAT

---

## 4. Pre-Commercial Hard Stop Checklist

- [ ] ได้รับผลวินิจฉัยสถานะ SaMD เป็นลายลักษณ์อักษรจากกองควบคุมเครื่องมือแพทย์ (อย.) แล้ว
- [ ] มีการลงนามบันทึกข้อตกลงคุ้มครองข้อมูลส่วนบุคคล (PDPA Privacy Notice / DPA) กับโรงพยาบาลนำร่องแล้ว
- [ ] Core Formulary V1 ผ่านเกณฑ์ [`PilotReleaseGateResult`](file:///c:/Users/turbo/drugforPh/lib/core/models/verification_ledger.dart) ($\ge 80\%$ ของ 34 ตัว = $\ge 28$ ตัว) ใน [`assets/data/verification_ledger.json`](file:///c:/Users/turbo/drugforPh/assets/data/verification_ledger.json)
- [ ] ยา NICU ใน [`assets/data/neonatal_verification_ledger.json`](file:///c:/Users/turbo/drugforPh/assets/data/neonatal_verification_ledger.json) ได้รับการลงนามโดยเภสัชกร NICU และกุมารแพทย์ทารกแรกเกิดครบถ้วนก่อนเปิดใช้งานจริงใน NICU
- [ ] ไฟล์ `HospitalProfile` JSON ของโรงพยาบาล (HAD override, ความเข้มข้นที่มีในคลัง) ได้รับการตรวจสอบและลงนามโดยหัวหน้ากลุ่มงานเภสัชกรรมของโรงพยาบาลนั้นแล้ว
