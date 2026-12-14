/// Comprehensive Offline Indian OEM Vehicle Database
/// Zero paid APIs required — anchors every vehicle's VHS & Resale Valuation
/// to its exact OEM Ex-Showroom Price, ARAI Claimed Mileage, Max RPM, and Market Retention.

class IndianVehicle {
  final String brand;
  final String model;
  final String variant;
  final String type; // 'hatchback' | 'sedan' | 'suv' | 'muv' | 'luxury' | 'bike' | 'scooter'
  final String fuelType; // 'petrol' | 'diesel' | 'cng' | 'hybrid' | 'electric'
  final int engineCC;
  final double oemPrice; // Original Ex-Showroom price in INR
  final double oemMileage; // ARAI claimed mileage (km/l, km/kg, or km/charge for EV)
  final int maxRpm; // Rated max RPM for accurate OBD stress calculation
  final double maxTorqueNm; // Rated peak torque in Nm
  final double resaleRetention; // Indian secondary market demand multiplier (0.80 - 1.08)

  const IndianVehicle({
    required this.brand,
    required this.model,
    required this.variant,
    required this.type,
    required this.fuelType,
    required this.engineCC,
    required this.oemPrice,
    required this.oemMileage,
    this.maxRpm = 6000,
    this.maxTorqueNm = 115.0,
    this.resaleRetention = 1.0,
  });

  bool get isTwoWheeler => type == 'bike' || type == 'scooter';
  bool get isCar => !isTwoWheeler;
  String get displayName => '$brand $model $variant';
  String get shortName => '$brand $model';
}

