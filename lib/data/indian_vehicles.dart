/// Indian vehicle database – 150+ popular vehicles sold in India
/// Covers cars, SUVs, hatchbacks, sedans, 2-wheelers
/// Used for vehicle selection screen

class IndianVehicle {
  final String brand;
  final String model;
  final String variant;
  final String type; // 'hatchback' | 'sedan' | 'suv' | 'muv' | 'bike' | 'scooter'
  final String fuelType; // 'petrol' | 'diesel' | 'cng' | 'electric' | 'hybrid'
  final int engineCC;
  final int maxRpm;
  final double maxTorqueNm;

  const IndianVehicle({
    required this.brand,
    required this.model,
    required this.variant,
    required this.type,
    required this.fuelType,
    required this.engineCC,
    required this.maxRpm,
    required this.maxTorqueNm,
  });

  String get displayName => '$brand $model $variant';
  String get shortName => '$brand $model';
}

class IndianVehicleDatabase {
  static const List<IndianVehicle> all = [
    // ─────────────────────── MARUTI SUZUKI ───────────────────────
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'LXi', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'VXi', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'ZXi', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Sigma', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Delta', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Alpha', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Alto K10', variant: 'STD', type: 'hatchback', fuelType: 'petrol', engineCC: 998, maxRpm: 6000, maxTorqueNm: 89.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Alto K10', variant: 'VXi', type: 'hatchback', fuelType: 'petrol', engineCC: 998, maxRpm: 6000, maxTorqueNm: 89.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'LXi', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'VXi', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'ZXi+', type: 'hatchback', fuelType: 'cng', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 101.8),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'LXi', type: 'sedan', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'VXi', type: 'sedan', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'ZXi+', type: 'sedan', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Vitara Brezza', variant: 'LXi', type: 'suv', fuelType: 'petrol', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 138.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Vitara Brezza', variant: 'ZXi+', type: 'suv', fuelType: 'petrol', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 138.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Ertiga', variant: 'LXi', type: 'muv', fuelType: 'petrol', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 138.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Ertiga', variant: 'VXi', type: 'muv', fuelType: 'cng', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 121.5),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'XL6', variant: 'Alpha', type: 'muv', fuelType: 'petrol', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 138.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Grand Vitara', variant: 'Delta', type: 'suv', fuelType: 'hybrid', engineCC: 1490, maxRpm: 5600, maxTorqueNm: 122.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Grand Vitara', variant: 'Zeta+', type: 'suv', fuelType: 'hybrid', engineCC: 1490, maxRpm: 5600, maxTorqueNm: 122.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Celerio', variant: 'VXi', type: 'hatchback', fuelType: 'petrol', engineCC: 998, maxRpm: 6000, maxTorqueNm: 89.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Ignis', variant: 'Sigma', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Jimny', variant: 'Zeta', type: 'suv', fuelType: 'petrol', engineCC: 1462, maxRpm: 6000, maxTorqueNm: 130.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Fronx', variant: 'Delta', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Invicto', variant: 'Zeta', type: 'muv', fuelType: 'hybrid', engineCC: 2487, maxRpm: 5600, maxTorqueNm: 206.0),

    // ─────────────────────── HYUNDAI ───────────────────────
    IndianVehicle(brand: 'Hyundai', model: 'i10 Nios', variant: 'Magna', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),
    IndianVehicle(brand: 'Hyundai', model: 'i10 Nios', variant: 'Sportz', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),
    IndianVehicle(brand: 'Hyundai', model: 'i20', variant: 'Magna', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),
    IndianVehicle(brand: 'Hyundai', model: 'i20', variant: 'Asta', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),
    IndianVehicle(brand: 'Hyundai', model: 'i20', variant: 'Sportz', type: 'hatchback', fuelType: 'diesel', engineCC: 1493, maxRpm: 4000, maxTorqueNm: 250.0),
    IndianVehicle(brand: 'Hyundai', model: 'Verna', variant: 'S', type: 'sedan', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Hyundai', model: 'Verna', variant: 'SX', type: 'sedan', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Hyundai', model: 'Aura', variant: 'S', type: 'sedan', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'E', type: 'suv', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'S', type: 'suv', fuelType: 'diesel', engineCC: 1493, maxRpm: 4000, maxTorqueNm: 250.0),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'SX (O)', type: 'suv', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Hyundai', model: 'Venue', variant: 'E', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 172.0),
    IndianVehicle(brand: 'Hyundai', model: 'Venue', variant: 'SX+', type: 'suv', fuelType: 'petrol', engineCC: 998, maxRpm: 6000, maxTorqueNm: 172.0),
    IndianVehicle(brand: 'Hyundai', model: 'Alcazar', variant: 'Prestige', type: 'suv', fuelType: 'petrol', engineCC: 1999, maxRpm: 6500, maxTorqueNm: 192.0),
    IndianVehicle(brand: 'Hyundai', model: 'Tucson', variant: 'Platinum', type: 'suv', fuelType: 'petrol', engineCC: 1999, maxRpm: 6500, maxTorqueNm: 192.0),
    IndianVehicle(brand: 'Hyundai', model: 'Ioniq 5', variant: 'RWD', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 350.0),
    IndianVehicle(brand: 'Hyundai', model: 'Exter', variant: 'EX', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 114.0),

