import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/oem_database.dart';

/// Result from either Live VAHAN RC API (RapidAPI) or honest Offline RTO Decoder.
class RtoLookupResult {
  final String normalizedReg;
  final bool isValidFormat;
  final bool isLiveVerified;
  final String rtoLocation;
  final String? makerModelRaw;
  final IndianVehicle? matchedVehicle;
  final int? registrationYear;
  final int? registrationMonth;
  final int? ownershipSerial;
  final String? fuelType;
  final String? insuranceStatus;
  final String? insuranceUpto;
  final String? rcStatus;
  final String? pucUpto;
  final String sourceLabel;
  final String? errorMessage;

  const RtoLookupResult({
    required this.normalizedReg,
    required this.isValidFormat,
    required this.isLiveVerified,
    required this.rtoLocation,
    this.makerModelRaw,
    this.matchedVehicle,
    this.registrationYear,
    this.registrationMonth,
    this.ownershipSerial,
    this.fuelType,
    this.insuranceStatus,
    this.insuranceUpto,
    this.rcStatus,
    this.pucUpto,
    required this.sourceLabel,
    this.errorMessage,
  });
}

class RtoLookupService {
  static const String _prefKeyApiKey = 'vhs_rapidapi_key';
  static const String _prefKeyApiHost = 'vhs_rapidapi_host';
  static const String defaultRapidApiHost = 'rto-vehicle-information-india.p.rapidapi.com';
  static const String defaultRapidApiKey = '';

  static const Map<String, String> _stateNames = {
    'AN': 'Andaman & Nicobar',
    'AP': 'Andhra Pradesh',
    'AR': 'Arunachal Pradesh',
    'AS': 'Assam',
    'BR': 'Bihar',
    'CG': 'Chhattisgarh',
    'CH': 'Chandigarh',
    'DD': 'Daman & Diu',
    'DL': 'Delhi',
    'GA': 'Goa',
    'GJ': 'Gujarat',
    'HP': 'Himachal Pradesh',
    'HR': 'Haryana',
    'JH': 'Jharkhand',
    'JK': 'Jammu & Kashmir',
    'KA': 'Karnataka',
    'KL': 'Kerala',
    'LA': 'Ladakh',
    'MH': 'Maharashtra',
    'ML': 'Meghalaya',
    'MN': 'Manipur',
    'MP': 'Madhya Pradesh',
    'MZ': 'Mizoram',
    'NL': 'Nagaland',
    'OD': 'Odisha',
    'PB': 'Punjab',
    'PY': 'Puducherry',
    'RJ': 'Rajasthan',
    'SK': 'Sikkim',
    'TN': 'Tamil Nadu',
    'TR': 'Tripura',
    'TS': 'Telangana',
    'UK': 'Uttarakhand',
    'UP': 'Uttar Pradesh',
    'WB': 'West Bengal',
  };

  static const Map<String, String> _rtoCities = {
    'RJ14': 'Jaipur, Rajasthan',
    'RJ20': 'Kota, Rajasthan',
    'RJ27': 'Udaipur, Rajasthan',
    'RJ19': 'Jodhpur, Rajasthan',
    'DL01': 'Mall Road, Delhi',
    'DL03': 'Sheikh Sarai, Delhi',
    'DL08': 'Wazirpur, Delhi',
    'DL8C': 'Rohini / North Delhi',
    'MH01': 'Mumbai South, Maharashtra',
    'MH02': 'Mumbai West, Maharashtra',
    'MH12': 'Pune, Maharashtra',
    'MH14': 'Pimpri-Chinchwad, Maharashtra',
    'KA01': 'Koramangala, Bengaluru',
    'KA03': 'Indiranagar, Bengaluru',
    'KA05': 'Jayanagar, Bengaluru',
    'HR26': 'Gurugram, Haryana',
    'HR51': 'Faridabad, Haryana',
    'UP16': 'Noida, Uttar Pradesh',
    'UP32': 'Lucknow, Uttar Pradesh',
    'GJ01': 'Ahmedabad, Gujarat',
    'GJ05': 'Surat, Gujarat',
    'TN01': 'Chennai Central, Tamil Nadu',
    'TS09': 'Hyderabad Central, Telangana',
    'WB02': 'Kolkata, West Bengal',
    'PB10': 'Ludhiana, Punjab',
    'CH01': 'Chandigarh',
  };

