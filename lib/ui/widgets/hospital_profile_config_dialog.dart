import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/domain/high_alert_registry.dart';
import '../../core/domain/hospital_profile_service.dart';
import '../../core/models/models.dart';
import '../theme/app_theme.dart';

/// In-app Hospital Profile Configurator & Preset Switcher (WP-15 / Phase 7).
///
/// Allows hospital pharmacists and PTC administrators to inspect the active
/// [HospitalProfile], switch between Standard Default and a Regional Hospital
/// Pilot preset, or paste/validate custom hospital JSON configuration live.
class HospitalProfileConfigDialog extends StatefulWidget {
  final bool isThai;

  const HospitalProfileConfigDialog({
    super.key,
    required this.isThai,
  });

  /// Pre-configured Thai regional hospital pilot profile for live PTC demos.
  static const HospitalProfile regionalPilotPreset = HospitalProfile(
    schemaVersion: '1.0.0',
    hospitalId: 'thai_regional_pilot_hosp',
    hospitalNameEn: 'Thai Regional Pilot Hospital (PTC Demo)',
    hospitalNameTh: 'โรงพยาบาลศูนย์นำร่อง (ชุดทดสอบ PTC)',
    highAlertOverride: HighAlertOverride(
      addedDrugIds: {'ceftriaxone'},
    ),
    stockedConcentrations: StockedConcentrations(
      oralLiquids: {
        'amoxicillin': [
          OralLiquidConcentration(
            label: '125 mg / 5 mL (25 mg/mL) — Hospital Stock',
            amountMg: 125.0,
            perVolumeMl: 5.0,
            isDefault: true,
          ),
          OralLiquidConcentration(
            label: '250 mg / 5 mL (50 mg/mL) — Hospital Stock',
            amountMg: 250.0,
            perVolumeMl: 5.0,
          ),
        ],
        'paracetamol': [
          OralLiquidConcentration(
            label: '120 mg / 5 mL (24 mg/mL) — Hospital Stock',
            amountMg: 120.0,
            perVolumeMl: 5.0,
            isDefault: true,
          ),
        ],
      },
      ivVialConcentrationsMgPerMl: {
        'ceftriaxone': 100.0,
        'vancomycin': 50.0,
      },
    ),
    protocolLinks: [
      HospitalProtocolLink(
        id: 'ptc-had-2026',
        titleEn: 'Hospital PTC High-Alert Drug Policy 2026',
        titleTh: 'แนวทางปฏิบัติยาความเสี่ยงสูง (High-Alert Drugs) คณะกรรมการ PTC',
        category: 'high_alert',
        url: 'https://hospital.example.th/protocols/had-2026',
      ),
      HospitalProtocolLink(
        id: 'ptc-sepsis-2026',
        titleEn: 'Pediatric & Adult Sepsis Antimicrobial Protocol',
        titleTh: 'แนวทางการให้ยาต้านจุลชีพภาวะติดเชื้อในกระแสเลือด',
        category: 'antimicrobial',
        url: 'https://hospital.example.th/protocols/sepsis-2026',
      ),
    ],
  );

  @override
  State<HospitalProfileConfigDialog> createState() =>
      _HospitalProfileConfigDialogState();
}

