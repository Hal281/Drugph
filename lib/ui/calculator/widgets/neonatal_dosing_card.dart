import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../theme/app_theme.dart';

/// NICU Neonatal (`< 28 Days`) Dosing Card for CalculatorScreen (WP-14).
///
/// Always displays a persistent NICU verification warning banner until the
/// selected neonatal regimen is explicitly signed off in
/// `assets/data/neonatal_verification_ledger.json`, and clearly states that
/// adult/pediatric renal equations (`Bedside Schwartz` / `Cockcroft-Gault`)
/// are disabled for neonates (`< 28 days`).
class NeonatalDosingCard extends StatefulWidget {
  final Drug drug;
  final Patient patient;
  final bool isThai;

  const NeonatalDosingCard({
    super.key,
    required this.drug,
    required this.patient,
    required this.isThai,
  });

  @override
  State<NeonatalDosingCard> createState() => _NeonatalDosingCardState();
}

class _NeonatalDosingCardState extends State<NeonatalDosingCard> {
  late String _activeDrugId;
  int _selectedRegimenIndex = 0;
  late TextEditingController _pnaCtrl;
  late TextEditingController _gaCtrl;
  late TextEditingController _birthWtCtrl;
  late TextEditingController _concCtrl;

  @override
  void initState() {
    super.initState();
    _activeDrugId = widget.drug.id;
    _pnaCtrl = TextEditingController(
      text: (widget.patient.postnatalAgeDays ?? 0).toString(),
    );
    _gaCtrl = TextEditingController(
      text: widget.patient.gestationalAgeWeeks?.toString() ?? '',
    );
    _birthWtCtrl = TextEditingController(
      text: widget.patient.birthWeightKg?.toString() ?? '',
    );
    _concCtrl = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant NeonatalDosingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drug.id != widget.drug.id) {
      _activeDrugId = widget.drug.id;
      _selectedRegimenIndex = 0;
    }
    if (oldWidget.patient != widget.patient) {
      final newPna = (widget.patient.postnatalAgeDays ?? 0).toString();
      if (widget.patient.postnatalAgeDays !=
          oldWidget.patient.postnatalAgeDays) {
        _pnaCtrl.text = newPna;
      }
      if (widget.patient.gestationalAgeWeeks !=
          oldWidget.patient.gestationalAgeWeeks) {
        _gaCtrl.text = widget.patient.gestationalAgeWeeks?.toString() ?? '';
      }
      if (widget.patient.birthWeightKg != oldWidget.patient.birthWeightKg) {
        _birthWtCtrl.text = widget.patient.birthWeightKg?.toString() ?? '';
      }
    }
  }

  @override
  void dispose() {
    _pnaCtrl.dispose();
    _gaCtrl.dispose();
    _birthWtCtrl.dispose();
    _concCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (NeonatalFormulary.regimensForDrug(widget.drug.id).isEmpty) {
      return const SizedBox.shrink();
    }
    final regimens = NeonatalFormulary.regimensForDrug(_activeDrugId);
    if (regimens.isEmpty) {
      return const SizedBox.shrink();
    }

    final safeIndex = _selectedRegimenIndex.clamp(0, regimens.length - 1);
    final regimen = regimens[safeIndex];
    final t = widget.isThai;
    final verification = NeonatalFormulary.verificationStatus(regimen);

    final pna = int.tryParse(_pnaCtrl.text.trim());
    final ga = int.tryParse(_gaCtrl.text.trim());
    final birthWt = double.tryParse(_birthWtCtrl.text.trim());
    final conc = double.tryParse(_concCtrl.text.trim());

    final NeonatalDoseOutcome? outcome = pna == null
        ? null
        : NeonatalCalculator.calculate(
            regimen: regimen,
            input: NeonatalPatientInput(
              postnatalAgeDays: pna,
              gestationalAgeWeeks: ga,
              currentWeightKg: widget.patient.weightKg,
              birthWeightKg: birthWt ?? widget.patient.weightKg,
            ),
            concentrationMgPerMl: conc,
          );

    return Container(
      key: const Key('neonatal_dosing_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryTealBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(regimen, t),
          const SizedBox(height: 10),
          _buildVerificationBanner(verification, t),
          const SizedBox(height: 8),
          _buildRenalGuardNotice(t),
          const SizedBox(height: 10),
          _buildFormularyDrugSelector(t),
          if (regimens.length > 1) ...[
            const SizedBox(height: 10),
            _buildRegimenChips(regimens, safeIndex, t),
          ],
          const SizedBox(height: 12),
          _buildInputsSection(regimen, t),
          const SizedBox(height: 12),
          if (outcome == null)
            _buildNotApplicableNotice(
              t
                  ? 'กรุณาระบุอายุหลังคลอด PNA เป็นจำนวนวัน (0–28 วัน)'
                  : 'Enter postnatal age (PNA 0–28 days) to match a neonatal band.',
            )
          else if (outcome is NeonatalDoseNotApplicable)
            _buildNotApplicableNotice(
              _reasonMessage(outcome.reason, t),
            )
          else if (outcome is NeonatalDoseMatched)
            _buildMatchedResult(outcome, t),
        ],
      ),
    );
  }

  Widget _buildFormularyDrugSelector(bool t) {
    final drugIds = NeonatalFormulary.drugIds;
    return Wrap(
      key: const Key('neonatal_formulary_drug_selector'),
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final id in drugIds)
          Builder(
            builder: (context) {
              final firstReg = NeonatalFormulary.regimensForDrug(id).first;
              final selected = id == _activeDrugId;
              return ChoiceChip(
                key: Key('neonatal_drug_chip_$id'),
                label: Text(
                  firstReg.drugNameEn,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                selected: selected,
                selectedColor: AppTheme.primaryTealSoft,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  if (_activeDrugId != id) {
                    setState(() {
                      _activeDrugId = id;
                      _selectedRegimenIndex = 0;
                    });
                  }
                },
              );
            },
          ),
      ],
    );
  }

  Widget _buildHeader(NeonatalRegimen regimen, bool t) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.primaryTealSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.primaryTealBorder),
          ),
          child: const Icon(
            Icons.child_care_rounded,
            size: 20,
            color: AppTheme.primaryTeal,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t
                    ? 'NICU Neonatal Module (< 28 วัน)'
                    : 'NICU Neonatal Module (< 28 Days)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryTealDark,
                ),
              ),
              Text(
                '${t ? regimen.indicationTh : regimen.indicationEn} • ${regimen.route} (${regimen.ageMode.labelEn})',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationBanner(
    NeonatalVerificationStatus status,
    bool t,
  ) {
    final isVerified = status == NeonatalVerificationStatus.verified;
    return Container(
      key: Key(
        isVerified
            ? 'neonatal_verified_banner'
            : 'neonatal_unverified_warning_banner',
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isVerified ? AppTheme.statusSafeBg : AppTheme.statusWarningBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isVerified
              ? AppTheme.statusSafeBorder
              : AppTheme.statusWarningBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isVerified ? Icons.verified_rounded : Icons.warning_amber_rounded,
            size: 18,
            color: isVerified ? AppTheme.statusSafe : AppTheme.statusWarning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isVerified
                  ? (t
                      ? 'ตาราง NICU ผ่านการลงนามรับรองจากเภสัชกรทารกแรกเกิดแล้ว'
                      : 'NICU dosing band verified by pediatric/NICU pharmacist.')
                  : (t
                      ? 'ยังไม่ผ่านการรับรอง NICU (PENDING_PHARMACIST_VERIFICATION) — ห้ามใช้งานจริงจนกว่าเภสัชกร NICU และกุมารแพทย์ทารกแรกเกิดจะลงนามรับรองใน ledger'
                      : 'PENDING_PHARMACIST_VERIFICATION — NICU band not yet signed off by pediatric/NICU pharmacist and neonatologist.'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isVerified
                    ? const Color(0xFF15803D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRenalGuardNotice(bool t) {
    return Container(
      key: const Key('neonatal_renal_guard_notice'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.statusInfoBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.statusInfoBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 17,
            color: AppTheme.statusInfo,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t
                  ? 'การประเมินไต (< 28 วัน): ปิดใช้งานสมการ Bedside Schwartz และ Cockcroft-Gault (ใช้ตารางช่วงอายุครรภ์ GA/PMA + TDM)'
                  : 'Neonatal Renal Guard (< 28 days): Bedside Schwartz and Cockcroft-Gault are disabled; dosing uses GA/PMA stratification + TDM.',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF075985),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegimenChips(
    List<NeonatalRegimen> regimens,
    int selectedIndex,
    bool t,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < regimens.length; i++)
          ChoiceChip(
            label: Text(
              t ? regimens[i].indicationTh : regimens[i].indicationEn,
              style: const TextStyle(fontSize: 12),
            ),
            selected: i == selectedIndex,
            selectedColor: AppTheme.primaryTealSoft,
            onSelected: (_) => setState(() => _selectedRegimenIndex = i),
          ),
      ],
    );
  }

  Widget _buildInputsSection(NeonatalRegimen regimen, bool t) {
    final pnaField = TextField(
      key: const Key('neonatal_pna_days_input'),
      controller: _pnaCtrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: t ? 'PNA (วัน 0–28)' : 'PNA (days 0–28)',
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) => setState(() {}),
    );

    final gaField = TextField(
      key: const Key('neonatal_ga_weeks_input'),
      controller: _gaCtrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: regimen.ageMode.requiresGestationalAge
            ? (t ? 'GA (สัปดาห์ 22–44) *' : 'GA (weeks 22–44) *')
            : (t ? 'GA (สัปดาห์)' : 'GA (weeks)'),
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) => setState(() {}),
    );

    final concField = TextField(
      key: const Key('neonatal_concentration_input'),
      controller: _concCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: t ? 'ความเข้มข้น (mg/mL)' : 'Stock conc (mg/mL)',
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) => setState(() {}),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 380) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: pnaField),
                  const SizedBox(width: 8),
                  Expanded(child: gaField),
                ],
              ),
              const SizedBox(height: 8),
              concField,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: pnaField),
            const SizedBox(width: 8),
            Expanded(child: gaField),
            const SizedBox(width: 8),
            Expanded(child: concField),
          ],
        );
      },
    );
  }

  Widget _buildNotApplicableNotice(String message) {
    return Container(
      key: const Key('neonatal_not_applicable_notice'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderDefault),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 12.5,
          color: AppTheme.inkPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildMatchedResult(NeonatalDoseMatched result, bool t) {
    final band = result.band;
    final pma = result.input.postmenstrualAgeWeeks;
    final pmaSuffix = pma != null ? ' • PMA $pma wk' : '';

    final doseStr = result.doseMax != null
        ? '${_fmtNum(result.doseMin)}–${_fmtNum(result.doseMax!)} ${band.doseUnit}'
        : '${_fmtNum(result.doseMin)} ${band.doseUnit}';

    final freqStr = band.intervalHours == null
        ? (t ? 'ครั้งเดียว (Loading dose)' : 'Once (Loading dose)')
        : (t
            ? 'ทุก ${band.intervalHours} ชั่วโมง (q${band.intervalHours}h)'
            : 'Every ${band.intervalHours} hours (q${band.intervalHours}h)');

    final rateStr = band.dosePerKgMax != null && band.dosePerKgMax != band.dosePerKg
        ? '${_fmtNum(band.dosePerKg)}–${_fmtNum(band.dosePerKgMax!)}'
        : _fmtNum(band.dosePerKg);

    final volMin = result.volumeMin;
    final volMax = result.volumeMax;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryTealSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primaryTealBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            key: const Key('neonatal_matched_band_summary'),
            '${band.criteriaLabel}$pmaSuffix • ${band.doseLabel}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryTealDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            key: const Key('neonatal_calculated_dose_text'),
            '$doseStr $freqStr ($rateStr ${band.doseUnit}/kg × ${_fmtNum(result.dosingWeightKg)} kg)',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
          ),
          if (volMin != null) ...[
            const SizedBox(height: 8),
            Text(
              key: const Key('neonatal_volume_result_text'),
              volMax != null
                  ? '${t ? 'ปริมาตรที่ต้องดูด:' : 'Draw-up volume:'} ${volMin.practicalVolumeMl.toStringAsFixed(2)}–${volMax.practicalVolumeMl.toStringAsFixed(2)} mL • ${volMin.dispensingDevice}'
                  : '${t ? 'ปริมาตรที่ต้องดูด:' : 'Draw-up volume:'} ${volMin.practicalVolumeMl.toStringAsFixed(2)} mL • ${volMin.dispensingDevice}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
          ],
          if (result.requiresDilution && volMin != null) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('neonatal_micro_volume_dilution_alert'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.statusCriticalBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.statusCriticalBorder),
              ),
              child: Text(
                t
                    ? 'คำเตือน Micro-Volume (< 0.05 mL): ปริมาตรที่คำนวณได้ (${volMin.exactVolumeMl.toStringAsFixed(3)} mL) ต่ำกว่า 0.05 mL ไม่สามารถตวงด้วยกระบอกฉีดยาโดยตรงได้ ต้องเจือจางยา (extemporaneous dilution) ก่อนบริหารยา'
                    : 'Micro-Volume Alert (< 0.05 mL): Calculated volume (${volMin.exactVolumeMl.toStringAsFixed(3)} mL) is below 0.05 mL and cannot be measured accurately; extemporaneous dilution is required.',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.statusCritical,
                ),
              ),
            ),
          ],
          if (result.regimen.doseBasisNoteTh != null) ...[
            const SizedBox(height: 6),
            Text(
              result.regimen.doseBasisNoteTh!,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ],
          for (final note in result.regimen.notesTh) ...[
            const SizedBox(height: 4),
            Text(
              '• $note',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.inkSecondary,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${t ? 'แหล่งอ้างอิง:' : 'Reference:'} ${result.regimen.primaryCitation}',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _reasonMessage(NeonatalNotApplicableReason reason, bool t) {
    if (t) return reason.messageTh;
    return switch (reason) {
      NeonatalNotApplicableReason.pnaOutOfNeonatalScope =>
        'Postnatal age (PNA) is outside the 0–28 day neonatal scope; use standard pediatric dosing.',
      NeonatalNotApplicableReason.invalidWeight =>
        'Weight is outside the supported neonatal range (0.4–6.0 kg).',
      NeonatalNotApplicableReason.missingGestationalAge =>
        'This neonatal table requires Gestational Age (GA, 22–44 weeks).',
      NeonatalNotApplicableReason.invalidGestationalAge =>
        'Gestational Age (GA) must be between 22 and 44 weeks.',
      NeonatalNotApplicableReason.missingBirthWeight =>
        'This neonatal table requires Birth Weight (kg).',
      NeonatalNotApplicableReason.noMatchingBand =>
        'No matching neonatal dosing band found; consult a NICU pharmacist.',
      NeonatalNotApplicableReason.ambiguousBands =>
        'Overlapping neonatal bands detected; consult a NICU pharmacist.',
    };
  }

  static String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
