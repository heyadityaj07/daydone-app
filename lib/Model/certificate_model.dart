import 'package:get/get.dart';

class CertificateModel {
  final String id;
  final String certificateNumber;
  final String type;
  final String customerName;
  final String engineerName;
  final String createdDate;
  final String status; // 'Sent', 'Draft', 'Completed'

  CertificateModel({
    required this.id,
    required this.certificateNumber,
    required this.type,
    required this.customerName,
    required this.engineerName,
    required this.createdDate,
    required this.status,
  });

  CertificateModel copyWith({String? status}) {
    return CertificateModel(
      id: id,
      certificateNumber: certificateNumber,
      type: type,
      customerName: customerName,
      engineerName: engineerName,
      createdDate: createdDate,
      status: status ?? this.status,
    );
  }
}

// ── ApplianceDetail (Refactored from controller) ──────────────────────────────

class ApplianceDetail {
  ApplianceDetail({this.id}) {
    values['applianceSafeToUse'] = isSafeToUse.value.toString().obs;
    values['isApplianceFlued'] = isApplianceFlued.value.toString().obs;
    values['flueVisualInspection'] = flueVisualInspection.value.toString().obs;
    values['terminationSatisfactory'] =
        terminationSatisfactory.value.toString().obs;
    values['safetyDevicesOperating'] =
        safetyDevicesCorrect.value.toString().obs;
    values['ventilationSatisfactory'] =
        ventilationSatisfactory.value.toString().obs;
    values['warningNoticeIssued'] = warningNoticeIssued.value.toString().obs;
  }

  int? id;
  final Map<String, RxString> values = <String, RxString>{}.obs;

  // Keep these for backward compatibility with existing UI
  RxString get location => _getRx('location');
  RxString get applianceType {
    final rx = _getRx('applianceType');
    if (rx.value.isEmpty && values.containsKey('equipmentType')) {
      final eq = values['equipmentType']?.value ?? '';
      if (eq.isNotEmpty) rx.value = eq;
    }
    return rx;
  }
  RxString get equipmentType {
    final rx = _getRx('equipmentType');
    if (rx.value.isEmpty && values.containsKey('applianceType')) {
      final at = values['applianceType']?.value ?? '';
      if (at.isNotEmpty) rx.value = at;
    }
    return rx;
  }
  RxString get otherApplianceType => _getRx('otherApplianceType');
  RxString get make => _getRx('make');
  RxString get model => _getRx('model');
  RxString get serialNo => _getRx('serialNo');

  // Checks
  RxString get flueTypeAppropriate => _getRx('flueTypeAppropriate');
  RxString get ventilationAdequate => _getRx('ventilationAdequate');
  RxString get gasSupplySound => _getRx('gasSupplySound');
  RxString get electricalIsolationAvailable =>
      _getRx('electricalIsolationAvailable');
  RxString get plantroomClear => _getRx('plantroomClear');

  // Service Checks
  RxString get heatExchanger => _getRx('heatExchanger');
  RxString get gasValve => _getRx('gasValve');
  RxString get fan => _getRx('fan');
  RxString get burnerPilot => _getRx('burnerPilot');
  RxString get controlBox => _getRx('controlBox');
  RxString get safetyDevices => _getRx('safetyDevices');

  // Compatibility fields for the old sheet
  final isSafeToUse = true.obs;
  final isApplianceFlued = true.obs;
  final flueVisualInspection = true.obs;
  final terminationSatisfactory = true.obs;
  final safetyDevicesCorrect = true.obs;
  final ventilationSatisfactory = true.obs;
  final warningNoticeIssued = false.obs;

  final flueType = RxnString();
  final flueFlowTest = RxnString();
  final operatingPressure = "".obs;
  final co1 = "".obs;
  final co2_1 = "".obs;
  final ratio1 = "".obs;
  final co2 = "".obs;
  final co2_2 = "".obs;
  final ratio2 = "".obs;
  final co3 = "".obs;
  final co2_3 = "".obs;
  final ratio3 = "".obs;
  final defectsIdentified = "".obs;
  final actionTaken = "".obs;

  bool getBool(String fieldId, [bool? fallbackDefault]) {
    final v = values[fieldId]?.value;
    if (v != null && v.isNotEmpty) {
      final s = v.toLowerCase().trim();
      return s == 'true' || s == 'yes' || s == '1';
    }
    switch (fieldId) {
      case 'applianceSafeToUse':
        return isSafeToUse.value;
      case 'isApplianceFlued':
        return isApplianceFlued.value;
      case 'flueVisualInspection':
        return flueVisualInspection.value;
      case 'terminationSatisfactory':
        return terminationSatisfactory.value;
      case 'safetyDevicesOperating':
        return safetyDevicesCorrect.value;
      case 'ventilationSatisfactory':
        return ventilationSatisfactory.value;
      case 'warningNoticeIssued':
        return warningNoticeIssued.value;
      default:
        return fallbackDefault ?? false;
    }
  }

