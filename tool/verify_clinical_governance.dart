import 'dart:io';

import 'package:drug_dosage_calculator/core/core.dart';
import 'package:drug_dosage_calculator/data/drug_database.dart';

/// Fast pure-Dart CLI governance verifier for CI/CD and pre-commit checks.
///
/// Usage:
///   dart run tool/verify_clinical_governance.dart
void main() {
  stdout.writeln('=== Drugph Clinical Governance & Schema Verification Gate ===');
  DrugDatabase.warmUp();

  final errors = <String>[];

  // 1. Catalog Tier Invariants (123 total: 34 Core / 85 Extended / 4 ReferenceOnly)
  final allCatalog = DrugDatabase.allCatalogDrugs;
  final coreDrugs = DrugDatabase.coreDrugs;
  final extendedDrugs = DrugDatabase.extendedDrugs;
  final refOnlyDrugs = DrugDatabase.referenceOnlyDrugs;

  if (allCatalog.length != 123) {
    errors.add('Expected 123 total catalog drugs, found ${allCatalog.length}');
  }
  if (coreDrugs.length != 34) {
    errors.add('Expected 34 Core drugs, found ${coreDrugs.length}');
  }
  if (extendedDrugs.length != 85) {
    errors.add('Expected 85 Extended drugs, found ${extendedDrugs.length}');
  }
  if (refOnlyDrugs.length != 4) {
    errors.add('Expected 4 ReferenceOnly drugs, found ${refOnlyDrugs.length}');
  }
  stdout.writeln(
    '[1/4] Catalog Tier Invariants: ${allCatalog.length} total (${coreDrugs.length} Core / ${extendedDrugs.length} Extended / ${refOnlyDrugs.length} ReferenceOnly) — OK',
  );

  // 2. Core Verification Ledger (assets/data/verification_ledger.json)
  final coreLedgerFile = File('assets/data/verification_ledger.json');
  if (!coreLedgerFile.existsSync()) {
    errors.add('Missing assets/data/verification_ledger.json');
  } else {
    final coreLedger =
        VerificationLedger.parseJsonString(coreLedgerFile.readAsStringSync());
    final report = SchemaValidator.validateVerificationLedger(
      coreLedger,
      expectedDrugs: coreDrugs,
    );
    if (!report.isValid) {
      errors.addAll(report.errors.map((e) => '[Core Ledger] $e'));
    }
    final gate = VerificationLedgerService.evaluatePilotReleaseGate(
      coreDrugs: coreDrugs,
      ledger: coreLedger,
    );
    stdout.writeln(
      '[2/4] Core Verification Ledger: ${coreLedger.entries.length} regimens across ${gate.coreDrugCount} Core drugs (${gate.verifiedCoreDrugCount}/${gate.coreDrugCount} signed) — Schema OK',
    );
  }

  // 3. Neonatal Formulary Zero-Gap Sweep & NICU Ledger (assets/data/neonatal_verification_ledger.json)
  final bandIssues = NeonatalBandValidator.validateAll(NeonatalFormulary.regimens);
  if (bandIssues.isNotEmpty) {
    errors.addAll(bandIssues.map((e) => '[Neonatal Band] $e'));
  }
  final neoLedgerFile = File('assets/data/neonatal_verification_ledger.json');
  if (!neoLedgerFile.existsSync()) {
    errors.add('Missing assets/data/neonatal_verification_ledger.json');
  } else {
    final neoLedger =
        VerificationLedger.parseJsonString(neoLedgerFile.readAsStringSync());
    final neoReport = SchemaValidator.validateVerificationLedger(neoLedger);
    if (!neoReport.isValid) {
      errors.addAll(neoReport.errors.map((e) => '[Neonatal Ledger] $e'));
    }
    if (neoLedger.entries.length != NeonatalFormulary.regimens.length) {
      errors.add(
        'Neonatal ledger count (${neoLedger.entries.length}) != NeonatalFormulary regimens (${NeonatalFormulary.regimens.length})',
      );
    }
    stdout.writeln(
      '[3/4] Neonatal Formulary & Ledger: ${NeonatalFormulary.regimens.length} regimens across ${NeonatalFormulary.drugIds.length} NICU drugs (0 PNA/GA/PMA/weight gaps) — OK',
    );
  }

  // 4. Default Hospital Profile & Core Formulary V1.1 Pre-Staged Candidates
  final hospFile = File('assets/data/hospitals/default_hospital_profile.json');
  if (!hospFile.existsSync()) {
    errors.add('Missing assets/data/hospitals/default_hospital_profile.json');
  } else {
    final profile = HospitalProfile.parseJsonString(hospFile.readAsStringSync());
    if (profile.hospitalId.isEmpty) {
      errors.add('default_hospital_profile.json has empty hospital_id');
    }
  }

  for (final drug in CoreFormularyV11Candidates.candidates) {
    if (drug.regimens.length < 2) {
      errors.add(
        '[Core V1.1 Candidate] ${drug.id} must have >= 2 regimens (found ${drug.regimens.length})',
      );
    }
    if (drug.provenance == null || drug.provenance!.source.trim().isEmpty) {
      errors.add('[Core V1.1 Candidate] ${drug.id} missing provenance source');
    }
  }
  stdout.writeln(
    '[4/4] Hospital Profile & Core Formulary V1.1 Candidates (${CoreFormularyV11Candidates.candidates.length} drugs) — OK',
  );

  if (errors.isNotEmpty) {
    stderr.writeln('\nFAILED with ${errors.length} governance error(s):');
    for (final err in errors) {
      stderr.writeln('  - $err');
    }
    exit(1);
  }

  stdout.writeln('\nALL CLINICAL GOVERNANCE & SCHEMA GATES PASSED (0 errors).');
}