  static final RegExp _stdRegex = RegExp(r'^[A-Z]{2}[0-9]{1,2}[A-Z]{0,3}[0-9]{4}$');
  static final RegExp _bhRegex = RegExp(r'^[0-9]{2}BH[0-9]{4}[A-Z]{1,2}$');

  static Future<void> saveApiConfig(String apiKey, String apiHost) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyApiKey, apiKey.trim());
    await prefs.setString(
      _prefKeyApiHost,
      apiHost.trim().isEmpty ? defaultRapidApiHost : apiHost.trim(),
    );
  }

  static Future<Map<String, String>> getApiConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedKey = prefs.getString(_prefKeyApiKey) ?? '';
    final savedHost = prefs.getString(_prefKeyApiHost) ?? '';
    return {
      'key': savedKey.isNotEmpty ? savedKey : defaultRapidApiKey,
      'host': savedHost.isNotEmpty ? savedHost : defaultRapidApiHost,
    };
  }

  /// Decodes real RTO location & BH-series year offline. Never fabricates car models.
  static RtoLookupResult decodeOffline(String rawInput) {
    final clean = rawInput.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final isBh = _bhRegex.hasMatch(clean);
    final isStd = _stdRegex.hasMatch(clean);
    final isValid = isBh || isStd;

    String rtoLoc = 'Unknown RTO';
    int? bhYear;
    if (isBh) {
      rtoLoc = 'Bharat (BH) Series • Pan-India';
      final parsed = 2000 + int.parse(clean.substring(0, 2));
      if (parsed >= 2021 && parsed <= DateTime.now().year) {
        bhYear = parsed;
      }
    } else if (clean.length >= 4) {
      final code4 = clean.substring(0, 4);
      final code2 = clean.substring(0, 2);
      if (_rtoCities.containsKey(code4)) {
        rtoLoc = _rtoCities[code4]!;
      } else if (_stateNames.containsKey(code2)) {
        rtoLoc = '${_stateNames[code2]!} (RTO ${clean.substring(2, 4)})';
      }
    }

    return RtoLookupResult(
      normalizedReg: clean,
      isValidFormat: isValid,
      isLiveVerified: false,
      rtoLocation: rtoLoc,
      registrationYear: bhYear,
      sourceLabel: isValid
          ? 'Offline RTO Decoder (Add RapidAPI Key for live VAHAN data)'
          : 'Invalid Indian RC format',
    );
  }

  /// Performs live VAHAN RC lookup via RapidAPI when key is configured,
  /// otherwise falls back honestly to [decodeOffline] without guessing.
  static Future<RtoLookupResult> fetchLive(String rawInput) async {
    final offline = decodeOffline(rawInput);
    if (!offline.isValidFormat) return offline;

    final config = await getApiConfig();
    final apiKey = config['key'] ?? '';
    final apiHost = config['host'] ?? defaultRapidApiHost;

    if (apiKey.isEmpty) {
      return offline;
    }

    try {
      final uri = Uri.https(apiHost, '/getVehicleInfo');
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-rapidapi-key': apiKey,
              'x-rapidapi-host': apiHost,
            },
            body: jsonEncode({
              'vehicle_no': offline.normalizedReg,
              'consent': 'Y',
              'consent_text': 'I hereby give my consent for Eccentric Labs API to fetch my information',
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        return RtoLookupResult(
          normalizedReg: offline.normalizedReg,
          isValidFormat: true,
          isLiveVerified: false,
          rtoLocation: offline.rtoLocation,
          registrationYear: offline.registrationYear,
          sourceLabel: 'Live API Error (${response.statusCode}) • Offline RTO used',
          errorMessage: 'API returned HTTP ${response.statusCode}. Check your RapidAPI key/quota.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['status'] == false) {
        final msg = decoded['message']?.toString() ?? 'Vehicle record not found.';
        return RtoLookupResult(
          normalizedReg: offline.normalizedReg,
          isValidFormat: true,
          isLiveVerified: false,
          rtoLocation: offline.rtoLocation,
          registrationYear: offline.registrationYear,
          sourceLabel: 'VAHAN: $msg',
          errorMessage: msg,
        );
      }

      final Map<String, dynamic> data = (decoded is Map<String, dynamic>)
          ? ((decoded['result'] is Map<String, dynamic>)
              ? decoded['result'] as Map<String, dynamic>
              : (decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : decoded))
          : {};

      final maker = _firstNonEmpty(data, ['maker_description', 'maker', 'brand', 'manufacturer', 'maker_name']);
      final model = _firstNonEmpty(data, ['maker_model', 'model', 'vehicle_model', 'model_name']);
      final fuel = _firstNonEmpty(data, ['fuel_type', 'fuel_descr', 'fuel', 'fuel_desc']);
      final regDateStr = _firstNonEmpty(data, ['registration_date', 'reg_date', 'regDate', 'rc_regn_dt']);
      final insUptoStr = _firstNonEmpty(data, ['insurance_upto', 'insurance_validity', 'rc_insurance_upto']);
      final pucUptoStr = _firstNonEmpty(data, ['pucc_upto', 'puc_upto', 'rc_pucc_upto']);
      final rcStatus = _firstNonEmpty(data, ['rc_status', 'status', 'rc_status_as_on']);
      final rtoName = _firstNonEmpty(data, ['registered_at', 'rto', 'rto_name', 'rc_registered_at']);
      final ownerNumRaw = _firstNonEmpty(data, ['owner_number', 'owner_sr_no', 'ownership', 'rc_owner_sr']);

      final combinedModel = '$maker $model'.trim();
      final matched = _matchOemVehicle(combinedModel);
      final parsedRegDate = _parseDate(regDateStr);
      final parsedInsDate = _parseDate(insUptoStr);
      final insStatus = parsedInsDate != null
          ? (parsedInsDate.isAfter(DateTime.now()) ? 'comprehensive' : 'expired')
          : null;

      int? ownerSerial;
      final ownerDigit = RegExp(r'[1-9]').firstMatch(ownerNumRaw)?.group(0);
      if (ownerDigit != null) {
        ownerSerial = int.parse(ownerDigit).clamp(1, 3);
      }

      return RtoLookupResult(
        normalizedReg: offline.normalizedReg,
        isValidFormat: true,
        isLiveVerified: true,
        rtoLocation: rtoName.isNotEmpty ? rtoName : offline.rtoLocation,
        makerModelRaw: combinedModel.isNotEmpty ? combinedModel : null,
        matchedVehicle: matched,
        registrationYear: parsedRegDate?.year ?? offline.registrationYear,
        registrationMonth: parsedRegDate?.month,
        ownershipSerial: ownerSerial,
        fuelType: fuel.isNotEmpty ? _normalizeFuel(fuel) : matched?.fuelType,
        insuranceStatus: insStatus,
        insuranceUpto: insUptoStr.isNotEmpty ? insUptoStr : null,
        rcStatus: rcStatus.isNotEmpty ? rcStatus : null,
        pucUpto: pucUptoStr.isNotEmpty ? pucUptoStr : null,
        sourceLabel: 'Live VAHAN RC Verified',
      );
    } catch (e) {
      return RtoLookupResult(
        normalizedReg: offline.normalizedReg,
        isValidFormat: true,
        isLiveVerified: false,
        rtoLocation: offline.rtoLocation,
        registrationYear: offline.registrationYear,
        sourceLabel: 'Network error • Offline RTO used',
        errorMessage: 'Could not reach VAHAN API. Check internet or API host.',
      );
    }
  }

  static String _firstNonEmpty(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && v.toString().trim().isNotEmpty && v.toString().trim().toLowerCase() != 'null') {
        return v.toString().trim();
      }
    }
    return '';
  }

  static IndianVehicle? _matchOemVehicle(String query) {
    if (query.isEmpty) return null;
    final direct = OemDatabase.search(query);
    if (direct.isNotEmpty) return direct.first;
    for (final token in query.split(RegExp(r'\s+'))) {
      if (token.length >= 3) {
        final hits = OemDatabase.search(token);
        if (hits.isNotEmpty) return hits.first;
      }
    }
    return null;
  }

  static DateTime? _parseDate(String raw) {
    if (raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;
    // dd-MMM-yyyy or dd/MM/yyyy or dd-MM-yyyy
    final parts = raw.split(RegExp(r'[-/]'));
    if (parts.length == 3) {
      final y = int.tryParse(parts[2]);
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]) ?? _monthFromName(parts[1]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    return null;
  }

  static int? _monthFromName(String s) {
    const months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    final idx = months.indexOf(s.toLowerCase().substring(0, s.length >= 3 ? 3 : s.length));
    return idx >= 0 ? idx + 1 : null;
  }

  static String _normalizeFuel(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('diesel')) return 'diesel';
    if (lower.contains('cng')) return 'cng';
    if (lower.contains('elec') || lower.contains('ev')) return 'electric';
    return 'petrol';
  }
}
