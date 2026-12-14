import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';
import '../core/constants/app_colors.dart';
import '../data/oem_database.dart';
import '../models/vehicle_profile.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/trip_provider.dart';
import '../services/ai/vhs_ai_advisor.dart';
import '../services/auth/auth_service.dart';
import '../services/ml/driving_behaviour_classifier.dart';
import '../services/ml/vehicle_condition_classifier.dart';
import '../services/rto_lookup_service.dart';
import 'vehicle/vehicle_info_form_screen.dart';
import 'vehicle/vehicle_search_screen.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onVehicleProfileTap;
  final VoidCallback? onOpenSmartTestTap;

  const SettingsScreen({
    super.key,
    this.onVehicleProfileTap,
    this.onOpenSmartTestTap,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final VhsAiAdvisor _aiAdvisor = VhsAiAdvisor();
  bool _hasGeminiKey = false;
  bool _hasCustomVahanKey = false;
  bool _clearingTestTrips = false;

  @override
  void initState() {
    super.initState();
    _loadApiStatuses();
  }

  Future<void> _loadApiStatuses() async {
    final geminiKey = await _aiAdvisor.getApiKey();
    final rtoConfig = await RtoLookupService.getApiConfig();
    final rtoKey = rtoConfig['key'] ?? '';
    if (!mounted) return;
    setState(() {
      _hasGeminiKey = geminiKey != null && geminiKey.isNotEmpty;
      _hasCustomVahanKey = rtoKey.isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final tripProvider = Provider.of<TripProvider>(context);
    final historyProvider = Provider.of<HistoryProvider>(context);
    final auth = Provider.of<AuthService>(context);
    final profile = settings.vehicleProfile;

    final simulatedTrips =
        historyProvider.trips.where((t) => t.isSimulated).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS & GARAGE'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Account ──
              _sectionHeader('ACCOUNT'),
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.accentMint.withOpacity(0.2),
                    backgroundImage: auth.photoUrl != null
                        ? NetworkImage(auth.photoUrl!)
                        : null,
                    child: auth.photoUrl == null
                        ? const Icon(Icons.person, color: AppColors.accentMint)
                        : null,
                  ),
                  title: Text(
                    auth.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    auth.userEmail.isNotEmpty
                        ? auth.userEmail
                        : 'Tap to set your name',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  onTap: () => _showEditNameDialog(context, auth),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: AppColors.accentMint, size: 19),
                        tooltip: 'Edit Name',
                        onPressed: () => _showEditNameDialog(context, auth),
                      ),
                      TextButton(
                        onPressed: () async => await auth.signOut(),
                        child: const Text(
                          'Sign Out',
                          style: TextStyle(color: AppColors.dangerCrimson),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Vehicle Profile, Ask AI & Multi-Car Garage ──
              _sectionHeader('VEHICLE PROFILE & GARAGE'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accentMint.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          profile?.isTwoWheeler == true
                              ? Icons.two_wheeler
                              : Icons.directions_car,
                          color: AppColors.accentMint,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        profile != null
                            ? '${profile.brand} ${profile.model} ${profile.variant}'
                            : 'Set Up Vehicle Profile',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        profile == null
                            ? 'Tap to select Make/Model & 360° Condition'
                            : '${profile.registrationNumber} • ${profile.exactAgeYears.toStringAsFixed(1)} yrs • ${profile.currentOdometerKm} km',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: AppColors.textSecondary,
                      ),
                      onTap: widget.onVehicleProfileTap,
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.accentMint,
                      ),
                      title: const Text('Ask AI Valuation & Health Advisor'),
                      subtitle: const Text(
                        'IRDAI IDV vs VHS Fair Value, faults & driving review',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: widget.onOpenSmartTestTap,
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.currency_rupee,
                        color: AppColors.accentMint,
                      ),
                      title: const Text('True Market Resale Valuation'),
                      subtitle: const Text(
                        'Itemized INR breakdown from OEM, age, km & OBD health',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          _showValuationDialog(context, profile, tripProvider),
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.garage_outlined,
                        color: AppColors.accentMint,
                      ),
                      title: Text(
                        'My Garage (${settings.garageVehicles.length} Vehicle${settings.garageVehicles.length == 1 ? "" : "s"})',
                      ),
                      subtitle: const Text(
                        'Switch active vehicle or add another car/bike',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(
                        Icons.add_circle_outline,
                        color: AppColors.accentMint,
                      ),
                      onTap: () => _showGarageSheet(context, settings),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── API & Integrations ──
              _sectionHeader('API & INTEGRATIONS'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.key_rounded,
                        color: AppColors.accentMint,
                      ),
                      title: const Text('Gemini AI Key'),
                      subtitle: Text(
                        _hasGeminiKey
                            ? 'Configured • Live Gemini 2.5 Flash advisor active'
                            : 'Not set • Using deterministic offline fallback',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      trailing: _statusBadge(
                        _hasGeminiKey ? 'LIVE' : 'OFFLINE',
                        _hasGeminiKey
                            ? AppColors.accentMint
                            : AppColors.textMuted,
                      ),
                      onTap: () => _showGeminiKeyDialog(context),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Data & Testing (Testing Build Only) ──
              if (AppConfig.isTestingBuild) ...[
                _sectionHeader('DATA & TESTING'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.cleaning_services_outlined,
                          color: AppColors.warningAmber,
                        ),
                        title: const Text('Clear Test Trips'),
                        subtitle: Text(
                          simulatedTrips.isEmpty
                              ? 'No simulated demo trips stored • Ready for real-car testing'
                              : '${simulatedTrips.length} simulated trip${simulatedTrips.length == 1 ? "" : "s"} found • Real OBD trips stay untouched',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        trailing: _clearingTestTrips
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.accentMint,
                                ),
                              )
                            : Icon(
                                Icons.delete_sweep_outlined,
                                color: simulatedTrips.isEmpty
                                    ? AppColors.textMuted
                                    : AppColors.warningAmber,
                              ),
                        onTap: _clearingTestTrips
                            ? null
                            : () => _confirmClearTestTrips(
                                  context,
                                  historyProvider,
                                  simulatedTrips.length,
                                ),
                      ),
                      const Divider(color: AppColors.dividerColor, height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.restart_alt_rounded,
                          color: AppColors.dangerCrimson,
                        ),
                        title: const Text(
                          'Reset App (Fresh New User)',
                          style: TextStyle(color: AppColors.dangerCrimson),
                        ),
                        subtitle: const Text(
                          'Wipes all local prefs, vehicle profile, trips & signs out to Login',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.dangerCrimson,
                        ),
                        onTap: () => _confirmResetApp(
                          context,
                          settings,
                          historyProvider,
                          auth,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],

              // ── Anti-Cheat Security & Alerts ──
              _sectionHeader('TELEMATICS SECURITY & ALERTS'),
              Card(
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(Icons.security, color: Colors.blueAccent),
                      title: Text('Strict Real OBD-II + Cleared-DTC Detection'),
                      subtitle: Text(
                        'Verifies live ECU RPM, real movement, and PID 01 31 (detects recently wiped Check Engine lights).',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.check_circle,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.warning_amber,
                        color: AppColors.warningAmber,
                      ),
                      title: const Text('OBD ECU Mismatch Detection'),
                      subtitle: const Text(
                        'Warns if connected OBD scanner telemetry conflicts with selected vehicle.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: settings.ecuMismatchAlertEnabled,
                      activeColor: AppColors.accentMint,
                      onChanged: (v) => settings.toggleEcuMismatchAlert(v),
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.volume_up_outlined,
                        color: AppColors.accentMint,
                      ),
                      title: const Text('Driving Alerts'),
                      subtitle: const Text(
                        'Audible alerts for harsh braking, acceleration, and sharp cornering',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      value: settings.audioAlertsEnabled,
                      activeColor: AppColors.accentMint,
                      onChanged: (val) => settings.toggleAudioAlerts(val),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── On-Device Ensemble ML Models ──
              _sectionHeader('ON-DEVICE ENSEMBLE ML MODELS'),
              Card(
                child: Column(
                  children: [
                    _mlModelTile(
                      'Driving Behaviour Classifier',
                      '31-Tree ExtraTrees • ${DrivingBehaviourClassifier.modelAccuracyPercent}% Held-Out Accuracy (14 IMU Features)',
                      Icons.psychology,
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    _mlModelTile(
                      'Engine & Powertrain OBD Classifier',
                      'Dual-Head Random Forest • ${VehicleConditionClassifier.obdModelAccuracyPercent}% Live OBD Accuracy',
                      Icons.precision_manufacturing,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Support & System Info ──
              _sectionHeader('SUPPORT & SYSTEM INFO'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.bug_report,
                        color: AppColors.dangerCrimson,
                      ),
                      title: const Text('Submit Diagnostic Feedback'),
                      subtitle: const Text(
                        'Report vehicle variant request or OBD dongle log',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showFeedbackDialog(context),
                    ),
                    const Divider(color: AppColors.dividerColor, height: 1),
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'VHS Production Engine v3.0 • 2-Phase OBD + Offline Indian OEM DB',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            'v3.0.0',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.accentMint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Gemini AI Key Dialog ──
  Future<void> _showGeminiKeyDialog(BuildContext context) async {
    final existing = await _aiAdvisor.getApiKey() ?? '';
    if (!context.mounted) return;

    final keyCtrl = TextEditingController(text: existing);
    bool obscure = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardBg,
          title: const Text(
            'Gemini AI API Key',
            style: TextStyle(color: AppColors.accentMint, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your Google AI Studio Gemini key for live AI explanations. Leave blank to use the free offline advisor.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: keyCtrl,
                obscureText: obscure,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Gemini API Key',
                  hintText: 'AIza...',
                  filled: true,
                  fillColor: AppColors.primaryNavyDark,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (existing.isNotEmpty)
              TextButton(
                onPressed: () async {
                  await _aiAdvisor.saveApiKey('');
                  await _loadApiStatuses();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Gemini API key cleared. Using offline advisor.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Clear',
                  style: TextStyle(color: AppColors.dangerCrimson),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentMint,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                final value = keyCtrl.text.trim();
                await _aiAdvisor.saveApiKey(value);
                await _loadApiStatuses();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        value.isEmpty
                            ? 'Gemini API key cleared.'
                            : 'Gemini AI API key saved.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    keyCtrl.dispose();
  }

  // ── VAHAN RC API Key Dialog ──
  Future<void> _showVahanKeyDialog(BuildContext context) async {
    final config = await RtoLookupService.getApiConfig();
    if (!context.mounted) return;

    final keyCtrl = TextEditingController(text: config['key'] ?? '');
    final hostCtrl = TextEditingController(
      text: config['host'] ?? RtoLookupService.defaultRapidApiHost,
    );
    bool obscure = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardBg,
          title: const Text(
            'VAHAN RC API Config',
            style: TextStyle(color: AppColors.accentMint, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Configure your RapidAPI VAHAN RC credentials for live Indian registration verification.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: keyCtrl,
                  obscureText: obscure,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'RapidAPI Key',
                    hintText: 'x-rapidapi-key',
                    filled: true,
                    fillColor: AppColors.primaryNavyDark,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hostCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'RapidAPI Host',
                    hintText: RtoLookupService.defaultRapidApiHost,
                    filled: true,
                    fillColor: AppColors.primaryNavyDark,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentMint,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                await RtoLookupService.saveApiConfig(
                  keyCtrl.text,
                  hostCtrl.text,
                );
                await _loadApiStatuses();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('VAHAN RC API configuration saved.'),
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    keyCtrl.dispose();
    hostCtrl.dispose();
  }

  // ── Clear Simulated Test Trips Dialog ──
  Future<void> _confirmClearTestTrips(
    BuildContext context,
    HistoryProvider historyProvider,
    int simulatedCount,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (simulatedCount == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No simulated test trips to clear.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: const Text(
          'Clear Test Trips?',
          style: TextStyle(color: AppColors.warningAmber, fontSize: 17),
        ),
        content: Text(
          'This will permanently remove $simulatedCount simulated demo trip${simulatedCount == 1 ? "" : "s"} from local storage and cloud sync.\n\nAll real OBD-II car trips will remain untouched.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warningAmber,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Test Trips'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _clearingTestTrips = true);
    try {
      final toDelete = historyProvider.trips
          .where((t) => t.isSimulated)
          .map((t) => t.id)
          .toList();

      for (final id in toDelete) {
        await historyProvider.deleteTrip(id);
      }

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Cleared ${toDelete.length} simulated test trip${toDelete.length == 1 ? "" : "s"}.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _clearingTestTrips = false);
      }
    }
  }

  void _showValuationDialog(
    BuildContext context,
    VehicleProfile? profile,
    TripProvider tripProvider,
  ) {
    if (profile == null || profile.basePriceAnchor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a vehicle with OEM/Purchase price first.'),
        ),
      );
      return;
    }

    final vhsScore = tripProvider.currentVHS.overallScore;
    final val =
        tripProvider.vhsCalculator.computeDetailedValuation(profile, vhsScore);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: const Text(
          'True Market Valuation',
          style: TextStyle(color: AppColors.accentMint),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${profile.brand} ${profile.model} ${profile.variant}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '${profile.exactAgeYears.toStringAsFixed(1)} yrs • ${profile.currentOdometerKm} km • VHS ${vhsScore.toStringAsFixed(1)}/100',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _valLine('Original / Purchase Price', val.anchorNewPriceInr,
                  base: true),
              _valLine(
                'Age & Brand Base Value',
                val.standardAgeDepreciatedInr,
                base: true,
              ),
              _valLine(
                'Odometer & Ownership Adj.',
                val.odometerAdjustmentInr + val.ownershipAdjustmentInr,
              ),
              _valLine('Engine & OBD Health Adj.', val.engineObdAdjustmentInr),
              _valLine(
                'Structure & Exterior Paint',
                val.structuralAdjustmentInr + val.exteriorPaintAdjustmentInr,
              ),
              _valLine(
                'Interior, Seats, AC & Tyres',
                val.interiorCabinAdjustmentInr +
                    val.tyresBatteryServiceAdjustmentInr,
              ),
              _valLine('Driving Care Adjustment', val.drivingCareAdjustmentInr),
              const Divider(color: AppColors.dividerColor, height: 20),
              Text(
                'Fair Private Buyer Price:\n₹${(val.fairPrivateResaleInr / 100000).toStringAsFixed(2)} Lakhs',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentMint,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Instant Dealer Trade-In: ₹${(val.dealerTradeInInr / 100000).toStringAsFixed(2)} Lakhs',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Colors.amberAccent,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (widget.onOpenSmartTestTap != null)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onOpenSmartTestTap!();
              },
              child: const Text(
                'ASK AI ADVISOR',
                style: TextStyle(color: Colors.amberAccent),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: AppColors.accentMint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _valLine(String k, double v, {bool base = false}) {
    String txt;
    Color c = AppColors.textSecondary;
    if (base) {
      txt = '₹${(v / 100000).toStringAsFixed(2)}L';
      c = Colors.white;
    } else if (v.abs() < 200) {
      txt = '₹0';
    } else if (v > 0) {
      txt = '+₹${(v / 1000).toStringAsFixed(1)}k';
      c = AppColors.accentMint;
    } else {
      txt = '-₹${(v.abs() / 1000).toStringAsFixed(1)}k';
      c = AppColors.dangerCrimson;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            txt,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  void _showGarageSheet(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'MY GARAGE (MULTI-VEHICLE)',
                style: TextStyle(
                  color: AppColors.accentMint,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              ...settings.garageVehicles.map((v) {
                final isActive = settings.vehicleProfile?.registrationNumber ==
                        v.registrationNumber &&
                    settings.vehicleProfile?.model == v.model;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    v.isTwoWheeler ? Icons.two_wheeler : Icons.directions_car,
                    color: isActive
                        ? AppColors.accentMint
                        : AppColors.textSecondary,
                  ),
                  title: Text(
                    '${v.brand} ${v.model} ${v.variant}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${v.registrationNumber} • ${v.currentOdometerKm} km',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: isActive
                      ? const Chip(
                          label: Text(
                            'ACTIVE',
                            style: TextStyle(fontSize: 10, color: Colors.black),
                          ),
                          backgroundColor: AppColors.accentMint,
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () async {
                                await settings.switchActiveVehicle(v);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: const Text('Select'),
                            ),
                            if (settings.garageVehicles.length > 1)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.dangerCrimson,
                                  size: 18,
                                ),
                                onPressed: () async {
                                  await settings.removeGarageVehicle(v);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              ),
                          ],
                        ),
                );
              }),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentMint,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  Navigator.pop(ctx);
                  final chosen = await navigator.push<IndianVehicle>(
                    MaterialPageRoute(
                      builder: (sCtx) => VehicleSearchScreen(
                        onVehicleSelected: (veh) =>
                            Navigator.of(sCtx).pop(veh),
                      ),
                    ),
                  );
                  if (chosen != null && mounted) {
                    await navigator.push(
                      MaterialPageRoute(
                        builder: (_) => VehicleInfoFormScreen(
                          initialVehicle: chosen,
                          isAddingNewCar: true,
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text(
                  'Add Another Vehicle to Garage',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedbackDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgLight,
        title: const Text('Feedback / Request Vehicle'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Describe issue or request a car/bike model...',
            filled: true,
            fillColor: AppColors.cardBg,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Feedback recorded! Thank you.')),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditNameDialog(BuildContext context, AuthService auth) async {
    final controller = TextEditingController(
      text: auth.displayName == 'User' ? '' : auth.displayName,
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgLight,
        title: const Text('Edit Profile Name', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Your Name',
            hintText: 'e.g. Dheeraj',
            filled: true,
            fillColor: AppColors.darkBg,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentMint,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              await auth.setDisplayName(controller.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _confirmResetApp(
    BuildContext context,
    SettingsProvider settings,
    HistoryProvider historyProvider,
    AuthService auth,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgLight,
        title: const Row(
          children: [
            Icon(Icons.restart_alt_rounded, color: AppColors.dangerCrimson, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Reset App (Fresh User)?',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
        content: const Text(
          'This will clear all saved trips, vehicle profiles, consent state, and sign you out so you can test the complete brand-new user onboarding flow from Login.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerCrimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset Everything'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await historyProvider.clearAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await settings.resetAll();
    await auth.signOut();
  }

  Widget _sectionHeader(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textMuted,
            letterSpacing: 1.0,
          ),
        ),
      );

  Widget _statusBadge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      );

  Widget _mlModelTile(String title, String subtitle, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: AppColors.accentMint),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
      trailing: _statusBadge('ACTIVE', AppColors.accentMint),
    );
  }
}
