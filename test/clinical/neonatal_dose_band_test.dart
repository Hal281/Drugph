import 'package:drug_dosage_calculator/core/core.dart';
import 'package:drug_dosage_calculator/data/drug_database.dart';
import 'package:drug_dosage_calculator/data/patient_session.dart';
import 'package:drug_dosage_calculator/data/verification_ledger_loader.dart';
import 'package:drug_dosage_calculator/ui/calculator/calculator_screen.dart';
import 'package:drug_dosage_calculator/ui/widgets/patient_edit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DrugDatabase.warmUp);

  setUp(() {
    NeonatalFormulary.resetLedger();
    VerificationLedgerService.resetLedger();
    PatientSession.instance.clearPatient();
  });

  tearDown(() {
    NeonatalFormulary.resetLedger();
    VerificationLedgerService.resetLedger();
    PatientSession.instance.clearPatient();
  });

  group('WP-14 Step 1–2: Exhaustive Zero-Gap & Zero-Overlap Sweeps', () {
    test('All 9 regimens across 7 NICU drugs pass NeonatalBandValidator with zero gaps or overlaps', () {
      expect(NeonatalFormulary.regimens.length, equals(9));
      expect(NeonatalFormulary.drugIds.length, equals(7));

      for (final regimen in NeonatalFormulary.regimens) {
        final errors = NeonatalBandValidator.validateRegimen(regimen);
        expect(
          errors,
          isEmpty,
          reason: 'Regimen ${regimen.regimenId} failed validation:\n${errors.join('\n')}',
        );
      }
    });

    test('Ceftazidime weight+PNA boundaries have zero gaps/overlaps at 1.19, 1.20, 1.99, 2.00, 2.01 kg x PNA 6, 7, 8, 27, 28', () {
      final ceftazidime = NeonatalFormulary.regimensForDrug('ceftazidime').single;
      final testWeights = [1.19, 1.20, 1.99, 2.00, 2.01];
      final testDays = [0, 6, 7, 8, 27, 28];

      final expectedIntervals = <double, Map<int, int>>{
        1.19: {0: 12, 6: 12, 7: 12, 8: 12, 27: 12, 28: 12},
        1.20: {0: 12, 6: 12, 7: 12, 8: 8, 27: 8, 28: 8},
        1.99: {0: 12, 6: 12, 7: 12, 8: 8, 27: 8, 28: 8},
        2.00: {0: 12, 6: 12, 7: 12, 8: 8, 27: 8, 28: 8},
        2.01: {0: 12, 6: 12, 7: 12, 8: 8, 27: 8, 28: 8},
      };

      for (final w in testWeights) {
        for (final d in testDays) {
          final outcome = NeonatalCalculator.calculate(
            regimen: ceftazidime,
            input: NeonatalPatientInput(postnatalAgeDays: d, currentWeightKg: w),
          );
          expect(outcome, isA<NeonatalDoseMatched>(), reason: 'w=$w d=$d');
          final matched = outcome as NeonatalDoseMatched;
          expect(matched.band.dosePerKg, equals(50));
          expect(
            matched.band.intervalHours,
            equals(expectedIntervals[w]![d]),
            reason: 'Wrong interval at w=$w, d=$d',
          );
        }
      }
    });

    test('Gentamicin PMA/PNA boundaries match exact Neofax intervals and reject PNA 29 days', () {
      final genta = NeonatalFormulary.regimensForDrug('gentamicin').single;

      // PMA 29 wk, PNA 7d -> GA 28 wk (28 + 7~/7 = 29 wk) -> 5 mg/kg q48h
      var out = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 7,
          gestationalAgeWeeks: 28,
          currentWeightKg: 1.1,
        ),
      ) as NeonatalDoseMatched;
      expect(out.band.dosePerKg, equals(5));
      expect(out.band.intervalHours, equals(48));

      // PNA 8d with GA 28 -> PMA 29 wk, PNA 8-28d -> 4 mg/kg q36h
      out = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 8,
          gestationalAgeWeeks: 28,
          currentWeightKg: 1.1,
        ),
      ) as NeonatalDoseMatched;
      expect(out.band.dosePerKg, equals(4));
      expect(out.band.intervalHours, equals(36));

      // PMA 30 wk (GA 30 + PNA 0) -> 4.5 mg/kg q36h
      out = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 0,
          gestationalAgeWeeks: 30,
          currentWeightKg: 1.5,
        ),
      ) as NeonatalDoseMatched;
      expect(out.band.dosePerKg, equals(4.5));
      expect(out.band.intervalHours, equals(36));

      // PMA 34 wk, PNA 8d (GA 33 + 1) -> 4 mg/kg q24h
      out = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 8,
          gestationalAgeWeeks: 33,
          currentWeightKg: 2.0,
        ),
      ) as NeonatalDoseMatched;
      expect(out.band.dosePerKg, equals(4));
      expect(out.band.intervalHours, equals(24));

      // PMA 35 wk, PNA 0d -> 4 mg/kg q24h
      out = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 0,
          gestationalAgeWeeks: 35,
          currentWeightKg: 2.6,
        ),
      ) as NeonatalDoseMatched;
      expect(out.band.dosePerKg, equals(4));
      expect(out.band.intervalHours, equals(24));

      // Missing GA -> refuses to guess
      final missingGa = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 5,
          currentWeightKg: 1.5,
        ),
      );
      expect(
        missingGa,
        isA<NeonatalDoseNotApplicable>().having(
          (r) => r.reason,
          'reason',
          NeonatalNotApplicableReason.missingGestationalAge,
        ),
      );

      // PNA 29 days -> out of neonatal scope
      final day29 = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 29,
          gestationalAgeWeeks: 38,
          currentWeightKg: 3.4,
        ),
      );
      expect(
        day29,
        isA<NeonatalDoseNotApplicable>().having(
          (r) => r.reason,
          'reason',
          NeonatalNotApplicableReason.pnaOutOfNeonatalScope,
        ),
      );
    });

    test('Ampicillin, Vancomycin, Cefotaxime, Caffeine citrate, and Phenobarbital boundary matching is exact', () {
      // Ampicillin GA 34 vs 35, PNA 7 vs 8
      final amp = NeonatalFormulary.regimensForDrug('ampicillin').single;
      expect(
        (NeonatalCalculator.calculate(
          regimen: amp,
          input: const NeonatalPatientInput(
            postnatalAgeDays: 7,
            gestationalAgeWeeks: 34,
            currentWeightKg: 1.8,
          ),
        ) as NeonatalDoseMatched)
            .band
            .dosePerKg,
        equals(50),
      );
      var ampMatch = NeonatalCalculator.calculate(
        regimen: amp,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 8,
          gestationalAgeWeeks: 34,
          currentWeightKg: 1.8,
        ),
      ) as NeonatalDoseMatched;
      expect(ampMatch.band.dosePerKg, equals(75));
      expect(ampMatch.band.intervalHours, equals(12));

      ampMatch = NeonatalCalculator.calculate(
        regimen: amp,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 0,
          gestationalAgeWeeks: 35,
          currentWeightKg: 2.5,
        ),
      ) as NeonatalDoseMatched;
      expect(ampMatch.band.dosePerKg, equals(50));
      expect(ampMatch.band.intervalHours, equals(8));

      // Vancomycin range 10-15 mg/kg
      final vanc = NeonatalFormulary.regimensForDrug('vancomycin').single;
      final vancMatch = NeonatalCalculator.calculate(
        regimen: vanc,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 7,
          gestationalAgeWeeks: 28,
          currentWeightKg: 1.0,
        ),
      ) as NeonatalDoseMatched;
      expect(vancMatch.band.intervalHours, equals(18));
      expect(vancMatch.doseMin, equals(10));
      expect(vancMatch.doseMax, equals(15));

      final vancTermOlder = NeonatalCalculator.calculate(
        regimen: vanc,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 28,
          gestationalAgeWeeks: 41,
          currentWeightKg: 3.5,
        ),
      ) as NeonatalDoseMatched;
      expect(vancTermOlder.band.intervalHours, equals(6));

      // Cefotaxime PMA boundaries (29, 30, 36, 37, 44, 45)
      final cefo = NeonatalFormulary.regimensForDrug('cefotaxime').single;
      expect(
        (NeonatalCalculator.calculate(
          regimen: cefo,
          input: const NeonatalPatientInput(
            postnatalAgeDays: 14,
            gestationalAgeWeeks: 28,
            currentWeightKg: 1.2,
          ),
        ) as NeonatalDoseMatched)
            .band
            .intervalHours,
        equals(12),
      );
      expect(
        (NeonatalCalculator.calculate(
          regimen: cefo,
          input: const NeonatalPatientInput(
            postnatalAgeDays: 15,
            gestationalAgeWeeks: 34,
            currentWeightKg: 2.1,
          ),
        ) as NeonatalDoseMatched)
            .band
            .intervalHours,
        equals(8),
      );
      expect(
        (NeonatalCalculator.calculate(
          regimen: cefo,
          input: const NeonatalPatientInput(
            postnatalAgeDays: 21,
            gestationalAgeWeeks: 42, // PMA 42 + 21~/7 = 45 wk
            currentWeightKg: 3.6,
          ),
        ) as NeonatalDoseMatched)
            .band
            .intervalHours,
        equals(6),
      );
      expect(
        NeonatalCalculator.calculate(
          regimen: cefo,
          input: const NeonatalPatientInput(
            postnatalAgeDays: 0,
            gestationalAgeWeeks: 45,
            currentWeightKg: 3.6,
          ),
        ),
        isA<NeonatalDoseNotApplicable>().having(
          (r) => r.reason,
          'reason',
          NeonatalNotApplicableReason.invalidGestationalAge,
        ),
      );

      // Caffeine citrate loading & maintenance
      final caff = NeonatalFormulary.regimensForDrug('caffeine_citrate');
      expect(caff.length, equals(2));
      final caffLoad = NeonatalCalculator.calculate(
        regimen: caff[0],
        input: const NeonatalPatientInput(postnatalAgeDays: 1, currentWeightKg: 1.25),
      ) as NeonatalDoseMatched;
      expect(caffLoad.doseMin, equals(25.0));
      expect(caffLoad.band.isSingleDose, isTrue);

      final caffMaint = NeonatalCalculator.calculate(
        regimen: caff[1],
        input: const NeonatalPatientInput(postnatalAgeDays: 2, currentWeightKg: 1.25),
      ) as NeonatalDoseMatched;
      expect(caffMaint.doseMin, equals(6.25));
      expect(caffMaint.band.intervalHours, equals(24));

      // Phenobarbital loading & maintenance
      final pheno = NeonatalFormulary.regimensForDrug('phenobarbital');
      expect(pheno.length, equals(2));
      final phenoLoad = NeonatalCalculator.calculate(
        regimen: pheno[0],
        input: const NeonatalPatientInput(postnatalAgeDays: 0, currentWeightKg: 3.0),
      ) as NeonatalDoseMatched;
      expect(phenoLoad.doseMin, equals(60.0));
      expect(phenoLoad.band.isSingleDose, isTrue);

      final phenoMaint = NeonatalCalculator.calculate(
        regimen: pheno[1],
        input: const NeonatalPatientInput(postnatalAgeDays: 3, currentWeightKg: 3.0),
      ) as NeonatalDoseMatched;
      expect(phenoMaint.doseMin, equals(9.0));
      expect(phenoMaint.doseMax, equals(12.0));
      expect(phenoMaint.band.intervalHours, equals(24));
    });

    test('NeonatalBandValidator catches integer PNA gaps, fractional weight gaps, and overlapping bands', () {
      const pnaGapRegimen = NeonatalRegimen(
        drugId: 'test',
        regimenId: 'pna_gap',
        drugNameEn: 'Test',
        drugNameTh: 'ทดสอบ',
        indicationEn: 'Test',
        indicationTh: 'ทดสอบ',
        route: 'IV',
        ageMode: NeonatalAgeMode.pnaOnly,
        primaryCitation: 'Test',
        bands: [
          NeonatalDoseBand(
            id: 'b1',
            pnaDays: NeonatalIntRange(min: 0, max: 6),
            dosePerKg: 10,
            intervalHours: 12,
          ),
          NeonatalDoseBand(
            id: 'b2',
            pnaDays: NeonatalIntRange(min: 8, max: 28),
            dosePerKg: 10,
            intervalHours: 8,
          ),
        ],
      );
      expect(
        NeonatalBandValidator.validateRegimen(pnaGapRegimen),
        contains(contains('GAP at PNA 7 d')),
      );

      const weightGapRegimen = NeonatalRegimen(
        drugId: 'test',
        regimenId: 'weight_gap',
        drugNameEn: 'Test',
        drugNameTh: 'ทดสอบ',
        indicationEn: 'Test',
        indicationTh: 'ทดสอบ',
        route: 'IV',
        ageMode: NeonatalAgeMode.weightAndPna,
        primaryCitation: 'Test',
        bands: [
          NeonatalDoseBand(
            id: 'w1',
            weightKg: NeonatalWeightRange(maxKg: 1.2, maxInclusive: false),
            pnaDays: NeonatalIntRange(min: 0, max: 28),
            dosePerKg: 10,
            intervalHours: 12,
          ),
          NeonatalDoseBand(
            id: 'w2',
            weightKg: NeonatalWeightRange(minKg: 1.2, minInclusive: false),
            pnaDays: NeonatalIntRange(min: 0, max: 28),
            dosePerKg: 10,
            intervalHours: 8,
          ),
        ],
      );
      expect(
        NeonatalBandValidator.validateRegimen(weightGapRegimen),
        contains(contains('weight 1.2 kg')),
      );

      const overlapRegimen = NeonatalRegimen(
        drugId: 'test',
        regimenId: 'overlap',
        drugNameEn: 'Test',
        drugNameTh: 'ทดสอบ',
        indicationEn: 'Test',
        indicationTh: 'ทดสอบ',
        route: 'IV',
        ageMode: NeonatalAgeMode.pnaOnly,
        primaryCitation: 'Test',
        bands: [
          NeonatalDoseBand(
            id: 'o1',
            pnaDays: NeonatalIntRange(min: 0, max: 7),
            dosePerKg: 10,
            intervalHours: 12,
          ),
          NeonatalDoseBand(
            id: 'o2',
            pnaDays: NeonatalIntRange(min: 7, max: 28),
            dosePerKg: 10,
            intervalHours: 8,
          ),
        ],
      );
      expect(
        NeonatalBandValidator.validateRegimen(overlapRegimen),
        contains(contains('OVERLAP (2 bands) at PNA 7 d')),
      );
    });
  });

  group('WP-14 Step 3–4: Syringe Precision, < 0.05 mL Alert & Ledger Sign-Off Gate', () {
    test('0.01 mL round half away from zero and < 0.05 mL dilution alert work accurately', () {
      final genta = NeonatalFormulary.regimensForDrug('gentamicin').single;

      // 0.5 kg * 5 mg/kg = 2.5 mg @ 10 mg/mL = 0.25 mL (safe >= 0.05 mL)
      final normalVol = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 2,
          gestationalAgeWeeks: 24,
          currentWeightKg: 0.5,
        ),
        concentrationMgPerMl: 10.0,
      ) as NeonatalDoseMatched;
      expect(normalVol.doseMin, equals(2.5));
      expect(normalVol.volumeMin!.practicalVolumeMl, equals(0.25));
      expect(normalVol.volumeMin!.dispensingDevice, contains('1 mL'));
      expect(normalVol.requiresDilution, isFalse);

      // 0.5 kg * 5 mg/kg = 2.5 mg @ 80 mg/mL = 0.03125 mL (< 0.05 mL -> requiresDilution!)
      final microVol = NeonatalCalculator.calculate(
        regimen: genta,
        input: const NeonatalPatientInput(
          postnatalAgeDays: 2,
          gestationalAgeWeeks: 24,
          currentWeightKg: 0.5,
        ),
        concentrationMgPerMl: 80.0,
      ) as NeonatalDoseMatched;
      expect(microVol.volumeMin!.exactVolumeMl, closeTo(0.03125, 1e-6));
      expect(microVol.volumeMin!.practicalVolumeMl, equals(0.03));
      expect(microVol.requiresDilution, isTrue);
    });

    test('neonatal_verification_ledger.json loads via VerificationLedgerLoader, covers all 9 regimens, and starts unverified', () async {
      final rawJson = await rootBundle.loadString(
        VerificationLedgerLoader.neonatalAssetPath,
      );
      final parsed = VerificationLedger.parseJsonString(rawJson);

      final report = SchemaValidator.validateVerificationLedger(parsed);
      expect(report.isValid, isTrue, reason: report.errors.join('\n'));
      expect(parsed.entries.length, equals(NeonatalFormulary.regimens.length));

      await VerificationLedgerLoader.ensureLoaded(forceReload: true);

      for (final regimen in NeonatalFormulary.regimens) {
        final entry = parsed.entryFor(regimen.drugId, regimen.regimenId);
        expect(entry, isNotNull, reason: 'Missing ledger entry for ${regimen.regimenId}');
        expect(entry!.verified, isFalse);
        expect(entry.verifiedBy, isNull);
        expect(entry.licenseNo, isNull);
        expect(entry.verifiedDate, isNull);
        expect(
          NeonatalFormulary.verificationStatus(regimen),
          equals(NeonatalVerificationStatus.pendingPharmacistVerification),
        );
      }

      // Bad/placeholder license must stay unverified; valid Thai license unlocks verified.
      final genta = NeonatalFormulary.regimensForDrug('gentamicin').single;
      NeonatalFormulary.loadLedger(
        VerificationLedger(
          schemaVersion: '1.0.0',
          entries: [
            VerificationLedgerEntry(
              drugId: genta.drugId,
              regimenId: genta.regimenId,
              verified: true,
              verifiedBy: 'Pending NICU',
              licenseNo: 'INVALID',
              verifiedDate: '2026-02-30',
              sourceChecked: 'NeoFax (Pending)',
            ),
          ],
        ),
      );
      expect(
        NeonatalFormulary.verificationStatus(genta),
        equals(NeonatalVerificationStatus.pendingPharmacistVerification),
      );

      NeonatalFormulary.loadLedger(
        VerificationLedger(
          schemaVersion: '1.0.0',
          entries: [
            VerificationLedgerEntry(
              drugId: genta.drugId,
              regimenId: genta.regimenId,
              verified: true,
              verifiedBy: 'ภก.ทารก คลินิก',
              licenseNo: 'ภก.54321',
              verifiedDate: '2026-11-20',
              sourceChecked: 'NeoFax 2024 + Siriraj NICU Handbook',
            ),
          ],
        ),
      );
      expect(
        NeonatalFormulary.verificationStatus(genta),
        equals(NeonatalVerificationStatus.verified),
      );
    });
  });

  group('WP-14 Step 5: Neonatal Renal Guard & UI Widget Tests', () {
    testWidgets('PatientEditDialog reveals PNA/GA/BirthWeight for neonate and keeps Bedside Schwartz & CG disabled', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PatientEditDialog(isThai: false),
          ),
        ),
      );

      expect(
        find.byKey(const Key('patient_dialog_neonatal_section')),
        findsNothing,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Weight (kg) *'),
        '1.5',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Height (cm) *'),
        '40',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Age (years) *'),
        '0',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Months (0–11)'),
        '0',
      );
      await tester.pump();

      expect(
        find.byKey(const Key('patient_dialog_neonatal_section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('patient_dialog_neonatal_renal_notice')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('patient_dialog_pna_days_field')),
        '5',
      );
      await tester.enterText(
        find.byKey(const Key('patient_dialog_ga_weeks_field')),
        '28',
      );
      await tester.enterText(
        find.byKey(const Key('patient_dialog_birth_weight_field')),
        '1.4',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Serum Creatinine (mg/dL)'),
        '0.8',
      );

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = PatientSession.instance.currentPatient.value;
      expect(saved, isNotNull);
      expect(saved!.isNeonatal, isTrue);
      expect(saved.postnatalAgeDays, equals(5));
      expect(saved.gestationalAgeWeeks, equals(28));
      expect(saved.birthWeightKg, equals(1.4));
      expect(saved.postmenstrualAgeWeeks, equals(28));
      // Forbidden equations must remain null for neonates (< 28 days)
      expect(saved.creatinineClearanceMlMin, isNull);
      expect(saved.eGfrMlMinPer173m2, isNull);
    });

    testWidgets('CalculatorScreen displays NeonatalDosingCard, persistent NICU warning, renal guard, and micro-volume alert on desktop & mobile', (tester) async {
      final gentamicin = DrugDatabase.findById('gentamicin')!;
      PatientSession.instance.setPatient(
        const Patient(
          id: 'neo-test-1',
          weightKg: 1.5,
          heightCm: 40,
          ageYears: 0,
          ageMonths: 0,
          postnatalAgeDays: 5,
          gestationalAgeWeeks: 28,
          birthWeightKg: 1.45,
          sex: Sex.male,
          isScrStable: true,
        ),
      );

      for (final size in [const Size(1280, 900), const Size(320, 480)]) {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: CalculatorScreen(drug: gentamicin, isThai: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('neonatal_dosing_card')), findsOneWidget);
        expect(
          find.byKey(const Key('neonatal_unverified_warning_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('ยังไม่ผ่านการรับรอง NICU'), findsOneWidget);
        expect(
          find.byKey(const Key('neonatal_renal_guard_notice')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('neonatal_matched_band_summary')),
          findsOneWidget,
        );
        final doseFinder = find.byKey(const Key('neonatal_calculated_dose_text'));
        expect(doseFinder, findsOneWidget);
        final doseText = tester.widget<Text>(doseFinder).data ?? '';
        expect(doseText, contains('7.5 mg'));
        expect(doseText, contains('48 ชั่วโมง'));

        // Enter stock concentration 200 mg/mL -> 7.5 / 200 = 0.0375 mL < 0.05 mL
        final concFinder = find.byKey(const Key('neonatal_concentration_input'));
        await tester.ensureVisible(concFinder);
        await tester.enterText(concFinder, '200');
        await tester.pumpAndSettle();

        final volFinder = find.byKey(const Key('neonatal_volume_result_text'));
        expect(volFinder, findsOneWidget);
        expect(tester.widget<Text>(volFinder).data, contains('0.04 mL'));
        expect(
          find.byKey(const Key('neonatal_micro_volume_dilution_alert')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
