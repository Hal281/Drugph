import 'dart:convert';

import 'package:drug_dosage_calculator/core/audit/pdf_report_generator.dart';
import 'package:drug_dosage_calculator/core/core.dart';
import 'package:drug_dosage_calculator/data/drug_database.dart';
import 'package:drug_dosage_calculator/data/history_service.dart';
import 'package:drug_dosage_calculator/data/hospital_profile_loader.dart';
import 'package:drug_dosage_calculator/data/patient_session.dart';
import 'package:drug_dosage_calculator/ui/calculator/calculator_screen.dart';
import 'package:drug_dosage_calculator/ui/calculator/controllers/calculator_controller.dart';
import 'package:drug_dosage_calculator/ui/calculator/widgets/regimen_selector_section.dart';
import 'package:drug_dosage_calculator/ui/history_screen.dart';
import 'package:drug_dosage_calculator/ui/widgets/patient_edit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DrugDatabase.warmUp);

  setUp(() {
    HospitalProfileService.resetToDefault();
    PatientSession.instance.clearPatient();
  });

  tearDown(() {
    HospitalProfileService.resetToDefault();
    PatientSession.instance.clearPatient();
  });

  group('WP-15 Step 1: Default Hospital Profile Asset Loader & Baseline Behavior', () {
    test(
      'default_hospital_profile.json loads via rootBundle and preserves baseline ISMP 2024 HAD and Amoxicillin 250 mg/5 mL default',
      () async {
        final rawJson = await rootBundle.loadString(
          HospitalProfileLoader.assetPath,
        );
        final parsed = HospitalProfile.parseJsonString(rawJson);
        expect(parsed.hospitalId, equals('default_standard_thai_hospital'));
        expect(parsed.hasHighAlertOverrides, isFalse);

        await HospitalProfileLoader.ensureLoaded(forceReload: true);
        expect(
          HospitalProfileService.activeProfile.hospitalId,
          equals('default_standard_thai_hospital'),
        );
        expect(
          HospitalProfileService.isHighAlert('insulin_regular', route: DoseRoute.iv),
          isTrue,
        );
        expect(
          HospitalProfileService.isHighAlert('ceftriaxone', route: DoseRoute.ivInfusion),
          isFalse,
        );

        final amox = DrugDatabase.findById('amoxicillin')!;
        final pedPo = amox.regimens.firstWhere(
          (r) =>
              r.effectiveAudience == RegimenAudience.pediatric &&
              r.indication == 'Standard Infection (Pediatric)',
        );
        final defaultConc = HospitalProfileService.defaultLiquidConcentrationFor(
          amox,
          pedPo,
        );
        expect(defaultConc, isNotNull);
        expect(defaultConc!.amountMg, equals(250.0));
      },
    );
  });

  group('WP-15 Step 2: Hospital High-Alert Drug (HAD) Overrides', () {
    test(
      'HospitalProfile HAD override adds Ceftriaxone IV, removes Insulin Regular IV, and updates PharmacistCalculator & Catalog',
      () {
        const customProfileJson = '''
{
  "schema_version": "1.0.0",
  "hospital_id": "hosp_had_override_test",
  "hospital_name_en": "Hospital A",
  "hospital_name_th": "โรงพยาบาล ก",
  "high_alert_overrides": {
    "added_drug_ids": ["ceftriaxone"],
    "removed_drug_ids": ["insulin_regular"],
    "route_overrides": {
      "ceftriaxone": ["iv", "ivInfusion", "ivPush"]
    }
  }
}
''';
        HospitalProfileService.loadFromJsonString(customProfileJson);

        final ceftriaxone = DrugDatabase.findById('ceftriaxone')!;
        final ceftriaxoneIv = ceftriaxone.regimens.firstWhere(
          (r) => r.route == DoseRoute.ivInfusion,
        );
        final insulin = DrugDatabase.findById('insulin_regular')!;
        final insulinIv = insulin.regimens.firstWhere(
          (r) => r.route == DoseRoute.iv,
        );

        expect(
          HospitalProfileService.isHighAlert('ceftriaxone', route: DoseRoute.iv),
          isTrue,
        );
        expect(
          HospitalProfileService.isHighAlert('insulin_regular', route: DoseRoute.iv),
          isFalse,
        );
        expect(
          HospitalProfileService.isDrugHighAlertInCatalog(ceftriaxone),
          isTrue,
        );
        expect(
          HospitalProfileService.isDrugHighAlertInCatalog(insulin),
          isFalse,
        );

        const adultPatient = Patient(
          id: 'p-had-1',
          weightKg: 60.0,
          heightCm: 168.0,
          ageYears: 40,
          sex: Sex.male,
          serumCreatinineMgDl: 0.9,
          creatinineClearanceMlMin: 95.0,
          isScrStable: true,
        );

        final cefRes = PharmacistCalculator.calculateDose(
          patient: adultPatient,
          drug: ceftriaxone,
          regimen: ceftriaxoneIv,
        );
        expect(cefRes.success, isTrue);
        expect(
          cefRes.warnings.any((w) => w.code == DoseWarningCode.highAlertMedication),
          isTrue,
        );

        final insRes = PharmacistCalculator.calculateDose(
          patient: adultPatient,
          drug: insulin,
          regimen: insulinIv,
        );
        expect(insRes.success, isTrue);
        expect(
          insRes.warnings.any((w) => w.code == DoseWarningCode.highAlertMedication),
          isFalse,
        );
      },
    );
  });

  group('WP-15 Step 3: Custom Stocked Concentrations (Oral Liquid & IV Vial)', () {
    test(
      'Switching hospital profile to 125 mg/5 mL Amoxicillin & 25 mg/mL Vancomycin recalculates mL and exposes only stocked options in UI',
      () {
        final amox = DrugDatabase.findById('amoxicillin')!;
        final pedPo = amox.regimens.firstWhere(
          (r) =>
              r.effectiveAudience == RegimenAudience.pediatric &&
              r.indication == 'Standard Infection (Pediatric)',
        );
        final vanc = DrugDatabase.findById('vancomycin')!;
        final vancAdultIv = vanc.regimens.firstWhere(
          (r) => r.effectiveAudience == RegimenAudience.adult && r.route == DoseRoute.ivInfusion,
        );

        const childPatient = Patient(
          id: 'p-child-stock',
          weightKg: 20.0,
          heightCm: 110.0,
          ageYears: 5,
          sex: Sex.female,
          serumCreatinineMgDl: 0.5,
          eGfrMlMinPer173m2: 90.0,
          isScrStable: true,
        );
        const adultPatient = Patient(
          id: 'p-adult-stock',
          weightKg: 60.0,
          heightCm: 170.0,
          ageYears: 45,
          sex: Sex.male,
          serumCreatinineMgDl: 1.0,
          creatinineClearanceMlMin: 85.0,
          isScrStable: true,
        );

        // Baseline: Amoxicillin default is 250 mg / 5 mL (50 mg/mL); 300 mg dose -> 6.0 mL
        final baseAmoxRes = PharmacistCalculator.calculateDose(
          patient: childPatient,
          drug: amox,
          regimen: pedPo,
        );
        expect(baseAmoxRes.roundedDose ?? baseAmoxRes.calculatedDose, closeTo(300.0, 0.01));
        expect(baseAmoxRes.volumeMl, closeTo(6.0, 0.01));

        // Baseline Vancomycin reconstitution is 50 mg/mL
        final baseVancRes = PharmacistCalculator.calculateDose(
          patient: adultPatient,
          drug: vanc,
          regimen: vancAdultIv,
        );
        expect(baseVancRes.reconstitutionConcentrationMgPerMl, equals(50.0));
        final baseVialDraw = baseVancRes.vialDrawVolumeMl!;

        // Switch active hospital profile: stocks ONLY Amoxicillin 125 mg/5 mL (25 mg/mL)
        // and reconstitutes Vancomycin to 25 mg/mL.
        const customStockJson = '''
{
  "schema_version": "1.0.0",
  "hospital_id": "hosp_stock_b",
  "hospital_name_en": "Hospital B",
  "hospital_name_th": "โรงพยาบาล ข",
  "stocked_concentrations": {
    "oral_liquids": {
      "amoxicillin": [
        {
          "label": "125 mg / 5 mL (25 mg/mL)",
          "amount_mg": 125.0,
          "per_volume_ml": 5.0,
          "brand_or_form": "Hospital Suspension Stock",
          "citation": "Hospital B Pharmacy Stock List",
          "is_default": true
        }
      ]
    },
    "iv_vial_concentrations_mg_per_ml": {
      "vancomycin": 25.0
    }
  }
}
''';
        HospitalProfileService.loadFromJsonString(customStockJson);

        final hospAmoxRes = PharmacistCalculator.calculateDose(
          patient: childPatient,
          drug: amox,
          regimen: pedPo,
        );
        expect(hospAmoxRes.roundedDose ?? hospAmoxRes.calculatedDose, closeTo(300.0, 0.01));
        expect(hospAmoxRes.volumeMl, closeTo(12.0, 0.01));
        expect(hospAmoxRes.liquidConcentrationLabel, equals('125 mg / 5 mL (25 mg/mL)'));

        final hospVancRes = PharmacistCalculator.calculateDose(
          patient: adultPatient,
          drug: vanc,
          regimen: vancAdultIv,
        );
        expect(hospVancRes.reconstitutionConcentrationMgPerMl, equals(25.0));
        expect(hospVancRes.vialDrawVolumeMl, closeTo(baseVialDraw * 2.0, 0.01));

        // Controller resolves only the hospital-stocked concentration
        final controller = CalculatorController(drug: amox);
        addTearDown(controller.dispose);
        controller.selectRegimen(pedPo);
        expect(controller.state.selectedLiquidConcentration?.amountMg, equals(125.0));
      },
    );

    testWidgets(
      'RegimenSelectorSection displays only hospital stocked concentration without Dropdown mismatch error',
      (tester) async {
        const customStockJson = '''
{
  "schema_version": "1.0.0",
  "hospital_id": "hosp_stock_ui",
  "hospital_name_en": "Hospital UI",
  "hospital_name_th": "รพ. UI",
  "stocked_concentrations": {
    "oral_liquids": {
      "amoxicillin": [
        {
          "label": "125 mg / 5 mL (25 mg/mL)",
          "amount_mg": 125.0,
          "per_volume_ml": 5.0,
          "brand_or_form": "Hospital Only",
          "citation": "Hospital Formulary",
          "is_default": true
        }
      ]
    }
  }
}
''';
        HospitalProfileService.loadFromJsonString(customStockJson);
        final amox = DrugDatabase.findById('amoxicillin')!;
        final pedPo = amox.regimens.firstWhere(
          (r) =>
              r.effectiveAudience == RegimenAudience.pediatric &&
              r.indication == 'Standard Infection (Pediatric)',
        );
        final resolved = HospitalProfileService.resolveLiquidConcentrations(amox, pedPo)!;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RegimenSelectorSection(
                  drug: amox,
                  selectedRegimen: pedPo,
                  selectedLiquidConcentration: resolved.first,
                  onRegimenChanged: (_) {},
                  onLiquidConcentrationChanged: (_) {},
                  isThai: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('125 mg / 5 mL (25 mg/mL)'), findsOneWidget);
        expect(find.textContaining('250 mg / 5 mL (50 mg/mL)'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('WP-15 Step 4: Anonymized Audit Export, Incident Review & AI Prompt Sanitizer', () {
    test(
      'PiiSanitizer strips Thai/English names, HN, CID, phone and preserves clinical facts',
      () {
        const promptWithPii =
            'ผู้ป่วย นายสมชาย ใจดี HN: 67012345 CID 1-1007-01234-56-7 โทร 081-234-5678 '
            'weight 15 kg CrCl 45 mL/min — Amoxicillin 500 mg';
        final res = PiiSanitizer.sanitizePromptText(
          promptWithPii,
          activePatientName: 'สมชาย ใจดี',
          activeHospitalNumber: '67012345',
        );

        expect(res.hadPiiRedacted, isTrue);
        expect(res.sanitizedText, isNot(contains('สมชาย')));
        expect(res.sanitizedText, isNot(contains('67012345')));
        expect(res.sanitizedText, isNot(contains('1-1007-01234-56-7')));
        expect(res.sanitizedText, isNot(contains('081-234-5678')));
        expect(res.sanitizedText, contains('[REDACTED_PII]'));
        // Clinical facts must stay intact
        expect(res.sanitizedText, contains('weight 15 kg'));
        expect(res.sanitizedText, contains('CrCl 45 mL/min'));
        expect(res.sanitizedText, contains('Amoxicillin 500 mg'));

        const cleanClinical = 'Amoxicillin 500 mg PO q8h for 15 kg child with CrCl 45 mL/min';
        final cleanRes = PiiSanitizer.sanitizePromptText(cleanClinical);
        expect(cleanRes.hadPiiRedacted, isFalse);
        expect(cleanRes.sanitizedText, equals(cleanClinical));
      },
    );

    test(
      'CalculationLog anonymized JSON/CSV & PdfReportGenerator.buildIncidentReviewModel scrub all PII and filter incidents',
      () {
        final normalLog = CalculationLog(
          logId: 'log-normal-1',
          timestamp: DateTime.utc(2026, 11, 19, 10, 0),
          userId: 'RPH-042',
          patientId: 'HN-67012345',
          drugName: 'Amoxicillin',
          drugId: 'amoxicillin',
          route: 'PO',
          indication: 'Standard',
          inputs: const {
            'weightKg': 20.0,
            'patientName': 'สมชาย ใจดี',
            'hn': '67012345',
          },
          result: const DosageResult(
            success: true,
            calculatedDose: 300.0,
            roundedDose: 300.0,
            doseUnit: DoseUnit.mg,
            frequency: 'q8h',
            formulaUsed: 'Weight-based',
          ),
          formulaUsed: 'Weight-based',
          softwareVersion: '1.0.0',
        );

        final incidentLog = CalculationLog(
          logId: 'log-incident-2',
          timestamp: DateTime.utc(2026, 11, 19, 10, 15),
          userId: 'RPH-042',
          patientId: 'HN-67012345',
          drugName: 'Paracetamol',
          drugId: 'paracetamol',
          route: 'PO',
          indication: 'Fever',
          inputs: const {
            'weightKg': 80.0,
            'serumCreatinineMgDl': 1.1,
            'patientName': 'นายสมชาย ใจดี',
            'phone': '081-234-5678',
          },
          result: const DosageResult(
            success: true,
            calculatedDose: 1200.0,
            roundedDose: 1200.0,
            doseUnit: DoseUnit.mg,
            frequency: 'q6h',
            formulaUsed: 'Weight-based',
            warnings: [
              DoseWarning(
                severity: LimitSeverity.hard,
                code: DoseWarningCode.maxSingleDoseExceeded,
                messageEn: 'Exceeds max single dose',
                messageTh: 'เกินขนาดยาสูงสุดต่อครั้ง',
              ),
            ],
          ),
          formulaUsed: 'Weight-based',
          softwareVersion: '1.0.0',
          warningOverridden: true,
          overrideJustification:
              'Emergency confirmed for นายสมชาย ใจดี HN: 67012345 โทร 081-234-5678 (CID 1-1007-01234-56-7)',
        );

        expect(normalLog.isIncidentCandidate, isFalse);
        expect(incidentLog.isIncidentCandidate, isTrue);

        final jsonExport = CalculationLog.exportAnonymizedJsonList(
          [normalLog, incidentLog],
          exportedAt: DateTime.utc(2026, 11, 19, 12, 0),
          hospitalId: 'hosp_a',
        );
        expect(jsonExport, isNot(contains('สมชาย')));
        expect(jsonExport, isNot(contains('67012345')));
        expect(jsonExport, isNot(contains('081-234-5678')));
        expect(jsonExport, isNot(contains('1-1007-01234-56-7')));
        final decoded = jsonDecode(jsonExport) as Map<String, dynamic>;
        expect(decoded['anonymized'], isTrue);
        expect(decoded['total_records'], equals(2));
        expect(decoded['incident_count'], equals(1));
        final rec0 = (decoded['records'] as List).first as Map<String, dynamic>;
        expect(rec0['patientId'], startsWith('ANON-'));
        expect((rec0['inputs'] as Map)['weightKg'], equals(20.0));
        expect((rec0['inputs'] as Map).containsKey('patientName'), isFalse);

        final csv = CalculationLog.exportAnonymizedCsv([normalLog, incidentLog]);
        expect(csv, isNot(contains('สมชาย')));
        expect(csv, isNot(contains('67012345')));
        expect(csv, contains('ANON-'));
        expect(csv.split('\n').length, equals(3));

        final pdfModel = PdfReportGenerator.buildIncidentReviewModel(
          [normalLog, incidentLog],
          now: DateTime.utc(2026, 11, 19, 12, 0),
        );
        expect(pdfModel.title, contains('Incident Review'));
        expect(pdfModel.items.length, equals(1));
        final item = pdfModel.items.single;
        expect(item.logId, equals('log-incident-2'));
        expect(item.patientId, startsWith('ANON-'));
        expect(item.patientId, isNot(contains('67012345')));
        expect(item.patientInputs.weightKg, equals(80.0));
        expect(item.patientInputs.serumCreatinineMgDl, equals(1.1));
        expect(item.patientInputs.rawInputs.containsKey('patientName'), isFalse);
        expect(item.overrideJustification, isNot(contains('สมชาย')));
        expect(item.overrideJustification, isNot(contains('67012345')));
      },
    );
  });

  group('WP-15 Step 5: Zero-PII-by-Default in PatientEditDialog', () {
    testWidgets(
      'Name and HN are hidden by default, omitted when toggle is off, and Clear Patient Session clears state',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: PatientEditDialog(isThai: false),
            ),
          ),
        );

        expect(find.byKey(const Key('patient_dialog_zero_pii_notice')), findsOneWidget);
        expect(find.byKey(const Key('patient_dialog_name_field')), findsNothing);
        expect(find.byKey(const Key('patient_dialog_hn_field')), findsNothing);

        // Toggle identifiers ON, type name & HN, then toggle OFF -> must save null PII
        await tester.tap(find.byKey(const Key('patient_dialog_toggle_identifiers')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('patient_dialog_name_field')), findsOneWidget);
        expect(find.byKey(const Key('patient_dialog_hn_field')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('patient_dialog_name_field')),
          'นายทดสอบ ปลอม',
        );
        await tester.enterText(
          find.byKey(const Key('patient_dialog_hn_field')),
          'HN-999999',
        );
        await tester.tap(find.byKey(const Key('patient_dialog_toggle_identifiers')));
        await tester.pumpAndSettle();

        await tester.enterText(find.widgetWithText(TextField, 'Weight (kg) *'), '65');
        await tester.enterText(find.widgetWithText(TextField, 'Height (cm) *'), '170');
        await tester.enterText(find.widgetWithText(TextField, 'Age (years) *'), '35');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final saved = PatientSession.instance.currentPatient.value;
        expect(saved, isNotNull);
        expect(saved!.patientName, isNull);
        expect(saved.hospitalNumber, isNull);

        // Re-open with saved patient in a fresh Navigator and verify Clear Patient Session clears session
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Scaffold(
              body: PatientEditDialog(initialPatient: saved, isThai: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('patient_dialog_clear_session_button')));
        await tester.pumpAndSettle();

        expect(PatientSession.instance.currentPatient.value, isNull);
      },
    );

    test(
      'Tamper-evident VerificationLedgerService.computeRegimenFingerprint invalidates stale sign-off when regimenHash mismatches',
      () {
        final drug = DrugDatabase.findById('amoxicillin')!;
        final reg0 = drug.regimens.first;
        final reg0Id = drug.regimenIdAt(0);
        final validHash = VerificationLedgerService.computeRegimenFingerprint(
          drug.id,
          reg0Id,
          reg0,
        );
        expect(validHash, startsWith('REG-'));
        expect(validHash.length, equals(12));

        // Matching hash -> regimen is verified
        final matchingLedger = VerificationLedger(
          schemaVersion: '1.0.0',
          entries: [
            VerificationLedgerEntry(
              drugId: drug.id,
              regimenId: reg0Id,
              verified: true,
              verifiedBy: 'ภก.ทดสอบ ระบบ',
              licenseNo: 'ภก.12345',
              verifiedDate: '2026-11-20',
              sourceChecked: 'Lexicomp 2024',
              regimenHash: validHash,
            ),
          ],
        );
        expect(
          VerificationLedgerService.isRegimenVerified(
            drug,
            reg0,
            ledger: matchingLedger,
          ),
          isTrue,
        );

        // Tampered / stale hash -> regimen sign-off is automatically invalidated
        final staleLedger = VerificationLedger(
          schemaVersion: '1.0.0',
          entries: [
            VerificationLedgerEntry(
              drugId: drug.id,
              regimenId: reg0Id,
              verified: true,
              verifiedBy: 'ภก.ทดสอบ ระบบ',
              licenseNo: 'ภก.12345',
              verifiedDate: '2026-11-20',
              sourceChecked: 'Lexicomp 2024',
              regimenHash: 'REG-DEADBEEF',
            ),
          ],
        );
        expect(
          VerificationLedgerService.isRegimenVerified(
            drug,
            reg0,
            ledger: staleLedger,
          ),
          isFalse,
        );
      },
    );

    testWidgets(
      'HistoryScreen displays Hospital Governance card, filters incident candidates, and previews PDPA anonymized CSV',
      (tester) async {
        HistoryService().clearLogs();
        addTearDown(HistoryService().clearLogs);

        HistoryService().addLog(
          CalculationLog(
            logId: 'HIST-SAFE-1',
            timestamp: DateTime.utc(2026, 11, 20, 9, 0),
            userId: 'clinician',
            patientId: 'HN-777888',
            drugName: 'Amoxicillin',
            drugId: 'amoxicillin',
            route: 'PO',
            formulaUsed: 'Weight-based',
            softwareVersion: '1.0.0',
            inputs: const {
              'patientName': 'นายสมชาย ทดสอบ',
              'hn': 'HN-777888',
              'weightKg': 20.0,
              'ageYears': 6.0,
            },
            result: const DosageResult(
              success: true,
              calculatedDose: 500.0,
              roundedDose: 500.0,
              doseUnit: DoseUnit.mg,
              frequency: 'q12h',
              formulaUsed: 'Weight-based',
            ),
          ),
        );
        HistoryService().addLog(
          CalculationLog(
            logId: 'HIST-INCIDENT-2',
            timestamp: DateTime.utc(2026, 11, 20, 9, 5),
            userId: 'clinician',
            patientId: 'HN-777888',
            drugName: 'Gentamicin',
            drugId: 'gentamicin',
            route: 'IV',
            formulaUsed: 'Weight-based',
            softwareVersion: '1.0.0',
            inputs: const {
              'patientName': 'นายสมชาย ทดสอบ',
              'hn': 'HN-777888',
              'weightKg': 20.0,
              'ageYears': 6.0,
            },
            result: const DosageResult(
              success: true,
              calculatedDose: 400.0,
              roundedDose: 400.0,
              doseUnit: DoseUnit.mg,
              frequency: 'q24h',
              formulaUsed: 'Weight-based',
              warnings: [
                DoseWarning(
                  severity: LimitSeverity.hard,
                  code: DoseWarningCode.maxSingleDoseExceeded,
                  messageEn: 'Overdose Warning',
                  messageTh: 'คำเตือนขนาดยาเกินเกณฑ์สูงสุด',
                ),
              ],
            ),
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HistoryScreen(isThai: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('history_hospital_governance_card')),
          findsOneWidget,
        );
        expect(find.text('2 records'), findsOneWidget);

        // Toggle Incidents Only -> shows only 1 record (Gentamicin)
        await tester.tap(find.byKey(const Key('history_filter_incidents_chip')));
        await tester.pumpAndSettle();
        expect(find.text('1 records'), findsOneWidget);
        expect(find.text('Gentamicin'), findsOneWidget);
        expect(find.text('Amoxicillin'), findsNothing);

        // Open Anonymized CSV export dialog -> verifies pseudonymized ANON- ID & zero PII
        await tester.tap(find.byKey(const Key('history_export_csv_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('history_csv_preview_dialog')), findsOneWidget);
        final csvWidget = tester.widget<SelectableText>(
          find.byKey(const Key('history_csv_preview_text')),
        );
        final csvText = csvWidget.data ?? '';
        expect(csvText, contains('ANON-'));
        expect(csvText, isNot(contains('HN-777888')));
        expect(csvText, isNot(contains('สมชาย')));

        await tester.tap(find.byKey(const Key('history_csv_dialog_close_button')));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'NeonatalDosingCard 7-drug NICU Starter Formulary switcher lets clinicians switch to Ampicillin and Caffeine citrate in-place',
      (tester) async {
        final gentamicin = DrugDatabase.findById('gentamicin')!;
        PatientSession.instance.setPatient(
          const Patient(
            id: 'neo-switch-1',
            weightKg: 2.0,
            heightCm: 44,
            ageYears: 0,
            ageMonths: 0,
            postnatalAgeDays: 3,
            gestationalAgeWeeks: 32,
            birthWeightKg: 1.95,
            sex: Sex.female,
            isScrStable: true,
          ),
        );

        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: CalculatorScreen(drug: gentamicin, isThai: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('neonatal_formulary_drug_selector')),
          findsOneWidget,
        );

        // Tap Caffeine citrate chip inside NeonatalDosingCard
        final caffChip = find.byKey(
          const Key('neonatal_drug_chip_caffeine_citrate'),
        );
        await tester.ensureVisible(caffChip);
        await tester.tap(caffChip);
        await tester.pumpAndSettle();

        final doseText = tester
                .widget<Text>(
                  find.byKey(const Key('neonatal_calculated_dose_text')),
                )
                .data ??
            '';
        // Caffeine citrate loading dose: 20 mg/kg * 2.0 kg = 40 mg Once
        expect(doseText, contains('40 mg'));
      },
    );

    testWidgets(
      'HospitalProfileConfigDialog opens from HistoryScreen, validates JSON, and applies Regional Pilot Hospital preset',
      (tester) async {
        HistoryService().clearLogs();
        addTearDown(HistoryService().clearLogs);

        HistoryService().addLog(
          CalculationLog(
            logId: 'HIST-HOSP-1',
            timestamp: DateTime.utc(2026, 11, 20, 10, 0),
            userId: 'clinician',
            patientId: 'HN-111222',
            drugName: 'Amoxicillin',
            drugId: 'amoxicillin',
            route: 'PO',
            formulaUsed: 'Weight-based',
            softwareVersion: '1.0.0',
            inputs: const {'weightKg': 20.0},
            result: const DosageResult(
              success: true,
              calculatedDose: 500.0,
              roundedDose: 500.0,
              doseUnit: DoseUnit.mg,
              frequency: 'q12h',
              formulaUsed: 'Weight-based',
            ),
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HistoryScreen(isThai: false),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('history_configure_hospital_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hospital_profile_config_dialog')),
          findsOneWidget,
        );

        // Enter invalid JSON -> shows validation error banner
        await tester.enterText(
          find.byKey(const Key('hospital_profile_json_input')),
          '{invalid json',
        );
        await tester.tap(find.byKey(const Key('hospital_profile_apply_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hospital_profile_validation_error')),
          findsOneWidget,
        );

        // Select Regional Pilot Hospital preset and apply
        await tester.tap(
          find.byKey(const Key('hospital_preset_regional_pilot')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('hospital_profile_apply_button')));
        await tester.pumpAndSettle();

        expect(
          HospitalProfileService.activeProfile.hospitalId,
          equals('thai_regional_pilot_hosp'),
        );
        expect(
          find.textContaining('thai_regional_pilot_hosp'),
          findsOneWidget,
        );
      },
    );

    test(
      'CoreFormularyV11Candidates (Cloxacillin, Oseltamivir, Ampicillin, Cefotaxime, Caffeine citrate, Phenobarbital) pass schema validation and deterministic calculation',
      () {
        expect(CoreFormularyV11Candidates.candidates.length, equals(6));
        for (final candidate in CoreFormularyV11Candidates.candidates) {
          expect(candidate.regimens.length, greaterThanOrEqualTo(2));
          expect(candidate.provenance, isNotNull);
          expect(candidate.provenance!.source, isNotEmpty);
        }

        const child20kg = Patient(
          id: 'v11-child',
          weightKg: 20.0,
          heightCm: 115.0,
          ageYears: 6,
          sex: Sex.male,
          isScrStable: true,
        );

        // Cloxacillin pediatric PO: 12.5 mg/kg * 20 kg = 250 mg q6h (125 mg/5 mL = 25 mg/mL -> 10 mL)
        final cloxa = CoreFormularyV11Candidates.findById('cloxacillin')!;
        final cloxaPedPo = cloxa.regimens[1];
        final cloxaRes = PharmacistCalculator.calculateDose(
          patient: child20kg,
          drug: cloxa,
          regimen: cloxaPedPo,
        );
        expect(cloxaRes.success, isTrue);
        expect(cloxaRes.calculatedDose, equals(250.0));
        expect(cloxaRes.volumeMl, isNotNull);
        expect(cloxaRes.volumeMl!, closeTo(10.0, 1e-6));

        // Oseltamivir pediatric PO: 2.5 mg/kg * 20 kg = 50 mg q12h (capped at 75 mg)
        final oselta = CoreFormularyV11Candidates.findById('oseltamivir')!;
        final oseltaPedPo = oselta.regimens[1];
        final oseltaPedRes = PharmacistCalculator.calculateDose(
          patient: child20kg,
          drug: oselta,
          regimen: oseltaPedPo,
        );
        expect(oseltaPedRes.success, isTrue);
        expect(oseltaPedRes.calculatedDose, equals(50.0));

        // Oseltamivir adult PO with moderate renal impairment (CrCl 45 mL/min -> 30 mg q12h)
        const adultRenal = Patient(
          id: 'v11-adult-renal',
          weightKg: 65.0,
          heightCm: 168.0,
          ageYears: 68,
          sex: Sex.female,
          creatinineClearanceMlMin: 45.0,
          isScrStable: true,
        );
        final oseltaAdultRes = PharmacistCalculator.calculateDose(
          patient: adultRenal,
          drug: oselta,
          regimen: oselta.regimens.first,
        );
        expect(oseltaAdultRes.success, isTrue);
        expect(oseltaAdultRes.calculatedDose, equals(30.0));
      },
    );
  });
}
