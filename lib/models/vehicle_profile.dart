import 'package:flutter/foundation.dart';

/// Complete Multi-Factor Vehicle Profile supporting:
/// - Mid-Life Adoption (3 months to 15+ years old)
/// - OEM Baseline vs Actual Purchase Price & Claimed vs Real Mileage
/// - 360° Physical Structural, Exterior Dent/Paint & Interior Cabin Inspection (No AI Image)
/// - Ownership, Service, Insurance & Tyre/Battery Wearables
@immutable
class VehicleProfile {
  // ── 1. Identity & OEM Baseline ──
  final String registrationNumber; // Unique vehicle nametag e.g. RJ14 XX 1234
  final bool rtoVerified;
  final String brand;
  final String model;
  final String variant;
  final String type; // hatchback | sedan | suv | muv | luxury | bike | scooter
  final String fuelType; // petrol | diesel | cng | hybrid | electric
  final int engineCC;
  final int maxRpm;
  final double resaleRetention;
  final int registrationYear;
  final int registrationMonth; // 1-12 for exact fractional age calculation
  final String chassisNumber;

  // ── 2. Pricing, Ownership & Usage History (Mid-Life Calibration) ──
  final double oemPrice; // Original OEM Ex-Showroom Price (INR)
  final double actualPurchasePrice; // User's purchase price if known (0 => uses oemPrice)
  final double oemMileage; // ARAI Claimed Mileage (km/l or km/charge)
  final double observedMileageKmpl; // Measured or observed real mileage (0 => uncalibrated)
  final int ownershipSerial; // 1 = 1st Owner, 2 = 2nd Owner, 3 = 3rd+ Owner
  final int currentOdometerKm;
  final String odometerProofPath;
  final String serviceHistory; // 'authorized' | 'local' | 'irregular'
  final String insuranceStatus; // 'comprehensive' | 'third_party' | 'expired'
  final String accidentHistory; // 'none' | 'minor' | 'major'
  final String lastServiceInvoicePath;

  // ── 3. Structural / Chassis Integrity (No AI Image) ──
  final String structuralStatus; // 'intact' | 'minor_repair' | 'major_damage'
  final bool floodOrRustDamage;

  // ── 4. Exterior Body, Dent & Paint (8-Zone Structured Map, No AI Image) ──
  // Keys: front_bumper, bonnet, roof, rear_bumper, left_front, left_rear, right_front, right_rear
  // Values: 'original' | 'scratch' | 'dent' | 'repainted' | 'replaced'
  final Map<String, String> exteriorZones;
  final String glassCondition; // 'intact' | 'chipped' | 'cracked'

  // ── 5. Interior Cabin, Seats & Electricals (No AI Image) ──
  final String seatCondition; // 'mint' | 'normal_wear' | 'stained' | 'torn'
  final String dashboardTrimCondition; // 'intact' | 'scratched' | 'cracked'
  final String acCondition; // 'chilled' | 'weak' | 'not_working'
  final String electricalsCondition; // 'all_working' | 'minor_fault' | 'major_fault'

  // ── 6. Tyres & Battery Wearables ──
  final Map<String, String> tireDotCodes; // e.g. {'FL': '3823', 'FR': '3823'}
  final String tyreTreadCondition; // 'above_75' | '50_to_75' | '25_to_50' | 'below_25'
  final int batteryAgeMonths;
  final bool inspectionCompleted;

  static const Map<String, String> defaultCarZones = {
    'front_bumper': 'original',
    'bonnet': 'original',
    'roof': 'original',
    'rear_bumper': 'original',
    'left_front': 'original',
    'left_rear': 'original',
    'right_front': 'original',
    'right_rear': 'original',
  };

  static const Map<String, String> defaultBikeZones = {
    'front_fender': 'original',
    'fuel_tank': 'original',
    'side_panels': 'original',
    'rear_tail': 'original',
  };

  const VehicleProfile({
    required this.registrationNumber,
    this.rtoVerified = true,
    required this.brand,
    required this.model,
    required this.variant,
    required this.type,
    required this.fuelType,
    required this.engineCC,
    this.maxRpm = 6000,
    this.resaleRetention = 1.0,
    required this.registrationYear,
    this.registrationMonth = 6,
    this.chassisNumber = '',
    this.oemPrice = 0.0,
    this.actualPurchasePrice = 0.0,
    this.oemMileage = 0.0,
    this.observedMileageKmpl = 0.0,
    this.ownershipSerial = 1,
    required this.currentOdometerKm,
    this.odometerProofPath = '',
    this.serviceHistory = 'authorized',
    this.insuranceStatus = 'comprehensive',
    this.accidentHistory = 'none',
    this.lastServiceInvoicePath = '',
    this.structuralStatus = 'intact',
    this.floodOrRustDamage = false,
    this.exteriorZones = defaultCarZones,
    this.glassCondition = 'intact',
    this.seatCondition = 'mint',
    this.dashboardTrimCondition = 'intact',
    this.acCondition = 'chilled',
    this.electricalsCondition = 'all_working',
    this.tireDotCodes = const {},
    this.tyreTreadCondition = 'above_75',
    this.batteryAgeMonths = 12,
    this.inspectionCompleted = false,
  });

