import 'dart:convert';

import '../domain/high_alert_registry.dart';
import 'oral_liquid_formulation.dart';

/// Configurable local hospital clinical guideline or nomogram link (WP-15).
class HospitalProtocolLink {
  final String id;
  final String titleEn;
  final String titleTh;
  final String category;
  final String url;
  final String? notes;

  const HospitalProtocolLink({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.category,
    required this.url,
    this.notes,
  });

  factory HospitalProtocolLink.fromJson(Map<String, dynamic> json) {
    return HospitalProtocolLink(
      id: (json['id'] ?? '').toString().trim(),
      titleEn: (json['title_en'] ?? '').toString(),
      titleTh: (json['title_th'] ?? '').toString(),
      category: (json['category'] ?? 'protocol').toString(),
      url: (json['url'] ?? '').toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title_en': titleEn,
        'title_th': titleTh,
        'category': category,
        'url': url,
        if (notes != null) 'notes': notes,
      };
}

/// Formulary concentrations actually stocked on a hospital's pharmacy shelf.
class StockedConcentrations {
  final Map<String, List<OralLiquidConcentration>> oralLiquids;
  final Map<String, double> ivVialConcentrationsMgPerMl;

  const StockedConcentrations({
    this.oralLiquids = const {},
    this.ivVialConcentrationsMgPerMl = const {},
  });

  static const StockedConcentrations empty = StockedConcentrations();

  factory StockedConcentrations.fromJson(Map<String, dynamic> json) {
    final parsedLiquids = <String, List<OralLiquidConcentration>>{};
    final rawLiquids = json['oral_liquids'];
    if (rawLiquids is Map) {
      rawLiquids.forEach((rawDrugId, rawList) {
        final drugKey = rawDrugId.toString().trim().toLowerCase();
        if (drugKey.isEmpty || rawList is! List) return;
        final items = <OralLiquidConcentration>[];
        for (final entry in rawList) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          final amountMg = (map['amount_mg'] as num?)?.toDouble();
          final perVolumeMl = (map['per_volume_ml'] as num?)?.toDouble() ?? 5.0;
          final label = (map['label'] ?? '').toString().trim();
          if (amountMg == null || amountMg <= 0 || perVolumeMl <= 0 || label.isEmpty) {
            continue;
          }
          items.add(
            OralLiquidConcentration(
              label: label,
              amountMg: amountMg,
              perVolumeMl: perVolumeMl,
              brandOrForm: map['brand_or_form']?.toString(),
              citation: map['citation']?.toString(),
              isDefault: map['is_default'] as bool? ?? false,
            ),
          );
        }
        if (items.isNotEmpty) {
          parsedLiquids[drugKey] = List.unmodifiable(items);
        }
      });
    }

    final parsedIv = <String, double>{};
    final rawIv = json['iv_vial_concentrations_mg_per_ml'];
    if (rawIv is Map) {
      rawIv.forEach((rawDrugId, rawVal) {
        final drugKey = rawDrugId.toString().trim().toLowerCase();
        final val = (rawVal as num?)?.toDouble();
        if (drugKey.isNotEmpty && val != null && val.isFinite && val > 0) {
          parsedIv[drugKey] = val;
        }
      });
    }

    return StockedConcentrations(
      oralLiquids: Map.unmodifiable(parsedLiquids),
      ivVialConcentrationsMgPerMl: Map.unmodifiable(parsedIv),
    );
  }

  Map<String, dynamic> toJson() => {
        'oral_liquids': {
          for (final e in oralLiquids.entries)
            e.key: [
              for (final c in e.value)
                {
                  'label': c.label,
                  'amount_mg': c.amountMg,
                  'per_volume_ml': c.perVolumeMl,
                  if (c.brandOrForm != null) 'brand_or_form': c.brandOrForm,
                  if (c.citation != null) 'citation': c.citation,
                  'is_default': c.isDefault,
                },
            ],
        },
        'iv_vial_concentrations_mg_per_ml': ivVialConcentrationsMgPerMl,
      };
}

/// Multi-hospital formulary & safety customization profile (WP-15).
class HospitalProfile {
  final String schemaVersion;
  final String hospitalId;
  final String hospitalNameEn;
  final String hospitalNameTh;
  final HighAlertOverride highAlertOverride;
  final StockedConcentrations stockedConcentrations;
  final List<HospitalProtocolLink> protocolLinks;

  const HospitalProfile({
    this.schemaVersion = '1.0.0',
    required this.hospitalId,
    required this.hospitalNameEn,
    required this.hospitalNameTh,
    this.highAlertOverride = const HighAlertOverride(),
    this.stockedConcentrations = StockedConcentrations.empty,
    this.protocolLinks = const [],
  });