  void setBool(String fieldId, bool val) {
    if (!values.containsKey(fieldId)) {
      values[fieldId] = val.toString().obs;
    } else {
      values[fieldId]!.value = val.toString();
    }
    switch (fieldId) {
      case 'applianceSafeToUse':
        isSafeToUse.value = val;
        break;
      case 'isApplianceFlued':
        isApplianceFlued.value = val;
        break;
      case 'flueVisualInspection':
        flueVisualInspection.value = val;
        break;
      case 'terminationSatisfactory':
        terminationSatisfactory.value = val;
        break;
      case 'safetyDevicesOperating':
        safetyDevicesCorrect.value = val;
        break;
      case 'ventilationSatisfactory':
        ventilationSatisfactory.value = val;
        break;
      case 'warningNoticeIssued':
        warningNoticeIssued.value = val;
        break;
    }
  }

  RxString _getRx(String key) {
    if (!values.containsKey(key)) {
      values[key] = "".obs;
    }
    return values[key]!;
  }

  Map<String, dynamic> toMap() {
    id ??= DateTime.now().millisecondsSinceEpoch;

    // Helper to get string from values map or fallback
    String getVal(String key, [String fallback = '']) {
      final v = values[key]?.value;
      if (v != null && v.isNotEmpty) return v;
      return fallback;
    }

    dynamic parseNumOrString(String s) {
      final trimmed = s.trim();
      if (trimmed.isEmpty) return "";
      final n = num.tryParse(trimmed);
      return n ?? trimmed;
    }

    final String appType = getVal(
      'applianceType',
      getVal('equipmentType', applianceType.value),
    );
    final String opPress = getVal('operatingPressure', operatingPressure.value);
    final String c1Co = getVal('combustion1_co', co1.value);
    final String c1Co2 = getVal('combustion1_co2', co2_1.value);
    final String c1Ratio = getVal('combustion1_ratio', ratio1.value);
    final String c2Co = getVal('combustion2_co', co2.value);
    final String c2Co2 = getVal('combustion2_co2', co2_2.value);
    final String c2Ratio = getVal('combustion2_ratio', ratio2.value);
    final String c3Co = getVal('combustion3_co', co3.value);
    final String c3Co2 = getVal('combustion3_co2', co2_3.value);
    final String c3Ratio = getVal('combustion3_ratio', ratio3.value);

    final map = <String, dynamic>{
      'id': id,
      'applianceType': appType,
      'type': appType, // backend alias
      'equipmentType': getVal('equipmentType', appType),
      'location': getVal('location', location.value),
      'make': getVal('make', make.value),
      'model': getVal('model', model.value),
      'otherApplianceType': getVal('otherApplianceType', otherApplianceType.value),
      'serialNo': getVal('serialNo', serialNo.value),
      'fuelType': getVal('fuelType', 'natural_gas'),
      'flueType': getVal('flueType', flueType.value ?? ''),
      'flueFlowTest': getVal('flueFlowTest', flueFlowTest.value ?? ''),

      // Strict booleans
      'applianceSafeToUse': getBool('applianceSafeToUse', isSafeToUse.value),
      'isApplianceFlued': getBool('isApplianceFlued', isApplianceFlued.value),
      'flueVisualInspection': getBool('flueVisualInspection', flueVisualInspection.value),
      'terminationSatisfactory': getBool('terminationSatisfactory', terminationSatisfactory.value),
      'safetyDevicesOperating': getBool('safetyDevicesOperating', safetyDevicesCorrect.value),
      'ventilationSatisfactory': getBool('ventilationSatisfactory', ventilationSatisfactory.value),
      'warningNoticeIssued': getBool('warningNoticeIssued', warningNoticeIssued.value),

      // Operating pressure (number or string)
      'operatingPressure': parseNumOrString(opPress),

      // Combustion format matching backend
      'combustion1_co': parseNumOrString(c1Co),
      'combustion1_co2': parseNumOrString(c1Co2),
      'combustion1_ratio': parseNumOrString(c1Ratio),
      'combustion2_co': parseNumOrString(c2Co),
      'combustion2_co2': parseNumOrString(c2Co2),
      'combustion2_ratio': parseNumOrString(c2Ratio),
      'combustion3_co': parseNumOrString(c3Co),
      'combustion3_co2': parseNumOrString(c3Co2),
      'combustion3_ratio': parseNumOrString(c3Ratio),

      // Direct legacy aliases
      'co1': parseNumOrString(c1Co),
      'co2_1': parseNumOrString(c1Co2),
      'ratio1': parseNumOrString(c1Ratio),
      'co2': parseNumOrString(c2Co),
      'co2_2': parseNumOrString(c2Co2),
      'ratio2': parseNumOrString(c2Ratio),

      'defectsIdentified': getVal('defectsIdentified', defectsIdentified.value),
      'actionTaken': getVal('actionTaken', actionTaken.value),
      'showCombustionAnalysis': false,
      'heatInput': getVal('heatInput', ''),
      'otherType': getVal('otherType', ''),
    };

    // Merge any other dynamic values not explicitly mapped
    values.forEach((key, value) {
      if (!map.containsKey(key)) {
        final v = value.value.toLowerCase().trim();
        if (v == 'true') {
          map[key] = true;
        } else if (v == 'false') {
          map[key] = false;
        } else {
          map[key] = parseNumOrString(value.value);
        }
      }
    });

    return map;
  }