  bool get isTwoWheeler => type == 'bike' || type == 'scooter';

  /// Exact vehicle age in fractional years (supports 2-month, 6-month, 3.5-year cars accurately!)
  double get exactAgeYears {
    final now = DateTime.now();
    final months = (now.year - registrationYear) * 12 + (now.month - registrationMonth);
    return (months / 12.0).clamp(0.05, 30.0);
  }

  /// Effective base price anchor (OEM Ex-Showroom or user's new purchase invoice)
  double get basePriceAnchor => oemPrice > 0 ? oemPrice : actualPurchasePrice;

  /// Average km driven per year (key indicator for mid-life onboarding!)
  double get avgKmPerYear => currentOdometerKm / (exactAgeYears < 0.5 ? 0.5 : exactAgeYears);

  Map<String, dynamic> toJson() => {
        'registrationNumber': registrationNumber,
        'rtoVerified': rtoVerified,
        'brand': brand,
        'model': model,
        'variant': variant,
        'type': type,
        'fuelType': fuelType,
        'engineCC': engineCC,
        'maxRpm': maxRpm,
        'resaleRetention': resaleRetention,
        'registrationYear': registrationYear,
        'registrationMonth': registrationMonth,
        'chassisNumber': chassisNumber,
        'oemPrice': oemPrice,
        'actualPurchasePrice': actualPurchasePrice,
        'oemMileage': oemMileage,
        'observedMileageKmpl': observedMileageKmpl,
        'ownershipSerial': ownershipSerial,
        'currentOdometerKm': currentOdometerKm,
        'odometerProofPath': odometerProofPath,
        'serviceHistory': serviceHistory,
        'insuranceStatus': insuranceStatus,
        'accidentHistory': accidentHistory,
        'lastServiceInvoicePath': lastServiceInvoicePath,
        'structuralStatus': structuralStatus,
        'floodOrRustDamage': floodOrRustDamage,
        'exteriorZones': exteriorZones,
        'glassCondition': glassCondition,
        'seatCondition': seatCondition,
        'dashboardTrimCondition': dashboardTrimCondition,
        'acCondition': acCondition,
        'electricalsCondition': electricalsCondition,
        'tireDotCodes': tireDotCodes,
        'tyreTreadCondition': tyreTreadCondition,
        'batteryAgeMonths': batteryAgeMonths,
        'inspectionCompleted': inspectionCompleted,
      };

  factory VehicleProfile.fromJson(Map<String, dynamic> json) {
    final t = json['type'] as String? ?? 'hatchback';
    final is2W = t == 'bike' || t == 'scooter';
    return VehicleProfile(
      registrationNumber: json['registrationNumber'] as String? ?? '',
      rtoVerified: json['rtoVerified'] as bool? ?? true,
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      variant: json['variant'] as String? ?? '',
      type: t,
      fuelType: json['fuelType'] as String? ?? 'petrol',
      engineCC: json['engineCC'] as int? ?? 1200,
      maxRpm: json['maxRpm'] as int? ?? 6000,
      resaleRetention: (json['resaleRetention'] as num?)?.toDouble() ?? 1.0,
      registrationYear: json['registrationYear'] as int? ?? DateTime.now().year,
      registrationMonth: json['registrationMonth'] as int? ?? 6,
      chassisNumber: json['chassisNumber'] as String? ?? '',
      oemPrice: (json['oemPrice'] as num?)?.toDouble() ?? 0.0,
      actualPurchasePrice: (json['actualPurchasePrice'] as num?)?.toDouble() ?? 0.0,
      oemMileage: (json['oemMileage'] as num?)?.toDouble() ?? 0.0,
      observedMileageKmpl: (json['observedMileageKmpl'] as num?)?.toDouble() ?? 0.0,
      ownershipSerial: json['ownershipSerial'] as int? ?? 1,
      currentOdometerKm: json['currentOdometerKm'] as int? ?? 0,
      odometerProofPath: json['odometerProofPath'] as String? ?? '',
      serviceHistory: json['serviceHistory'] as String? ?? 'authorized',
      insuranceStatus: json['insuranceStatus'] as String? ?? 'comprehensive',
      accidentHistory: json['accidentHistory'] as String? ?? 'none',
      lastServiceInvoicePath: json['lastServiceInvoicePath'] as String? ?? '',
      structuralStatus: json['structuralStatus'] as String? ?? 'intact',
      floodOrRustDamage: json['floodOrRustDamage'] as bool? ?? false,
      exteriorZones: json['exteriorZones'] != null
          ? Map<String, String>.from(json['exteriorZones'])
          : (is2W ? defaultBikeZones : defaultCarZones),
      glassCondition: json['glassCondition'] as String? ?? 'intact',
      seatCondition: json['seatCondition'] as String? ?? 'mint',
      dashboardTrimCondition: json['dashboardTrimCondition'] as String? ?? 'intact',
      acCondition: json['acCondition'] as String? ?? 'chilled',
      electricalsCondition: json['electricalsCondition'] as String? ?? 'all_working',
      tireDotCodes: Map<String, String>.from(json['tireDotCodes'] ?? {}),
      tyreTreadCondition: json['tyreTreadCondition'] as String? ?? 'above_75',
      batteryAgeMonths: json['batteryAgeMonths'] as int? ?? 12,
      inspectionCompleted: json['inspectionCompleted'] as bool? ?? false,
    );
  }