class OemDatabase {
  static const List<IndianVehicle> vehicles = [
    // ─────────────────────── MARUTI SUZUKI (High Resale Retention) ───────────────────────
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Alto K10', variant: 'STD', type: 'hatchback', fuelType: 'petrol', engineCC: 998, oemPrice: 399000, oemMileage: 24.39, maxRpm: 6000, maxTorqueNm: 89.0, resaleRetention: 1.04),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Alto K10', variant: 'VXI+', type: 'hatchback', fuelType: 'petrol', engineCC: 998, oemPrice: 535000, oemMileage: 24.90, maxRpm: 6000, maxTorqueNm: 89.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'LXI 1.0', type: 'hatchback', fuelType: 'petrol', engineCC: 998, oemPrice: 554000, oemMileage: 24.35, maxRpm: 6000, maxTorqueNm: 89.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'VXI 1.2', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 625000, oemMileage: 23.56, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'WagonR', variant: 'VXI CNG', type: 'hatchback', fuelType: 'cng', engineCC: 998, oemPrice: 645000, oemMileage: 33.47, maxRpm: 6000, maxTorqueNm: 82.1, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Celerio', variant: 'VXI', type: 'hatchback', fuelType: 'petrol', engineCC: 998, oemPrice: 584000, oemMileage: 25.24, maxRpm: 6000, maxTorqueNm: 89.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'LXI', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 649000, oemMileage: 24.80, maxRpm: 6000, maxTorqueNm: 112.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'VXI', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 729000, oemMileage: 24.80, maxRpm: 6000, maxTorqueNm: 112.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'ZXI+', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 899000, oemMileage: 25.75, maxRpm: 6000, maxTorqueNm: 112.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Swift', variant: 'VDI (Diesel)', type: 'hatchback', fuelType: 'diesel', engineCC: 1248, oemPrice: 745000, oemMileage: 28.40, maxRpm: 4500, maxTorqueNm: 190.0, resaleRetention: 1.04),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Sigma', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 666000, oemMileage: 22.35, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Zeta', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 843000, oemMileage: 22.35, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Baleno', variant: 'Alpha AMT', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 988000, oemMileage: 22.94, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'VXI', type: 'sedan', fuelType: 'petrol', engineCC: 1197, oemPrice: 779000, oemMileage: 24.79, maxRpm: 6000, maxTorqueNm: 112.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'VXI CNG', type: 'sedan', fuelType: 'cng', engineCC: 1197, oemPrice: 874000, oemMileage: 33.73, maxRpm: 6000, maxTorqueNm: 101.8, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Dzire', variant: 'ZXI+', type: 'sedan', fuelType: 'petrol', engineCC: 1197, oemPrice: 969000, oemMileage: 25.71, maxRpm: 6000, maxTorqueNm: 112.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Fronx', variant: 'Delta 1.2', type: 'suv', fuelType: 'petrol', engineCC: 1197, oemPrice: 838000, oemMileage: 21.79, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.04),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Fronx', variant: 'Alpha 1.0 Turbo', type: 'suv', fuelType: 'petrol', engineCC: 998, oemPrice: 1148000, oemMileage: 21.50, maxRpm: 5500, maxTorqueNm: 147.6, resaleRetention: 1.04),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Brezza', variant: 'LXI', type: 'suv', fuelType: 'petrol', engineCC: 1462, oemPrice: 834000, oemMileage: 17.38, maxRpm: 6000, maxTorqueNm: 136.8, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Brezza', variant: 'ZXI', type: 'suv', fuelType: 'petrol', engineCC: 1462, oemPrice: 1114000, oemMileage: 19.89, maxRpm: 6000, maxTorqueNm: 136.8, resaleRetention: 1.06),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Ertiga', variant: 'VXI', type: 'muv', fuelType: 'petrol', engineCC: 1462, oemPrice: 983000, oemMileage: 20.51, maxRpm: 6000, maxTorqueNm: 136.8, resaleRetention: 1.07),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Ertiga', variant: 'VXI CNG', type: 'muv', fuelType: 'cng', engineCC: 1462, oemPrice: 1078000, oemMileage: 26.11, maxRpm: 6000, maxTorqueNm: 121.5, resaleRetention: 1.08),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Grand Vitara', variant: 'Delta Smart Hybrid', type: 'suv', fuelType: 'petrol', engineCC: 1462, oemPrice: 1220000, oemMileage: 21.11, maxRpm: 6000, maxTorqueNm: 136.8, resaleRetention: 1.05),
    IndianVehicle(brand: 'Maruti Suzuki', model: 'Grand Vitara', variant: 'Zeta+ Strong Hybrid', type: 'suv', fuelType: 'hybrid', engineCC: 1490, oemPrice: 1843000, oemMileage: 27.97, maxRpm: 5500, maxTorqueNm: 122.0, resaleRetention: 1.05),

    // ─────────────────────── HYUNDAI ───────────────────────
    IndianVehicle(brand: 'Hyundai', model: 'Grand i10 Nios', variant: 'Sportz', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 736000, oemMileage: 20.70, maxRpm: 6300, maxTorqueNm: 113.8, resaleRetention: 1.01),
    IndianVehicle(brand: 'Hyundai', model: 'Exter', variant: 'SX', type: 'suv', fuelType: 'petrol', engineCC: 1197, oemPrice: 823000, oemMileage: 19.40, maxRpm: 6300, maxTorqueNm: 113.8, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'i20', variant: 'Sportz', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 838000, oemMileage: 20.00, maxRpm: 6300, maxTorqueNm: 114.7, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'i20', variant: 'Asta (O)', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 999000, oemMileage: 20.35, maxRpm: 6300, maxTorqueNm: 114.7, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'Aura', variant: 'SX CNG', type: 'sedan', fuelType: 'cng', engineCC: 1197, oemPrice: 831000, oemMileage: 28.00, maxRpm: 6000, maxTorqueNm: 95.2, resaleRetention: 1.01),
    IndianVehicle(brand: 'Hyundai', model: 'Venue', variant: 'S 1.2 Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1197, oemPrice: 911000, oemMileage: 17.50, maxRpm: 6300, maxTorqueNm: 114.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'Venue', variant: 'SX 1.0 Turbo', type: 'suv', fuelType: 'petrol', engineCC: 998, oemPrice: 1150000, oemMileage: 18.31, maxRpm: 6000, maxTorqueNm: 172.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'Venue', variant: 'SX Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1245000, oemMileage: 23.40, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Hyundai', model: 'Verna', variant: 'SX 1.5 Petrol', type: 'sedan', fuelType: 'petrol', engineCC: 1497, oemPrice: 1302000, oemMileage: 18.60, maxRpm: 6500, maxTorqueNm: 143.8, resaleRetention: 1.00),
    IndianVehicle(brand: 'Hyundai', model: 'Verna', variant: 'SX (O) 1.5 Turbo', type: 'sedan', fuelType: 'petrol', engineCC: 1482, oemPrice: 1629000, oemMileage: 20.00, maxRpm: 6000, maxTorqueNm: 253.0, resaleRetention: 1.00),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'E 1.5 Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1497, oemPrice: 1100000, oemMileage: 17.40, maxRpm: 6500, maxTorqueNm: 144.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'SX Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1497, oemPrice: 1527000, oemMileage: 17.40, maxRpm: 6500, maxTorqueNm: 144.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Hyundai', model: 'Creta', variant: 'SX (O) Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1900000, oemMileage: 21.80, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Hyundai', model: 'Alcazar', variant: 'Signature Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 2120000, oemMileage: 20.40, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.00),

    // ─────────────────────── TATA MOTORS ───────────────────────
    IndianVehicle(brand: 'Tata', model: 'Tiago', variant: 'XT Petrol', type: 'hatchback', fuelType: 'petrol', engineCC: 1199, oemPrice: 640000, oemMileage: 20.09, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 0.98),
    IndianVehicle(brand: 'Tata', model: 'Tiago EV', variant: 'XZ+ Tech Lux LR', type: 'hatchback', fuelType: 'electric', engineCC: 0, oemPrice: 1049000, oemMileage: 315.0, maxRpm: 8000, maxTorqueNm: 114.0, resaleRetention: 0.93),
    IndianVehicle(brand: 'Tata', model: 'Altroz', variant: 'XZ Petrol', type: 'hatchback', fuelType: 'petrol', engineCC: 1199, oemPrice: 860000, oemMileage: 19.33, maxRpm: 6000, maxTorqueNm: 115.0, resaleRetention: 0.99),
    IndianVehicle(brand: 'Tata', model: 'Punch', variant: 'Pure', type: 'suv', fuelType: 'petrol', engineCC: 1199, oemPrice: 613000, oemMileage: 20.09, maxRpm: 6000, maxTorqueNm: 115.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Tata', model: 'Punch', variant: 'Accomplished+', type: 'suv', fuelType: 'petrol', engineCC: 1199, oemPrice: 835000, oemMileage: 20.09, maxRpm: 6000, maxTorqueNm: 115.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Tata', model: 'Punch EV', variant: 'Empowered+ LR', type: 'suv', fuelType: 'electric', engineCC: 0, oemPrice: 1429000, oemMileage: 421.0, maxRpm: 8000, maxTorqueNm: 190.0, resaleRetention: 0.94),
    IndianVehicle(brand: 'Tata', model: 'Nexon', variant: 'Smart+ Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1199, oemPrice: 910000, oemMileage: 17.44, maxRpm: 5800, maxTorqueNm: 170.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Tata', model: 'Nexon', variant: 'Creative+ Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1199, oemPrice: 1220000, oemMileage: 17.44, maxRpm: 5800, maxTorqueNm: 170.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Tata', model: 'Nexon', variant: 'Creative Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1497, oemPrice: 1300000, oemMileage: 23.23, maxRpm: 4000, maxTorqueNm: 260.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Tata', model: 'Nexon EV', variant: 'Empowered+ LR', type: 'suv', fuelType: 'electric', engineCC: 0, oemPrice: 1699000, oemMileage: 465.0, maxRpm: 8000, maxTorqueNm: 215.0, resaleRetention: 0.94),
    IndianVehicle(brand: 'Tata', model: 'Curvv', variant: 'Accomplished+ S', type: 'suv', fuelType: 'diesel', engineCC: 1497, oemPrice: 1599000, oemMileage: 22.40, maxRpm: 4000, maxTorqueNm: 260.0, resaleRetention: 1.00),
    IndianVehicle(brand: 'Tata', model: 'Harrier', variant: 'Pure+ Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1956, oemPrice: 1869000, oemMileage: 16.80, maxRpm: 4000, maxTorqueNm: 350.0, resaleRetention: 1.00),
    IndianVehicle(brand: 'Tata', model: 'Harrier', variant: 'Fearless+ AT', type: 'suv', fuelType: 'diesel', engineCC: 1956, oemPrice: 2599000, oemMileage: 14.60, maxRpm: 4000, maxTorqueNm: 350.0, resaleRetention: 1.00),
    IndianVehicle(brand: 'Tata', model: 'Safari', variant: 'Accomplished+ AT', type: 'suv', fuelType: 'diesel', engineCC: 1956, oemPrice: 2699000, oemMileage: 14.50, maxRpm: 4000, maxTorqueNm: 350.0, resaleRetention: 1.00),

    // ─────────────────────── MAHINDRA ───────────────────────
    IndianVehicle(brand: 'Mahindra', model: 'XUV 3XO', variant: 'AX5 Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1197, oemPrice: 1069000, oemMileage: 18.89, maxRpm: 5500, maxTorqueNm: 200.0, resaleRetention: 1.01),
    IndianVehicle(brand: 'Mahindra', model: 'Bolero', variant: 'B6', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1000000, oemMileage: 16.00, maxRpm: 3800, maxTorqueNm: 210.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Mahindra', model: 'Thar', variant: 'AX Opt RWD Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1497, oemPrice: 1135000, oemMileage: 15.20, maxRpm: 4000, maxTorqueNm: 300.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Mahindra', model: 'Thar', variant: 'LX 4x4 Diesel AT', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 1760000, oemMileage: 15.20, maxRpm: 4000, maxTorqueNm: 300.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Mahindra', model: 'Thar Roxx', variant: 'AX7L 4WD Diesel', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 2249000, oemMileage: 15.20, maxRpm: 4000, maxTorqueNm: 370.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio Classic', variant: 'S11', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 1742000, oemMileage: 15.00, maxRpm: 4000, maxTorqueNm: 300.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio-N', variant: 'Z6 Diesel', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 1700000, oemMileage: 15.42, maxRpm: 4000, maxTorqueNm: 400.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Mahindra', model: 'Scorpio-N', variant: 'Z8L Diesel AT', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 2195000, oemMileage: 15.00, maxRpm: 4000, maxTorqueNm: 400.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Mahindra', model: 'XUV700', variant: 'AX5 Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1999, oemPrice: 1769000, oemMileage: 13.00, maxRpm: 5500, maxTorqueNm: 380.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Mahindra', model: 'XUV700', variant: 'AX7L Diesel AT', type: 'suv', fuelType: 'diesel', engineCC: 2184, oemPrice: 2499000, oemMileage: 16.57, maxRpm: 4000, maxTorqueNm: 450.0, resaleRetention: 1.04),

    // ─────────────────────── TOYOTA (Highest Resale Value in India) ───────────────────────
    IndianVehicle(brand: 'Toyota', model: 'Glanza', variant: 'G', type: 'hatchback', fuelType: 'petrol', engineCC: 1197, oemPrice: 878000, oemMileage: 22.35, maxRpm: 6000, maxTorqueNm: 113.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Toyota', model: 'Urban Cruiser Hyryder', variant: 'V Strong Hybrid', type: 'suv', fuelType: 'hybrid', engineCC: 1490, oemPrice: 1999000, oemMileage: 27.97, maxRpm: 5500, maxTorqueNm: 122.0, resaleRetention: 1.06),
    IndianVehicle(brand: 'Toyota', model: 'Innova Crysta', variant: '2.4 GX MT', type: 'muv', fuelType: 'diesel', engineCC: 2393, oemPrice: 1999000, oemMileage: 13.68, maxRpm: 3800, maxTorqueNm: 343.0, resaleRetention: 1.08),
    IndianVehicle(brand: 'Toyota', model: 'Innova Crysta', variant: '2.4 ZX', type: 'muv', fuelType: 'diesel', engineCC: 2393, oemPrice: 2630000, oemMileage: 13.68, maxRpm: 3800, maxTorqueNm: 343.0, resaleRetention: 1.08),
    IndianVehicle(brand: 'Toyota', model: 'Innova Hycross', variant: 'ZX (O) Hybrid', type: 'muv', fuelType: 'hybrid', engineCC: 1987, oemPrice: 3098000, oemMileage: 23.24, maxRpm: 6000, maxTorqueNm: 188.0, resaleRetention: 1.08),
    IndianVehicle(brand: 'Toyota', model: 'Fortuner', variant: '4x2 AT Diesel', type: 'suv', fuelType: 'diesel', engineCC: 2755, oemPrice: 3820000, oemMileage: 14.40, maxRpm: 3800, maxTorqueNm: 500.0, resaleRetention: 1.08),
    IndianVehicle(brand: 'Toyota', model: 'Fortuner', variant: 'Legender 4x4 AT', type: 'suv', fuelType: 'diesel', engineCC: 2755, oemPrice: 4764000, oemMileage: 14.20, maxRpm: 3800, maxTorqueNm: 500.0, resaleRetention: 1.08),

    // ─────────────────────── HONDA ───────────────────────
    IndianVehicle(brand: 'Honda', model: 'Amaze', variant: 'VX', type: 'sedan', fuelType: 'petrol', engineCC: 1199, oemPrice: 904000, oemMileage: 18.60, maxRpm: 6200, maxTorqueNm: 110.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Honda', model: 'City', variant: 'V MT', type: 'sedan', fuelType: 'petrol', engineCC: 1498, oemPrice: 1270000, oemMileage: 17.80, maxRpm: 6600, maxTorqueNm: 145.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Honda', model: 'City', variant: 'ZX CVT', type: 'sedan', fuelType: 'petrol', engineCC: 1498, oemPrice: 1635000, oemMileage: 18.40, maxRpm: 6600, maxTorqueNm: 145.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Honda', model: 'City e:HEV', variant: 'ZX Hybrid', type: 'sedan', fuelType: 'hybrid', engineCC: 1498, oemPrice: 2055000, oemMileage: 27.13, maxRpm: 6400, maxTorqueNm: 253.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Honda', model: 'Elevate', variant: 'ZX CVT', type: 'suv', fuelType: 'petrol', engineCC: 1498, oemPrice: 1643000, oemMileage: 16.92, maxRpm: 6600, maxTorqueNm: 145.0, resaleRetention: 1.02),

    // ─────────────────────── KIA ───────────────────────
    IndianVehicle(brand: 'Kia', model: 'Sonet', variant: 'HTX 1.0 Turbo', type: 'suv', fuelType: 'petrol', engineCC: 998, oemPrice: 1169000, oemMileage: 18.70, maxRpm: 6000, maxTorqueNm: 172.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Kia', model: 'Sonet', variant: 'GTX+ Diesel AT', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1569000, oemMileage: 19.00, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.02),
    IndianVehicle(brand: 'Kia', model: 'Seltos', variant: 'HTK+ Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1497, oemPrice: 1405000, oemMileage: 17.00, maxRpm: 6500, maxTorqueNm: 144.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Kia', model: 'Seltos', variant: 'GTX+ Diesel AT', type: 'suv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1999000, oemMileage: 19.10, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.03),
    IndianVehicle(brand: 'Kia', model: 'Carens', variant: 'Luxury Plus Diesel', type: 'muv', fuelType: 'diesel', engineCC: 1493, oemPrice: 1895000, oemMileage: 21.00, maxRpm: 4200, maxTorqueNm: 250.0, resaleRetention: 1.02),

    // ─────────────────────── SKODA / VOLKSWAGEN / MG / RENAULT / JEEP ───────────────────────
    IndianVehicle(brand: 'Skoda', model: 'Slavia', variant: 'Style 1.0 TSI', type: 'sedan', fuelType: 'petrol', engineCC: 999, oemPrice: 1489000, oemMileage: 19.47, maxRpm: 5800, maxTorqueNm: 178.0, resaleRetention: 0.94),
    IndianVehicle(brand: 'Skoda', model: 'Kushaq', variant: 'Monte Carlo 1.5 TSI', type: 'suv', fuelType: 'petrol', engineCC: 1498, oemPrice: 1889000, oemMileage: 18.86, maxRpm: 6000, maxTorqueNm: 250.0, resaleRetention: 0.94),
    IndianVehicle(brand: 'Volkswagen', model: 'Virtus', variant: 'GT Plus 1.5 TSI', type: 'sedan', fuelType: 'petrol', engineCC: 1498, oemPrice: 1915000, oemMileage: 19.62, maxRpm: 6000, maxTorqueNm: 250.0, resaleRetention: 0.95),
    IndianVehicle(brand: 'Volkswagen', model: 'Taigun', variant: 'Highline 1.0 TSI', type: 'suv', fuelType: 'petrol', engineCC: 999, oemPrice: 1399000, oemMileage: 19.87, maxRpm: 5800, maxTorqueNm: 178.0, resaleRetention: 0.95),
    IndianVehicle(brand: 'MG', model: 'Hector', variant: 'Sharp Pro Petrol', type: 'suv', fuelType: 'petrol', engineCC: 1451, oemPrice: 2015000, oemMileage: 13.79, maxRpm: 5600, maxTorqueNm: 250.0, resaleRetention: 0.92),
    IndianVehicle(brand: 'MG', model: 'Windsor EV', variant: 'Essence', type: 'suv', fuelType: 'electric', engineCC: 0, oemPrice: 1550000, oemMileage: 331.0, maxRpm: 8000, maxTorqueNm: 200.0, resaleRetention: 0.93),
    IndianVehicle(brand: 'Renault', model: 'Kwid', variant: 'Climber 1.0', type: 'hatchback', fuelType: 'petrol', engineCC: 999, oemPrice: 588000, oemMileage: 21.70, maxRpm: 5800, maxTorqueNm: 91.0, resaleRetention: 0.91),
    IndianVehicle(brand: 'Renault', model: 'Kiger', variant: 'RXZ Turbo', type: 'suv', fuelType: 'petrol', engineCC: 999, oemPrice: 1000000, oemMileage: 20.50, maxRpm: 5800, maxTorqueNm: 160.0, resaleRetention: 0.92),
    IndianVehicle(brand: 'Jeep', model: 'Compass', variant: 'Limited (O) Diesel', type: 'suv', fuelType: 'diesel', engineCC: 1956, oemPrice: 2830000, oemMileage: 17.10, maxRpm: 4000, maxTorqueNm: 350.0, resaleRetention: 0.91),
    IndianVehicle(brand: 'Ford', model: 'EcoSport', variant: 'Titanium 1.5 TDCi', type: 'suv', fuelType: 'diesel', engineCC: 1498, oemPrice: 1050000, oemMileage: 21.70, maxRpm: 4000, maxTorqueNm: 215.0, resaleRetention: 0.90),

    // ─────────────────────── LUXURY SEGMENT (BMW / MERCEDES / AUDI) ───────────────────────
    IndianVehicle(brand: 'BMW', model: '3 Series Gran Limousine', variant: '330Li M Sport', type: 'luxury', fuelType: 'petrol', engineCC: 1998, oemPrice: 6060000, oemMileage: 15.39, maxRpm: 6500, maxTorqueNm: 400.0, resaleRetention: 0.84),
    IndianVehicle(brand: 'BMW', model: 'X1', variant: 'sDrive18d M Sport', type: 'luxury', fuelType: 'diesel', engineCC: 1995, oemPrice: 5250000, oemMileage: 20.37, maxRpm: 4500, maxTorqueNm: 360.0, resaleRetention: 0.85),
    IndianVehicle(brand: 'BMW', model: '5 Series', variant: '530Li M Sport', type: 'luxury', fuelType: 'petrol', engineCC: 1998, oemPrice: 7290000, oemMileage: 15.70, maxRpm: 6500, maxTorqueNm: 400.0, resaleRetention: 0.82),
    IndianVehicle(brand: 'Mercedes-Benz', model: 'C-Class', variant: 'C 200', type: 'luxury', fuelType: 'petrol', engineCC: 1496, oemPrice: 6185000, oemMileage: 16.90, maxRpm: 6400, maxTorqueNm: 300.0, resaleRetention: 0.84),
    IndianVehicle(brand: 'Mercedes-Benz', model: 'GLA', variant: '220d 4MATIC', type: 'luxury', fuelType: 'diesel', engineCC: 1950, oemPrice: 5650000, oemMileage: 18.90, maxRpm: 4400, maxTorqueNm: 400.0, resaleRetention: 0.85),
    IndianVehicle(brand: 'Audi', model: 'A4', variant: 'Technology 40 TFSI', type: 'luxury', fuelType: 'petrol', engineCC: 1984, oemPrice: 5450000, oemMileage: 17.40, maxRpm: 6200, maxTorqueNm: 320.0, resaleRetention: 0.82),
    IndianVehicle(brand: 'Audi', model: 'Q3', variant: 'Technology 40 TFSI', type: 'luxury', fuelType: 'petrol', engineCC: 1984, oemPrice: 5094000, oemMileage: 14.93, maxRpm: 6200, maxTorqueNm: 320.0, resaleRetention: 0.83),

    // ─────────────────────── TWO-WHEELERS (BIKES & SCOOTERS) ───────────────────────
    IndianVehicle(brand: 'Royal Enfield', model: 'Classic 350', variant: 'Halcyon', type: 'bike', fuelType: 'petrol', engineCC: 349, oemPrice: 202000, oemMileage: 41.55, maxRpm: 6500, maxTorqueNm: 27.0, resaleRetention: 1.05),
    IndianVehicle(brand: 'Royal Enfield', model: 'Hunter 350', variant: 'Metro', type: 'bike', fuelType: 'petrol', engineCC: 349, oemPrice: 170000, oemMileage: 36.20, maxRpm: 6500, maxTorqueNm: 27.0, resaleRetention: 1.04),
    IndianVehicle(brand: 'Royal Enfield', model: 'Himalayan 450', variant: 'Kamet', type: 'bike', fuelType: 'petrol', engineCC: 452, oemPrice: 298000, oemMileage: 30.00, maxRpm: 8500, maxTorqueNm: 40.0, resaleRetention: 1.04),
    IndianVehicle(brand: 'Hero', model: 'Splendor Plus', variant: 'i3S', type: 'bike', fuelType: 'petrol', engineCC: 97, oemPrice: 77000, oemMileage: 70.00, maxRpm: 8000, maxTorqueNm: 8.05, resaleRetention: 1.05),
    IndianVehicle(brand: 'Bajaj', model: 'Pulsar 150', variant: 'Twin Disc', type: 'bike', fuelType: 'petrol', engineCC: 149, oemPrice: 118000, oemMileage: 47.50, maxRpm: 8500, maxTorqueNm: 13.25, resaleRetention: 1.01),
    IndianVehicle(brand: 'Bajaj', model: 'Pulsar NS200', variant: 'Dual ABS', type: 'bike', fuelType: 'petrol', engineCC: 199, oemPrice: 158000, oemMileage: 40.36, maxRpm: 9500, maxTorqueNm: 18.74, resaleRetention: 1.01),
    IndianVehicle(brand: 'TVS', model: 'Apache RTR 160 4V', variant: 'Dual Channel ABS', type: 'bike', fuelType: 'petrol', engineCC: 159, oemPrice: 138000, oemMileage: 45.00, maxRpm: 8500, maxTorqueNm: 14.73, resaleRetention: 1.01),
    IndianVehicle(brand: 'TVS', model: 'Jupiter', variant: 'ZX SmartXonnect', type: 'scooter', fuelType: 'petrol', engineCC: 113, oemPrice: 88000, oemMileage: 53.84, maxRpm: 7000, maxTorqueNm: 9.8, resaleRetention: 1.02),
    IndianVehicle(brand: 'Yamaha', model: 'R15 V4', variant: 'M', type: 'bike', fuelType: 'petrol', engineCC: 155, oemPrice: 198000, oemMileage: 55.20, maxRpm: 10500, maxTorqueNm: 14.2, resaleRetention: 1.03),
    IndianVehicle(brand: 'Honda', model: 'Activa 6G', variant: 'H-Smart', type: 'scooter', fuelType: 'petrol', engineCC: 109, oemPrice: 83000, oemMileage: 50.00, maxRpm: 7000, maxTorqueNm: 8.90, resaleRetention: 1.05),
  ];

  static List<String> getBrands() {
    return vehicles.map((v) => v.brand).toSet().toList()..sort();
  }

  static List<String> getModels(String brand) {
    return vehicles
        .where((v) => v.brand == brand)
        .map((v) => v.model)
        .toSet()
        .toList()
      ..sort();
  }

  static List<IndianVehicle> getVariants(String brand, String model) {
    return vehicles.where((v) => v.brand == brand && v.model == model).toList();
  }

  static List<IndianVehicle> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return vehicles;
    return vehicles.where((v) {
      return v.brand.toLowerCase().contains(q) ||
          v.model.toLowerCase().contains(q) ||
          v.variant.toLowerCase().contains(q) ||
          v.fuelType.toLowerCase().contains(q) ||
          v.type.toLowerCase().contains(q);
    }).toList();
  }

  static IndianVehicle? findMatch(String brand, String model, [String? variant]) {
    try {
      if (variant != null && variant.isNotEmpty) {
        return vehicles.firstWhere((v) =>
            v.brand.toLowerCase() == brand.toLowerCase() &&
            v.model.toLowerCase() == model.toLowerCase() &&
            v.variant.toLowerCase() == variant.toLowerCase());
      }
      return vehicles.firstWhere((v) =>
          v.brand.toLowerCase() == brand.toLowerCase() &&
          v.model.toLowerCase() == model.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}
