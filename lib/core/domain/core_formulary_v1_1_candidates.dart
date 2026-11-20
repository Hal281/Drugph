import '../models/models.dart';

/// Pre-staged Core Formulary V1.1 candidate drugs (Phase 7 / Post-WP-15).
///
/// Kept in a dedicated registry so V1's locked 123-drug / 34-Core catalog
/// (`assets/data/verification_ledger.json` Batch 01–07) remains 100% stable
/// during the Phase 4 pharmacist sign-off cycle, while allowing unit testing,
/// schema validation, and clinical review of V1.1 pediatric & NICU expansion
/// candidates (`cloxacillin`, `oseltamivir`, `ampicillin`, `cefotaxime`,
/// `caffeine_citrate`, `phenobarbital`).
class CoreFormularyV11Candidates {
  const CoreFormularyV11Candidates._();

  static const List<String> candidateDrugIds = [
    'cloxacillin',
    'oseltamivir',
    'ampicillin',
    'cefotaxime',
    'caffeine_citrate',
    'phenobarbital',
  ];

  static const List<Drug> candidates = [
    // 1. Cloxacillin (Anti-staphylococcal Penicillin — Thai Pediatric & Adult Core Candidate)
    Drug(
      id: 'cloxacillin',
      genericName: 'Cloxacillin',
      brandNames: ['Cloxapen', 'Orbenin'],
      nameTh: 'คลอกซาซิลลิน',
      category: DrugCategory.antibiotic,
      availableStrengths: [250.0, 500.0],
      requiresRenalAdjustment: false,
      isHighAlert: false,
      sourceCitation:
          'The Sanford Guide 2024 / Lexicomp Pediatric & Neonatal Dosage Handbook / บัญชียาหลักแห่งชาติ',
      sideEffects: [
        'Nausea, epigastric discomfort, diarrhea',
        'Phlebitis at IV injection site',
      ],
      sideEffectsTh: [
        'คลื่นไส้ แสบท้อง ท้องเสีย (แนะนำให้รับประทานตอนท้องว่าง ก่อนอาหาร 1 ชม.)',
        'หลอดเลือดดำอักเสบบริเวณที่ให้ยาทางหลอดเลือด',
      ],
      seriousSideEffects: [
        'IgE-mediated anaphylaxis / severe beta-lactam hypersensitivity',
        'Cholestatic hepatitis or acute interstitial nephritis (rare, high-dose IV)',
      ],
      seriousSideEffectsTh: [
        'ภาวะแพ้รุนแรง (Anaphylaxis) ในผู้ที่แพ้ยากลุ่ม Penicillin',
        'ตับอักเสบชนิดท่อน้ำดีอุดกั้น หรือไตอักเสบเฉียบพลัน (พบน้อยในขนาดยาฉีดสูง)',
      ],
      contraindications: [
        'History of severe hypersensitivity (anaphylaxis, SJS/TEN) to penicillins',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source:
            'The Sanford Guide 2024 (54th Ed.) / Lexicomp Pediatric & Neonatal Dosage Handbook',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail:
            'MSSA Skin & Soft Tissue Infection / Osteomyelitis & Septic Arthritis',
      ),
      monograph: ClinicalMonograph(
        textbookName:
            'The Sanford Guide to Antimicrobial Therapy & Lexicomp DIH',
        editionYear: '2024',
        sectionOrTable:
            'Anti-staphylococcal Penicillins (Cloxacillin / Dicloxacillin)',
        dosingGuideline:
            '• ผู้ใหญ่ (PO, MSSA SSTI): 500 mg ทุก 6 ชม. (รับประทานก่อนอาหาร 1 ชม. หรือหลังอาหาร 2 ชม.)\n'
            '• ผู้ใหญ่ (IV, Severe MSSA / Bacteremia / Osteomyelitis): 1,000–2,000 mg IV ทุก 4–6 ชม. (สูงสุด 12,000 mg/วัน)\n'
            '• เด็ก >= 1 เดือน (PO, Mild-to-Moderate SSTI): 50–100 mg/kg/วัน แบ่งให้ทุก 6 ชม. (12.5–25 mg/kg/ครั้ง, สูงสุด 500 mg/ครั้ง หรือ 4,000 mg/วัน)\n'
            '• เด็ก >= 1 เดือน (IV, Severe MSSA / Osteomyelitis): 100–200 mg/kg/วัน แบ่งให้ทุก 6 ชม. (25–50 mg/kg/ครั้ง, สูงสุด 2,000 mg/ครั้ง)',
        renalGuideline:
            '• ขจัดออกทางตับและท่อน้ำดีเป็นหลัก ไม่จำเป็นต้องปรับลดขนาดยาในผู้ป่วยโรคไตทั่วไป',
        administrationGuideline:
            '• ยารับประทาน: ต้องรับประทานตอนท้องว่าง (ก่อนอาหาร 1 ชม. หรือหลังอาหาร 2 ชม.) เนื่องจากอาหารลดการดูดซึมยา\n'
            '• ยาฉีด IV: ละลายและเจือจางใน NSS หรือ D5W หยดช้าๆ 30–60 นาที เพื่อลดการระคายเคืองหลอดเลือดดำ',
        clinicalNotes:
            '• ยาหลักสำหรับเชื้อ MSSA (Methicillin-Susceptible Staphylococcus aureus) ตามแนวทาง RDU Thailand และ IDAT',
      ),
      regimens: [
        DosingRegimen(
          id: 'cloxacillin_po_adult_ssti',
          route: DoseRoute.po,
          indication: 'MSSA Skin & Soft Tissue Infection (Adult PO)',
          dosingType: DosingType.fixed,
          fixedDose: 500.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 216),
          limits: DoseLimit(
            maxSingleDose: 1000.0,
            maxDailyDose: 4000.0,
          ),
          formulation: DrugFormulation.capsule,
        ),
        DosingRegimen(
          id: 'cloxacillin_po_pediatric_ssti',
          route: DoseRoute.po,
          indication:
              'MSSA Skin & Soft Tissue Infection (Pediatric PO 50–100 mg/kg/day)',
          dosingType: DosingType.weightBased,
          dosePerKg: 12.5,
          minDosePerKg: 12.5,
          maxDosePerKg: 25.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 500.0,
            maxDailyDose: 4000.0,
            maxDosePerKgPerDay: 100.0,
          ),
          formulation: DrugFormulation.oralLiquid,
          liquidConcentrations: [
            OralLiquidConcentration(
              label: '125 mg / 5 mL (25 mg/mL)',
              amountMg: 125.0,
              perVolumeMl: 5.0,
              isDefault: true,
            ),
          ],
        ),
        DosingRegimen(
          id: 'cloxacillin_iv_pediatric_severe',
          route: DoseRoute.ivInfusion,
          indication:
              'Severe MSSA / Osteomyelitis / Septic Arthritis (Pediatric IV 100–200 mg/kg/day)',
          dosingType: DosingType.weightBased,
          dosePerKg: 25.0,
          minDosePerKg: 25.0,
          maxDosePerKg: 50.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 2000.0,
            maxDailyDose: 8000.0,
            maxDosePerKgPerDay: 200.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
      ],
    ),

