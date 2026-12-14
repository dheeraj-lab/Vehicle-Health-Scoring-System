import 'dart:math';

class RtoApiService {
  /// Simulates calling VAHAN API to fetch vehicle details
  Future<Map<String, dynamic>> fetchVehicleDetails(String regNumber) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    
    final cleanReg = regNumber.toUpperCase().replaceAll(' ', '');
    
    if (cleanReg.isEmpty || cleanReg.length < 6) {
      throw Exception('Invalid Registration Number format');
    }

    // ── SPECIFIC DEMO OVERRIDE ──
    if (cleanReg == 'KA53MP9026') {
      return {
        'brand': 'Toyota',
        'model': 'Innova Crysta',
        'variant': '2.4 GX MT',
        'type': 'car',
        'fuelType': 'diesel',
        'engineCC': 2393,
        'registrationYear': 2021,
        'chassisNumber': 'MB3HS5C${100000 + Random().nextInt(800000)}',
      };
    }

    // Deterministic mock generation based on plate characters
    final seed = cleanReg.codeUnits.fold<int>(0, (prev, curr) => prev + curr);
    
    // Simple logic: Only mark as bike if it specifically has '2W' or 'MC' 
    final isBike = cleanReg.contains('2W') || cleanReg.contains('MC');

    final carBrands = ['Hyundai', 'Maruti Suzuki', 'Tata', 'Mahindra', 'Honda'];
    final carModels = ['Creta', 'Swift', 'Nexon', 'XUV700', 'City'];
    
    final bikeBrands = ['Royal Enfield', 'TVS', 'Bajaj', 'Honda', 'Hero'];
    final bikeModels = ['Classic 350', 'Apache RTR', 'Pulsar 150', 'Activa 6G', 'Splendor Plus'];

    final brandIdx = seed % 5;
    
    if (isBike) {
      return {
        'brand': bikeBrands[brandIdx],
        'model': bikeModels[brandIdx],
        'variant': 'Standard',
        'type': 'bike',
        'fuelType': 'petrol',
        'engineCC': 100 + (seed % 300),
        'registrationYear': 2015 + (seed % 9),
        'chassisNumber': 'ME3U3S5C${100000 + (seed * 123) % 899999}',
      };
    } else {
      return {
        'brand': carBrands[brandIdx],
        'model': carModels[brandIdx],
        'variant': 'Base Model',
        'type': 'car',
        'fuelType': (seed % 2 == 0) ? 'petrol' : 'diesel',
        'engineCC': 1000 + (seed % 1000),
        'registrationYear': 2015 + (seed % 9),
        'chassisNumber': 'MALC3S5C${100000 + (seed * 123) % 899999}',
      };
    }
  }
}
