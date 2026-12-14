import 'dart:convert';
import 'dart:math';
import '../../models/vehicle_profile.dart';

/// Single itemized adjustment explaining why VHS Fair Market Value differs from IRDAI IDV
class ValuationFactor {
  final String label;
  final double impactInr;
  final String explanation;

  const ValuationFactor({
    required this.label,
    required this.impactInr,
    required this.explanation,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'impact_inr': impactInr.round(),
        'explanation': explanation,
      };
}

/// Complete deterministic Indian Valuation & 2-Tier Validity Report
class IndianValuationReport {
  final VehicleProfile profile;
  final double basePriceInr;
  final bool basePriceEstimated;
  final double exactAgeYears;
  final double irdaiDepreciationPercent;
  final double irdaiIdvInr;
  final double vhsFairMarketValueInr;
  final double estimatedResaleMinInr;
  final double estimatedResaleMaxInr;
  final double differenceInr;
  final double differencePercent;
  final List<ValuationFactor> factors;

  // Health & 2-Tier Validity metadata
  final double vhsScore;
  final bool hasTrips;
  final int tripCount;
  final double totalTripKm;
  final double maxCoolantTemp;
  final bool isSimulated;
  final int dataConfidencePercent;
  final String tierLabel;
  final bool isTier2Verified;

  // Indian regulatory flags
  final bool isNcr;
  final String emissionNorm;
  final double remainingLegalYears;
  final String buySellVerdict;

  const IndianValuationReport({
    required this.profile,
    required this.basePriceInr,
    required this.basePriceEstimated,
    required this.exactAgeYears,
    required this.irdaiDepreciationPercent,
    required this.irdaiIdvInr,
    required this.vhsFairMarketValueInr,
    required this.estimatedResaleMinInr,
    required this.estimatedResaleMaxInr,
    required this.differenceInr,
    required this.differencePercent,
    required this.factors,
    required this.vhsScore,
    required this.hasTrips,
    required this.tripCount,
    required this.totalTripKm,
    required this.maxCoolantTemp,
    required this.isSimulated,
    required this.dataConfidencePercent,
    required this.tierLabel,
    required this.isTier2Verified,
    required this.isNcr,
    required this.emissionNorm,
    required this.remainingLegalYears,
    required this.buySellVerdict,
  });

  /// Formats INR in compact Indian Lakhs (₹X.XX L) or thousands (₹XX,XXX)
  static String formatInr(double amount) {
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 10000000) {
      return '$sign₹${(absVal / 10000000).toStringAsFixed(2)} Cr';
    }
    if (absVal >= 100000) {
      return '$sign₹${(absVal / 100000).toStringAsFixed(2)} L';
    }
    if (absVal >= 1000) {
      return '$sign₹${(absVal / 1000).toStringAsFixed(1)}k';
    }
    return '$sign₹${absVal.round()}';
  }

  /// Signed delta formatter (e.g. +₹42.5k or -₹1.10 L)
  static String formatSignedInr(double amount) {
    if (amount.abs() < 100) return '₹0';
    final prefix = amount > 0 ? '+' : '';
    return '$prefix${formatInr(amount)}';
  }

