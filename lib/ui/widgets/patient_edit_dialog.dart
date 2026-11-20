import 'package:flutter/material.dart';

import '../../core/calculators/renal_calculator.dart';
import '../../core/models/patient.dart';
import '../../core/models/renal_replacement_mode.dart';
import '../../core/models/unit.dart';
import '../../data/patient_session.dart';

class PatientEditDialog extends StatefulWidget {
  final Patient? initialPatient;
  final bool isThai;

  const PatientEditDialog({
    super.key,
    this.initialPatient,
    required this.isThai,
  });

  @override
  State<PatientEditDialog> createState() => _PatientEditDialogState();
}

class _PatientEditDialogState extends State<PatientEditDialog> {
  late TextEditingController _nameCtrl;
  late TextEditingController _hnCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _ageMonthsCtrl;
  late TextEditingController _pnaDaysCtrl;
  late TextEditingController _gaWeeksCtrl;
  late TextEditingController _birthWeightCtrl;
  late TextEditingController _scrCtrl;
  late TextEditingController _allergiesCtrl;
  late Sex _sex;
  bool _isScrStable = true;
  bool _includeOptionalIdentifiers = false;

  void _onAgeInputChanged() {
    if (mounted) setState(() {});
  }

  bool get _isNeonatalAgeInput {
    final age = int.tryParse(_ageCtrl.text.trim());
    if (age != 0) return false;
    final monthsText = _ageMonthsCtrl.text.trim();
    if (monthsText.isEmpty) return true;
    final months = int.tryParse(monthsText);
    return months != null && months < 1;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.initialPatient;
    _nameCtrl = TextEditingController(text: p?.patientName ?? '');
    _hnCtrl = TextEditingController(text: p?.hospitalNumber ?? '');
    _includeOptionalIdentifiers =
        (p?.patientName?.trim().isNotEmpty ?? false) ||
            (p?.hospitalNumber?.trim().isNotEmpty ?? false);
    _weightCtrl = TextEditingController(text: p?.weightKg.toString() ?? '');
    _heightCtrl = TextEditingController(text: p?.heightCm.toString() ?? '');
    _ageCtrl = TextEditingController(text: p?.ageYears.toString() ?? '');
    _ageMonthsCtrl =
        TextEditingController(text: p?.ageMonths?.toString() ?? '');
    _pnaDaysCtrl =
        TextEditingController(text: p?.postnatalAgeDays?.toString() ?? '');
    _gaWeeksCtrl =
        TextEditingController(text: p?.gestationalAgeWeeks?.toString() ?? '');
    _birthWeightCtrl =
        TextEditingController(text: p?.birthWeightKg?.toString() ?? '');
    _scrCtrl = TextEditingController(
      text: p?.serumCreatinineMgDl?.toString() ?? '',
    );
    _allergiesCtrl = TextEditingController(text: p?.allergies.join(', ') ?? '');
    _sex = p?.sex ?? Sex.male;
    _isScrStable = p?.isScrStable ?? true;
    _ageCtrl.addListener(_onAgeInputChanged);
    _ageMonthsCtrl.addListener(_onAgeInputChanged);
  }

