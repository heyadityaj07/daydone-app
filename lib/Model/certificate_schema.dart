import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Field Type Enum
// ─────────────────────────────────────────────────────────────────────────────
enum FieldType {
  text,
  number,
  textarea,
  dropdown,
  date,
  time,
  toggle,
  checkboxGroup,
  sicDropdown,
  businessTypeDropdown,
  jobSelect,
  wasteSelect,
}

// ─────────────────────────────────────────────────────────────────────────────
// CertificateField
// ─────────────────────────────────────────────────────────────────────────────
class CertificateField {
  final String id;
  final String label;
  final FieldType type;
  final bool required;
  final bool readOnly;
  final String? placeholder;
  final String? unitSuffix;
  final List<Map<String, dynamic>>? options;
  final Map<String, dynamic>? showIf;
  final bool fullWidth;
  final bool disabled;
  final String? triggers; // which ConditionalSection id this field triggers
  final String? fieldNumber; // e.g. '#1'
  final dynamic defaultValue;
  final String? autoPopulate;

  const CertificateField({
    required this.id,
    required this.label,
    required this.type,
    this.required = false,
    this.readOnly = false,
    this.placeholder,
    this.unitSuffix,
    this.options,
    this.showIf,
    this.fullWidth = false,
    this.disabled = false,
    this.triggers,
    this.fieldNumber,
    this.defaultValue,
    this.autoPopulate,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// CertificateSection  (regular sections + repeater subsections)
// ─────────────────────────────────────────────────────────────────────────────
class CertificateSection {
  final String id;
  final String title;
  final IconData? icon;
  final List<CertificateField> fields;

  const CertificateSection({
    required this.id,
    required this.title,
    this.icon,
    required this.fields,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// ConditionalSection  (shown/hidden by a toggle/dropdown field value)
// ─────────────────────────────────────────────────────────────────────────────
class ConditionalSection {
  final String id;
  final String title;
  final String triggeredBy; // field id whose value drives visibility
  final dynamic triggerValue; // value that makes it visible
  final List<CertificateField> fields;
  final IconData? icon;

  const ConditionalSection({
    required this.id,
    required this.title,
    required this.triggeredBy,
    required this.triggerValue,
    required this.fields,
    this.icon,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// CertificateRepeater
// ─────────────────────────────────────────────────────────────────────────────
class CertificateRepeater {
  final String id;
  final String title;
  final List<CertificateField>? fields; // flat repeater (e.g. circuits)
  final List<CertificateSection>?
  subsections; // multi-section repeater (e.g. appliances)
  final int minItems;
  final int maxItems;

  const CertificateRepeater({
    required this.id,
    required this.title,
    this.fields,
    this.subsections,
    this.minItems = 0,
    this.maxItems = 10,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// CertificateSchema
// ─────────────────────────────────────────────────────────────────────────────
class CertificateSchema {
  final String id;
  final String name;
  final bool legalRequirement;
  final List<CertificateSection>? sections;
  final List<ConditionalSection>? conditionalSections;
  final List<CertificateRepeater>? repeaters;
  final List<CertificateSection>? sectionsAfterRepeaters;

  const CertificateSchema({
    required this.id,
    required this.name,
    this.legalRequirement = false,
    this.sections,
    this.conditionalSections,
    this.repeaters,
    this.sectionsAfterRepeaters,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared option lists (flattened from JS optgroups)
// ─────────────────────────────────────────────────────────────────────────────
const _applianceTypeOptions = [
  // Boilers
  {'value': 'combi_boiler', 'label': 'Combi Boiler'},
  {'value': 'system_boiler', 'label': 'System Boiler'},
  {'value': 'regular_boiler', 'label': 'Regular (Heat-Only) Boiler'},
  // Cooking
  {'value': 'gas_cooker', 'label': 'Gas Cooker'},
  {'value': 'gas_hob', 'label': 'Gas Hob'},
  {'value': 'gas_oven', 'label': 'Gas Oven'},
  // Fires & Heating
  {'value': 'gas_fire', 'label': 'Gas Fire'},
  {'value': 'gas_warm_air_unit', 'label': 'Warm Air Unit'},
  {'value': 'gas_space_heater', 'label': 'Gas Space Heater'},
  // Water
  {'value': 'gas_water_heater', 'label': 'Gas Water Heater'},
  {'value': 'other', 'label': 'Other (specify)'},
];

const _yesNoNaOptions = [
  {'value': 'yes', 'label': 'Yes'},
  {'value': 'no', 'label': 'No'},
  {'value': 'na', 'label': 'N/A'},
];

const _circuitTypeOptions = [
  {'value': 'lighting', 'label': 'Lighting'},
  {'value': 'ring_final', 'label': 'Ring Final (Sockets)'},
  {'value': 'radial_sockets', 'label': 'Radial Sockets'},
  {'value': 'cooker', 'label': 'Cooker'},
  {'value': 'shower', 'label': 'Shower'},
  {'value': 'immersion_heater', 'label': 'Immersion Heater'},
  {'value': 'heating', 'label': 'Heating'},
  {'value': 'smoke_fire_alarms', 'label': 'Smoke/Fire Alarms'},
  {'value': 'garage_outbuilding', 'label': 'Garage/Outbuilding'},
  {'value': 'ev_charger', 'label': 'EV Charger'},
  {'value': 'solar_pv', 'label': 'Solar PV'},
  {'value': 'other', 'label': 'Other'},
];

const _protectiveDeviceOptions = [
  {'value': 'mcb', 'label': 'MCB'},
  {'value': 'rcbo', 'label': 'RCBO'},
  {'value': 'rcd', 'label': 'RCD'},
  {'value': 'fuse', 'label': 'Fuse'},
  {'value': 'mccb', 'label': 'MCCB'},
  {'value': 'other', 'label': 'Other'},
];

const _observationClassificationOptions = [
  {'value': 'none', 'label': 'None'},
  {'value': 'c1', 'label': 'C1 – Danger Present'},
  {'value': 'c2', 'label': 'C2 – Potentially Dangerous'},
  {'value': 'c3', 'label': 'C3 – Improvement Recommended'},
  {'value': 'fi', 'label': 'FI – Further Investigation'},
];

// showIf helper for appliance-type-based flue fields (shared by cp12 & service)
// Mirrors: notIn cooking types AND (not 'other' OR isFlued)
const _fluedApplianceShowIf = {
  'conditions': [
    {
      'field': 'applianceType',
      'notIn': ['gas_cooker', 'gas_hob', 'gas_oven'],
    },
    {
      'operator': 'OR',
      'conditions': [
        {
          'field': 'applianceType',
          'notIn': ['other'],
        },
        {'field': 'isApplianceFlued', 'value': true},
      ],
    },
  ],
};

// ─────────────────────────────────────────────────────────────────────────────
// Schema Provider
// ─────────────────────────────────────────────────────────────────────────────
class CertificateSchemaProvider {
  static CertificateSchema getSchema(String type) {
    switch (type.toLowerCase()) {
      case 'cp12':
        return _cp12();
      case 'service':
        return _service();
      case 'breakdown':
        return _breakdown();
      case 'warning':
        return _warning();
      case 'eic':
        return _eic();
      case 'eicr':
        return _eicr();
      case 'meiwc':
        return _meiwc();
      case 'pat':
        return _pat();
      case 'risk':
        return _risk();
      case 'wastetransfer':
        return _wasteTransfer();
      default:
        return _cp12();
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 1. CP12 - Landlord Gas Safety Record
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _cp12() => const CertificateSchema(
    id: 'cp12',
    name: 'CP12 – Landlord Gas Safety Record',
    legalRequirement: true,
    sections: [
      CertificateSection(
        id: 'property',
        title: 'Property Details',
        icon: Icons.home_work_outlined,
        fields: [
          CertificateField(
            id: 'hasLandlord',
            label: 'Does property have a landlord',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
            triggers: 'landlordDetails',
          ),
          CertificateField(
            id: 'nextInspectionDate',
            label: 'Next Inspection Due Date',
            type: FieldType.date,
            required: true,
          ),
        ],
      ),
    ],
    conditionalSections: [
      ConditionalSection(
        id: 'landlordDetails',
        title: 'Landlord Details',
        triggeredBy: 'hasLandlord',
        triggerValue: true,
        icon: Icons.person_outline,
        fields: [
          CertificateField(
            id: 'landlordName',
            label: 'Landlord Name',
            type: FieldType.text,
            required: true,
            placeholder: 'Full name or company name',
          ),
          CertificateField(
            id: 'landlordAddress',
            label: 'Landlord Address',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Full address',
          ),
          CertificateField(
            id: 'landlordContactNumber',
            label: 'Landlord Contact Number',
            type: FieldType.text,
            placeholder: '07700 900123',
          ),
          CertificateField(
            id: 'tenantName',
            label: 'Tenant Name',
            type: FieldType.text,
            placeholder: 'Current tenant',
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'appliances',
        title: 'Appliance Details',
        minItems: 1,
        maxItems: 20,
        subsections: [
          CertificateSection(
            id: 'basicDetails',
            title: 'Appliance Details',
            fields: [
              CertificateField(
                id: 'applianceSafeToUse',
                label: 'Appliance Safe to Use',
                type: FieldType.toggle,
                required: true,
                fieldNumber: '#1',
              ),
              CertificateField(
                id: 'location',
                label: 'Location',
                type: FieldType.text,
                required: true,
                placeholder: 'e.g., Kitchen, Cupboard',
                fieldNumber: '#2',
              ),
              CertificateField(
                id: 'applianceType',
                label: 'Appliance Type',
                type: FieldType.dropdown,
                required: true,
                fieldNumber: '#3',
                options: _applianceTypeOptions,
              ),
              CertificateField(
                id: 'fuelType',
                label: 'Fuel Type',
                type: FieldType.dropdown,
                required: true,
                fieldNumber: '#3b',
                options: [
                  {'value': 'natural_gas', 'label': 'Natural Gas'},
                  {'value': 'lpg', 'label': 'LPG'},
                  {'value': 'oil', 'label': 'Oil'},
                  {'value': 'other', 'label': 'Other'},
                ],
              ),
              CertificateField(
                id: 'otherApplianceType',
                label: 'Specify Other Appliance',
                type: FieldType.text,
                required: true,
                fullWidth: true,
                fieldNumber: '#3a',
                showIf: {'field': 'applianceType', 'value': 'other'},
              ),
              CertificateField(
                id: 'isApplianceFlued',
                label: 'Is this appliance flued?',
                type: FieldType.toggle,
                required: true,
                showIf: {'field': 'applianceType', 'value': 'other'},
              ),
              CertificateField(
                id: 'make',
                label: 'Make',
                type: FieldType.text,
                required: true,
                fieldNumber: '#4',
              ),
              CertificateField(
                id: 'model',
                label: 'Model',
                type: FieldType.text,
                fieldNumber: '#5',
              ),
              CertificateField(
                id: 'flueType',
                label: 'Flue Type',
                type: FieldType.dropdown,
                required: true,
                fieldNumber: '#6',
                showIf: _fluedApplianceShowIf,
                options: [
                  {'value': 'RS-FF', 'label': 'Room Sealed, Fan Flue'},
                  {'value': 'RS-BF', 'label': 'Room Sealed, Balanced Flue'},
                  {'value': 'OF', 'label': 'Open Flue'},
                  {'value': 'FL', 'label': 'Flueless'},
                ],
              ),
              CertificateField(
                id: 'flueFlowTest',
                label: 'Flue Flow Test',
                type: FieldType.dropdown,
                required: true,
                fieldNumber: '#8',
                showIf: _fluedApplianceShowIf,
                options: [
                  {'value': 'pass', 'label': 'Pass'},
                  {'value': 'fail', 'label': 'Fail'},
                  {'value': 'na', 'label': 'N/A'},
                ],
              ),
              CertificateField(
                id: 'safetyDevicesOperating',
                label: 'Safety Devices Operating Correctly',
                type: FieldType.toggle,
                required: true,
                fullWidth: true,
                fieldNumber: '#9',
              ),
              CertificateField(
                id: 'ventilationSatisfactory',
                label: 'Ventilation Satisfactory',
                type: FieldType.toggle,
                required: true,
                fullWidth: true,
                fieldNumber: '#10',
              ),
              CertificateField(
                id: 'operatingPressure',
                label: 'Operating Pressure (mbars and/or kW/h)',
                type: FieldType.text,
                required: true,
                placeholder: '20mbar or 24kW',
                fieldNumber: '#11',
              ),
            ],
          ),
          CertificateSection(
            id: 'combustionAnalysis',
            title: 'Combustion Analysis',
            fields: [
              CertificateField(
                id: 'combustion1_co',
                label: 'CO (1st Reading)',
                type: FieldType.number,
                unitSuffix: 'ppm',
                fieldNumber: '#12',
              ),
              CertificateField(
                id: 'combustion1_co2',
                label: 'CO₂ (1st Reading)',
                type: FieldType.number,
                unitSuffix: '%',
                fieldNumber: '#13',
              ),
              CertificateField(
                id: 'combustion1_ratio',
                label: 'Ratio (1st Reading)',
                type: FieldType.number,
                fieldNumber: '#14',
              ),
              CertificateField(
                id: 'combustion2_co',
                label: 'CO (2nd Reading)',
                type: FieldType.number,
                unitSuffix: 'ppm',
                fieldNumber: '#15',
              ),
              CertificateField(
                id: 'combustion2_co2',
                label: 'CO₂ (2nd Reading)',
                type: FieldType.number,
                unitSuffix: '%',
                fieldNumber: '#16',
              ),
              CertificateField(
                id: 'combustion2_ratio',
                label: 'Ratio (2nd Reading)',
                type: FieldType.number,
                fieldNumber: '#17',
              ),
              CertificateField(
                id: 'combustion3_co',
                label: 'CO (3rd Reading)',
                type: FieldType.number,
                unitSuffix: 'ppm',
                fieldNumber: '#18',
              ),
              CertificateField(
                id: 'combustion3_co2',
                label: 'CO₂ (3rd Reading)',
                type: FieldType.number,
                unitSuffix: '%',
                fieldNumber: '#19',
              ),
              CertificateField(
                id: 'combustion3_ratio',
                label: 'Ratio (3rd Reading)',
                type: FieldType.number,
                fieldNumber: '#20',
              ),
            ],
          ),
          CertificateSection(
            id: 'defectsRemedial',
            title: 'Defects & Remedial Actions',
            fields: [
              CertificateField(
                id: 'defectsIdentified',
                label: 'Defects Identified',
                type: FieldType.textarea,
                fullWidth: true,
                placeholder: 'Describe any defects found',
                fieldNumber: '#21',
              ),
              CertificateField(
                id: 'actionTaken',
                label: 'Action Taken',
                type: FieldType.textarea,
                fullWidth: true,
                placeholder: 'Remedial action taken',
                fieldNumber: '#22',
              ),
              CertificateField(
                id: 'warningNoticeIssued',
                label: 'Warning Notice Issued',
                type: FieldType.toggle,
                fieldNumber: '#23',
              ),
            ],
          ),
        ],
      ),
    ],
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'gasSafetyChecks',
        title: 'Gas Safety Checks',
        icon: Icons.check_circle_outline,
        fields: [
          CertificateField(
            id: 'gasTightnessTestValue',
            label: 'Gas tightness test value',
            type: FieldType.number,
            required: true,
            unitSuffix: 'mbar',
            placeholder: '21',
            fieldNumber: '#24',
          ),
          CertificateField(
            id: 'ttFinalValue',
            label: 'TT Final Value',
            type: FieldType.number,
            required: true,
            unitSuffix: 'mbar',
            placeholder: '20',
            fieldNumber: '#25',
          ),
          CertificateField(
            id: 'satisfactoryGasTightnessTest',
            label: 'Satisfactory gas tightness test',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
            fieldNumber: '#26',
          ),
          CertificateField(
            id: 'installationPipeworkSatisfactory',
            label: 'Installation pipework visually satisfactory',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
            fieldNumber: '#27',
          ),
          CertificateField(
            id: 'emergencyControlAccessible',
            label: 'Emergency control accessible',
            type: FieldType.toggle,
            required: true,
            fieldNumber: '#28',
          ),
          CertificateField(
            id: 'mainProtectiveBonding',
            label:
                'Main protective equipotential bonding present & satisfactory',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
            fieldNumber: '#29',
          ),
        ],
      ),
      CertificateSection(
        id: 'general',
        title: 'General',
        icon: Icons.info_outline,
        fields: [
          CertificateField(
            id: 'coAlarmPresent',
            label: 'CO Alarm Present?',
            type: FieldType.toggle,
            required: true,
            fieldNumber: '#30',
          ),
          CertificateField(
            id: 'coAlarmWorking',
            label: 'CO Alarm Working?',
            type: FieldType.toggle,
            fieldNumber: '#31',
          ),
          CertificateField(
            id: 'coAlarmInDate',
            label: 'CO Alarm In Date?',
            type: FieldType.toggle,
            fieldNumber: '#32',
          ),
          CertificateField(
            id: 'smokeAlarmPresent',
            label: 'Smoke Alarm Present?',
            type: FieldType.toggle,
            required: true,
            fieldNumber: '#33',
          ),
          CertificateField(
            id: 'smokeAlarmWorking',
            label: 'Smoke Alarm Working?',
            type: FieldType.toggle,
            fieldNumber: '#34',
          ),
        ],
      ),
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
            fieldNumber: '#35',
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            fieldNumber: '#36',
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 2. SERVICE - Gas Appliance Service / Maintenance
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _service() => const CertificateSchema(
    id: 'service',
    name: 'Gas Service / Maintenance Record',
    legalRequirement: false,
    sections: [
      CertificateSection(
        id: 'service',
        title: 'Service Details',
        icon: Icons.build_circle_outlined,
        fields: [
          CertificateField(
            id: 'serviceType',
            label: 'Type of Work',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'service', 'label': 'Service / Maintenance'},
              {'value': 'repair', 'label': 'Repair'},
              {'value': 'installation', 'label': 'Installation'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'gasTightnessTest',
            label: 'Gas Tightness Test Carried Out',
            type: FieldType.toggle,
            required: true,
          ),
          CertificateField(
            id: 'gasTightnessResult',
            label: 'Gas Tightness Result',
            type: FieldType.dropdown,
            showIf: {'field': 'gasTightnessTest', 'value': true},
            options: [
              {'value': 'pass', 'label': 'Pass'},
              {'value': 'fail', 'label': 'Fail'},
            ],
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'appliances',
        title: 'Appliance Details',
        minItems: 1,
        maxItems: 5,
        subsections: [
          CertificateSection(
            id: 'basicDetails',
            title: 'Appliance Details',
            fields: [
              CertificateField(
                id: 'location',
                label: 'Location',
                type: FieldType.text,
                required: true,
              ),
              CertificateField(
                id: 'applianceType',
                label: 'Type',
                type: FieldType.dropdown,
                required: true,
                options: _applianceTypeOptions,
              ),
              CertificateField(
                id: 'fuelType',
                label: 'Fuel Type',
                type: FieldType.dropdown,
                required: true,
                options: [
                  {'value': 'natural_gas', 'label': 'Natural Gas'},
                  {'value': 'lpg', 'label': 'LPG'},
                  {'value': 'oil', 'label': 'Oil'},
                  {'value': 'other', 'label': 'Other'},
                ],
              ),
              CertificateField(
                id: 'otherApplianceType',
                label: 'Specify Other Appliance',
                type: FieldType.text,
                required: true,
                fullWidth: true,
                showIf: {'field': 'applianceType', 'value': 'other'},
              ),
              CertificateField(
                id: 'isApplianceFlued',
                label: 'Is this appliance flued?',
                type: FieldType.toggle,
                required: true,
                showIf: {'field': 'applianceType', 'value': 'other'},
              ),
              CertificateField(
                id: 'make',
                label: 'Make',
                type: FieldType.text,
                required: true,
              ),
              CertificateField(
                id: 'model',
                label: 'Model',
                type: FieldType.text,
              ),
              CertificateField(
                id: 'serialNo',
                label: 'Serial Number',
                type: FieldType.text,
                fullWidth: true,
              ),
            ],
          ),
          CertificateSection(
            id: 'preliminaryChecks',
            title: 'Preliminary Service Checks',
            fields: [
              CertificateField(
                id: 'flueTypeAppropriate',
                label: 'Flue type appropriate',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
                showIf: _fluedApplianceShowIf,
              ),
              CertificateField(
                id: 'ventilationAdequate',
                label: 'Ventilation adequate',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'gasSupplySound',
                label: 'Gas supply sound',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'electricalIsolationAvailable',
                label: 'Electrical isolation available',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'plantroomClear',
                label: 'Plantroom clear',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
            ],
          ),
          CertificateSection(
            id: 'serviceChecks',
            title: 'Service Checks',
            fields: [
              CertificateField(
                id: 'heatExchanger',
                label: 'Heat exchanger',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'gasValve',
                label: 'Gas valve',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'fan',
                label: 'Fan',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'burnerPilot',
                label: 'Burner/pilot',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'controlBox',
                label: 'Control box',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'safetyDevices',
                label: 'Safety devices',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
            ],
          ),
          CertificateSection(
            id: 'serviceOperations',
            title: 'Service Operations',
            fields: [
              CertificateField(
                id: 'burnerCleaned',
                label: 'Burner cleaned',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'pilotCleaned',
                label: 'Pilot cleaned/adjusted',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'heatExchangerCleaned',
                label: 'Heat exchanger cleaned',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'interlocksTested',
                label: 'Interlocks tested',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
              CertificateField(
                id: 'combustionChecked',
                label: 'Combustion checked',
                type: FieldType.dropdown,
                options: _yesNoNaOptions,
              ),
            ],
          ),
          CertificateSection(
            id: 'technicalSpecs',
            title: 'Technical Specifications',
            fields: [
              CertificateField(
                id: 'showCombustionAnalysis',
                label: 'Add Combustion Analysis',
                type: FieldType.toggle,
                fullWidth: true,
              ),
              CertificateField(
                id: 'operatingPressure',
                label: 'Operating Pressure (mbar)',
                type: FieldType.number,
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'heatInput',
                label: 'Heat Input (kW)',
                type: FieldType.number,
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
            ],
          ),
          CertificateSection(
            id: 'combustionAnalysis',
            title: 'Combustion Analysis',
            fields: [
              CertificateField(
                id: 'co1',
                label: 'CO (1st Reading)',
                type: FieldType.number,
                unitSuffix: 'ppm',
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'co2_1',
                label: 'CO₂ (1st Reading)',
                type: FieldType.number,
                unitSuffix: '%',
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'ratio1',
                label: 'Ratio (1st Reading)',
                type: FieldType.number,
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'co2',
                label: 'CO (2nd Reading)',
                type: FieldType.number,
                unitSuffix: 'ppm',
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'co2_2',
                label: 'CO₂ (2nd Reading)',
                type: FieldType.number,
                unitSuffix: '%',
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
              CertificateField(
                id: 'ratio2',
                label: 'Ratio (2nd Reading)',
                type: FieldType.number,
                showIf: {'field': 'showCombustionAnalysis', 'value': true},
              ),
            ],
          ),
        ],
      ),
      CertificateRepeater(
        id: 'safetyChecks',
        title: 'Safety Checks',
        minItems: 0,
        maxItems: 15,
        fields: [
          CertificateField(
            id: 'checkItem',
            label: 'Inspection Item',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'ventilation', 'label': 'Ventilation'},
              {'value': 'flue_termination', 'label': 'Flue Termination'},
              {'value': 'flue_flow', 'label': 'Flue Flow Test'},
              {'value': 'spillage', 'label': 'Spillage Test'},
              {'value': 'safety_device', 'label': 'Safety Device(s)'},
            ],
          ),
          CertificateField(
            id: 'status',
            label: 'Status',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'satisfactory', 'label': 'Satisfactory'},
              {'value': 'not_satisfactory', 'label': 'Not Satisfactory'},
              {'value': 'na', 'label': 'N/A'},
            ],
          ),
          CertificateField(
            id: 'remedialAction',
            label: 'Remedial Action / Notes',
            type: FieldType.text,
            fullWidth: true,
            showIf: {'field': 'status', 'value': 'not_satisfactory'},
          ),
        ],
      ),
    ],
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 3. BREAKDOWN - Gas Breakdown Report
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _breakdown() => const CertificateSchema(
    id: 'breakdown',
    name: 'Gas Breakdown Report',
    legalRequirement: false,
    sections: [
      CertificateSection(
        id: 'callout',
        title: 'Call-Out Details',
        icon: Icons.warning_amber_outlined,
        fields: [
          CertificateField(
            id: 'reportedIssue',
            label: 'Customer Reported Issue',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'What did the customer report?',
          ),
          CertificateField(
            id: 'faultFound',
            label: 'Fault Identified',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'What fault did you identify?',
          ),
          CertificateField(
            id: 'causeOfFault',
            label: 'Cause of Fault',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'wear_tear', 'label': 'Wear & Tear'},
              {'value': 'component_failure', 'label': 'Component Failure'},
              {'value': 'poor_maintenance', 'label': 'Poor Maintenance'},
              {'value': 'installation_fault', 'label': 'Installation Fault'},
              {'value': 'external_damage', 'label': 'External Damage'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
        ],
      ),
      CertificateSection(
        id: 'appliance',
        title: 'Appliance Details',
        icon: Icons.device_hub_outlined,
        fields: [
          CertificateField(
            id: 'applianceType',
            label: 'Appliance Type',
            type: FieldType.text,
          ),
          CertificateField(
            id: 'manufacturer',
            label: 'Manufacturer',
            type: FieldType.text,
          ),
          CertificateField(id: 'model', label: 'Model', type: FieldType.text),
          CertificateField(
            id: 'serialNumber',
            label: 'Serial Number',
            type: FieldType.text,
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
          ),
        ],
      ),
      CertificateSection(
        id: 'work',
        title: 'Work Carried Out',
        icon: Icons.construction_outlined,
        fields: [
          CertificateField(
            id: 'diagnosticWork',
            label: 'Diagnostic Work Performed',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe diagnostic steps taken',
          ),
          CertificateField(
            id: 'repairsCompleted',
            label: 'Repairs Completed',
            type: FieldType.toggle,
            required: true,
          ),
          CertificateField(
            id: 'partsFitted',
            label: 'Parts Required / Fitted',
            type: FieldType.textarea,
            fullWidth: true,
            placeholder: 'List parts used',
          ),
        ],
      ),
      CertificateSection(
        id: 'safety',
        title: 'Safety Status',
        icon: Icons.shield_outlined,
        fields: [
          CertificateField(
            id: 'applianceSafe',
            label: 'Appliance Safe to Leave Operational',
            type: FieldType.toggle,
            required: true,
            triggers: 'unsafeAppliance',
          ),
        ],
      ),
    ],
    conditionalSections: [
      ConditionalSection(
        id: 'unsafeAppliance',
        title: 'Unsafe Appliance Details',
        triggeredBy: 'applianceSafe',
        triggerValue: false,
        icon: Icons.dangerous_outlined,
        fields: [
          CertificateField(
            id: 'classification',
            label: 'Safety Classification',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'id', 'label': 'ID – Immediately Dangerous'},
              {'value': 'ar', 'label': 'AR – At Risk'},
              {'value': 'ncs', 'label': 'NCS – Not to Current Standards'},
            ],
          ),
          CertificateField(
            id: 'applianceDisconnected',
            label: 'Appliance Disconnected',
            type: FieldType.toggle,
            required: true,
          ),
          CertificateField(
            id: 'warningNoticeIssued',
            label: 'Warning Notice Issued',
            type: FieldType.toggle,
            required: true,
          ),
        ],
      ),
    ],
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 4. WARNING - Gas Warning / Defect Notice
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _warning() => const CertificateSchema(
    id: 'warning',
    name: 'Gas Warning / Defect Notice',
    legalRequirement: false,
    sections: [
      CertificateSection(
        id: 'appliance',
        title: 'Appliance / Installation',
        icon: Icons.device_hub_outlined,
        fields: [
          CertificateField(
            id: 'applianceType',
            label: 'Appliance Type',
            type: FieldType.dropdown,
            options: _applianceTypeOptions,
          ),
          CertificateField(
            id: 'otherApplianceType',
            label: 'Specify Other Appliance',
            type: FieldType.text,
            fullWidth: true,
            showIf: {'field': 'applianceType', 'value': 'other'},
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
          ),
          CertificateField(
            id: 'make',
            label: 'Manufacturer',
            type: FieldType.text,
          ),
          CertificateField(id: 'model', label: 'Model', type: FieldType.text),
          CertificateField(
            id: 'serialNo',
            label: 'Serial Number',
            type: FieldType.number,
          ),
        ],
      ),
      CertificateSection(
        id: 'classification',
        title: 'Safety Classification',
        icon: Icons.gpp_bad_outlined,
        fields: [
          CertificateField(
            id: 'defectClassification',
            label: 'Classification',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'safe', 'label': 'Appliance Safe'},
              {'value': 'id', 'label': 'ID – Immediately Dangerous'},
              {'value': 'ar', 'label': 'AR – At Risk'},
              {'value': 'ncs', 'label': 'NCS – Not to Current Standards'},
            ],
          ),
          CertificateField(
            id: 'defectDescription',
            label: 'Description of Defect',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the defect in detail',
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'regulationBreached',
            label: 'Regulation Breached (optional)',
            type: FieldType.text,
            placeholder: 'e.g., BS 5440-2:2009',
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'applianceIsolated',
            label: 'Appliance Isolated',
            type: FieldType.toggle,
            required: true,
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'gasSupplyDisconnected',
            label: 'Gas Supply Disconnected',
            type: FieldType.toggle,
            required: true,
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'notDisconnectedExplanation',
            label: 'Explain why not disconnected',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            showIf: {
              'operator': 'AND',
              'conditions': [
                {'field': 'gasSupplyDisconnected', 'value': false},
                {'field': 'defectClassification', 'value': 'id'},
              ],
            },
          ),
          CertificateField(
            id: 'warningLabelsApplied',
            label: 'Warning Labels Applied',
            type: FieldType.toggle,
            required: true,
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'customerInformed',
            label: 'Customer Informed of Risk',
            type: FieldType.toggle,
            required: true,
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'customerRefusedDisconnection',
            label: 'Customer Refused Disconnection',
            type: FieldType.toggle,
            showIf: {
              'field': 'defectClassification',
              'notIn': ['safe'],
            },
          ),
          CertificateField(
            id: 'customerRefusalDetails',
            label: 'Details of refusal / action taken',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            showIf: {'field': 'customerRefusedDisconnection', 'value': true},
          ),
        ],
      ),
    ],
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 5. EIC - Electrical Installation Certificate
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _eic() => CertificateSchema(
    id: 'eic',
    name: 'Electrical Installation Certificate (EIC)',
    legalRequirement: true,
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      const CertificateSection(
        id: 'certificateDetails',
        title: 'Certificate Details',
        icon: Icons.article_outlined,
        fields: [
          CertificateField(
            id: 'typeOfWork',
            label: 'Type of Work Carried Out',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherWorkDetails',
            options: [
              {'value': 'new_installation', 'label': 'New installation'},
              {
                'value': 'addition',
                'label': 'Addition to existing installation',
              },
              {
                'value': 'alteration',
                'label': 'Alteration to existing installation',
              },
              {
                'value': 'consumer_unit_replacement',
                'label': 'Consumer unit replacement',
              },
              {'value': 'other', 'label': 'Other'},
            ],
          ),
        ],
      ),
      const CertificateSection(
        id: 'installationDetails',
        title: 'Installation Details',
        icon: Icons.electrical_services_outlined,
        fields: [
          CertificateField(
            id: 'typeOfInstallation',
            label: 'Type of Installation',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherInstallationTypeDetails',
            options: [
              {'value': 'domestic', 'label': 'Domestic'},
              {'value': 'commercial', 'label': 'Commercial'},
              {'value': 'industrial', 'label': 'Industrial'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'workDescription',
            label: 'Description of Installation',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'e.g. Full rewire of 3-bed dwelling',
          ),
          CertificateField(
            id: 'extentOfWork',
            label: 'Extent of Installation Covered by This Certificate',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder:
                'e.g. Ground floor circuits and new consumer unit only',
          ),
          CertificateField(
            id: 'estimatedAge',
            label: 'Estimated age of installation',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'numberOfCircuits',
            label: 'Number of circuits',
            type: FieldType.number,
            required: true,
          ),
          CertificateField(
            id: 'supplyType',
            label: 'Supply type',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      const CertificateSection(
        id: 'supplyCharacteristicsAndEarthing',
        title: 'Supply Characteristics & Earthing',
        icon: Icons.bolt_outlined,
        fields: [
          CertificateField(
            id: 'earthingArrangement',
            label: 'Earthing Arrangement',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'tn-c-s', 'label': 'TN-C-S'},
              {'value': 'tn-s', 'label': 'TN-S'},
              {'value': 'tt', 'label': 'TT'},
              {'value': 'it', 'label': 'IT'},
              {'value': 'unknown', 'label': 'Unknown'},
            ],
          ),
          CertificateField(
            id: 'supplyProtectiveDevice',
            label: 'Supply Protective Device',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherSupplyProtectiveDevice',
            options: [
              {'value': 'bs88-2', 'label': 'BS 88-2 Fuse'},
              {'value': 'bs1361', 'label': 'BS 1361 Fuse'},
              {'value': 'mcb', 'label': 'MCB'},
              {'value': 'rcd', 'label': 'RCD'},
              {'value': 'rcbo', 'label': 'RCBO'},
              {'value': 'mccb', 'label': 'MCCB'},
              {'value': 'acb', 'label': 'ACB (for commercial sites)'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'otherSupplyProtectiveDevice',
            label: 'Specify Other Device',
            type: FieldType.text,
            required: true,
            showIf: {'field': 'supplyProtectiveDevice', 'value': 'other'},
          ),
          CertificateField(
            id: 'bsEnStandard',
            label: 'BS/EN Standard',
            type: FieldType.text,
            required: true,
            placeholder: 'e.g. BS 88, BS 1361',
          ),
          CertificateField(
            id: 'ratedCurrent',
            label: 'Rated Current (A)',
            type: FieldType.number,
            required: true,
            placeholder: 'e.g. 60, 80, 100',
          ),
        ],
      ),
      const CertificateSection(
        id: 'liveConductors',
        title: 'Live Conductors',
        icon: Icons.electrical_services_outlined,
        fields: [
          CertificateField(
            id: 'currentType',
            label: 'Current Type',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'ac', 'label': 'AC'},
              {'value': 'dc', 'label': 'DC'},
            ],
          ),
          CertificateField(
            id: 'numberOfLiveConductors',
            label: 'Number & Type of Live Conductors',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherLiveConductors',
            options: [
              {'value': 'single-phase_2-wire', 'label': 'Single-phase, 2-wire'},
              {'value': 'single-phase_3-wire', 'label': 'Single-phase, 3-wire'},
              {'value': 'three-phase_4-wire', 'label': 'Three-phase, 4-wire'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'otherLiveConductors',
            label: 'Specify Other',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'numberOfLiveConductors', 'value': 'other'},
          ),
        ],
      ),
      const CertificateSection(
        id: 'supplyPolarity',
        title: 'Supply Polarity',
        icon: Icons.compare_arrows_outlined,
        fields: [
          CertificateField(
            id: 'supplyPolarityConfirmed',
            label: 'Supply Polarity Confirmed',
            type: FieldType.toggle,
            required: true,
          ),
        ],
      ),
      const CertificateSection(
        id: 'natureOfSupplyParameters',
        title: 'Nature of Supply Parameters',
        icon: Icons.settings_input_antenna,
        fields: [
          CertificateField(
            id: 'nominalVoltage',
            label: 'Nominal Voltage U/Uo (V)',
            type: FieldType.number,
            required: true,
            defaultValue: 230,
          ),
          CertificateField(
            id: 'nominalFrequency',
            label: 'Nominal Frequency (Hz)',
            type: FieldType.number,
            required: true,
            defaultValue: 50,
          ),
          CertificateField(
            id: 'prospectiveFaultCurrent',
            label: 'Prospective Fault Current (kA)',
            type: FieldType.number,
            required: true,
            placeholder: 'e.g. 6 / 16 / 25',
          ),
          CertificateField(
            id: 'externalEarthLoopImpedance',
            label: 'External Earth Fault Loop Impedance Ze (Ω)',
            type: FieldType.number,
            required: true,
          ),
          CertificateField(
            id: 'numberOfSupplies',
            label: 'Number of Supplies',
            type: FieldType.number,
            required: true,
            defaultValue: 1,
          ),
          CertificateField(
            id: 'otherSourcesPresent',
            label: 'Other Sources of Supply Present',
            type: FieldType.toggle,
            required: true,
            triggers: 'otherSourcesDetails',
          ),
          CertificateField(
            id: 'otherSourcesDetails',
            label: 'Source Details',
            type: FieldType.text,
            showIf: {'field': 'otherSourcesPresent', 'value': true},
          ),
        ],
      ),
      CertificateSection(
        id: 'overallAssessment',
        title: 'Overall Assessment',
        icon: Icons.assessment_outlined,
        fields: const [
          CertificateField(
            id: 'overallCondition',
            label: 'Overall Condition of Installation',
            type: FieldType.text,
            required: true,
            disabled: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'assessmentSummary',
            label: 'Assessment Summary',
            type: FieldType.textarea,
            required: true,
            disabled: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'recommendedRetest',
            label: 'Recommended Retest Interval (Months)',
            type: FieldType.number,
            required: true,
            placeholder: 'e.g. 12, 24, 36',
          ),
          CertificateField(
            id: 'nextInspectionDate',
            label: 'Next Inspection Due',
            type: FieldType.date,
            required: true,
          ),
        ],
      ),
    ],
    conditionalSections: const [
      ConditionalSection(
        id: 'otherWorkDetails',
        title: 'Other Work Type Details',
        triggeredBy: 'typeOfWork',
        triggerValue: 'other',
        fields: [
          CertificateField(
            id: 'otherWorkDescription',
            label: 'Specify Other Work',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'otherInstallationTypeDetails',
        title: 'Other Installation Type Details',
        triggeredBy: 'typeOfInstallation',
        triggerValue: 'other',
        fields: [
          CertificateField(
            id: 'otherInstallationType',
            label: 'Specify Other Installation Type',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'distributionBoards',
        title: 'Distribution Board',
        minItems: 1,
        maxItems: 10,
        fields: const [
          CertificateField(
            id: 'dbName',
            label: 'Distribution Board / Consumer Unit Reference',
            type: FieldType.text,
            required: true,
            placeholder: 'e.g. DB1, Main CU',
            fullWidth: true,
          ),
          CertificateField(
            id: 'dbLocation',
            label: 'Location',
            type: FieldType.text,
            required: true,
            placeholder: 'e.g. Under stairs',
          ),
          CertificateField(
            id: 'dbType',
            label: 'Board Type',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'metal', 'label': 'Metal'},
              {'value': 'plastic', 'label': 'Plastic'},
              {'value': 'ip_rated', 'label': 'IP Rated'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'dbZe',
            label: 'External Earth Loop Impedance (Ze) at Board (Ω)',
            type: FieldType.number,
          ),
          CertificateField(
            id: 'dbPfc',
            label: 'Prospective Fault Current (Pfc) at Board (kA)',
            type: FieldType.number,
          ),
        ],
      ),
      CertificateRepeater(
        id: 'circuits',
        title: 'Circuits Tested',
        minItems: 1,
        maxItems: 50,
        fields: const [
          CertificateField(
            id: 'circuitType',
            label: 'Circuit Type',
            type: FieldType.dropdown,
            required: true,
            options: _circuitTypeOptions,
          ),
          CertificateField(
            id: 'otherCircuitType',
            label: 'Specify Other Circuit Type',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'circuitType', 'value': 'other'},
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
            required: true,
            placeholder: 'e.g. Upstairs lighting',
          ),
          CertificateField(
            id: 'protectiveDevice',
            label: 'Protective Device',
            type: FieldType.dropdown,
            required: true,
            options: _protectiveDeviceOptions,
          ),
          CertificateField(
            id: 'otherProtectiveDevice',
            label: 'Specify Other Protective Device',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'protectiveDevice', 'value': 'other'},
          ),
          CertificateField(
            id: 'protectiveDeviceRating',
            label: 'Protective Device Rating (A)',
            type: FieldType.number,
            placeholder: 'e.g. 6, 16, 32, 40',
          ),
          CertificateField(
            id: 'testResult',
            label: 'Test Result',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'satisfactory', 'label': 'Satisfactory'},
              {'value': 'unsatisfactory', 'label': 'Unsatisfactory'},
              {'value': 'not_tested', 'label': 'Not Tested'},
            ],
          ),
          CertificateField(
            id: 'observationClassification',
            label: 'Observation Classification',
            type: FieldType.dropdown,
            required: true,
            options: _observationClassificationOptions,
          ),
          CertificateField(
            id: 'observations',
            label: 'Observations',
            type: FieldType.text,
            fullWidth: true,
            placeholder: 'Describe defects, limitations, or notes…',
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 6. EICR - Electrical Installation Condition Report
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _eicr() => const CertificateSchema(
    id: 'eicr',
    name: 'Electrical Installation Condition Report (EICR)',
    legalRequirement: true,
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      CertificateSection(
        id: 'reasonForReport',
        title: 'Reason for Producing Report',
        icon: Icons.help_outline,
        fields: [
          CertificateField(
            id: 'reason',
            label: 'Reason for Producing Report',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'periodic', 'label': 'Periodic inspection'},
              {'value': 'occupancy', 'label': 'Change of occupancy'},
              {'value': 'insurance', 'label': 'Insurance requirement'},
              {'value': 'landlord', 'label': 'Landlord safety check'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'otherReason',
            label: 'Specify Other Reason',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'reason', 'value': 'other'},
          ),
        ],
      ),
      CertificateSection(
        id: 'installationSubject',
        title: 'Details of Installation',
        icon: Icons.electrical_services_outlined,
        fields: [
          CertificateField(
            id: 'typeOfPremises',
            label: 'Type of Premises',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'domestic', 'label': 'Domestic'},
              {'value': 'commercial', 'label': 'Commercial'},
              {'value': 'industrial', 'label': 'Industrial'},
            ],
          ),
          CertificateField(
            id: 'estimatedAge',
            label: 'Estimated age of installation',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'numberOfCircuits',
            label: 'Number of circuits',
            type: FieldType.number,
            required: true,
          ),
          CertificateField(
            id: 'supplyType',
            label: 'Supply type',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      CertificateSection(
        id: 'supplyCharacteristics',
        title: 'Supply Characteristics',
        icon: Icons.bolt_outlined,
        fields: [
          CertificateField(
            id: 'earthingArrangement',
            label: 'Earthing Arrangement',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'tn-c-s', 'label': 'TN-C-S'},
              {'value': 'tn-s', 'label': 'TN-S'},
              {'value': 'tt', 'label': 'TT'},
              {'value': 'it', 'label': 'IT'},
              {'value': 'unknown', 'label': 'Unknown'},
            ],
          ),
          CertificateField(
            id: 'supplyProtectiveDevice',
            label: 'Supply Protective Device (BS/EN)',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherSupplyProtectiveDevice',
            options: [
              {'value': 'bs88-2', 'label': 'BS 88-2 Fuse'},
              {'value': 'bs1361', 'label': 'BS 1361 Fuse'},
              {'value': 'mcb', 'label': 'MCB'},
              {'value': 'rcd', 'label': 'RCD'},
              {'value': 'rcbo', 'label': 'RCBO'},
              {'value': 'mccb', 'label': 'MCCB'},
              {'value': 'acb', 'label': 'ACB'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'otherSupplyProtectiveDevice',
            label: 'Specify Other Device',
            type: FieldType.text,
            required: true,
            showIf: {'field': 'supplyProtectiveDevice', 'value': 'other'},
          ),
          CertificateField(
            id: 'ratedCurrent',
            label: 'Rated Current (A)',
            type: FieldType.number,
            required: true,
            placeholder: 'e.g. 60, 80, 100',
          ),
          CertificateField(
            id: 'numberOfLiveConductors',
            label: 'Number & Type of Live Conductors',
            type: FieldType.dropdown,
            required: true,
            triggers: 'otherLiveConductors',
            options: [
              {'value': 'single-phase_2-wire', 'label': 'Single-phase, 2-wire'},
              {'value': 'single-phase_3-wire', 'label': 'Single-phase, 3-wire'},
              {'value': 'three-phase_4-wire', 'label': 'Three-phase, 4-wire'},
              {'value': 'other', 'label': 'Other'},
            ],
          ),
          CertificateField(
            id: 'otherLiveConductors',
            label: 'Specify Other',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'numberOfLiveConductors', 'value': 'other'},
          ),
          CertificateField(
            id: 'nominalVoltage',
            label: 'Nominal Voltage (V)',
            type: FieldType.number,
            required: true,
            defaultValue: 230,
          ),
          CertificateField(
            id: 'nominalFrequency',
            label: 'Nominal Frequency (Hz)',
            type: FieldType.number,
            required: true,
            defaultValue: 50,
          ),
          CertificateField(
            id: 'prospectiveFaultCurrent',
            label: 'Prospective Fault Current (kA)',
            type: FieldType.number,
          ),
        ],
      ),
      CertificateSection(
        id: 'assessment',
        title: 'Overall Assessment',
        icon: Icons.assessment_outlined,
        fields: [
          CertificateField(
            id: 'overallCondition',
            label: 'Overall Condition of Installation',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'satisfactory', 'label': '🟢 Satisfactory'},
              {'value': 'unsatisfactory', 'label': '🔴 Unsatisfactory'},
            ],
          ),
          CertificateField(
            id: 'assessmentSummary',
            label: 'Assessment Summary',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'recommendedRetest',
            label: 'Recommended Retest Interval (Months)',
            type: FieldType.number,
            required: true,
            placeholder: 'e.g. 12, 24, 36',
          ),
          CertificateField(
            id: 'nextInspectionDate',
            label: 'Next Inspection Due',
            type: FieldType.date,
            required: true,
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'circuits',
        title: 'Circuits Tested',
        minItems: 1,
        maxItems: 50,
        fields: [
          CertificateField(
            id: 'circuitType',
            label: 'Circuit Type',
            type: FieldType.dropdown,
            required: true,
            options: _circuitTypeOptions,
          ),
          CertificateField(
            id: 'otherCircuitType',
            label: 'Specify Other Circuit Type',
            type: FieldType.text,
            required: true,
            fullWidth: true,
            showIf: {'field': 'circuitType', 'value': 'other'},
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
            required: true,
            placeholder: 'e.g. Upstairs lighting',
          ),
          CertificateField(
            id: 'protectiveDevice',
            label: 'Protective Device',
            type: FieldType.dropdown,
            required: true,
            options: _protectiveDeviceOptions,
          ),
          CertificateField(
            id: 'otherProtectiveDevice',
            label: 'Specify Other',
            type: FieldType.text,
            fullWidth: true,
            showIf: {'field': 'protectiveDevice', 'value': 'other'},
          ),
          CertificateField(
            id: 'protectiveDeviceRating',
            label: 'Rating (A)',
            type: FieldType.number,
            placeholder: 'e.g. 6, 16, 32, 40',
          ),
          CertificateField(
            id: 'testResult',
            label: 'Test Result',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'satisfactory', 'label': 'Satisfactory'},
              {'value': 'unsatisfactory', 'label': 'Unsatisfactory'},
              {'value': 'not_tested', 'label': 'Not Tested'},
            ],
          ),
          CertificateField(
            id: 'observationClassification',
            label: 'Observation Classification',
            type: FieldType.dropdown,
            required: true,
            options: _observationClassificationOptions,
          ),
          CertificateField(
            id: 'observations',
            label: 'Observations',
            type: FieldType.text,
            fullWidth: true,
            placeholder: 'Describe defects, limitations, or notes…',
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 7. MEIWC - Minor Electrical Works Certificate
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _meiwc() => const CertificateSchema(
    id: 'meiwc',
    name: 'Minor Electrical Installation Works Certificate',
    legalRequirement: false,
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      CertificateSection(
        id: 'installation',
        title: 'Installation Details',
        icon: Icons.electrical_services_outlined,
        fields: [
          CertificateField(
            id: 'workDescription',
            label: 'Description of Minor Works',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the electrical work performed',
          ),
          CertificateField(
            id: 'locationOfWork',
            label: 'Location of Work',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'circuitModified',
            label: 'Circuit Modified/Extended',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      CertificateSection(
        id: 'testing',
        title: 'Testing & Inspection',
        icon: Icons.science_outlined,
        fields: [
          CertificateField(
            id: 'earthContinuity',
            label: 'Earth Continuity Test Result',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'insulationResistance',
            label: 'Insulation Resistance (MΩ)',
            type: FieldType.number,
            required: true,
          ),
          CertificateField(
            id: 'polarityCorrect',
            label: 'Polarity Correct',
            type: FieldType.toggle,
            required: true,
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 8. PAT Testing
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _pat() => const CertificateSchema(
    id: 'pat',
    name: 'PAT Testing Certificate',
    legalRequirement: false,
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      CertificateSection(
        id: 'testing',
        title: 'Testing Details',
        icon: Icons.electrical_services_outlined,
        fields: [
          CertificateField(
            id: 'testStandard',
            label: 'Test Standard',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'bs7671', 'label': 'BS 7671'},
              {'value': 'iec60364', 'label': 'IEC 60364'},
            ],
          ),
          CertificateField(
            id: 'testEnvironment',
            label: 'Test Environment',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'office', 'label': 'Office'},
              {'value': 'industrial', 'label': 'Industrial'},
              {'value': 'residential', 'label': 'Residential'},
              {'value': 'commercial', 'label': 'Commercial'},
            ],
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'appliances',
        title: 'Tested Appliance',
        minItems: 1,
        maxItems: 100,
        fields: [
          CertificateField(
            id: 'equipmentType',
            label: 'Equipment Type',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'assetNumber',
            label: 'Asset/ID Number',
            type: FieldType.number,
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'testResult',
            label: 'Test Result',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'pass', 'label': 'Pass'},
              {'value': 'fail', 'label': 'Fail'},
              {'value': 'requires_retest', 'label': 'Requires Retest'},
            ],
          ),
          CertificateField(
            id: 'nextTestDue',
            label: 'Next Test Due',
            type: FieldType.date,
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 9. RISK - Risk Assessment
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _risk() => const CertificateSchema(
    id: 'risk',
    name: 'Risk Assessment Report',
    legalRequirement: false,

    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      CertificateSection(
        id: 'assessment',
        title: 'Assessment Details',
        icon: Icons.assessment_outlined,
        fields: [
          CertificateField(
            id: 'assessmentScope',
            label: 'Scope of Assessment',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe what was assessed',
          ),
          CertificateField(
            id: 'assessmentMethod',
            label: 'Assessment Method',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'visual', 'label': 'Visual Inspection'},
              {'value': 'comprehensive', 'label': 'Comprehensive Assessment'},
              {'value': 'testing', 'label': 'With Testing'},
            ],
          ),
        ],
      ),
    ],
    repeaters: [
      CertificateRepeater(
        id: 'hazards',
        title: 'Identified Hazard',
        minItems: 0,
        maxItems: 50,
        fields: [
          CertificateField(
            id: 'hazardDescription',
            label: 'Hazard Description',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the identified hazard',
          ),
          CertificateField(
            id: 'location',
            label: 'Location',
            type: FieldType.text,
            required: true,
            placeholder: 'Where is this hazard located?',
          ),
          CertificateField(
            id: 'riskLevel',
            label: 'Risk Level',
            type: FieldType.dropdown,
            required: true,
            options: [
              {'value': 'critical', 'label': 'Critical'},
              {'value': 'high', 'label': 'High'},
              {'value': 'medium', 'label': 'Medium'},
              {'value': 'low', 'label': 'Low'},
            ],
          ),
          CertificateField(
            id: 'controlMeasures',
            label: 'Control Measures',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'What should be done to control this risk?',
          ),
        ],
      ),
    ],
  );

  // ──────────────────────────────────────────────────────────────────────────
  // 10. Waste Transfer Note
  // ──────────────────────────────────────────────────────────────────────────
  static CertificateSchema _wasteTransfer() => const CertificateSchema(
    id: 'wasteTransfer',
    name: 'Waste Transfer Note',
    legalRequirement: true,
    sectionsAfterRepeaters: [
      CertificateSection(
        id: 'furtherWork',
        title: 'Further Work',
        icon: Icons.build_outlined,
        fields: [
          CertificateField(
            id: 'remedialWorkRequired',
            label: 'Remedial work required',
            type: FieldType.toggle,
            required: true,
            fullWidth: true,
          ),
          CertificateField(
            id: 'furtherWorkDetails',
            label: 'Details of further work required',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the work that needs to be done',
            showIf: {'field': 'remedialWorkRequired', 'value': true},
          ),
        ],
      ),
    ],
    sections: [
      CertificateSection(
        id: 'sectionOne',
        title: 'Description of Waste',
        icon: Icons.delete_outline,
        fields: [
          CertificateField(
            id: 'wasteDescription',
            label: 'Description of the waste being transferred',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'Describe the waste in detail',
          ),
          CertificateField(
            id: 'ewcCodes',
            label: 'List of Waste / EWC code(s)',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'e.g., 20 01 01 (paper and cardboard)',
          ),
          CertificateField(
            id: 'containerType',
            label: 'How is the waste contained?',
            type: FieldType.checkboxGroup,
            fullWidth: true,
            options: [
              {'value': 'loose', 'label': 'Loose'},
              {'value': 'sacks', 'label': 'Sacks'},
              {'value': 'skip', 'label': 'Skip'},
              {'value': 'drum', 'label': 'Drum'},
            ],
          ),
          CertificateField(
            id: 'wasteQuantity',
            label: 'How much waste?',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
            placeholder: 'e.g., 10 sacks, approx 200kg',
          ),
        ],
      ),
      CertificateSection(
        id: 'sectionTwo',
        title: 'Current Holder of the Waste (Transferor)',
        icon: Icons.business_outlined,
        fields: [
          CertificateField(
            id: 'dutyToApplyWasteHierarchy',
            label:
                'I confirm I have fulfilled my duty to apply the waste hierarchy (Reg 12, Waste Regulations 2011)',
            type: FieldType.toggle,
            fullWidth: true,
          ),
          CertificateField(
            id: 'transferorFullName',
            label: 'Full Name',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'customer.name',
            fullWidth: true,
          ),
          CertificateField(
            id: 'transferorCompanyAddress',
            label: 'Company name and address',
            type: FieldType.textarea,
            required: true,
            readOnly: true,
            autoPopulate: 'customer.address',
            fullWidth: true,
          ),
          CertificateField(
            id: 'transferorPostcode',
            label: 'Postcode',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'customer.postcode',
          ),
          CertificateField(
            id: 'sicCode',
            label: 'SIC Code (2007)',
            type: FieldType.sicDropdown,
            required: true,
          ),
          CertificateField(
            id: 'unitaryName',
            label: 'Name of your unitary',
            type: FieldType.text,
            placeholder: 'Enter unitary authority name',
          ),
          CertificateField(
            id: 'isWasteProducer',
            label: 'Are you the producer of the waste?',
            type: FieldType.toggle,
          ),
          CertificateField(
            id: 'isWasteImporter',
            label: 'Are you the importer of the waste?',
            type: FieldType.toggle,
          ),
          CertificateField(
            id: 'isLocalAuthority',
            label: 'Are you the local authority?',
            type: FieldType.toggle,
          ),
          CertificateField(
            id: 'isPermitHolder',
            label: 'Holder of an environmental permit?',
            type: FieldType.toggle,
            triggers: 'transferorPermitDetails',
          ),
          CertificateField(
            id: 'isWasteExemptionRegistered',
            label: 'Registered Waste Exemption?',
            type: FieldType.toggle,
            triggers: 'transferorWasteExemption',
          ),
          CertificateField(
            id: 'isRegisteredCarrier',
            label: 'A registered waste carrier, broker or dealer?',
            type: FieldType.toggle,
            triggers: 'transferorCarrierDetails',
          ),
        ],
      ),
      CertificateSection(
        id: 'sectionThree',
        title: 'Person Collecting the Waste (Transferee)',
        icon: Icons.local_shipping_outlined,
        fields: [
          CertificateField(
            id: 'transfereeFullName',
            label: 'Full Name',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'business.name',
            fullWidth: true,
          ),
          CertificateField(
            id: 'transfereeCompanyAddress',
            label: 'Company name and address',
            type: FieldType.textarea,
            required: true,
            readOnly: true,
            autoPopulate: 'business.address',
            fullWidth: true,
          ),
          CertificateField(
            id: 'transfereePostcode',
            label: 'Postcode',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'business.postcode',
          ),
          CertificateField(
            id: 'transfereeIsLocalAuthority',
            label: 'Are you the local authority?',
            type: FieldType.toggle,
          ),
          CertificateField(
            id: 'transfereeIsPermitHolder',
            label: 'Holder of an environmental permit?',
            type: FieldType.toggle,
            triggers: 'transfereePermitDetails',
          ),
          CertificateField(
            id: 'transfereeIsWasteExemptionRegistered',
            label: 'Registered Waste Exemption?',
            type: FieldType.toggle,
            triggers: 'transfereeWasteExemption',
          ),
          CertificateField(
            id: 'transfereeIsRegisteredCarrier',
            label: 'A registered waste carrier, broker or dealer?',
            type: FieldType.toggle,
            triggers: 'transfereeCarrierDetails',
          ),
        ],
      ),
      CertificateSection(
        id: 'sectionFour',
        title: 'Transfer Collection Details',
        icon: Icons.place_outlined,
        fields: [
          CertificateField(
            id: 'employeeName',
            label: 'Employee Name',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'employee.name',
          ),
          CertificateField(
            id: 'transferAddress',
            label: 'Address of transfer / collection',
            type: FieldType.textarea,
            required: true,
            readOnly: true,
            autoPopulate: 'customer.address',
            fullWidth: true,
          ),
          CertificateField(
            id: 'transferPostcode',
            label: 'Postcode',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'customer.postcode',
          ),
          CertificateField(
            id: 'transferDate',
            label: 'Date Of Transfer',
            type: FieldType.date,
            required: true,
            autoPopulate: 'current.date',
          ),
          CertificateField(
            id: 'hasBroker',
            label: 'Is there a broker or dealer who arranged this transfer?',
            type: FieldType.toggle,
            triggers: 'brokerDetails',
          ),
        ],
      ),
    ],
    conditionalSections: [
      ConditionalSection(
        id: 'transferorPermitDetails',
        title: 'Transferor Environmental Permit Details',
        triggeredBy: 'isPermitHolder',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transferorPermitNumber',
            label: 'Permit Number',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'transferorPermitIssuedBy',
            label: 'Issued By',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'transferorWasteExemption',
        title: 'Transferor Waste Exemption Details',
        triggeredBy: 'isWasteExemptionRegistered',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transferorExemptionDetails',
            label: 'Details, including registration number',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'transferorCarrierDetails',
        title: 'Transferor Carrier / Broker / Dealer Details',
        triggeredBy: 'isRegisteredCarrier',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transferorWasteLicenceNumber',
            label: 'Waste Licence Number',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'settings.wasteLicenceNumber',
          ),
          CertificateField(
            id: 'transferorBusinessType',
            label: 'Details (carrier, broker or dealer?)',
            type: FieldType.businessTypeDropdown,
            required: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'transfereePermitDetails',
        title: 'Transferee Environmental Permit Details',
        triggeredBy: 'transfereeIsPermitHolder',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transfereePermitNumber',
            label: 'Permit Number',
            type: FieldType.text,
            required: true,
          ),
          CertificateField(
            id: 'transfereePermitIssuedBy',
            label: 'Issued By',
            type: FieldType.text,
            required: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'transfereeWasteExemption',
        title: 'Transferee Waste Exemption Details',
        triggeredBy: 'transfereeIsWasteExemptionRegistered',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transfereeExemptionDetails',
            label: 'Details, including registration number',
            type: FieldType.textarea,
            required: true,
            fullWidth: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'transfereeCarrierDetails',
        title: 'Transferee Carrier / Broker / Dealer Details',
        triggeredBy: 'transfereeIsRegisteredCarrier',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'transfereeWasteLicenceNumber',
            label: 'Waste Licence Number',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'settings.wasteLicenceNumber',
          ),
          CertificateField(
            id: 'transfereeBusinessType',
            label: 'Details (carrier, broker or dealer?)',
            type: FieldType.businessTypeDropdown,
            required: true,
          ),
        ],
      ),
      ConditionalSection(
        id: 'brokerDetails',
        title: 'Broker or Dealer Details',
        triggeredBy: 'hasBroker',
        triggerValue: true,
        fields: [
          CertificateField(
            id: 'brokerBusinessName',
            label: 'Business Name',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'business.name',
          ),
          CertificateField(
            id: 'brokerBusinessAddress',
            label: 'Business Address',
            type: FieldType.textarea,
            required: true,
            readOnly: true,
            autoPopulate: 'business.address',
            fullWidth: true,
          ),
          CertificateField(
            id: 'brokerPostcode',
            label: 'Postcode',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'business.postcode',
          ),
          CertificateField(
            id: 'brokerRegistrationNumber',
            label: 'Registration number',
            type: FieldType.text,
            required: true,
            readOnly: true,
            autoPopulate: 'settings.wasteLicenceNumber',
          ),
          CertificateField(
            id: 'transferTime',
            label: 'Time',
            type: FieldType.time,
            required: true,
            autoPopulate: 'current.time',
          ),
        ],
      ),
    ],
  );
}