  static const HospitalProfile standardDefault = HospitalProfile(
    schemaVersion: '1.0.0',
    hospitalId: 'default_standard_thai_hospital',
    hospitalNameEn: 'Standard Thai Hospital Baseline (ISMP 2024)',
    hospitalNameTh: 'ค่ามาตรฐานโรงพยาบาลไทย (ISMP 2024)',
  );

  bool get hasHighAlertOverrides =>
      highAlertOverride.addedDrugIds.isNotEmpty ||
      highAlertOverride.removedDrugIds.isNotEmpty ||
      highAlertOverride.routeOverrides.isNotEmpty;

  /// Returns stocked oral liquid concentrations for [drugId], or `null` if not
  /// overridden by this hospital.
  List<OralLiquidConcentration>? oralLiquidsForDrug(String drugId) {
    final key = drugId.trim().toLowerCase();
    final items = stockedConcentrations.oralLiquids[key];
    return (items == null || items.isEmpty) ? null : items;
  }

  /// Returns stocked IV vial reconstituted concentration (`mg/mL`) for [drugId],
  /// or `null` if not overridden by this hospital.
  double? ivConcentrationForDrug(String drugId) {
    final key = drugId.trim().toLowerCase();
    final conc = stockedConcentrations.ivVialConcentrationsMgPerMl[key];
    return (conc != null && conc.isFinite && conc > 0) ? conc : null;
  }

  factory HospitalProfile.fromJson(Map<String, dynamic> json) {
    final hadRaw = json['high_alert_overrides'];
    var added = <String>{};
    var removed = <String>{};
    var routeOverrides = <String, Set<String>>{};

    if (hadRaw is Map) {
      final hadMap = Map<String, dynamic>.from(hadRaw);
      final rawAdded = hadMap['added_drug_ids'];
      if (rawAdded is List) {
        added = rawAdded
            .map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();
      }
      final rawRemoved = hadMap['removed_drug_ids'];
      if (rawRemoved is List) {
        removed = rawRemoved
            .map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();
      }
      final rawRoutes = hadMap['route_overrides'];
      if (rawRoutes is Map) {
        rawRoutes.forEach((rawId, rawRouteList) {
          final id = rawId.toString().trim().toLowerCase();
          if (id.isEmpty || rawRouteList is! List) return;
          routeOverrides[id] = rawRouteList
              .map((r) => r.toString().trim())
              .where((r) => r.isNotEmpty)
              .toSet();
        });
      }
    }

    final rawStock = json['stocked_concentrations'];
    final stock = rawStock is Map
        ? StockedConcentrations.fromJson(Map<String, dynamic>.from(rawStock))
        : StockedConcentrations.empty;

    final rawProtocols = json['protocol_urls'];
    final protocols = rawProtocols is List
        ? rawProtocols
            .whereType<Map>()
            .map((m) => HospitalProtocolLink.fromJson(Map<String, dynamic>.from(m)))
            .toList(growable: false)
        : const <HospitalProtocolLink>[];

    return HospitalProfile(
      schemaVersion: (json['schema_version'] ?? '1.0.0').toString(),
      hospitalId: (json['hospital_id'] ?? 'custom_hospital').toString().trim(),
      hospitalNameEn: (json['hospital_name_en'] ?? 'Hospital Profile').toString(),
      hospitalNameTh: (json['hospital_name_th'] ?? 'ข้อมูลโรงพยาบาล').toString(),
      highAlertOverride: HighAlertOverride(
        addedDrugIds: Set.unmodifiable(added),
        removedDrugIds: Set.unmodifiable(removed),
        routeOverrides: {
          for (final e in routeOverrides.entries) e.key: Set.unmodifiable(e.value),
        },
      ),
      stockedConcentrations: stock,
      protocolLinks: List.unmodifiable(protocols),
    );
  }

  static HospitalProfile parseJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('Hospital profile JSON must be an object.');
    }
    return HospitalProfile.fromJson(Map<String, dynamic>.from(decoded));
  }

  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        'hospital_id': hospitalId,
        'hospital_name_en': hospitalNameEn,
        'hospital_name_th': hospitalNameTh,
        'high_alert_overrides': {
          'added_drug_ids': highAlertOverride.addedDrugIds.toList(),
          'removed_drug_ids': highAlertOverride.removedDrugIds.toList(),
          'route_overrides': {
            for (final e in highAlertOverride.routeOverrides.entries)
              e.key: e.value.toList(),
          },
        },
        'stocked_concentrations': stockedConcentrations.toJson(),
        'protocol_urls': [for (final p in protocolLinks) p.toJson()],
      };
}
