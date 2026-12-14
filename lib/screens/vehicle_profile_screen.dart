import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/settings_provider.dart';
import '../providers/trip_provider.dart';
import 'vehicle/vehicle_info_form_screen.dart';

/// Complete 360° Vehicle Profile & Physical Condition Summary Screen
class VehicleProfileScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const VehicleProfileScreen({Key? key, this.onBack}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final tripProvider = Provider.of<TripProvider>(context);
    final profile = settings.vehicleProfile;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        leading: onBack != null
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack)
            : null,
        title: const Text('Vehicle & 360° Profile', style: TextStyle(color: AppColors.textPrimary)),
        actions: [
          if (profile != null)
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VehicleInfoFormScreen()),
              ),
              icon: const Icon(Icons.edit, size: 16, color: AppColors.accentMint),
              label: const Text('Edit', style: TextStyle(color: AppColors.accentMint)),
            ),
        ],
      ),
      backgroundColor: AppColors.darkBg,
      body: profile == null
          ? Center(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const VehicleInfoFormScreen()),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Set Up Vehicle'),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.accentMint.withOpacity(0.12), AppColors.cardBgLight],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.accentMint.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${profile.brand} ${profile.model} ${profile.variant}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${profile.registrationNumber} • ${profile.fuelType.toUpperCase()} • ${profile.engineCC > 0 ? "${profile.engineCC} CC" : "EV"}',
                          style: const TextStyle(color: AppColors.accentMint, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _detailCard('Mid-Life Purchase & Usage', [
                    _kv('Exact Vehicle Age', '${profile.exactAgeYears.toStringAsFixed(1)} Years (Reg ${profile.registrationMonth}/${profile.registrationYear})'),
                    _kv('OEM / Purchase Price', '₹${(profile.basePriceAnchor / 100000).toStringAsFixed(2)} Lakhs'),
                    _kv('Ownership', '${profile.ownershipSerial == 1 ? "1st" : profile.ownershipSerial == 2 ? "2nd" : "3rd+"} Owner'),
                    _kv('Odometer', '${profile.currentOdometerKm} km (~${profile.avgKmPerYear.round()} km/yr)'),
                    _kv('OEM vs Observed Mileage',
                        '${profile.oemMileage} vs ${profile.observedMileageKmpl > 0 ? "${profile.observedMileageKmpl} kmpl" : "Auto via OBD"}'),
                    _kv('Service & Insurance',
                        '${profile.serviceHistory.toUpperCase()} • ${profile.insuranceStatus.toUpperCase()}'),
                  ]),
                  _detailCard('360° Structure, Exterior & Interior Condition', [
                    _kv('Structure / Pillars / Apron', profile.structuralStatus.replaceAll('_', ' ').toUpperCase()),
                    _kv('Flood / Underbody Rust', profile.floodOrRustDamage ? 'YES (DAMAGED)' : 'CLEAN'),
                    _kv(
                      'Exterior Original Panels',
                      '${profile.exteriorZones.values.where((v) => v == "original").length} / ${profile.exteriorZones.length} Zones Original',
                    ),
                    _kv('Seat Upholstery', profile.seatCondition.replaceAll('_', ' ').toUpperCase()),
                    _kv('Dashboard & AC', '${profile.dashboardTrimCondition.toUpperCase()} • AC ${profile.acCondition.toUpperCase()}'),
                    _kv('Tyre Tread & Battery',
                        '${profile.tyreTreadCondition.replaceAll("_", "-")} • ${profile.batteryAgeMonths}m old'),
                  ]),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentMint,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const VehicleInfoFormScreen()),
                    ),
                    icon: const Icon(Icons.tune),
                    label: const Text('Update 360° Dent/Paint, Seats & Odometer',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Current Computed VHS: ${tripProvider.currentVHS.overallScore.toStringAsFixed(1)} / 100',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _detailCard(String title, List<Widget> rows) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.cardBgLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(color: AppColors.accentMint, fontWeight: FontWeight.bold, fontSize: 13.5)),
          const SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