    // 2. Oseltamivir (Antiviral — Thai Pediatric & Adult Influenza Core Candidate)
    Drug(
      id: 'oseltamivir',
      genericName: 'Oseltamivir',
      brandNames: ['Tamiflu', 'GPO-A-Flu'],
      nameTh: 'โอเซลทามิเวียร์',
      category: DrugCategory.antiviral,
      availableStrengths: [30.0, 45.0, 75.0],
      requiresRenalAdjustment: true,
      isHighAlert: false,
      sourceCitation:
          'The Sanford Guide 2024 / AAP Red Book / แนวทางกรมการแพทย์ กระทรวงสาธารณสุข',
      sideEffects: [
        'Nausea, vomiting (reduced when taken with food)',
        'Headache',
      ],
      sideEffectsTh: [
        'คลื่นไส้ อาเจียน (ลดลงได้เมื่อรับประทานพร้อมอาหาร)',
        'ปวดศีรษะ',
      ],
      seriousSideEffects: [
        'Neuropsychiatric events (delirium, abnormal behavior in children/adolescents)',
        'Severe cutaneous adverse reactions (SJS/TEN — rare)',
      ],
      seriousSideEffectsTh: [
        'อาการทางระบบประสาทและพฤติกรรมผิดปกติในเด็กและวัยรุ่น (ต้องเฝ้าระวังใกล้ชิด)',
        'ผื่นแพ้ยาทางผิวหนังรุนแรง (SJS/TEN — พบน้อยมาก)',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source:
            'The Sanford Guide 2024 / Lexicomp Pediatric & Neonatal Dosage Handbook',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail: 'Influenza A/B Treatment & Renal Adjustment',
      ),
      monograph: ClinicalMonograph(
        textbookName: 'The Sanford Guide & Lexicomp Pediatric Dosage Handbook',
        editionYear: '2024',
        sectionOrTable: 'Oseltamivir Dosing & Renal Impairment',
        dosingGuideline:
            '• ผู้ใหญ่ (Influenza Treatment): 75 mg PO ทุก 12 ชม. นาน 5 วัน\n'
            '• เด็ก >= 1 ปี (Weight-based Approximation / AAP): <=15 kg ให้ 30 mg q12h; >15–23 kg ให้ 45 mg q12h; >23–40 kg ให้ 60 mg q12h; >40 kg ให้ 75 mg q12h (หรือ ~2–3 mg/kg/ครั้ง ทุก 12 ชม. สูงสุด 75 mg/ครั้ง)',
        renalGuideline:
            '• CrCl > 30–60 mL/min (Treatment): ลดขนาดเป็น 30 mg PO ทุก 12 ชม.\n'
            '• CrCl 10–30 mL/min (Treatment): ลดขนาดเป็น 30 mg PO วันละ 1 ครั้ง (q24h)',
        administrationGuideline:
            '• รับประทานพร้อมอาหารหรือนมเพื่อลดอาการคลื่นไส้อาเจียน',
        clinicalNotes:
            '• เริ่มยาภายใน 48 ชั่วโมงหลังมีอาการ (หรือเริ่มทันทีในผู้ป่วยที่นอนโรงพยาบาล/อาการรุนแรง)',
      ),
      regimens: [
        DosingRegimen(
          id: 'oseltamivir_po_adult_treatment',
          route: DoseRoute.po,
          indication: 'Influenza A/B Treatment (Adult PO)',
          dosingType: DosingType.fixed,
          fixedDose: 75.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q12h,
          population: PopulationCriteria(minAgeMonths: 216),
          limits: DoseLimit(
            maxSingleDose: 150.0,
            maxDailyDose: 300.0,
          ),
          renalAdjustments: [
            RenalAdjustment(
              crclMin: 60.0,
              crclMax: double.infinity,
              action: RenalAction.adjust,
              adjustmentFactor: 1.0,
              notes: 'CrCl >= 60 mL/min: Standard dose 75 mg PO q12h',
              notesTh: 'CrCl >= 60 มล./นาที: ขนาดยาปกติ 75 mg PO ทุก 12 ชม.',
            ),
            RenalAdjustment(
              crclMin: 30.0,
              crclMax: 60.0,
              action: RenalAction.adjust,
              absoluteDose: 30.0,
              adjustedFrequency: Frequency.q12h,
              notes: 'CrCl 30–<60 mL/min: 30 mg PO q12h for 5 days',
              notesTh: 'CrCl 30–<60 มล./นาที: ลดขนาดเป็น 30 mg PO ทุก 12 ชม. นาน 5 วัน',
            ),
            RenalAdjustment(
              crclMin: 10.0,
              crclMax: 30.0,
              action: RenalAction.adjust,
              absoluteDose: 30.0,
              adjustedFrequency: Frequency.q24h,
              notes: 'CrCl 10–<30 mL/min: 30 mg PO q24h for 5 days',
              notesTh: 'CrCl 10–<30 มล./นาที: ลดขนาดเป็น 30 mg PO วันละครั้ง นาน 5 วัน',
            ),
            RenalAdjustment(
              crclMin: 0.0,
              crclMax: 10.0,
              action: RenalAction.avoid,
              notes: 'CrCl < 10 mL/min (non-dialysis): Not recommended; consult ID/nephrology',
              notesTh: 'CrCl < 10 มล./นาที (ไม่ได้ฟอกไต): ไม่แนะนำให้ใช้ทั่วไป ปรึกษาแพทย์เฉพาะทาง',
            ),
          ],
          formulation: DrugFormulation.capsule,
        ),
        DosingRegimen(
          id: 'oseltamivir_po_pediatric_treatment',
          route: DoseRoute.po,
          indication:
              'Influenza A/B Treatment (Pediatric PO 2–3 mg/kg/dose q12h, max 75 mg)',
          dosingType: DosingType.weightBased,
          dosePerKg: 2.5,
          minDosePerKg: 2.0,
          maxDosePerKg: 3.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q12h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 75.0,
            maxDailyDose: 150.0,
            maxDosePerKgPerDay: 6.0,
          ),
          formulation: DrugFormulation.oralLiquid,
          liquidConcentrations: [
            OralLiquidConcentration(
              label: '30 mg / 5 mL (6 mg/mL) — Oral Suspension',
              amountMg: 30.0,
              perVolumeMl: 5.0,
              isDefault: true,
            ),
          ],
        ),
      ],
    ),

    // 3. Ampicillin (NICU & Pediatric Sepsis / Meningitis Core Candidate)
    Drug(
      id: 'ampicillin',
      genericName: 'Ampicillin',
      brandNames: ['Ampicin'],
      nameTh: 'แอมพิซิลลิน',
      category: DrugCategory.antibiotic,
      availableStrengths: [500.0, 1000.0],
      requiresRenalAdjustment: false,
      isHighAlert: false,
      sourceCitation:
          'AAP Red Book 32nd Ed. / NeoFax / The Sanford Guide 2024',
      sideEffects: [
        'Diarrhea, maculopapular rash (especially in EBV infection)',
      ],
      sideEffectsTh: [
        'ท้องเสีย ผื่นแดง (พบบ่อยหากมีภาวะติดเชื้อไวรัส EBV)',
      ],
      seriousSideEffects: [
        'Anaphylaxis / severe penicillin hypersensitivity',
        'CNS excitation or seizures at very high IV doses in renal impairment',
      ],
      seriousSideEffectsTh: [
        'ภาวะแพ้รุนแรง (Anaphylaxis) ในผู้แพ้ยากลุ่ม Penicillin',
        'อาการชักหากได้รับขนาดยาสูงมากโดยไม่ปรับตามการทำงานของไต',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source: 'AAP Red Book (32nd Ed.) / NeoFax / Sanford Guide 2024',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail:
            'Pediatric & Adult Sepsis / Bacterial Meningitis (NICU < 28d in NeonatalFormulary)',
      ),
      regimens: [
        DosingRegimen(
          id: 'ampicillin_iv_pediatric_sepsis',
          route: DoseRoute.ivInfusion,
          indication:
              'Pediatric Systemic Infection / Sepsis (100–200 mg/kg/day ÷ q6h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 37.5,
          minDosePerKg: 25.0,
          maxDosePerKg: 50.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 2000.0,
            maxDailyDose: 8000.0,
            maxDosePerKgPerDay: 200.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
        DosingRegimen(
          id: 'ampicillin_iv_pediatric_meningitis',
          route: DoseRoute.ivInfusion,
          indication:
              'Pediatric Bacterial Meningitis (300–400 mg/kg/day ÷ q6h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 75.0,
          minDosePerKg: 75.0,
          maxDosePerKg: 100.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 3000.0,
            maxDailyDose: 12000.0,
            maxDosePerKgPerDay: 400.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
      ],
    ),

    // 4. Cefotaxime (NICU & Pediatric Meningitis / Sepsis Core Candidate)
    Drug(
      id: 'cefotaxime',
      genericName: 'Cefotaxime',
      brandNames: ['Claforan'],
      nameTh: 'เซโฟแทกซีม',
      category: DrugCategory.antibiotic,
      availableStrengths: [1000.0],
      requiresRenalAdjustment: false,
      isHighAlert: false,
      sourceCitation:
          'NeoFax / AAP Red Book 32nd Ed. / The Sanford Guide 2024',
      sideEffects: [
        'Phlebitis / pain at injection site',
        'Diarrhea, rash',
      ],
      sideEffectsTh: [
        'ปวดหรืออักเสบบริเวณที่ฉีดยา',
        'ท้องเสีย ผื่นผิวหนัง',
      ],
      seriousSideEffects: [
        'Anaphylaxis / severe beta-lactam allergy',
        'Clostridioides difficile-associated diarrhea',
      ],
      seriousSideEffectsTh: [
        'ภาวะแพ้รุนแรง (Anaphylaxis)',
        'ลำไส้อักเสบจากการติดเชื้อ C. difficile',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source: 'NeoFax / AAP Red Book (32nd Ed.) / Sanford Guide 2024',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail:
            'Preferred over Ceftriaxone in neonates/young infants (no kernicterus/calcium precipitation)',
      ),
      regimens: [
        DosingRegimen(
          id: 'cefotaxime_iv_pediatric_sepsis',
          route: DoseRoute.ivInfusion,
          indication:
              'Pediatric Severe Infection / Sepsis (150–200 mg/kg/day ÷ q6–8h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 50.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q8h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 2000.0,
            maxDailyDose: 8000.0,
            maxDosePerKgPerDay: 200.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
        DosingRegimen(
          id: 'cefotaxime_iv_pediatric_meningitis',
          route: DoseRoute.ivInfusion,
          indication:
              'Pediatric Bacterial Meningitis (225–300 mg/kg/day ÷ q6h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 75.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q6h,
          population: PopulationCriteria(minAgeMonths: 1, maxAgeMonths: 215),
          limits: DoseLimit(
            maxSingleDose: 3000.0,
            maxDailyDose: 12000.0,
            maxDosePerKgPerDay: 300.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
      ],
    ),

    // 5. Caffeine citrate (NICU Apnea of Prematurity Core Candidate)
    Drug(
      id: 'caffeine_citrate',
      genericName: 'Caffeine citrate',
      brandNames: ['Cafcit'],
      nameTh: 'คาเฟอีน ซิเตรต',
      category: DrugCategory.respiratory,
      availableStrengths: [20.0],
      requiresRenalAdjustment: false,
      isHighAlert: false,
      sourceCitation:
          'NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook',
      sideEffects: [
        'Tachycardia, jitteriness, feeding intolerance',
        'Mild diuresis',
      ],
      sideEffectsTh: [
        'หัวใจเต้นเร็ว กระสับกระส่าย รับนมได้ลดลง',
        'ปัสสาวะเพิ่มขึ้นเล็กน้อย',
      ],
      seriousSideEffects: [
        'Supraventricular tachycardia (SVT), seizures in severe overdose',
        'Necrotizing enterocolitis (NEC — monitor abdominal distension)',
      ],
      seriousSideEffectsTh: [
        'หัวใจเต้นผิดจังหวะ (SVT) หรือชักเมื่อได้รับยาเกินขนาด',
        'เฝ้าระวังภาวะลำไส้อักเสบเนื้อตาย (NEC) ในทารกคลอดก่อนกำหนด',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source: 'NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail:
            'Doses expressed as Caffeine Citrate salt (20 mg citrate = 10 mg caffeine base)',
      ),
      regimens: [
        DosingRegimen(
          id: 'caffeine_citrate_loading_apnea',
          route: DoseRoute.ivInfusion,
          indication:
              'Apnea of Prematurity — Loading Dose (20 mg/kg Caffeine Citrate = 10 mg/kg Base)',
          dosingType: DosingType.weightBased,
          dosePerKg: 20.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.once,
          limits: DoseLimit(
            maxSingleDose: 120.0,
            maxDosePerKgPerDay: 25.0,
          ),
          formulation: DrugFormulation.ivInfusion,
        ),
        DosingRegimen(
          id: 'caffeine_citrate_maintenance_apnea',
          route: DoseRoute.po,
          indication:
              'Apnea of Prematurity — Maintenance Dose (5–10 mg/kg/day Caffeine Citrate q24h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 5.0,
          minDosePerKg: 5.0,
          maxDosePerKg: 10.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q24h,
          limits: DoseLimit(
            maxSingleDose: 60.0,
            maxDailyDose: 60.0,
            maxDosePerKgPerDay: 10.0,
          ),
          formulation: DrugFormulation.oralLiquid,
          liquidConcentrations: [
            OralLiquidConcentration(
              label: '20 mg/mL Caffeine Citrate (= 10 mg/mL Caffeine Base)',
              amountMg: 20.0,
              perVolumeMl: 1.0,
              isDefault: true,
            ),
          ],
        ),
      ],
    ),

    // 6. Phenobarbital (NICU & Pediatric Seizure Core Candidate)
    Drug(
      id: 'phenobarbital',
      genericName: 'Phenobarbital',
      brandNames: ['Luminal'],
      nameTh: 'ฟีโนบาร์บิทัล',
      category: DrugCategory.neurological,
      availableStrengths: [30.0, 60.0, 200.0],
      requiresRenalAdjustment: false,
      isHighAlert: false,
      requiresTDM: true,
      sourceCitation:
          'NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook',
      sideEffects: [
        'Sedation, drowsiness, lethargy',
      ],
      sideEffectsTh: [
        'ง่วงซึม เซื่องซึม',
      ],
      seriousSideEffects: [
        'Respiratory depression and hypotension (especially with rapid IV administration)',
        'Stevens-Johnson Syndrome / DRESS syndrome',
      ],
      seriousSideEffectsTh: [
        'กดการหายใจและความดันโลหิตตก (โดยเฉพาะเมื่อฉีดเข้าหลอดเลือดเร็วเกินไป)',
        'ผื่นแพ้ยารุนแรง SJS / DRESS',
      ],
      lastReviewedDate: '2026-11-20',
      provenance: Provenance(
        source: 'NeoFax / Lexicomp Pediatric & Neonatal Dosage Handbook',
        reviewedBy:
            'รอการลงนามรับรองโดยเภสัชกรคลินิก (Pending Pharmacist Review — V1.1)',
        reviewedAt: '2026-11-20',
        sourceDetail:
            'Neonatal & Pediatric Seizure Loading (15–20 mg/kg) & Maintenance (3–5 mg/kg/day)',
      ),
      regimens: [
        DosingRegimen(
          id: 'phenobarbital_iv_loading_seizure',
          route: DoseRoute.ivInfusion,
          indication:
              'Neonatal & Pediatric Seizures — Loading Dose (20 mg/kg IV once)',
          dosingType: DosingType.weightBased,
          dosePerKg: 20.0,
          minDosePerKg: 15.0,
          maxDosePerKg: 20.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.once,
          limits: DoseLimit(
            maxSingleDose: 1000.0,
            maxDosePerKgPerDay: 20.0,
          ),
          maxInfusionRateMgPerMin: 30.0,
          formulation: DrugFormulation.ivInfusion,
        ),
        DosingRegimen(
          id: 'phenobarbital_maintenance_seizure',
          route: DoseRoute.po,
          indication:
              'Neonatal & Pediatric Seizures — Maintenance (3–5 mg/kg/day q24h)',
          dosingType: DosingType.weightBased,
          dosePerKg: 4.0,
          minDosePerKg: 3.0,
          maxDosePerKg: 5.0,
          doseUnit: DoseUnit.mg,
          frequency: Frequency.q24h,
          limits: DoseLimit(
            maxSingleDose: 200.0,
            maxDailyDose: 300.0,
            maxDosePerKgPerDay: 6.0,
          ),
          formulation: DrugFormulation.oralLiquid,
        ),
      ],
    ),
  ];

  /// Looks up a pre-staged V1.1 candidate drug by [drugId] (case-insensitive).
  static Drug? findById(String drugId) {
    final key = drugId.trim().toLowerCase();
    for (final drug in candidates) {
      if (drug.id == key) return drug;
    }
    return null;
  }
}