  @override
  void dispose() {
    _ageCtrl.removeListener(_onAgeInputChanged);
    _ageMonthsCtrl.removeListener(_onAgeInputChanged);
    _nameCtrl.dispose();
    _hnCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _ageCtrl.dispose();
    _ageMonthsCtrl.dispose();
    _pnaDaysCtrl.dispose();
    _gaWeeksCtrl.dispose();
    _birthWeightCtrl.dispose();
    _scrCtrl.dispose();
    _allergiesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final wt = double.tryParse(_weightCtrl.text);
    final ht = double.tryParse(_heightCtrl.text);
    final age = int.tryParse(_ageCtrl.text);
    final ageMonths = int.tryParse(_ageMonthsCtrl.text);
    final scr = double.tryParse(_scrCtrl.text);

    if (wt == null || ht == null || age == null) {
      // Show simple error
      return;
    }

    final isNeonate = age == 0 && (ageMonths == null || ageMonths < 1);
    final pnaDays = isNeonate ? int.tryParse(_pnaDaysCtrl.text.trim()) : null;
    final gaWeeks = isNeonate ? int.tryParse(_gaWeeksCtrl.text.trim()) : null;
    final birthWt =
        isNeonate ? double.tryParse(_birthWeightCtrl.text.trim()) : null;

    // Precise renal clearance calculation: Cockcroft-Gault (Winter 2012 Auto-Weight) for >= 18y,
    // Bedside Schwartz eGFR for pediatric (1 <= age < 18y). Disabled for < 1y / neonates (< 28 days).
    double? crcl;
    double? egfr;
    if (scr != null && scr > 0) {
      if (age >= 18) {
        crcl = RenalCalculator.cockcroftGaultAutoWeight(
          ageYears: age,
          weightKg: wt,
          heightCm: ht,
          sex: _sex,
          serumCreatinineMgDl: scr,
        );
      } else if (age >= 1 && ht > 0) {
        egfr = RenalCalculator.bedsideSchwartz(
          heightCm: ht,
          serumCreatinineMgDl: scr,
        );
      }
    }

    final allergies = _allergiesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final newPatient = Patient(
      id: widget.initialPatient?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      patientName: _includeOptionalIdentifiers && _nameCtrl.text.trim().isNotEmpty
          ? _nameCtrl.text.trim()
          : null,
      hospitalNumber:
          _includeOptionalIdentifiers && _hnCtrl.text.trim().isNotEmpty
              ? _hnCtrl.text.trim()
              : null,
      weightKg: wt,
      heightCm: ht,
      ageYears: age,
      ageMonths: ageMonths,
      postnatalAgeDays: pnaDays,
      gestationalAgeWeeks: gaWeeks,
      birthWeightKg: birthWt,
      sex: _sex,
      serumCreatinineMgDl: scr,
      creatinineClearanceMlMin: crcl,
      eGfrMlMinPer173m2:
          egfr ?? (age >= 1 && age < 18 ? widget.initialPatient?.eGfrMlMinPer173m2 : null),
      isScrStable: _isScrStable,
      isPregnant: widget.initialPatient?.isPregnant ?? false,
      hepaticImpairment: widget.initialPatient?.hepaticImpairment,
      renalReplacementMode: widget.initialPatient?.renalReplacementMode ??
          RenalReplacementMode.none,
      activeDrugIds: widget.initialPatient?.activeDrugIds ?? const [],
      allergies: allergies,
    );

    PatientSession.instance.savePatient(newPatient, setAsCurrent: true);
    Navigator.pop(context);
  }