  /// Read-only grounded JSON context for Gemini AI Advisor (anti-hallucination single source of truth)
  Map<String, dynamic> toGroundedJson() {
    return {
      'vehicle': {
        'brand': profile.brand,
        'model': profile.model,
        'variant': profile.variant,
        'type': profile.type,
        'fuel_type': profile.fuelType,
        'registration_number': profile.registrationNumber,
        'registration_year': profile.registrationYear,
        'exact_age_years': double.parse(exactAgeYears.toStringAsFixed(2)),
        'odometer_km': profile.currentOdometerKm,
        'avg_km_per_year': profile.avgKmPerYear.round(),
        'ownership_serial': profile.ownershipSerial,
        'service_history': profile.serviceHistory,
        'insurance_status': profile.insuranceStatus,
        'accident_history': profile.accidentHistory,
        'structural_status': profile.structuralStatus,
        'flood_or_rust_damage': profile.floodOrRustDamage,
        'emission_norm': emissionNorm,
        'is_delhi_ncr': isNcr,
        'remaining_legal_years': double.parse(remainingLegalYears.toStringAsFixed(1)),
      },
      'health': {
        'vhs_score': double.parse(vhsScore.toStringAsFixed(1)),
        'has_trips': hasTrips,
        'trip_count': tripCount,
        'total_trip_km': double.parse(totalTripKm.toStringAsFixed(2)),
        'max_coolant_temp_c': double.parse(maxCoolantTemp.toStringAsFixed(1)),
        'warm_up_valid': maxCoolantTemp >= 80.0,
        'is_simulated': isSimulated,
      },
      'validity': {
        'tier_label': tierLabel,
        'is_tier2_verified': isTier2Verified,
        'data_confidence_percent': dataConfidencePercent,
      },
      'valuation_breakdown': {
        'base_ex_showroom_inr': basePriceInr.round(),
        'base_price_estimated': basePriceEstimated,
        'irdai_gr8_depreciation_percent': double.parse(irdaiDepreciationPercent.toStringAsFixed(1)),
        'irdai_idv_inr': irdaiIdvInr.round(),
        'irdai_idv_formatted': formatInr(irdaiIdvInr),
        'vhs_fair_market_value_inr': vhsFairMarketValueInr.round(),
        'vhs_fair_market_value_formatted': formatInr(vhsFairMarketValueInr),
        'difference_vs_idv_inr': differenceInr.round(),
        'difference_vs_idv_percent': double.parse(differencePercent.toStringAsFixed(1)),
        'estimated_resale_min_inr': estimatedResaleMinInr.round(),
        'estimated_resale_max_inr': estimatedResaleMaxInr.round(),
        'resale_range_formatted':
            '${formatInr(estimatedResaleMinInr)} – ${formatInr(estimatedResaleMaxInr)}',
        'buy_sell_verdict': buySellVerdict,
      },
      'factors': factors.map((f) => f.toJson()).toList(),
    };
  }

  String toGroundedJsonString() => const JsonEncoder.withIndent('  ').convert(toGroundedJson());
}

/// Deterministic Indian Used-Car Valuation & 2-Tier Validity Engine
/// Implements IRDAI GR-8 IDV depreciation slabs + VHS telemetry & Indian market adjustments.
class IndianValuationEngine {
  static const double indianAnnualKmNorm = 12000.0;
  static const double vhsBaselineScore = 75.0;

  /// Detects Delhi-NCR RTO prefixes (DL, HR, UP16 Noida, UP14 Ghaziabad)
  static bool isDelhiNcrRegistration(String registrationNumber) {
    final normalized = registrationNumber.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
    if (normalized.isEmpty) return false;
    return normalized.startsWith('DL') ||
        normalized.startsWith('HR') ||
        normalized.startsWith('UP16') ||
        normalized.startsWith('UP14');
  }

  /// IRDAI GR-8 Statutory Age-Only Depreciation Slab (%)
  /// <=6m: 5%, <=1y: 15%, <=2y: 20%, <=3y: 30%, <=4y: 40%, <=5y: 50%, >5y: 55% + 5%/yr capped at 80%
  static double computeIrdaiDepreciationPercent(double ageYears) {
    if (ageYears <= 0.5) return 5.0;
    if (ageYears <= 1.0) return 15.0;
    if (ageYears <= 2.0) return 20.0;
    if (ageYears <= 3.0) return 30.0;
    if (ageYears <= 4.0) return 40.0;
    if (ageYears <= 5.0) return 50.0;
    final extraYears = (ageYears - 5.0).floor();
    return (55.0 + (extraYears * 5.0)).clamp(55.0, 80.0);
  }

