
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/audit/calculation_log.dart';
import '../core/audit/pdf_report_generator.dart';
import '../core/domain/hospital_profile_service.dart';
import '../core/domain/verification_ledger_service.dart';
import '../core/models/hospital_profile.dart';
import '../data/drug_database.dart';
import '../data/history_service.dart';
import 'theme/app_theme.dart';
import 'widgets/hospital_profile_config_dialog.dart';

class HistoryScreen extends StatefulWidget {
  final bool isThai;

  const HistoryScreen({
    super.key,
    required this.isThai,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _incidentsOnly = false;
  bool _anonymizeExport = true;

  bool get isThai => widget.isThai;

  Future<void> _showAnonymizedCsvDialog(
    BuildContext context,
    List<CalculationLog> logsToExport,
  ) async {
    final csv = CalculationLog.exportAnonymizedCsv(logsToExport);
    Clipboard.setData(ClipboardData(text: csv)).ignore();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('history_csv_preview_dialog'),
        title: Text(
          isThai
              ? 'ส่งออก CSV แบบนิรนาม (PDPA Zero-PII)'
              : 'Anonymized CSV Export (PDPA Zero-PII)',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isThai
                      ? 'คัดลอกลงคลิปบอร์ดแล้ว — รหัสผู้ป่วยถูกแปลงเป็น FNV-1a Pseudonym (ANON-XXXXXXXX) และตัดชื่อ/HN/เลขบัตรประชาชนออกทั้งหมด'
                      : 'Copied to clipboard — patient IDs are pseudonymized (ANON-XXXXXXXX) and all direct PII keys are stripped.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.inkSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderDefault),
                  ),
                  child: SelectableText(
                    csv,
                    key: const Key('history_csv_preview_text'),
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppTheme.inkPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('history_csv_dialog_close_button'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isThai ? 'ปิด' : 'Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildHospitalGovernanceCard(
    BuildContext context,
    List<CalculationLog> allLogs,
    List<CalculationLog> displayedLogs,
    int incidentCount,
  ) {
    final profile = HospitalProfileService.activeProfile;
    final gate = VerificationLedgerService.evaluatePilotReleaseGate(
      coreDrugs: DrugDatabase.coreDrugs,
    );

    return Container(
      key: const Key('history_hospital_governance_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_hospital_outlined,
                size: 18,
                color: AppTheme.primaryTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isThai
                      ? 'โปรไฟล์โรงพยาบาล: ${profile.hospitalNameTh} (${profile.hospitalId})'
                      : 'Hospital Profile: ${profile.hospitalNameEn} (${profile.hospitalId})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTealSoft,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.primaryTealBorder),
                ),
                child: Text(
                  'Core Sign-Off: ${gate.verifiedCoreDrugCount}/${gate.coreDrugCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryTealDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                key: const Key('history_filter_incidents_chip'),
                selected: _incidentsOnly,
                selectedColor: AppTheme.statusWarningBg,
                label: Text(
                  isThai
                      ? 'เฉพาะรายการเฝ้าระวัง ($incidentCount)'
                      : 'Incidents Only ($incidentCount)',
                  style: const TextStyle(fontSize: 12),
                ),
                onSelected: (v) => setState(() => _incidentsOnly = v),
              ),
              FilterChip(
                key: const Key('history_anonymize_toggle_chip'),
                selected: _anonymizeExport,
                selectedColor: AppTheme.primaryTealSoft,
                label: Text(
                  isThai
                      ? 'นิรนาม PDPA (Zero-PII)'
                      : 'PDPA Anonymized (Zero-PII)',
                  style: const TextStyle(fontSize: 12),
                ),
                onSelected: (v) => setState(() => _anonymizeExport = v),
              ),
              OutlinedButton.icon(
                key: const Key('history_export_csv_button'),
                onPressed: displayedLogs.isEmpty
                    ? null
                    : () => _showAnonymizedCsvDialog(context, displayedLogs),
                icon: const Icon(Icons.table_view_outlined, size: 16),
                label: Text(
                  isThai ? 'ส่งออก CSV (PDPA)' : 'Export CSV (PDPA)',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('history_incident_pdf_button'),
                onPressed: allLogs.isEmpty
                    ? null
                    : () => PdfReportGenerator.generateAndPrint(
                          allLogs,
                          anonymized: _anonymizeExport,
                          incidentsOnly: true,
                        ),
                icon: const Icon(Icons.assignment_late_outlined, size: 16),
                label: Text(
                  isThai ? 'Incident PDF' : 'Incident PDF',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('history_configure_hospital_button'),
                onPressed: () async {
                  await showDialog<HospitalProfile>(
                    context: context,
                    builder: (_) =>
                        HospitalProfileConfigDialog(isThai: isThai),
                  );
                  if (mounted) {
                    setState(() {});
                  }
                },
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(
                  isThai ? 'ตั้งค่า รพ.' : 'Configure Hospital',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logs = HistoryService().logs;
    final incidentLogs = CalculationLog.filterIncidents(logs);
    final displayedLogs = _incidentsOnly ? incidentLogs : logs;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm:ss');

    return Scaffold(
      backgroundColor: AppTheme.surfaceBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isThai ? 'ประวัติการคำนวณยา' : 'Calculation History',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Text(
              isThai
                  ? 'บันทึกและตรวจสอบย้อนหลัง'
                  : 'Clinical audit trail & review',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFCCFBF1),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isThai ? 'ส่งออก PDF' : 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            color: Colors.white,
            onPressed: () {
              final currentLogs = HistoryService().logs;

              if (currentLogs.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isThai
                          ? 'ไม่มีประวัติให้ส่งออก'
                          : 'No history available to export',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }

              PdfReportGenerator.generateAndPrint(
                currentLogs,
                anonymized: _anonymizeExport,
                incidentsOnly: _incidentsOnly,
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: logs.isEmpty
          ? _buildEmptyState()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHospitalGovernanceCard(
                  context,
                  logs,
                  displayedLogs,
                  incidentLogs.length,
                ),
                const SizedBox(height: 12),
                // Summary header (flat clinical surface, no gradient)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderDefault),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTealSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.primaryTealBorder),
                        ),
                        child: const Icon(
                          Icons.fact_check_outlined,
                          color: AppTheme.primaryTeal,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isThai
                                  ? 'รายการคำนวณทั้งหมด'
                                  : 'Total Calculations',
                              style: const TextStyle(
                                color: AppTheme.inkSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${displayedLogs.length} ${isThai ? 'รายการ' : 'records'}',
                              style: AppTheme.monoStyle(
                                color: AppTheme.inkPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          PdfReportGenerator.generateAndPrint(
                            HistoryService().logs,
                            anonymized: _anonymizeExport,
                            incidentsOnly: _incidentsOnly,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: AppTheme.primaryTealDark,
                          side: const BorderSide(color: AppTheme.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.file_download_outlined, size: 18),
                        label: Text(
                          isThai ? 'PDF' : 'PDF',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isThai
                            ? 'บันทึกการคำนวณ'
                            : 'Calculation Records',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                ...displayedLogs.reversed.map((log) {
                  final successful = log.result.success;
                  final warnings = log.result.warnings;

                  final doseText =
                      '${log.result.calculatedDose?.toStringAsFixed(2) ?? '-'} '
                      '${log.result.doseUnit?.symbol ?? ''} '
                      '${log.result.frequency ?? ''}'.trim();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderDefault),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryTealSoft,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.primaryTealBorder,
                                ),
                              ),
                              child: const Icon(
                                Icons.medication_outlined,
                                color: AppTheme.primaryTeal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.drugName,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    dateFormat.format(log.timestamp),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Calculation result
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: successful
                                ? AppTheme.statusSafeBg
                                : AppTheme.statusCriticalBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: successful
                                  ? AppTheme.statusSafeBorder
                                  : AppTheme.statusCriticalBorder,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                successful
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.error_outline_rounded,
                                color: successful
                                    ? AppTheme.statusSafe
                                    : AppTheme.statusCritical,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      successful
                                          ? (isThai
                                              ? 'ผลการคำนวณ'
                                              : 'Calculation Result')
                                          : (isThai
                                              ? 'การคำนวณไม่สำเร็จ'
                                              : 'Calculation Failed'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: successful
                                            ? AppTheme.statusSafe
                                            : AppTheme.statusCritical,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      successful
                                          ? doseText
                                          : (isThai
                                              ? 'ไม่สามารถคำนวณขนาดยาได้'
                                              : 'Unable to calculate dose'),
                                      style: AppTheme.monoStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                        color: successful
                                            ? AppTheme.inkPrimary
                                            : AppTheme.statusCritical,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Patient inputs
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderDefault),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    size: 17,
                                    color: AppTheme.primaryTeal,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isThai
                                        ? 'ข้อมูลที่ใช้คำนวณ'
                                        : 'Calculation Inputs',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _inputChip(
                                    Icons.monitor_weight_outlined,
                                    'Weight',
                                    '${log.inputs['weightKg'] ?? '-'} kg',
                                  ),
                                  _inputChip(
                                    Icons.cake_outlined,
                                    'Age',
                                    '${log.inputs['ageYears'] ?? '-'} y',
                                  ),
                                  _inputChip(
                                    Icons.person_outline,
                                    'Sex',
                                    '${log.inputs['sex'] ?? '-'}',
                                  ),
                                  _inputChip(
                                    Icons.water_drop_outlined,
                                    'SCr',
                                    '${log.inputs['scr'] ?? '-'} mg/dL',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Safety warnings
                        if (warnings.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.statusWarningBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.statusWarningBorder,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppTheme.statusWarning,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isThai
                                            ? 'คำเตือนความปลอดภัย ${warnings.length} รายการ'
                                            : '${warnings.length} Safety Warnings',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF92400E),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      ...warnings.map(
                                        (warning) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 3),
                                          child: Text(
                                            '• ${isThai ? warning.messageTh : warning.messageEn}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              height: 1.4,
                                              color: Color(0xFF78350F),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),
                        const Divider(height: 1, color: AppTheme.borderDefault),
                        const SizedBox(height: 8),

                        // Audit ID
                        Row(
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: AppTheme.inkMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Audit ID: ${log.logId}',
                                style: AppTheme.monoStyle(
                                  fontSize: 10.5,
                                  color: AppTheme.inkMuted,
                                ),
                              ),
                            ),
                            Icon(
                              successful ? Icons.check_circle : Icons.error,
                              size: 15,
                              color: successful
                                  ? AppTheme.statusSafe
                                  : AppTheme.statusCritical,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryTealSoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primaryTealBorder),
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 44,
                color: AppTheme.primaryTeal,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isThai
                  ? 'ยังไม่มีประวัติการคำนวณ'
                  : 'No Calculation History',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isThai
                  ? 'เมื่อมีการคำนวณยา รายการจะปรากฏที่หน้านี้'
                  : 'Your medication calculation records will appear here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.inkSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputChip(
    IconData icon,
    String label,
    String value,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderDefault),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.primaryTeal),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