class _HospitalProfileConfigDialogState
    extends State<HospitalProfileConfigDialog> {
  late TextEditingController _jsonCtrl;
  String? _validationError;

  bool get isThai => widget.isThai;

  @override
  void initState() {
    super.initState();
    _jsonCtrl = TextEditingController(
      text: _prettyJson(HospitalProfileService.activeProfile),
    );
  }

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  static String _prettyJson(HospitalProfile profile) {
    return const JsonEncoder.withIndent('  ').convert(profile.toJson());
  }

  void _selectPreset(HospitalProfile preset) {
    setState(() {
      _validationError = null;
      _jsonCtrl.text = _prettyJson(preset);
    });
  }

  void _resetToDefault() {
    HospitalProfileService.resetToDefault();
    setState(() {
      _validationError = null;
      _jsonCtrl.text = _prettyJson(HospitalProfileService.activeProfile);
    });
  }

  void _applyJson() {
    final raw = _jsonCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _validationError = isThai
            ? 'กรุณาระบุข้อมูล JSON ของโปรไฟล์โรงพยาบาล'
            : 'Hospital profile JSON cannot be empty.';
      });
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _validationError = isThai
              ? 'รูปแบบ JSON ต้องเป็น Object ระดับบนสุด'
              : 'Root JSON must be an object.';
        });
        return;
      }
      final rawId = (decoded['hospital_id'] as String?)?.trim() ?? '';
      if (rawId.isEmpty) {
        setState(() {
          _validationError = isThai
              ? 'ต้องระบุฟิลด์ "hospital_id" ที่ไม่ว่างเปล่า'
              : 'Field "hospital_id" is required and cannot be empty.';
        });
        return;
      }

      final parsed = HospitalProfile.fromJson(decoded);
      HospitalProfileService.setActiveProfile(parsed);
      Navigator.of(context).pop(parsed);
    } catch (e) {
      setState(() {
        _validationError = isThai
            ? 'JSON ไม่ถูกต้อง: $e'
            : 'Invalid hospital profile JSON: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = HospitalProfileService.activeProfile;
    final liquidDrugCount = active.stockedConcentrations.oralLiquids.length;
    final ivDrugCount =
        active.stockedConcentrations.ivVialConcentrationsMgPerMl.length;
    final hadAddedCount = active.highAlertOverride.addedDrugIds.length;

    return AlertDialog(
      key: const Key('hospital_profile_config_dialog'),
      title: Row(
        children: [
          const Icon(
            Icons.local_hospital_rounded,
            color: AppTheme.primaryTeal,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isThai
                  ? 'ตั้งค่าโปรไฟล์โรงพยาบาล (Hospital Formulary & HAD)'
                  : 'Hospital Profile Configurator (Formulary & HAD)',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Active summary banner
              Container(
                key: const Key('hospital_profile_active_summary'),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTealSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryTealBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isThai
                          ? 'ใช้งานอยู่: ${active.hospitalNameTh} (${active.hospitalId})'
                          : 'Active: ${active.hospitalNameEn} (${active.hospitalId})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryTealDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isThai
                          ? 'HAD เพิ่มเติม: $hadAddedCount รายการ • ยาน้ำในคลัง: $liquidDrugCount รายการ • ยาฉีดในคลัง: $ivDrugCount รายการ'
                          : 'HAD added: $hadAddedCount • Stocked oral liquids: $liquidDrugCount • Stocked IV vials: $ivDrugCount',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Text(
                isThai
                    ? 'เลือกชุดตั้งค่าต้นแบบ (Quick Presets):'
                    : 'Quick Hospital Presets:',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    key: const Key('hospital_preset_standard'),
                    avatar: const Icon(Icons.verified_outlined, size: 16),
                    label: Text(
                      isThai
                          ? 'ค่าเริ่มต้นมาตรฐาน (ISMP 2024)'
                          : 'Standard Default (ISMP 2024)',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () =>
                        _selectPreset(HospitalProfile.standardDefault),
                  ),
                  ActionChip(
                    key: const Key('hospital_preset_regional_pilot'),
                    avatar: const Icon(Icons.science_outlined, size: 16),
                    label: Text(
                      isThai
                          ? 'รพ.ศูนย์นำร่อง (Pilot PTC Demo)'
                          : 'Regional Hospital Pilot (PTC Demo)',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _selectPreset(
                      HospitalProfileConfigDialog.regionalPilotPreset,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                isThai
                    ? 'กำหนดค่า JSON ของโรงพยาบาล (HospitalProfile Schema v1.0.0):'
                    : 'HospitalProfile JSON Configuration (Schema v1.0.0):',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('hospital_profile_json_input'),
                controller: _jsonCtrl,
                maxLines: 12,
                style: AppTheme.monoStyle(
                  fontSize: 11.5,
                  color: AppTheme.inkPrimary,
                  height: 1.35,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppTheme.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),

              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Container(
                  key: const Key('hospital_profile_validation_error'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.statusCriticalBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.statusCriticalBorder),
                  ),
                  child: Text(
                    _validationError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.statusCritical,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('hospital_profile_reset_button'),
          onPressed: _resetToDefault,
          child: Text(
            isThai ? 'คืนค่ามาตรฐาน' : 'Reset Default',
          ),
        ),
        TextButton(
          key: const Key('hospital_profile_cancel_button'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isThai ? 'ยกเลิก' : 'Cancel'),
        ),
        FilledButton.icon(
          key: const Key('hospital_profile_apply_button'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryTeal,
          ),
          onPressed: _applyJson,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(
            isThai ? 'บันทึกโปรไฟล์ รพ.' : 'Apply Hospital Profile',
          ),
        ),
      ],
    );
  }
}