  factory VehicleProfile.empty() => VehicleProfile(
        registrationNumber: '',
        brand: '',
        model: '',
        variant: '',
        type: 'hatchback',
        fuelType: 'petrol',
        engineCC: 1200,
        registrationYear: DateTime.now().year,
        currentOdometerKm: 0,
      );

  VehicleProfile copyWith({
    String? registrationNumber,
    bool? rtoVerified,
    String? brand,
    String? model,
    String? variant,
    String? type,
    String? fuelType,
    int? engineCC,
    int? maxRpm,
    double? resaleRetention,
    int? registrationYear,
    int? registrationMonth,
    String? chassisNumber,
    double? oemPrice,
    double? actualPurchasePrice,
    double? oemMileage,
    double? observedMileageKmpl,
    int? ownershipSerial,
    int? currentOdometerKm,
    String? odometerProofPath,
    String? serviceHistory,
    String? insuranceStatus,
    String? accidentHistory,
    String? lastServiceInvoicePath,
    String? structuralStatus,
    bool? floodOrRustDamage,
    Map<String, String>? exteriorZones,
    String? glassCondition,
    String? seatCondition,
    String? dashboardTrimCondition,
    String? acCondition,
    String? electricalsCondition,
    Map<String, String>? tireDotCodes,
    String? tyreTreadCondition,
    int? batteryAgeMonths,
    bool? inspectionCompleted,
  }) {
    return VehicleProfile(
      registrationNumber: registrationNumber ?? this.registrationNumber,
      rtoVerified: rtoVerified ?? this.rtoVerified,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      variant: variant ?? this.variant,
      type: type ?? this.type,
      fuelType: fuelType ?? this.fuelType,
      engineCC: engineCC ?? this.engineCC,
      maxRpm: maxRpm ?? this.maxRpm,
      resaleRetention: resaleRetention ?? this.resaleRetention,
      registrationYear: registrationYear ?? this.registrationYear,
      registrationMonth: registrationMonth ?? this.registrationMonth,
      chassisNumber: chassisNumber ?? this.chassisNumber,
      oemPrice: oemPrice ?? this.oemPrice,
      actualPurchasePrice: actualPurchasePrice ?? this.actualPurchasePrice,
      oemMileage: oemMileage ?? this.oemMileage,
      observedMileageKmpl: observedMileageKmpl ?? this.observedMileageKmpl,
      ownershipSerial: ownershipSerial ?? this.ownershipSerial,
      currentOdometerKm: currentOdometerKm ?? this.currentOdometerKm,
      odometerProofPath: odometerProofPath ?? this.odometerProofPath,
      serviceHistory: serviceHistory ?? this.serviceHistory,
      insuranceStatus: insuranceStatus ?? this.insuranceStatus,
      accidentHistory: accidentHistory ?? this.accidentHistory,
      lastServiceInvoicePath: lastServiceInvoicePath ?? this.lastServiceInvoicePath,
      structuralStatus: structuralStatus ?? this.structuralStatus,
      floodOrRustDamage: floodOrRustDamage ?? this.floodOrRustDamage,
      exteriorZones: exteriorZones ?? this.exteriorZones,
      glassCondition: glassCondition ?? this.glassCondition,
      seatCondition: seatCondition ?? this.seatCondition,
      dashboardTrimCondition: dashboardTrimCondition ?? this.dashboardTrimCondition,
      acCondition: acCondition ?? this.acCondition,
      electricalsCondition: electricalsCondition ?? this.electricalsCondition,
      tireDotCodes: tireDotCodes ?? this.tireDotCodes,
      tyreTreadCondition: tyreTreadCondition ?? this.tyreTreadCondition,
      batteryAgeMonths: batteryAgeMonths ?? this.batteryAgeMonths,
      inspectionCompleted: inspectionCompleted ?? this.inspectionCompleted,
    );
  }
}
