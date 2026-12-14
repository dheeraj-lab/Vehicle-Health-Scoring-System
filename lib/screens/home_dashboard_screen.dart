import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/constants/app_colors.dart';
import '../providers/trip_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/vhs_hero_gauge.dart';
import '../widgets/factor_breakdown_card.dart';
import '../services/vhs/vhs_calculator.dart';
import 'help/guidelines_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  final VoidCallback onStartTripPressed;
  final VoidCallback onViewHistoryPressed;
  final VoidCallback? onOpenSmartTestPressed;

  const HomeDashboardScreen({
    Key? key,
    required this.onStartTripPressed,
    required this.onViewHistoryPressed,
    this.onOpenSmartTestPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);
    final historyProvider = Provider.of<HistoryProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final currentVHS = tripProvider.currentVHS;
    final profile = settings.vehicleProfile;

    final int verifiedTrips = historyProvider.trips.where((t) => !t.isRejected).length;
    final bool hasFinalReport = verifiedTrips > 0;
    final bool isPhase2Verified = verifiedTrips >= 3;
    final bool isTest = tripProvider.isTestingMode;

    double? finalValueInr;
    if (hasFinalReport && profile != null && profile.basePriceAnchor > 0) {
      finalValueInr = tripProvider.vhsCalculator.computeValuation(profile, currentVHS.overallScore);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vehicle Health'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: AppColors.accentMint),
            tooltip: 'Help',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GuidelinesScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.history, color: AppColors.accentMint),
            tooltip: 'History',
            onPressed: onViewHistoryPressed,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Mode Switch (Testing Build) vs Production OBD Ready Pill ──
              if (AppConfig.isTestingBuild)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isTest ? AppColors.warningAmber.withOpacity(0.12) : AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isTest ? AppColors.warningAmber.withOpacity(0.65) : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isTest ? Icons.science_rounded : Icons.bluetooth_connected,
                        color: isTest ? AppColors.warningAmber : AppColors.accentMint,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isTest ? 'FOR TESTING PURPOSE (NO CAR)' : 'REAL CAR MODE (OBD REQUIRED)',
                              style: TextStyle(
                                color: isTest ? AppColors.warningAmber : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              isTest
                                  ? 'Same flow using simulated OBD & trip data'
                                  : 'Requires ELM327 OBD-II dongle & running engine',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isTest,
                        activeColor: AppColors.warningAmber,
                        onChanged: tripProvider.isTripRunning ? null : (v) => tripProvider.setTestingMode(v),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: tripProvider.isLiveOBD
                          ? AppColors.accentMint.withOpacity(0.6)
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        tripProvider.isLiveOBD
                            ? Icons.bluetooth_connected
                            : Icons.bluetooth_searching_rounded,
                        color: AppColors.accentMint,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tripProvider.isLiveOBD
                                  ? 'OBD-II CONNECTED'
                                  : 'OBD-II READY',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              tripProvider.isLiveOBD
                                  ? 'Live ELM327 ECU link active'
                                  : 'Plug ELM327 into OBD-II port to start automatic trip',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentMint.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tripProvider.isLiveOBD ? 'LIVE' : 'READY',
                          style: const TextStyle(
                            color: AppColors.accentMint,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Active Vehicle Card ──
              if (profile != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        profile.isTwoWheeler ? Icons.two_wheeler : Icons.directions_car_rounded,
                        color: AppColors.accentMint,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${profile.brand} ${profile.model} ${profile.variant}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${profile.registrationNumber.isNotEmpty ? "${profile.registrationNumber} • " : ""}${profile.exactAgeYears.toStringAsFixed(1)} yr • ${profile.currentOdometerKm} km',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      if (finalValueInr != null && finalValueInr > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.accentMint.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.accentMint.withOpacity(0.5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('FINAL VALUE',
                                  style: TextStyle(fontSize: 8.5, color: AppColors.textMuted)),
                              Text(
                                finalValueInr >= 100000
                                    ? '₹${(finalValueInr / 100000).toStringAsFixed(2)}L'
                                    : '₹${finalValueInr.round()}',
                                style: const TextStyle(
                                  color: AppColors.accentMint,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.darkBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: const Text(
                            'PENDING',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                ),

              // ── BEFORE FINAL REPORT: Guided Step-by-Step Flow (No Fake Score!) ──
              if (!hasFinalReport) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.darkBg,
                          border: Border.all(
                            color: isTest ? AppColors.warningAmber.withOpacity(0.5) : AppColors.divider,
                            width: 3,
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            '-- / 100',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warningAmber.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.warningAmber.withOpacity(0.5)),
                        ),
                        child: const Text(
                          'PHASE 1: 0/3 VERIFIED TRIPS',
                          style: TextStyle(
                            color: AppColors.warningAmber,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Final Health Score Pending',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isTest
                            ? 'Complete the simulated trip below to generate your final test score & value.'
                            : 'Complete OBD connection and a real drive to calculate your final score & value.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 20),
                      _stepRow(
                        number: '1',
                        title: 'Vehicle Profile & 360° Inspection',
                        subtitle: 'Completed',
                        done: true,
                        active: false,
                      ),
                      _stepRow(
                        number: '2',
                        title: isTest ? 'Connect Simulated OBD (Testing)' : 'Connect ELM327 OBD-II Dongle',
                        subtitle: isTest
                            ? 'Ready — no car hardware needed'
                            : 'Plug into car OBD-II port & turn ignition ON',
                        done: false,
                        active: true,
                      ),
                      _stepRow(
                        number: '3',
                        title: isTest ? 'Run Simulated Drive (10 sec)' : 'Drive & Record Live Telemetry',
                        subtitle: isTest
                            ? 'Calculates live Engine + Driving ML scores'
                            : 'Engine RPM, Coolant, Faults & Driving style (≥ 2 min)',
                        done: false,
                        active: false,
                      ),
                      _stepRow(
                        number: '4',
                        title: 'Final Health Score & Resale Value',
                        subtitle: 'Unlocks automatically after Step 3',
                        done: false,
                        active: false,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // ── 2-Phase Lifecycle Banner (Phase 1: 1-2/3 Assessment vs Phase 2: Verified Live Monitor) ──
                if (isPhase2Verified)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.successGreen.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.successGreen.withOpacity(0.55)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user_rounded, color: AppColors.successGreen, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VERIFIED • LIVE FAULT MONITOR',
                                style: TextStyle(
                                  color: AppColors.successGreen,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Final VHS locked. App now monitors live engine faults & health.',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.warningAmber.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.warningAmber.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timelapse_rounded, color: AppColors.warningAmber, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phase 1: Assessment $verifiedTrips/3 Trips',
                                style: const TextStyle(
                                  color: AppColors.warningAmber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Complete 3 trips for Verified Final VHS',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.warningAmber.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$verifiedTrips / 3',
                            style: const TextStyle(
                              color: AppColors.warningAmber,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ── AFTER FINAL REPORT: Unlocked Final VHS Score & Breakdown ──
                VHSHeroGauge(
                  score: currentVHS.overallScore,
                  size: 205,
                  label: isTest
                      ? 'FINAL TEST SCORE'
                      : (isPhase2Verified ? 'VERIFIED FINAL VHS' : 'PRELIMINARY VHS'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Calculated from $verifiedTrips verified trip(s) + 360° inspection.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 18),
                const Text(
                  'FINAL SCORE BREAKDOWN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 10),
                FactorBreakdownCard(
                  title: 'Driving Style',
                  score: currentVHS.drivingFactorScore,
                  classification: currentVHS.drivingClassification,
                  icon: Icons.speed_rounded,
                  details: [
                    'Live driving (${tripProvider.vhsCalculator.liveDrivingWeightPct}% weight) fused with historical wear',
                    if (tripProvider.vhsCalculator.historicalWearAlert != null)
                      tripProvider.vhsCalculator.historicalWearAlert!,
                  ],
                ),
                FactorBreakdownCard(
                  title: 'Engine & OBD',
                  score: currentVHS.vehicleFactorScore,
                  classification: currentVHS.vehicleClassification,
                  icon: Icons.build_circle_outlined,
                  details: const ['RPM, engine temperature, mileage & fault codes'],
                ),
                FactorBreakdownCard(
                  title: 'Body & Cabin',
                  score: currentVHS.componentFactorScore ?? 0.0,
                  classification: VHSCalculator.scoreLabel(currentVHS.componentFactorScore ?? 0.0),
                  icon: Icons.car_repair_rounded,
                  details: const ['Chassis, exterior paint, interior, tyres & battery'],
                ),
              ],

              const SizedBox(height: 20),

              // ── Single Clear Primary Action ──
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isTest ? AppColors.warningAmber : AppColors.accentMint,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: onStartTripPressed,
                  icon: Icon(
                    tripProvider.isTripRunning
                        ? Icons.sensors
                        : (isTest ? Icons.science_rounded : Icons.bluetooth_connected),
                    size: 20,
                  ),
                  label: Text(
                    tripProvider.isTripRunning
                        ? 'View Active Trip'
                        : (isTest
                            ? 'Start Simulated Trip (Testing)'
                            : 'Connect OBD & Start Real Trip'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepRow({
    required String number,
    required String title,
    required String subtitle,
    required bool done,
    required bool active,
    bool isLast = false,
  }) {
    final Color circleColor = done
        ? AppColors.accentMint
        : (active ? AppColors.accentMint.withOpacity(0.25) : AppColors.darkBg);
    final Color borderColor = done || active ? AppColors.accentMint : AppColors.divider;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: circleColor,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Center(
              child: done
                  ? const Icon(Icons.check, size: 16, color: Colors.black)
                  : Text(
                      number,
                      style: TextStyle(
                        color: active ? AppColors.accentMint : AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: done || active ? Colors.white : AppColors.textSecondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: done ? AppColors.accentMint : AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