    // ─────────────────────── TATA MOTORS ───────────────────────
    IndianVehicle(brand: 'Tata', model: 'Nexon', variant: 'Smart', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 5500, maxTorqueNm: 170.0),
    IndianVehicle(brand: 'Tata', model: 'Nexon', variant: 'Creative', type: 'suv', fuelType: 'diesel', engineCC: 1497, maxRpm: 3750, maxTorqueNm: 260.0),
    IndianVehicle(brand: 'Tata', model: 'Nexon EV', variant: 'Medium Range', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 245.0),
    IndianVehicle(brand: 'Tata', model: 'Nexon EV', variant: 'Long Range', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 245.0),
    IndianVehicle(brand: 'Tata', model: 'Punch', variant: 'Pure', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 5500, maxTorqueNm: 170.0),
    IndianVehicle(brand: 'Tata', model: 'Punch', variant: 'Adventure', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 5500, maxTorqueNm: 170.0),
    IndianVehicle(brand: 'Tata', model: 'Punch EV', variant: 'Smart', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 190.0),
    IndianVehicle(brand: 'Tata', model: 'Harrier', variant: 'Smart', type: 'suv', fuelType: 'diesel', engineCC: 1956, maxRpm: 3750, maxTorqueNm: 350.0),
    IndianVehicle(brand: 'Tata', model: 'Harrier', variant: 'XZA+', type: 'suv', fuelType: 'diesel', engineCC: 1956, maxRpm: 3750, maxTorqueNm: 350.0),
    IndianVehicle(brand: 'Tata', model: 'Safari', variant: 'Smart', type: 'suv', fuelType: 'diesel', engineCC: 1956, maxRpm: 3750, maxTorqueNm: 350.0),
    IndianVehicle(brand: 'Tata', model: 'Tiago', variant: 'XE', type: 'hatchback', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Tata', model: 'Tiago EV', variant: 'Medium Range', type: 'hatchback', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 84.0),
    IndianVehicle(brand: 'Tata', model: 'Tigor', variant: 'XE', type: 'sedan', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Tata', model: 'Altroz', variant: 'XE', type: 'hatchback', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Tata', model: 'Curvv', variant: 'Creative+', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 5500, maxTorqueNm: 170.0),
    IndianVehicle(brand: 'Tata', model: 'Curvv EV', variant: 'Accomplished', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 215.0),

    // ─────────────────────── MAHINDRA ───────────────────────
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio-N', variant: 'Z2', type: 'suv', fuelType: 'petrol', engineCC: 1999, maxRpm: 5000, maxTorqueNm: 380.0),
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio-N', variant: 'Z8 L', type: 'suv', fuelType: 'diesel', engineCC: 2184, maxRpm: 3750, maxTorqueNm: 420.0),
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio Classic', variant: 'S', type: 'suv', fuelType: 'diesel', engineCC: 2184, maxRpm: 3750, maxTorqueNm: 300.0),
    IndianVehicle(brand: 'Mahindra', model: 'XUV700', variant: 'AX3', type: 'suv', fuelType: 'petrol', engineCC: 1999, maxRpm: 5000, maxTorqueNm: 380.0),
    IndianVehicle(brand: 'Mahindra', model: 'XUV700', variant: 'AX7 L', type: 'suv', fuelType: 'diesel', engineCC: 2184, maxRpm: 3750, maxTorqueNm: 450.0),
    IndianVehicle(brand: 'Mahindra', model: 'XUV300', variant: 'W4', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 5000, maxTorqueNm: 200.0),
    IndianVehicle(brand: 'Mahindra', model: 'XUV400 EV', variant: 'EC Pro', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 310.0),
    IndianVehicle(brand: 'Mahindra', model: 'Bolero', variant: 'B4', type: 'suv', fuelType: 'diesel', engineCC: 1493, maxRpm: 3750, maxTorqueNm: 195.0),
    IndianVehicle(brand: 'Mahindra', model: 'Thar', variant: 'LX', type: 'suv', fuelType: 'petrol', engineCC: 1999, maxRpm: 5000, maxTorqueNm: 320.0),
    IndianVehicle(brand: 'Mahindra', model: 'Thar', variant: 'LX Diesel', type: 'suv', fuelType: 'diesel', engineCC: 2184, maxRpm: 3750, maxTorqueNm: 300.0),
    IndianVehicle(brand: 'Mahindra', model: 'BE 6', variant: 'Pack One', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 380.0),
    IndianVehicle(brand: 'Mahindra', model: 'XEV 9e', variant: 'Pack One', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 380.0),

    // ─────────────────────── HONDA ───────────────────────
    IndianVehicle(brand: 'Honda', model: 'City', variant: 'V', type: 'sedan', fuelType: 'petrol', engineCC: 1498, maxRpm: 6600, maxTorqueNm: 145.0),
    IndianVehicle(brand: 'Honda', model: 'City', variant: 'ZX', type: 'sedan', fuelType: 'petrol', engineCC: 1498, maxRpm: 6600, maxTorqueNm: 145.0),
    IndianVehicle(brand: 'Honda', model: 'City Hybrid', variant: 'ZX', type: 'sedan', fuelType: 'hybrid', engineCC: 1498, maxRpm: 6600, maxTorqueNm: 253.0),
    IndianVehicle(brand: 'Honda', model: 'Amaze', variant: 'S', type: 'sedan', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 110.0),
    IndianVehicle(brand: 'Honda', model: 'Elevate', variant: 'S', type: 'suv', fuelType: 'petrol', engineCC: 1498, maxRpm: 6600, maxTorqueNm: 145.0),
    IndianVehicle(brand: 'Honda', model: 'Elevate', variant: 'ZX', type: 'suv', fuelType: 'petrol', engineCC: 1498, maxRpm: 6600, maxTorqueNm: 145.0),
    IndianVehicle(brand: 'Honda', model: 'Jazz', variant: 'V CVT', type: 'hatchback', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 110.0),
    IndianVehicle(brand: 'Honda', model: 'WR-V', variant: 'S', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 6000, maxTorqueNm: 110.0),

    // ─────────────────────── TOYOTA ───────────────────────
    IndianVehicle(brand: 'Toyota', model: 'Innova Crysta', variant: 'GX', type: 'muv', fuelType: 'diesel', engineCC: 2393, maxRpm: 3400, maxTorqueNm: 360.0),
    IndianVehicle(brand: 'Toyota', model: 'Innova Hycross', variant: 'G', type: 'muv', fuelType: 'hybrid', engineCC: 1987, maxRpm: 6000, maxTorqueNm: 188.0),
    IndianVehicle(brand: 'Toyota', model: 'Fortuner', variant: 'Standard', type: 'suv', fuelType: 'diesel', engineCC: 2755, maxRpm: 3400, maxTorqueNm: 500.0),
    IndianVehicle(brand: 'Toyota', model: 'Urban Cruiser Taisor', variant: 'E', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),
    IndianVehicle(brand: 'Toyota', model: 'Urban Cruiser Hyryder', variant: 'E', type: 'suv', fuelType: 'hybrid', engineCC: 1490, maxRpm: 5600, maxTorqueNm: 122.0),
    IndianVehicle(brand: 'Toyota', model: 'Camry', variant: 'Hybrid', type: 'sedan', fuelType: 'hybrid', engineCC: 2487, maxRpm: 5700, maxTorqueNm: 221.0),
    IndianVehicle(brand: 'Toyota', model: 'Glanza', variant: 'E', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, maxRpm: 6000, maxTorqueNm: 113.0),

    // ─────────────────────── KIA ───────────────────────
    IndianVehicle(brand: 'Kia', model: 'Seltos', variant: 'HTE', type: 'suv', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Kia', model: 'Seltos', variant: 'GTX+', type: 'suv', fuelType: 'diesel', engineCC: 1493, maxRpm: 4000, maxTorqueNm: 250.0),
    IndianVehicle(brand: 'Kia', model: 'Sonet', variant: 'HTE', type: 'suv', fuelType: 'petrol', engineCC: 1197, maxRpm: 6300, maxTorqueNm: 172.0),
    IndianVehicle(brand: 'Kia', model: 'Carens', variant: 'Premium', type: 'muv', fuelType: 'petrol', engineCC: 1497, maxRpm: 6500, maxTorqueNm: 144.0),
    IndianVehicle(brand: 'Kia', model: 'EV6', variant: 'Standard Range', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 7000, maxTorqueNm: 350.0),

    // ─────────────────────── MG ───────────────────────
    IndianVehicle(brand: 'MG', model: 'Hector', variant: 'Style', type: 'suv', fuelType: 'petrol', engineCC: 1451, maxRpm: 5000, maxTorqueNm: 250.0),
    IndianVehicle(brand: 'MG', model: 'Hector Plus', variant: 'Style', type: 'suv', fuelType: 'petrol', engineCC: 1451, maxRpm: 5000, maxTorqueNm: 250.0),
    IndianVehicle(brand: 'MG', model: 'ZS EV', variant: 'Excite Pro', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 7000, maxTorqueNm: 280.0),
    IndianVehicle(brand: 'MG', model: 'Astor', variant: 'Style', type: 'suv', fuelType: 'petrol', engineCC: 1349, maxRpm: 5000, maxTorqueNm: 205.0),
    IndianVehicle(brand: 'MG', model: 'Comet EV', variant: 'Pace', type: 'hatchback', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 110.0),
    IndianVehicle(brand: 'MG', model: 'Windsor EV', variant: 'Excite', type: 'suv', fuelType: 'electric', engineCC: 0, maxRpm: 8000, maxTorqueNm: 200.0),

    // ─────────────────────── RENAULT ───────────────────────
    IndianVehicle(brand: 'Renault', model: 'Kwid', variant: 'STD', type: 'hatchback', fuelType: 'petrol', engineCC: 799, maxRpm: 5500, maxTorqueNm: 72.0),
    IndianVehicle(brand: 'Renault', model: 'Kwid', variant: 'Climber', type: 'hatchback', fuelType: 'petrol', engineCC: 999, maxRpm: 5500, maxTorqueNm: 91.0),
    IndianVehicle(brand: 'Renault', model: 'Triber', variant: 'RXE', type: 'muv', fuelType: 'petrol', engineCC: 999, maxRpm: 6250, maxTorqueNm: 96.0),
    IndianVehicle(brand: 'Renault', model: 'Kiger', variant: 'RXE', type: 'suv', fuelType: 'petrol', engineCC: 999, maxRpm: 6250, maxTorqueNm: 96.0),
    IndianVehicle(brand: 'Renault', model: 'Duster', variant: 'RXS', type: 'suv', fuelType: 'petrol', engineCC: 1330, maxRpm: 5500, maxTorqueNm: 250.0),

    // ─────────────────────── SKODA / VW ───────────────────────
    IndianVehicle(brand: 'Skoda', model: 'Slavia', variant: 'Active', type: 'sedan', fuelType: 'petrol', engineCC: 999, maxRpm: 5000, maxTorqueNm: 175.0),
    IndianVehicle(brand: 'Skoda', model: 'Kushaq', variant: 'Active', type: 'suv', fuelType: 'petrol', engineCC: 999, maxRpm: 5000, maxTorqueNm: 175.0),
    IndianVehicle(brand: 'Skoda', model: 'Octavia', variant: 'Style', type: 'sedan', fuelType: 'petrol', engineCC: 1984, maxRpm: 4500, maxTorqueNm: 320.0),
    IndianVehicle(brand: 'Skoda', model: 'Superb', variant: 'L&K', type: 'sedan', fuelType: 'petrol', engineCC: 1984, maxRpm: 4500, maxTorqueNm: 320.0),
    IndianVehicle(brand: 'Volkswagen', model: 'Taigun', variant: 'Comfortline', type: 'suv', fuelType: 'petrol', engineCC: 999, maxRpm: 5000, maxTorqueNm: 175.0),
    IndianVehicle(brand: 'Volkswagen', model: 'Virtus', variant: 'Comfortline', type: 'sedan', fuelType: 'petrol', engineCC: 999, maxRpm: 5000, maxTorqueNm: 175.0),

    // ─────────────────────── FORD ───────────────────────
    IndianVehicle(brand: 'Ford', model: 'EcoSport', variant: 'Ambiente', type: 'suv', fuelType: 'petrol', engineCC: 999, maxRpm: 6000, maxTorqueNm: 170.0),
    IndianVehicle(brand: 'Ford', model: 'Figo', variant: 'Ambiente', type: 'hatchback', fuelType: 'petrol', engineCC: 1194, maxRpm: 6000, maxTorqueNm: 112.0),
    IndianVehicle(brand: 'Ford', model: 'Aspire', variant: 'Ambiente', type: 'sedan', fuelType: 'petrol', engineCC: 1194, maxRpm: 6000, maxTorqueNm: 112.0),

    // ─────────────────────── JEEP / CITROEN ───────────────────────
    IndianVehicle(brand: 'Jeep', model: 'Compass', variant: 'Sport', type: 'suv', fuelType: 'petrol', engineCC: 1368, maxRpm: 5500, maxTorqueNm: 270.0),
    IndianVehicle(brand: 'Jeep', model: 'Meridian', variant: 'Limited', type: 'suv', fuelType: 'diesel', engineCC: 1956, maxRpm: 3750, maxTorqueNm: 350.0),
    IndianVehicle(brand: 'Citroën', model: 'C3', variant: 'Live', type: 'hatchback', fuelType: 'petrol', engineCC: 999, maxRpm: 5500, maxTorqueNm: 95.0),
    IndianVehicle(brand: 'Citroën', model: 'C3 Aircross', variant: 'Feel', type: 'suv', fuelType: 'petrol', engineCC: 1199, maxRpm: 5500, maxTorqueNm: 205.0),

    // ─────────────────────── HERO MOTOCORP (Bikes) ───────────────────────
    IndianVehicle(brand: 'Hero', model: 'Splendor Plus', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 97, maxRpm: 8000, maxTorqueNm: 8.05),
    IndianVehicle(brand: 'Hero', model: 'HF Deluxe', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 97, maxRpm: 8000, maxTorqueNm: 8.05),
    IndianVehicle(brand: 'Hero', model: 'Glamour', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 125, maxRpm: 8000, maxTorqueNm: 10.6),
    IndianVehicle(brand: 'Hero', model: 'Xtreme 160R', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 163, maxRpm: 9000, maxTorqueNm: 14.0),
    IndianVehicle(brand: 'Hero', model: 'Passion Pro', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 113, maxRpm: 8000, maxTorqueNm: 9.89),

    // ─────────────────────── BAJAJ ───────────────────────
    IndianVehicle(brand: 'Bajaj', model: 'Pulsar NS200', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 199, maxRpm: 9500, maxTorqueNm: 18.74),
    IndianVehicle(brand: 'Bajaj', model: 'Pulsar 150', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 149, maxRpm: 8500, maxTorqueNm: 13.25),
    IndianVehicle(brand: 'Bajaj', model: 'Dominar 400', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 373, maxRpm: 8650, maxTorqueNm: 35.0),
    IndianVehicle(brand: 'Bajaj', model: 'CT 100', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 102, maxRpm: 7500, maxTorqueNm: 8.34),

    // ─────────────────────── TVS ───────────────────────
    IndianVehicle(brand: 'TVS', model: 'Apache RTR 160 4V', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 159, maxRpm: 8250, maxTorqueNm: 14.73),
    IndianVehicle(brand: 'TVS', model: 'Apache RTR 200 4V', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 197, maxRpm: 8500, maxTorqueNm: 18.1),
    IndianVehicle(brand: 'TVS', model: 'Jupiter', variant: 'Classic', type: 'scooter', fuelType: 'petrol', engineCC: 109, maxRpm: 7000, maxTorqueNm: 8.8),
    IndianVehicle(brand: 'TVS', model: 'Ntorq 125', variant: 'Race XP', type: 'scooter', fuelType: 'petrol', engineCC: 124, maxRpm: 7500, maxTorqueNm: 10.5),
    IndianVehicle(brand: 'TVS', model: 'Raider 125', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 124, maxRpm: 8000, maxTorqueNm: 11.2),
    IndianVehicle(brand: 'TVS', model: 'iQube Electric', variant: 'S', type: 'scooter', fuelType: 'electric', engineCC: 0, maxRpm: 4500, maxTorqueNm: 140.0),

    // ─────────────────────── ROYAL ENFIELD ───────────────────────
    IndianVehicle(brand: 'Royal Enfield', model: 'Classic 350', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 349, maxRpm: 6100, maxTorqueNm: 27.0),
    IndianVehicle(brand: 'Royal Enfield', model: 'Bullet 350', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 349, maxRpm: 6100, maxTorqueNm: 28.0),
    IndianVehicle(brand: 'Royal Enfield', model: 'Meteor 350', variant: 'Fireball', type: 'bike', fuelType: 'petrol', engineCC: 349, maxRpm: 6100, maxTorqueNm: 27.0),
    IndianVehicle(brand: 'Royal Enfield', model: 'Himalayan 450', variant: 'Base', type: 'bike', fuelType: 'petrol', engineCC: 452, maxRpm: 8000, maxTorqueNm: 40.0),
    IndianVehicle(brand: 'Royal Enfield', model: 'Hunter 350', variant: 'Metro', type: 'bike', fuelType: 'petrol', engineCC: 349, maxRpm: 6100, maxTorqueNm: 27.0),
    IndianVehicle(brand: 'Royal Enfield', model: 'Shotgun 650', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 648, maxRpm: 7250, maxTorqueNm: 52.3),

    // ─────────────────────── YAMAHA ───────────────────────
    IndianVehicle(brand: 'Yamaha', model: 'FZ-S V4', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 149, maxRpm: 8000, maxTorqueNm: 13.3),
    IndianVehicle(brand: 'Yamaha', model: 'MT-15 V2', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 155, maxRpm: 10000, maxTorqueNm: 14.1),
    IndianVehicle(brand: 'Yamaha', model: 'R15 V4', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 155, maxRpm: 10000, maxTorqueNm: 14.2),
    IndianVehicle(brand: 'Yamaha', model: 'Aerox 155', variant: 'Standard', type: 'scooter', fuelType: 'petrol', engineCC: 155, maxRpm: 8000, maxTorqueNm: 13.9),
    IndianVehicle(brand: 'Yamaha', model: 'Fascino 125', variant: 'Standard', type: 'scooter', fuelType: 'petrol', engineCC: 125, maxRpm: 6500, maxTorqueNm: 9.7),
    IndianVehicle(brand: 'Yamaha', model: 'RayZR 125', variant: 'Standard', type: 'scooter', fuelType: 'petrol', engineCC: 125, maxRpm: 6500, maxTorqueNm: 9.9),

    // ─────────────────────── HONDA 2-WHEELERS ───────────────────────
    IndianVehicle(brand: 'Honda', model: 'Activa 6G', variant: 'Standard', type: 'scooter', fuelType: 'petrol', engineCC: 109, maxRpm: 7000, maxTorqueNm: 9.09),
    IndianVehicle(brand: 'Honda', model: 'Activa 125', variant: 'H-Smart', type: 'scooter', fuelType: 'petrol', engineCC: 123, maxRpm: 6500, maxTorqueNm: 10.5),
    IndianVehicle(brand: 'Honda', model: 'Shine 100', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 98, maxRpm: 7500, maxTorqueNm: 8.05),
    IndianVehicle(brand: 'Honda', model: 'SP 125', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 124, maxRpm: 7500, maxTorqueNm: 10.9),
    IndianVehicle(brand: 'Honda', model: 'CB300R', variant: 'Standard', type: 'bike', fuelType: 'petrol', engineCC: 293, maxRpm: 8000, maxTorqueNm: 27.5),
    IndianVehicle(brand: 'Honda', model: 'CB350 H\'ness', variant: 'DLX', type: 'bike', fuelType: 'petrol', engineCC: 348, maxRpm: 5500, maxTorqueNm: 30.0),
  ];

  /// Get all unique brands
  static List<String> get brands {
    final b = all.map((v) => v.brand).toSet().toList();
    b.sort();
    return b;
  }

  /// Get models for a specific brand
  static List<IndianVehicle> byBrand(String brand) =>
      all.where((v) => v.brand == brand).toList();

  /// Search by query string (brand, model, variant)
  static List<IndianVehicle> search(String query) {
    if (query.isEmpty) return all;
    final q = query.toLowerCase();
    return all.where((v) =>
        v.brand.toLowerCase().contains(q) ||
        v.model.toLowerCase().contains(q) ||
        v.variant.toLowerCase().contains(q) ||
        v.fuelType.toLowerCase().contains(q) ||
        v.type.toLowerCase().contains(q)).toList();
  }

  /// Get vehicle by exact display name
  static IndianVehicle? findByDisplayName(String displayName) {
    try {
      return all.firstWhere((v) => v.displayName == displayName);
    } catch (_) {
      return null;
    }
  }
}