  Widget _buildNeonatalSection() {
    final t = widget.isThai;
    return Container(
      key: const Key('patient_dialog_neonatal_section'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.child_care_rounded,
                size: 18,
                color: Color(0xFF92400E),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t
                      ? 'ข้อมูลทารกแรกเกิด (< 28 วัน — NICU)'
                      : 'Neonatal Parameters (< 28 Days — NICU)',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('patient_dialog_pna_days_field'),
                  controller: _pnaDaysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t
                        ? 'อายุหลังคลอด PNA (วัน 0–28)'
                        : 'Postnatal Age PNA (days 0–28)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('patient_dialog_ga_weeks_field'),
                  controller: _gaWeeksCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t
                        ? 'อายุครรภ์แรกเกิด GA (สัปดาห์ 22–44)'
                        : 'Gestational Age GA (weeks 22–44)',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('patient_dialog_birth_weight_field'),
            controller: _birthWeightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: t ? 'น้ำหนักแรกเกิด (kg)' : 'Birth Weight (kg)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            key: const Key('patient_dialog_neonatal_renal_notice'),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Text(
              t
                  ? 'หมายเหตุ: สูตร Bedside Schwartz และ Cockcroft-Gault ถูกปิดใช้งานสำหรับทารกแรกเกิด (< 28 วัน)'
                  : 'Note: Bedside Schwartz and Cockcroft-Gault are disabled for neonates (< 28 days).',
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isThai ? 'ข้อมูลผู้ป่วย' : 'Patient Data'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('patient_dialog_zero_pii_notice'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.privacy_tip_outlined,
                      size: 16,
                      color: Color(0xFF15803D),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.isThai
                            ? 'PDPA Zero-PII: ข้อมูลเก็บเฉพาะในเครื่องระหว่างใช้งาน ไม่มีการส่งชื่อหรือ HN ออกนอกอุปกรณ์'
                            : 'PDPA Zero-PII: Local session only — Name/HN stay off by default and are never sent remotely.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                key: const Key('patient_dialog_toggle_identifiers'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.isThai
                      ? 'ระบุชื่อ / HN เพิ่มเติม (ไม่บังคับ)'
                      : 'Include optional Name / HN',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: _includeOptionalIdentifiers,
                onChanged: (val) {
                  setState(() => _includeOptionalIdentifiers = val);
                },
              ),
              if (_includeOptionalIdentifiers) ...[
                const SizedBox(height: 6),
                TextField(
                  key: const Key('patient_dialog_name_field'),
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: widget.isThai
                        ? 'ชื่อผู้ป่วย (ถ้ามี)'
                        : 'Name (Optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('patient_dialog_hn_field'),
                  controller: _hnCtrl,
                  decoration: InputDecoration(
                    labelText: widget.isThai ? 'HN (ถ้ามี)' : 'HN (Optional)',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<Sex>(
                initialValue: _sex,
                decoration: InputDecoration(
                  labelText: widget.isThai ? 'เพศกำเนิด *' : 'Biological Sex *',
                ),
                items: Sex.values
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(widget.isThai ? s.nameTh : s.nameEn),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _sex = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _weightCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isThai ? 'น้ำหนัก (kg) *' : 'Weight (kg) *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _heightCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isThai ? 'ส่วนสูง (cm) *' : 'Height (cm) *',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            widget.isThai ? 'อายุ (ปี) *' : 'Age (years) *',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _ageMonthsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: widget.isThai
                            ? 'อายุ (เดือน 0–11)'
                            : 'Months (0–11)',
                        hintText: '0-11',
                      ),
                    ),
                  ),
                ],
              ),
              if (_isNeonatalAgeInput) ...[
                const SizedBox(height: 12),
                _buildNeonatalSection(),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _scrCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isThai
                      ? 'ค่าการทำงานของไต SCr (mg/dL)'
                      : 'Serum Creatinine (mg/dL)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _allergiesCtrl,
                decoration: InputDecoration(
                  labelText: widget.isThai
                      ? 'ประวัติแพ้ยา (คั่นด้วย ,)'
                      : 'Allergies (comma separated)',
                  hintText:
                      widget.isThai ? 'เช่น Penicillin, Sulfa' : 'e.g. Penicillin, Sulfa',
                  prefixIcon: const Icon(Icons.warning_amber, color: Colors.red),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                title: Text(
                  widget.isThai ? 'ค่า SCr คงที่ (Stable)' : 'SCr is stable',
                ),
                subtitle: Text(
                  widget.isThai
                      ? 'จำเป็นสำหรับสูตร Cockcroft-Gault / Schwartz'
                      : 'Required for Cockcroft-Gault / Schwartz validity',
                  style: const TextStyle(fontSize: 12),
                ),
                value: _isScrStable,
                onChanged: (val) {
                  setState(() {
                    _isScrStable = val ?? true;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.initialPatient != null ||
            PatientSession.instance.currentPatient.value != null)
          TextButton(
            key: const Key('patient_dialog_clear_session_button'),
            onPressed: () {
              PatientSession.instance.clearPatient();
              Navigator.pop(context);
            },
            child: Text(
              widget.isThai ? 'ล้างข้อมูลผู้ป่วย' : 'Clear Patient Session',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.isThai ? 'ยกเลิก' : 'Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(widget.isThai ? 'บันทึก' : 'Save'),
        ),
      ],
    );
  }
}