  static IndianValuationReport compute({
    required VehicleProfile profile,
    required double vhsScore,
    required bool hasTrips,
    required int tripCount,
    required double totalTripKm,
    required double maxCoolantTemp,
    required bool isSimulated,
    double totalDurationMinutes = 0.0,
  }) {
    final double age = profile.exactAgeYears;
    final bool isBaseEstimated = profile.basePriceAnchor <= 0;
    final double basePrice = isBaseEstimated
        ? (profile.isTwoWheeler ? 110000.0 : 850000.0)
        : profile.basePriceAnchor;

    // ── 1. Standard IRDAI GR-8 IDV (Age-Only Depreciation) ──
    final double irdaiDepPct = computeIrdaiDepreciationPercent(age);
    final double irdaiIdv = basePrice * (1.0 - (irdaiDepPct / 100.0));

    final List<ValuationFactor> factors = [];
    double runningValue = irdaiIdv;

    // ── 2. Usage / Km-per-year delta vs 12,000 km/yr Indian norm ──
    final double avgKmPerYr = profile.avgKmPerYear;
    final double kmDelta = avgKmPerYr - indianAnnualKmNorm;
    double usagePct = 0.0;
    String usageExp;
    if (avgKmPerYr < 10000) {
      usagePct = (((indianAnnualKmNorm - avgKmPerYr) / 1000.0) * 0.0075).clamp(0.0, 0.06);
      usageExp =
          'Low usage (${avgKmPerYr.round()} km/yr vs 12,000 km/yr Indian norm) earns a low-mileage premium.';
    } else if (avgKmPerYr > 13500) {
      usagePct = -(((kmDelta) / 1000.0) * 0.011).clamp(0.0, 0.16);
      usageExp =
          'High usage (${avgKmPerYr.round()} km/yr vs 12,000 km/yr Indian norm) accelerates drivetrain wear.';
    } else {
      usageExp =
          'Normal usage (${avgKmPerYr.round()} km/yr, within 12,000 km/yr Indian norm) — neutral impact.';
    }
    final double usageInr = irdaiIdv * usagePct;
    runningValue += usageInr;
    factors.add(ValuationFactor(
      label: 'Odometer & Annual Usage',
      impactInr: usageInr,
      explanation: usageExp,
    ));

    // ── 3. VHS Mechanical & Driving Score adjustment (vs 75 baseline) ──
    final double clampedVhs = vhsScore.clamp(0.0, 100.0);
    final double vhsDelta = clampedVhs - vhsBaselineScore;
    double vhsPct;
    String vhsExp;
    if (vhsDelta >= 0) {
      vhsPct = (vhsDelta * 0.0045).clamp(0.0, 0.12);
      vhsExp =
          'VHS ${clampedVhs.toStringAsFixed(1)}/100 is ${vhsDelta.toStringAsFixed(1)} pts above the 75 baseline — verified healthy engine & smooth driving.';
    } else if (clampedVhs < 65.0) {
      // Steeper mechanical repair deduction for low VHS / critical engine faults
      vhsPct = ((vhsDelta * 0.0085) - ((65.0 - clampedVhs) * 0.006)).clamp(-0.42, 0.0);
      vhsExp =
          'VHS ${clampedVhs.toStringAsFixed(1)}/100 is critically below baseline — heavy mechanical/engine repair risk priced in.';
    } else {
      vhsPct = (vhsDelta * 0.0065).clamp(-0.26, 0.0);
      vhsExp =
          'VHS ${clampedVhs.toStringAsFixed(1)}/100 is ${vhsDelta.abs().toStringAsFixed(1)} pts below the 75 baseline — reflects mechanical/driving risk.';
    }
    final double vhsInr = irdaiIdv * vhsPct;
    runningValue += vhsInr;
    factors.add(ValuationFactor(
      label: 'VHS Mechanical & Driving Score',
      impactInr: vhsInr,
      explanation: vhsExp,
    ));

    // ── 4. Accident / Insurance Claim & NCB Impact (+ Structural & Flood/Rust) ──
    double claimPct = 0.0;
    final List<String> claimNotes = [];

    if (profile.accidentHistory == 'none') {
      if (profile.insuranceStatus == 'comprehensive') {
        claimPct += 0.02;
        claimNotes.add('Clean accident history with active Comprehensive cover (NCB-clean proxy)');
      } else {
        claimNotes.add('Clean accident history');
      }
    } else if (profile.accidentHistory == 'minor') {
      claimPct -= 0.06;
      claimNotes.add('Minor accident/OD claim history (resets NCB to 0%)');
    } else if (profile.accidentHistory == 'major') {
      claimPct -= 0.18;
      claimNotes.add('Major accident/OD claim history (-18% market markdown)');
    }

    if (profile.structuralStatus == 'minor_repair') {
      claimPct -= 0.04;
      claimNotes.add('minor structural repair');
    } else if (profile.structuralStatus == 'major_damage') {
      claimPct -= 0.12;
      claimNotes.add('major chassis/structural damage');
    }

    if (profile.floodOrRustDamage) {
      claimPct -= 0.15;
      claimNotes.add('flood/rust damage reported (-15%)');
    }

    if (profile.insuranceStatus == 'expired') {
      claimPct -= 0.02;
      claimNotes.add('expired insurance policy');
    }

    final double claimInr = irdaiIdv * claimPct;
    runningValue += claimInr;
    factors.add(ValuationFactor(
      label: 'Accident, Insurance & NCB Impact',
      impactInr: claimInr,
      explanation: '${claimNotes.join('; ')}.',
    ));

    // ── 5. Ownership Serial (1st/2nd/3rd+) & Service Record (OEM/Local/Irregular) ──
    double ownerServicePct = 0.0;
    final List<String> ownerNotes = [];
    if (profile.ownershipSerial <= 1) {
      ownerServicePct += 0.02;
      ownerNotes.add('1st owner (+2% liquidity premium)');
    } else if (profile.ownershipSerial == 2) {
      ownerServicePct -= 0.05;
      ownerNotes.add('2nd owner (-5%)');
    } else {
      ownerServicePct -= 0.11;
      ownerNotes.add('${profile.ownershipSerial}rd+ owner (-11%)');
    }

    if (profile.serviceHistory == 'authorized') {
      ownerServicePct += 0.02;
      ownerNotes.add('authorized OEM service record (+2%)');
    } else if (profile.serviceHistory == 'local') {
      ownerServicePct -= 0.02;
      ownerNotes.add('local garage service (-2%)');
    } else {
      ownerServicePct -= 0.07;
      ownerNotes.add('irregular/missing service history (-7%)');
    }

    final double ownerServiceInr = irdaiIdv * ownerServicePct;
    runningValue += ownerServiceInr;
    factors.add(ValuationFactor(
      label: 'Ownership & Service History',
      impactInr: ownerServiceInr,
      explanation: '${ownerNotes.join('; ')}.',
    ));

    // ── 6. BS4 vs BS6 & Delhi-NCR 10-yr Diesel / 15-yr Petrol Rule ──
    final bool isNcr = isDelhiNcrRegistration(profile.registrationNumber);
    final bool isBs4 = profile.registrationYear < 2020;
    final String emissionNorm = isBs4 ? 'BS4' : 'BS6';
    final bool isDiesel = profile.fuelType.toLowerCase() == 'diesel';
    final double legalCapYears = isDiesel && isNcr ? 10.0 : 15.0;
    final double remainingLegalYears = max(0.0, legalCapYears - age);

    double regPct = 0.0;
    final List<String> regNotes = [];

    if (isBs4) {
      if (isDiesel) {
        regPct -= 0.10;
        regNotes.add('BS4 Diesel (pre-2020) faces GRAP bans & steeper metro depreciation');
      } else {
        regPct -= 0.05;
        regNotes.add('BS4 emission norm (pre-2020) trades at a discount vs BS6');
      }
    } else {
      regPct += 0.02;
      regNotes.add('BS6 compliant (2020+) retains stronger metro resale demand');
    }

    if (isNcr) {
      if (isDiesel) {
        if (remainingLegalYears <= 0) {
          regPct -= 0.35;
          regNotes.add('Delhi-NCR 10-yr Diesel ELV limit reached (NOC/scrap value only)');
        } else if (remainingLegalYears <= 3.0) {
          regPct -= 0.20;
          regNotes.add(
            'Delhi-NCR 10-yr Diesel rule: only ${remainingLegalYears.toStringAsFixed(1)} yrs left (valuation cliff / inter-state NOC needed)',
          );
        } else if (remainingLegalYears <= 5.0) {
          regPct -= 0.08;
          regNotes.add(
            'Delhi-NCR 10-yr Diesel rule: ${remainingLegalYears.toStringAsFixed(1)} yrs remaining',
          );
        } else {
          regNotes.add(
            'Delhi-NCR registered (${remainingLegalYears.toStringAsFixed(1)} yrs left under 10-yr Diesel cap)',
          );
        }
      } else {
        if (remainingLegalYears <= 0) {
          regPct -= 0.30;
          regNotes.add('Delhi-NCR 15-yr Petrol ELV limit reached');
        } else if (remainingLegalYears <= 3.0) {
          regPct -= 0.15;
          regNotes.add(
            'Delhi-NCR 15-yr Petrol rule: only ${remainingLegalYears.toStringAsFixed(1)} yrs remaining',
          );
        } else if (remainingLegalYears <= 5.0) {
          regPct -= 0.05;
          regNotes.add(
            'Delhi-NCR 15-yr Petrol rule: ${remainingLegalYears.toStringAsFixed(1)} yrs remaining',
          );
        } else {
          regNotes.add(
            'Delhi-NCR registered (${remainingLegalYears.toStringAsFixed(1)} yrs left under 15-yr Petrol cap)',
          );
        }
      }
    }

    final double regInr = irdaiIdv * regPct;
    runningValue += regInr;
    factors.add(ValuationFactor(
      label: isNcr ? 'BS4/BS6 & Delhi-NCR ELV Rule' : 'Emission Norm ($emissionNorm)',
      impactInr: regInr,
      explanation: '${regNotes.join('; ')}.',
    ));

    // Clamp final Fair Market Value to a realistic floor
    final double floorValue = max(15000.0, basePrice * 0.10);
    final double vhsFmv = max(floorValue, runningValue);
    final double resaleMin = max(floorValue, vhsFmv * 0.96);
    final double resaleMax = vhsFmv * 1.04;
    final double diffInr = vhsFmv - irdaiIdv;
    final double diffPct = irdaiIdv > 0 ? (diffInr / irdaiIdv) * 100.0 : 0.0;

    // ── 7. 2-Tier Validity & Data Confidence ──
    String tierLabel;
    int confidencePct;
    bool isTier2 = false;

    if (!hasTrips || tripCount <= 0) {
      tierLabel = 'Pending';
      confidencePct = 0;
      isTier2 = false;
    } else {
      final bool warmedUpAndDriven = maxCoolantTemp >= 80.0 && totalTripKm >= 5.0;
      final bool multiTripVerified = tripCount >= 3;
      if (warmedUpAndDriven || multiTripVerified) {
        tierLabel = 'Tier 2: Verified Final VHS';
        isTier2 = true;
        int baseConf = 82;
        if (tripCount >= 3) baseConf += 5;
        if (totalTripKm >= 15.0) baseConf += 5;
        if (maxCoolantTemp >= 80.0) baseConf += 4;
        if (totalDurationMinutes >= 10.0) baseConf += 2;
        confidencePct = baseConf.clamp(80, 96);
      } else {
        tierLabel = 'Tier 1: Quick Screening (Preliminary)';
        isTier2 = false;
        int baseConf = 48;
        if (totalTripKm >= 1.0) baseConf += 8;
        if (maxCoolantTemp >= 70.0) baseConf += 6;
        if (totalDurationMinutes >= 5.0) baseConf += 6;
        confidencePct = baseConf.clamp(45, 72);
      }
    }

    // ── 8. Buy / Sell Verdict ──
    String verdict;
    if (profile.floodOrRustDamage ||
        profile.structuralStatus == 'major_damage' ||
        clampedVhs < 55 ||
        (isNcr && remainingLegalYears <= 1.0)) {
      verdict = 'High Risk / Avoid';
    } else if (clampedVhs >= 82 && profile.accidentHistory == 'none' && diffPct >= 0) {
      verdict = 'Strong Buy / Hold';
    } else if (clampedVhs >= 70 && diffPct >= -12) {
      verdict = 'Fair Market Buy';
    } else {
      verdict = 'Negotiate Discount';
    }

    return IndianValuationReport(
      profile: profile,
      basePriceInr: basePrice,
      basePriceEstimated: isBaseEstimated,
      exactAgeYears: age,
      irdaiDepreciationPercent: irdaiDepPct,
      irdaiIdvInr: irdaiIdv,
      vhsFairMarketValueInr: vhsFmv,
      estimatedResaleMinInr: resaleMin,
      estimatedResaleMaxInr: resaleMax,
      differenceInr: diffInr,
      differencePercent: diffPct,
      factors: List.unmodifiable(factors),
      vhsScore: clampedVhs,
      hasTrips: hasTrips,
      tripCount: tripCount,
      totalTripKm: totalTripKm,
      maxCoolantTemp: maxCoolantTemp,
      isSimulated: isSimulated,
      dataConfidencePercent: confidencePct,
      tierLabel: tierLabel,
      isTier2Verified: isTier2,
      isNcr: isNcr,
      emissionNorm: emissionNorm,
      remainingLegalYears: remainingLegalYears,
      buySellVerdict: verdict,
    );
  }
}
