import 'dart:convert';

/// Result of sanitizing free text or prompts before export or network transit.
class PiiSanitizeResult {
  final String sanitizedText;
  final bool hadPiiRedacted;
  final List<String> redactionCategories;

  const PiiSanitizeResult({
    required this.sanitizedText,
    required this.hadPiiRedacted,
    this.redactionCategories = const [],
  });
}

/// Pure PDPA / Zero-PII sanitizer and pseudonymizer (WP-15).
///
/// Strips Thai/English patient names, HN, 13-digit national IDs, and phone
/// numbers before audit exports or any outbound AI prompt leaves the device.
class PiiSanitizer {
  const PiiSanitizer._();

  static const String redactedToken = '[REDACTED_PII]';

  static const Set<String> sensitiveInputKeys = {
    'patientname',
    'patient_name',
    'name',
    'fullname',
    'full_name',
    'hn',
    'hospitalnumber',
    'hospital_number',
    'cid',
    'nationalid',
    'national_id',
    'phone',
    'telephone',
    'mobile',
    'address',
    'dob',
    'birthdate',
  };

  static final RegExp _hnRegex = RegExp(
    r'\bHN\s*[:#=\-]?\s*[A-Za-z0-9\-/]{3,}\b',
    caseSensitive: false,
  );
  static final RegExp _thaiCidRegex = RegExp(
    r'\b\d-\d{4}-\d{5}-\d{2}-\d\b|\b\d{13}\b',
  );
  static final RegExp _thaiPhoneRegex = RegExp(
    r'\b0[689]\d[- ]?\d{3}[- ]?\d{4}\b',
  );
  static final RegExp _labeledNameRegex = RegExp(
    r'(?:ชื่อผู้ป่วย|ชื่อ-สกุล|ชื่อ|patient\s*name)\s*[:=]\s*[^\n,;]+',
    caseSensitive: false,
  );
  static final RegExp _thaiTitleNameRegex = RegExp(
    r'(?:^|(?<=[\s,;:(\[]))(?:นาย|นางสาว|นาง|ด\.ช\.|ด\.ญ\.)\s*[ก-๙A-Za-z]+(?:\s+[ก-๙A-Za-z]+)?',
  );

  /// Deterministically pseudonymizes [rawPatientId] using 32-bit FNV-1a.
  /// Never echoes raw HN or identifiable strings.
  static String pseudonymizePatientId(String? rawPatientId) {
    final trimmed = rawPatientId?.trim() ?? '';
    if (trimmed.isEmpty) return 'ANON-NONE';

    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(trimmed)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 'ANON-${hash.toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  /// Redacts direct patient identifiers from free text without altering
  /// clinical dosing facts (`15 kg`, `CrCl 45 mL/min`, `Amoxicillin 500 mg`).
  static PiiSanitizeResult sanitizePromptText(
    String text, {
    String? activePatientName,
    String? activeHospitalNumber,
  }) {
    var result = text;
    final categories = <String>{};

    final trimmedName = activePatientName?.trim() ?? '';
    if (trimmedName.length >= 2) {
      final nameRe = RegExp(RegExp.escape(trimmedName), caseSensitive: false);
      if (nameRe.hasMatch(result)) {
        categories.add('active_patient_name');
        result = result.replaceAll(nameRe, redactedToken);
      }
    }

    final trimmedHn = activeHospitalNumber?.trim() ?? '';
    if (trimmedHn.length >= 2) {
      final hnRe = RegExp(RegExp.escape(trimmedHn), caseSensitive: false);
      if (hnRe.hasMatch(result)) {
        categories.add('active_hospital_number');
        result = result.replaceAll(hnRe, redactedToken);
      }
    }

    final rules = <({String category, RegExp regex})>[
      (category: 'hn', regex: _hnRegex),
      (category: 'thai_cid', regex: _thaiCidRegex),
      (category: 'thai_phone', regex: _thaiPhoneRegex),
      (category: 'labeled_name', regex: _labeledNameRegex),
      (category: 'thai_title_name', regex: _thaiTitleNameRegex),
    ];

    for (final rule in rules) {
      if (rule.regex.hasMatch(result)) {
        categories.add(rule.category);
        result = result.replaceAll(rule.regex, redactedToken);
      }
    }

    return PiiSanitizeResult(
      sanitizedText: result,
      hadPiiRedacted: categories.isNotEmpty,
      redactionCategories: List.unmodifiable(categories),
    );
  }

  /// Recursively drops sensitive identifier keys and sanitizes string values
  /// while preserving numeric/boolean/null clinical values (`weightKg`, etc.).
  static Map<String, dynamic> sanitizeMap(Map<String, dynamic> input) {
    final cleaned = <String, dynamic>{};
    input.forEach((key, value) {
      if (sensitiveInputKeys.contains(key.trim().toLowerCase())) {
        return;
      }
      cleaned[key] = _sanitizeValue(value);
    });
    return cleaned;
  }

  static dynamic _sanitizeValue(dynamic value) {
    if (value is String) {
      return sanitizePromptText(value).sanitizedText;
    }
    if (value is Map) {
      return sanitizeMap(Map<String, dynamic>.from(value));
    }
    if (value is List) {
      return value.map(_sanitizeValue).toList();
    }
    return value;
  }
}