  factory ApplianceDetail.fromMap(Map<String, dynamic> data) {
    var app = ApplianceDetail(id: data['id'] is num ? (data['id'] as num).toInt() : null);
    bool parseBool(dynamic val, [bool def = true]) {
      if (val == null) return def;
      if (val is bool) return val;
      if (val is String) return val.toLowerCase() == 'true' || val.toLowerCase() == 'yes' || val == '1';
      return def;
    }

    String parseStr(dynamic val) {
      if (val == null) return '';
      return val.toString();
    }

    app.isSafeToUse.value = parseBool(data['applianceSafeToUse']);
    app.isApplianceFlued.value = parseBool(data['isApplianceFlued']);
    app.flueVisualInspection.value = parseBool(data['flueVisualInspection']);
    app.terminationSatisfactory.value = parseBool(
      data['terminationSatisfactory'],
    );
    app.safetyDevicesCorrect.value = parseBool(data['safetyDevicesOperating']);
    app.ventilationSatisfactory.value = parseBool(
      data['ventilationSatisfactory'],
    );
    app.warningNoticeIssued.value = parseBool(
      data['warningNoticeIssued'],
      false,
    );

    app.operatingPressure.value = parseStr(data['operatingPressure']);
    app.co1.value = parseStr(data['combustion1_co'] ?? data['co1']);
    app.co2_1.value = parseStr(data['combustion1_co2'] ?? data['co2_1']);
    app.ratio1.value = parseStr(data['combustion1_ratio'] ?? data['ratio1']);
    app.co2.value = parseStr(data['combustion2_co'] ?? data['co2']);
    app.co2_2.value = parseStr(data['combustion2_co2'] ?? data['co2_2']);
    app.ratio2.value = parseStr(data['combustion2_ratio'] ?? data['ratio2']);
    app.co3.value = parseStr(data['combustion3_co']);
    app.co2_3.value = parseStr(data['combustion3_co2']);
    app.ratio3.value = parseStr(data['combustion3_ratio']);

    app.defectsIdentified.value = parseStr(data['defectsIdentified']);
    app.actionTaken.value = parseStr(data['actionTaken']);

    data.forEach((key, value) {
      if (value is String) {
        app._getRx(key).value = value;
      } else if (value is bool) {
        app.setBool(key, value);
      } else if (value is num) {
        app._getRx(key).value = value.toString();
      }
    });

    // Explicitly populate commonly used form keys in values map so UI binds them
    app._getRx('operatingPressure').value = app.operatingPressure.value;
    app._getRx('combustion1_co').value = app.co1.value;
    app._getRx('combustion1_co2').value = app.co2_1.value;
    app._getRx('combustion1_ratio').value = app.ratio1.value;
    app._getRx('combustion2_co').value = app.co2.value;
    app._getRx('combustion2_co2').value = app.co2_2.value;
    app._getRx('combustion2_ratio').value = app.ratio2.value;
    app._getRx('combustion3_co').value = app.co3.value;
    app._getRx('combustion3_co2').value = app.co2_3.value;
    app._getRx('combustion3_ratio').value = app.ratio3.value;
    app._getRx('defectsIdentified').value = app.defectsIdentified.value;
    app._getRx('actionTaken').value = app.actionTaken.value;
    if (data['applianceType'] != null ||
        data['type'] != null ||
        data['equipmentType'] != null) {
      final t = parseStr(
        data['equipmentType'] ?? data['applianceType'] ?? data['type'],
      );
      if (t.isNotEmpty) {
        app._getRx('applianceType').value = t;
        app._getRx('equipmentType').value =
            parseStr(data['equipmentType'] ?? t);
      }
    }
    if (data['location'] != null) {
      app._getRx('location').value = parseStr(data['location']);
    }
    if (data['make'] != null) {
      app._getRx('make').value = parseStr(data['make']);
    }
    if (data['model'] != null) {
      app._getRx('model').value = parseStr(data['model']);
    }

    app.setBool('applianceSafeToUse', app.isSafeToUse.value);
    app.setBool('isApplianceFlued', app.isApplianceFlued.value);
    app.setBool('flueVisualInspection', app.flueVisualInspection.value);
    app.setBool('terminationSatisfactory', app.terminationSatisfactory.value);
    app.setBool('safetyDevicesOperating', app.safetyDevicesCorrect.value);
    app.setBool('ventilationSatisfactory', app.ventilationSatisfactory.value);
    app.setBool('warningNoticeIssued', app.warningNoticeIssued.value);

    return app;
  }
}
