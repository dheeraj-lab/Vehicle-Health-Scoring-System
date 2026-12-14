import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/obd_data.dart';
import '../../models/trip_record.dart';
import '../valuation/indian_valuation_engine.dart';

/// Response wrapper indicating whether the answer came from Gemini API or offline fallback
class AIAdvisorResponse {
  final String answer;
  final bool isFromGemini;
  final String sourceLabel;

  const AIAdvisorResponse({
    required this.answer,
    required this.isFromGemini,
    required this.sourceLabel,
  });
}

/// Grounded Gemini 2.5 Flash + Deterministic Offline Fallback Advisor
/// Strict Anti-Hallucination Rule: Orchestrator/Explainer ONLY — never recalculates or invents prices.
class VhsAiAdvisor {
  static const String _apiKeyPrefKey = 'vhs_gemini_api_key';
  static const String _geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  /// Reads stored Gemini API key from SharedPreferences
  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_apiKeyPrefKey)?.trim();
    if (key == null || key.isEmpty) return null;
    return key;
  }

  /// Saves or clears Gemini API key in SharedPreferences
  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(_apiKeyPrefKey);
    } else {
      await prefs.setString(_apiKeyPrefKey, trimmed);
    }
  }

  /// Ask a question grounded strictly on the deterministic IndianValuationReport,
  /// latest TripRecord, and live OBDData snapshot.
  /// Automatically falls back to smart deterministic offline engine if no key or network error.
  Future<AIAdvisorResponse> ask({
    required String question,
    required IndianValuationReport report,
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) async {
    final trimmedQuestion = question.trim();
    if (trimmedQuestion.isEmpty) {
      return AIAdvisorResponse(
        answer: answerOffline(
          'fair resale price',
          report,
          latestTrip: latestTrip,
          currentObd: currentObd,
        ),
        isFromGemini: false,
        sourceLabel: 'Offline Engine',
      );
    }

    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return AIAdvisorResponse(
        answer: answerOffline(
          trimmedQuestion,
          report,
          latestTrip: latestTrip,
          currentObd: currentObd,
        ),
        isFromGemini: false,
        sourceLabel: 'Offline Engine',
      );
    }

    try {
      final groundedJson = _buildGroundedContextJson(
        report,
        latestTrip: latestTrip,
        currentObd: currentObd,
      );
      final systemPrompt = '''
You are the VHS (Vehicle Health Score) Indian Automotive Valuation, Diagnostics, Driving Coach & Car-Care Advisor.
You can answer questions on ALL of these topics using the READ-ONLY VHS CONTEXT JSON below:
- Resale Valuation, IRDAI IDV vs VHS Fair Market Value, Insurance/NCB & Buy/Sell verdicts.
- Car Faults & Engine Health: use latest_trip.detected_faults, live_obd.active_dtc_codes, coolant_temp_c, max_rpm, avg_vehicle_score, primary_vehicle_class, and battery_voltage. If detected_faults is empty, clearly confirm 0 active faults.
- Today's Driving Behaviour: use latest_trip.avg_driving_score, primary_driving_class, harsh_braking_count, harsh_accel_count, sharp_corner_count, duration_seconds, and distance_km to give clear, actionable driving tips.
- General Car Advice (maintenance, mileage, battery, tyres, AC, buy/sell tips): give practical Indian car-care guidance grounded on the vehicle profile (fuel_type, exact_age_years, odometer_km, service_history, oem_mileage_kmpl, observed_mileage_kmpl, tyre_tread_condition, battery_age_months).

STRICT ANTI-HALLUCINATION RULES:
1. Use ONLY the exact numbers, vehicle details, IRDAI IDV, VHS Fair Market Value, factors, trip telemetry, OBD fault codes, and validity tier provided in the READ-ONLY JSON below.
2. NEVER invent, recalculate, or guess any rupee amount, OBD fault code, trip score, harsh-event count, or odometer/mileage reading not present in the JSON.
3. Reply concisely (3-7 short lines or bullet points) in the SAME language as the user's question (English, Hindi, or Hinglish).
4. For valuation questions, cite exact factor(s) and rupee amounts from valuation_breakdown/factors. For fault or driving questions, cite exact values from latest_trip / live_obd.
5. If health.is_simulated is true, add a brief 1-line note that values are from Testing Mode (Simulated Data). If validity.is_tier2_verified is false and the question is about valuation, briefly mention it is a Tier 1 Preliminary screening.

READ-ONLY VHS CONTEXT JSON:
$groundedJson
''';

      final uri = Uri.parse('$_geminiEndpoint?key=$apiKey');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': '$systemPrompt\n\nUser Question: $trimmedQuestion'}
                  ],
                }
              ],
              'generationConfig': {
                'temperature': 0.25,
                'maxOutputTokens': 550,
              },
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body) as Map<String, dynamic>;
        final candidates = decoded['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates.first['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List<dynamic>?;
          if (parts != null && parts.isNotEmpty) {
            final text = (parts.first['text'] as String?)?.trim();
            if (text != null && text.isNotEmpty) {
              return AIAdvisorResponse(
                answer: text,
                isFromGemini: true,
                sourceLabel: 'Gemini 2.5 Flash',
              );
            }
          }
        }
      }
    } catch (_) {
      // Fall through gracefully to deterministic offline advisor
    }

    return AIAdvisorResponse(
      answer: answerOffline(
        trimmedQuestion,
        report,
        latestTrip: latestTrip,
        currentObd: currentObd,
      ),
      isFromGemini: false,
      sourceLabel: 'Offline Fallback',
    );
  }

  /// Builds enriched read-only JSON merging valuation report, vehicle care profile,
  /// latest trip telemetry (faults + driving behaviour), and live OBD snapshot.
  String _buildGroundedContextJson(
    IndianValuationReport report, {
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) {
    final Map<String, dynamic> payload = Map<String, dynamic>.from(report.toGroundedJson());

    final vehicleMap = Map<String, dynamic>.from(
      (payload['vehicle'] as Map<String, dynamic>?) ?? const {},
    );
    vehicleMap.addAll({
      'oem_mileage_kmpl': double.parse(report.profile.oemMileage.toStringAsFixed(1)),
      'observed_mileage_kmpl': double.parse(report.profile.observedMileageKmpl.toStringAsFixed(1)),
      'tyre_tread_condition': report.profile.tyreTreadCondition,
      'battery_age_months': report.profile.batteryAgeMonths,
      'ac_condition': report.profile.acCondition,
      'electricals_condition': report.profile.electricalsCondition,
    });
    payload['vehicle'] = vehicleMap;

    final mergedFaults = _collectActiveFaults(latestTrip, currentObd);
    final coolantTemp = _resolveCoolantTemp(report, currentObd);

    payload['latest_trip'] = latestTrip == null
        ? {'available': false}
        : {
            'available': true,
            'detected_faults': mergedFaults,
            'active_fault_count': mergedFaults.length,
            'max_rpm': latestTrip.maxRpm.round(),
            'coolant_temp_c': double.parse(coolantTemp.toStringAsFixed(1)),
            'avg_vehicle_score': double.parse(latestTrip.avgVehicleScore.toStringAsFixed(1)),
            'primary_vehicle_class': latestTrip.primaryVehicleClass,
            'avg_driving_score': double.parse(latestTrip.avgDrivingScore.toStringAsFixed(1)),
            'primary_driving_class': latestTrip.primaryDrivingClass,
            'harsh_braking_count': latestTrip.harshBrakingCount,
            'harsh_accel_count': latestTrip.harshAccelCount,
            'sharp_corner_count': latestTrip.sharpCornerCount,
            'duration_seconds': latestTrip.durationSeconds,
            'distance_km': double.parse(latestTrip.distanceKm.toStringAsFixed(2)),
            'vibration_level': latestTrip.vibrationLevel,
            'is_simulated': latestTrip.isSimulated,
          };

    if (currentObd != null) {
      payload['live_obd'] = {
        'coolant_temp_c': double.parse(currentObd.coolantTemp.toStringAsFixed(1)),
        'rpm': currentObd.rpm.round(),
        'battery_voltage': double.parse(currentObd.batteryVoltage.toStringAsFixed(2)),
        'active_dtc_codes': currentObd.faultCodes,
        'codes_recently_cleared_suspicious': currentObd.codesRecentlyClearedSuspicious,
      };
    }

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Smart deterministic offline fallback — answers Car Faults & Engine Health,
  /// Today's Driving Behaviour, General Car Advice, Insurance/NCB, IRDAI vs VHS,
  /// Buy/Sell verdict, and Fair Resale Price accurately from report + trip telemetry.
  String answerOffline(
    String question,
    IndianValuationReport report, {
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) {
    final q = question.toLowerCase();
    final carName = '${report.profile.brand} ${report.profile.model}'.trim();
    final idvStr = IndianValuationReport.formatInr(report.irdaiIdvInr);
    final fmvStr = IndianValuationReport.formatInr(report.vhsFairMarketValueInr);
    final rangeStr =
        '${IndianValuationReport.formatInr(report.estimatedResaleMinInr)} – ${IndianValuationReport.formatInr(report.estimatedResaleMaxInr)}';
    final diffStr = IndianValuationReport.formatSignedInr(report.differenceInr);
    final diffPctStr =
        '${report.differencePercent >= 0 ? '+' : ''}${report.differencePercent.toStringAsFixed(1)}%';

    final String caveat = _buildCaveat(report);

    // 1. Car Faults & Engine Health ("Car mein koi fault hai kya?" / "Any car faults?")
    if (_matchesAny(q, const [
      'fault',
      'dtc',
      'check engine',
      'obd',
      'error code',
      'khrab',
      'kharab',
      'kharaab',
      'dikkat',
      'gadbad',
      'problem',
      'issue',
      'engine',
      'coolant',
      'overheat',
      'rpm',
      'diagnostic',
    ])) {
      return _answerFaultsOffline(
        carName: carName,
        report: report,
        latestTrip: latestTrip,
        currentObd: currentObd,
        caveat: caveat,
      );
    }

    // 2. Today's Driving Behaviour ("Aaj maine car kaise chalayi?" / "How did I drive today?")
    if (_matchesAny(q, const [
      'drive',
      'driv',
      'chalayi',
      'chalaya',
      'chalata',
      'chalane',
      'behavior',
      'behaviour',
      'harsh',
      'brak',
      'accel',
      'corner',
      'sharp turn',
      'rash',
      'smooth',
      'today',
      'aaj',
      'trip',
    ])) {
      return _answerDrivingOffline(
        carName: carName,
        latestTrip: latestTrip,
        caveat: caveat,
      );
    }

    // 3. Insurance / Claim / NCB Impact
    if (_matchesAny(q, const ['insurance', 'ncb', 'claim', 'accident', 'bima'])) {
      final claimFactor = report.factors.firstWhere(
        (f) => f.label.toLowerCase().contains('accident'),
        orElse: () => report.factors.first,
      );
      final impactStr = IndianValuationReport.formatSignedInr(claimFactor.impactInr);
      return 'Insurance & Claim Impact for $carName:\n'
          '• Status: ${report.profile.insuranceStatus.toUpperCase()} | Accident History: ${report.profile.accidentHistory.toUpperCase()}\n'
          '• Valuation Impact: $impactStr (${claimFactor.explanation})\n'
          '• IRDAI Rule: Own-Damage claims reset No Claim Bonus (NCB) to 0% (clean history reaches up to 50% NCB). Note that NCB stays with the seller, not the car, but serves as a strong claim-free proof.'
          '$caveat';
    }

    // 4. IDV vs VHS Difference
    if (_matchesAny(q, const ['idv', 'diff', 'irdai', 'compare', 'why', 'kyu'])) {
      final topFactors = report.factors
          .where((f) => f.impactInr.abs() >= 100)
          .map((f) => '• ${f.label}: ${IndianValuationReport.formatSignedInr(f.impactInr)}')
          .join('\n');
      return 'IRDAI IDV vs VHS Fair Market Value ($carName):\n'
          '• Standard IRDAI GR-8 IDV (Age-Only ${report.irdaiDepreciationPercent.toStringAsFixed(0)}% dep.): $idvStr\n'
          '• VHS Fair Market Value: $fmvStr ($diffStr / $diffPctStr)\n'
          'Key Drivers:\n'
          '${topFactors.isEmpty ? '• All factors are near neutral baseline.' : topFactors}'
          '$caveat';
    }

    // 5. Buy or Avoid / Sell Verdict
    if (_matchesAny(q, const ['buy', 'avoid', 'sell', 'verdict', 'worth', 'kharid', 'lena', 'bech'])) {
      final risks = <String>[];
      if (report.vhsScore < 70) {
        risks.add('VHS score is ${report.vhsScore.toStringAsFixed(1)}/100 (below 75 baseline)');
      }
      if (report.profile.accidentHistory != 'none') {
        risks.add('${report.profile.accidentHistory} accident history');
      }
      if (report.profile.floodOrRustDamage) {
        risks.add('flood/rust damage flagged');
      }
      if (report.isNcr && report.remainingLegalYears <= 3.0) {
        risks.add(
            'Delhi-NCR ELV cliff (${report.remainingLegalYears.toStringAsFixed(1)} yrs legal life left)');
      }
      final activeFaults = _collectActiveFaults(latestTrip, currentObd);
      if (activeFaults.isNotEmpty) {
        risks.add('${activeFaults.length} OBD fault code(s): ${activeFaults.join(', ')}');
      }
      final riskSummary = risks.isEmpty
          ? 'No major structural, OBD, accident, or regulatory red flags detected.'
          : 'Watch-outs: ${risks.join('; ')}.';

      return 'Verdict for $carName: ${report.buySellVerdict}\n'
          '• VHS Score: ${report.vhsScore.toStringAsFixed(1)}/100 | Target Fair Range: $rangeStr\n'
          '• $riskSummary\n'
          '• Tip: Aim near ${IndianValuationReport.formatInr(report.estimatedResaleMinInr)} if buying, or ${IndianValuationReport.formatInr(report.estimatedResaleMaxInr)} if selling with verified OEM service records.'
          '$caveat';
    }

    // 6. General Car Advice (Maintenance, Mileage, Battery, Tyres, AC)
    if (_matchesAny(q, const [
      'maint',
      'service',
      'mileage',
      'average',
      'fuel',
      'petrol',
      'diesel',
      'cng',
      'battery',
      'tyre',
      'tire',
      'oil',
      'ac ',
      'care',
      'tip',
      'advice',
      'salah',
      'checkup',
    ])) {
      return _answerGeneralCarAdviceOffline(
        questionLower: q,
        carName: carName,
        report: report,
        currentObd: currentObd,
        caveat: caveat,
      );
    }

    // 7. Fair Resale Price / VHS Summary (only when user actually asks about price/value/score)
    if (_matchesAny(q, const [
      'price',
      'value',
      'valuation',
      'resale',
      'worth',
      'market',
      'kitne',
      'kitna',
      'kimat',
      'keemat',
      'daam',
      'rate',
      'cost',
      'paisa',
      'score',
      'vhs',
      'health',
      'report',
      'summary',
      'condition',
    ])) {
      final topPositive = report.factors.where((f) => f.impactInr > 0).toList();
      final topNegative = report.factors.where((f) => f.impactInr < 0).toList();
      final highlight = topNegative.isNotEmpty
          ? 'Main deduction: ${topNegative.first.label} (${IndianValuationReport.formatSignedInr(topNegative.first.impactInr)}).'
          : (topPositive.isNotEmpty
              ? 'Main boost: ${topPositive.first.label} (${IndianValuationReport.formatSignedInr(topPositive.first.impactInr)}).'
              : 'All market factors are balanced.');

      return 'Fair Resale Estimate for $carName (${report.profile.registrationYear}, ${report.emissionNorm}):\n'
          '• VHS Fair Market Value: $fmvStr (Expected Range: $rangeStr)\n'
          '• Standard IRDAI IDV: $idvStr (Delta: $diffStr / $diffPctStr)\n'
          '• VHS Health Score: ${report.vhsScore.toStringAsFixed(1)}/100 | Confidence: ${report.dataConfidencePercent}% (${report.tierLabel})\n'
          '• $highlight'
          '$caveat';
    }

    // 8. Unrecognized / gibberish input — do NOT dump a fake valuation report
    return 'I didn\'t understand "${question.trim()}".\n\n'
        'Ask me something about your $carName, for example:\n'
        '• Fair resale price or IRDAI IDV difference\n'
        '• Any engine faults or OBD health status\n'
        '• How you drove today & driving tips\n'
        '• Insurance claims, mileage, or maintenance\n\n'
        'Tip: Add a free Gemini API key in Settings for full conversational AI.';
  }

  String _answerFaultsOffline({
    required String carName,
    required IndianValuationReport report,
    required TripRecord? latestTrip,
    required OBDData? currentObd,
    required String caveat,
  }) {
    final faults = _collectActiveFaults(latestTrip, currentObd);
    final coolant = _resolveCoolantTemp(report, currentObd);
    final engineScore = latestTrip != null
        ? '${latestTrip.avgVehicleScore.toStringAsFixed(1)}/100 (${latestTrip.primaryVehicleClass})'
        : '${report.vhsScore.toStringAsFixed(1)}/100 (overall VHS)';
    final maxRpmText = latestTrip != null && latestTrip.maxRpm > 0
        ? '${latestTrip.maxRpm.round()} RPM'
        : 'N/A';

    final String coolantNote;
    if (coolant >= 103.0) {
      coolantNote = '${coolant.toStringAsFixed(1)}°C (HIGH — check radiator/coolant)';
    } else if (coolant >= 80.0) {
      coolantNote = '${coolant.toStringAsFixed(1)}°C (normal operating range)';
    } else {
      coolantNote = '${coolant.toStringAsFixed(1)}°C (engine not fully warmed up yet)';
    }

    final batteryLine = currentObd != null && currentObd.batteryVoltage > 0
        ? ' | Battery: ${currentObd.batteryVoltage.toStringAsFixed(1)}V'
        : '';

    final clearedWarning = (currentObd?.codesRecentlyClearedSuspicious ?? false)
        ? '\n• Alert: ECU fault codes were cleared recently (<35 km ago) — re-scan after a 40+ km drive.'
        : '';

    if (faults.isEmpty) {
      return 'Engine & Fault Health for $carName:\n'
          '• Active OBD-II Faults: 0 detected — no active DTC trouble codes.\n'
          '• Engine Health: $engineScore | Peak RPM: $maxRpmText\n'
          '• Coolant Temp: $coolantNote$batteryLine$clearedWarning'
          '$caveat';
    }

    final faultLines = faults.map((code) => '• $code — ${_explainDtcCode(code)}').join('\n');
    return 'Fault Alert for $carName (${faults.length} DTC code${faults.length == 1 ? '' : 's'} detected):\n'
        '$faultLines\n'
        '• Engine Health: $engineScore | Peak RPM: $maxRpmText | Coolant: $coolantNote$batteryLine$clearedWarning\n'
        '• Advice: Get these codes inspected at an authorised service centre before long highway drives or resale.'
        '$caveat';
  }

  String _answerDrivingOffline({
    required String carName,
    required TripRecord? latestTrip,
    required String caveat,
  }) {
    if (latestTrip == null) {
      return 'Driving Behaviour for $carName:\n'
          '• No saved trip telemetry found yet. Complete a trip to get your driving score, harsh braking/acceleration counts, and coaching tips.'
          '$caveat';
    }

    final tips = <String>[];
    if (latestTrip.harshBrakingCount > 0) {
      tips.add(
          'Anticipate traffic earlier to reduce harsh braking (${latestTrip.harshBrakingCount}x) — saves brake pads & fuel.');
    }
    if (latestTrip.harshAccelCount > 0) {
      tips.add(
          'Ease off sudden throttle inputs (${latestTrip.harshAccelCount}x hard accel) for smoother engine load and better mileage.');
    }
    if (latestTrip.sharpCornerCount > 0) {
      tips.add(
          'Slow down before turns (${latestTrip.sharpCornerCount}x sharp corners) to reduce tyre sidewall and suspension wear.');
    }
    if (tips.isEmpty) {
      tips.add(
          'Great smooth driving! Zero harsh events recorded — keep this steady style to maximise mileage and resale VHS.');
    }

    return 'Latest Trip Driving Review ($carName):\n'
        '• Driving Score: ${latestTrip.avgDrivingScore.toStringAsFixed(1)}/100 (${latestTrip.primaryDrivingClass})\n'
        '• Trip Summary: ${latestTrip.distanceKm.toStringAsFixed(2)} km in ${latestTrip.formattedDuration}\n'
        '• Events: ${latestTrip.harshBrakingCount} Harsh Brake • ${latestTrip.harshAccelCount} Hard Accel • ${latestTrip.sharpCornerCount} Sharp Corner\n'
        '• Coaching Tip: ${tips.join(' ')}'
        '$caveat';
  }

  String _answerGeneralCarAdviceOffline({
    required String questionLower,
    required String carName,
    required IndianValuationReport report,
    required OBDData? currentObd,
    required String caveat,
  }) {
    final p = report.profile;
    final ageStr = '${report.exactAgeYears.toStringAsFixed(1)} yrs';
    final odoStr = '${p.currentOdometerKm} km';

    if (_matchesAny(questionLower, const ['mileage', 'average', 'fuel', 'petrol', 'diesel', 'cng'])) {
      final mileageLine = p.observedMileageKmpl > 0
          ? 'Observed: ${p.observedMileageKmpl.toStringAsFixed(1)} km/l'
              '${p.oemMileage > 0 ? ' vs ARAI/OEM ${p.oemMileage.toStringAsFixed(1)} km/l' : ''}'
          : (p.oemMileage > 0
              ? 'ARAI/OEM Claimed: ${p.oemMileage.toStringAsFixed(1)} km/l (complete real trips to calibrate observed mileage)'
              : 'Not calibrated yet — real OBD trips auto-measure fuel efficiency.');
      return 'Mileage & Fuel Advice for $carName (${p.fuelType.toUpperCase()}):\n'
          '• Current Benchmark: $mileageLine\n'
          '• Profile: $ageStr old | $odoStr | Service: ${p.serviceHistory}\n'
          '• Tips: Keep tyre pressure at OEM PSI, shift smoothly under 2,500 RPM, avoid harsh acceleration, and replace air filter & engine oil on schedule.'
          '$caveat';
    }

    if (_matchesAny(questionLower, const ['battery', 'tyre', 'tire'])) {
      final batteryStatus = p.batteryAgeMonths >= 36
          ? '${p.batteryAgeMonths} months old (nearing typical 36–48 month Indian replacement window — get a load test)'
          : '${p.batteryAgeMonths} months old (within normal service life)';
      final voltNote = currentObd != null && currentObd.batteryVoltage > 0
          ? ' | Live Voltage: ${currentObd.batteryVoltage.toStringAsFixed(1)}V'
          : '';
      final tyreNote = p.tyreTreadCondition.replaceAll('_', ' ');
      final tyreAdvice = (p.tyreTreadCondition == 'below_25' || p.tyreTreadCondition == '25_to_50')
          ? 'Plan tyre replacement soon and verify wheel alignment/balancing.'
          : 'Rotate & balance tyres every 10,000 km for even wear.';
      return 'Battery & Tyre Care for $carName:\n'
          '• Battery: $batteryStatus$voltNote\n'
          '• Tyre Tread: $tyreNote — $tyreAdvice\n'
          '• Odometer: $odoStr ($ageStr old)'
          '$caveat';
    }

    final serviceNote = p.serviceHistory == 'authorized'
        ? 'Authorised OEM history is a strong plus for reliability and resale.'
        : 'Switching to documented OEM/authorised periodic service helps preserve engine health and resale value.';
    return 'Car Care & Maintenance Advice for $carName (${p.fuelType.toUpperCase()}):\n'
        '• Vehicle Profile: $ageStr old | $odoStr | Service: ${p.serviceHistory}\n'
        '• Wearables: Battery ${p.batteryAgeMonths}m old | Tyres: ${p.tyreTreadCondition.replaceAll('_', ' ')} | AC: ${p.acCondition.replaceAll('_', ' ')}\n'
        '• Checklist: Follow 10,000 km / 12-month oil & filter changes, check coolant & brake fluid every service, and keep tyre alignment updated.\n'
        '• $serviceNote'
        '$caveat';
  }

  List<String> _collectActiveFaults(TripRecord? latestTrip, OBDData? currentObd) {
    final Set<String> combined = {};
    if (latestTrip != null) {
      combined.addAll(latestTrip.detectedFaults.map((c) => c.trim().toUpperCase()).where((c) => c.isNotEmpty));
    }
    if (currentObd != null) {
      combined.addAll(currentObd.faultCodes.map((c) => c.trim().toUpperCase()).where((c) => c.isNotEmpty));
    }
    return combined.toList();
  }

  double _resolveCoolantTemp(IndianValuationReport report, OBDData? currentObd) {
    if (currentObd != null && currentObd.coolantTemp > 0) {
      return currentObd.coolantTemp;
    }
    return report.maxCoolantTemp;
  }

  bool _matchesAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  String _explainDtcCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    const knownCodes = <String, String>{
      'P0300': 'Random/multiple cylinder misfire (check spark plugs, ignition coils, or fuel injectors)',
      'P0301': 'Cylinder 1 misfire detected (inspect spark plug/coil on cylinder 1)',
      'P0302': 'Cylinder 2 misfire detected (inspect spark plug/coil on cylinder 2)',
      'P0303': 'Cylinder 3 misfire detected (inspect spark plug/coil on cylinder 3)',
      'P0304': 'Cylinder 4 misfire detected (inspect spark plug/coil on cylinder 4)',
      'P0171': 'System too lean Bank 1 (possible vacuum leak, dirty MAF sensor, or weak fuel delivery)',
      'P0172': 'System too rich Bank 1 (excess fuel — check O2 sensor, air filter, or injectors)',
      'P0420': 'Catalytic converter efficiency below threshold (exhaust/O2 sensor check needed)',
      'P0115': 'Engine coolant temperature sensor circuit malfunction',
      'P0118': 'Engine coolant temperature sensor high input (check sensor wiring & coolant level)',
      'P0128': 'Coolant thermostat below regulating temperature (thermostat may be stuck open)',
      'P0217': 'Engine coolant over-temperature condition (stop safely & inspect cooling system)',
      'P0101': 'Mass Air Flow (MAF) sensor range/performance issue (clean or inspect MAF)',
      'P0120': 'Throttle position sensor circuit malfunction',
      'P0335': 'Crankshaft position sensor circuit fault (can cause hard starting or stalling)',
      'P0401': 'Insufficient EGR flow (common carbon buildup in diesel/petrol EGR valve)',
      'P0500': 'Vehicle speed sensor malfunction',
      'P0562': 'System voltage low (check battery health & alternator charging)',
    };

    if (knownCodes.containsKey(code)) {
      return knownCodes[code]!;
    }
    if (code.startsWith('P')) {
      return 'Powertrain/Engine OBD-II fault code — scan with a workshop diagnostic tool for exact component diagnosis';
    }
    if (code.startsWith('C')) {
      return 'Chassis/ABS/Braking system fault code — inspect wheel speed sensors or ABS module';
    }
    if (code.startsWith('B')) {
      return 'Body/Cabin electrical fault code (airbag, AC, or body control module)';
    }
    if (code.startsWith('U')) {
      return 'Network/CAN-bus communication fault code between vehicle ECUs';
    }
    return 'OBD-II diagnostic fault code — recommend professional workshop inspection';
  }

  String _buildCaveat(IndianValuationReport report) {
    final notes = <String>[];
    if (report.isSimulated) {
      notes.add('Testing Mode (Simulated Data)');
    }
    if (!report.isTier2Verified) {
      notes.add('Tier 1 Preliminary — complete a ≥5 km warmed-up drive (≥80°C) or 3 trips for Tier 2 Verified VHS');
    }
    if (notes.isEmpty) return '';
    return '\n\nNote: ${notes.join(' • ')}.';
  }
}
