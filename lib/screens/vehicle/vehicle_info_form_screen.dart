import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/oem_database.dart';
import '../../models/vehicle_profile.dart';
import '../../providers/settings_provider.dart';
import '../../services/rto_lookup_service.dart';
import 'vehicle_search_screen.dart';

class VehicleInfoFormScreen extends StatefulWidget {
  final IndianVehicle? initialVehicle;
  final bool isAddingNewCar;

  const VehicleInfoFormScreen({
    Key? key,
    this.initialVehicle,
    this.isAddingNewCar = false,
  }) : super(key: key);

  @override
  State<VehicleInfoFormScreen> createState() => _VehicleInfoFormScreenState();
}

class _VehicleInfoFormScreenState extends State<VehicleInfoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int _step = 0;
  static const int _totalSteps = 6;
  bool _saving = false;
  bool _fetchingRto = false;
  RtoLookupResult? _rtoResult;
  final ImagePicker _picker = ImagePicker();
  Uint8List? _exteriorPhotoBytes;
  Uint8List? _interiorPhotoBytes;
  Uint8List? _tyrePhotoBytes;

  late VehicleProfile _profile;

  final _regController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _odometerController = TextEditingController();
  final _mileageController = TextEditingController();
  final Map<String, TextEditingController> _tireControllers = {};

  static const Map<String, String> _carZoneLabels = {
    'front_bumper': 'Front Bumper',
    'bonnet': 'Bonnet / Hood',
    'roof': 'Roof Panel',
    'rear_bumper': 'Rear Bumper',
    'left_front': 'Left Front',
    'left_rear': 'Left Rear',
    'right_front': 'Right Front',
    'right_rear': 'Right Rear',
  };

  static const Map<String, String> _bikeZoneLabels = {
    'front_fender': 'Front Fender',
    'fuel_tank': 'Fuel Tank',
    'side_panels': 'Side Panels',
    'rear_tail': 'Rear & Exhaust',
  };

  static const List<String> _stepTitles = [
    'Vehicle Identity',
    'Age & Usage',
    'Structure & History',
    'Exterior & Glass',
    'Interior & Electricals',
    'Tyres & Battery',
  ];

  static const List<String> _stepSubtitles = [
    'Confirm your model and add an optional number.',
    'Purchase year, odometer, and service record.',
    'Chassis, accident claims, and flood check.',
    'Tap any panel to update its condition.',
    'Cabin seats, dashboard, AC, and switches.',
    'Tyre tread, battery age, and optional DOT codes.',
  ];

  @override
  void initState() {
    super.initState();
    final existing = context.read<SettingsProvider>().vehicleProfile;

    if (!widget.isAddingNewCar &&
        widget.initialVehicle == null &&
        existing != null &&
        existing.brand.isNotEmpty) {
      _profile = existing;
    } else if (widget.initialVehicle != null) {
      final v = widget.initialVehicle!;
      final is2W = v.isTwoWheeler;
      _profile = VehicleProfile(
        registrationNumber: '',
        rtoVerified: true,
        brand: v.brand,
        model: v.model,
        variant: v.variant,
        type: v.type,
        fuelType: v.fuelType,
        engineCC: v.engineCC,
        maxRpm: v.maxRpm,
        resaleRetention: v.resaleRetention,
        oemPrice: v.oemPrice,
        actualPurchasePrice: v.oemPrice,
        oemMileage: v.oemMileage,
        registrationYear: DateTime.now().year - 2,
        registrationMonth: 6,
        currentOdometerKm: 20000,
        exteriorZones: Map<String, String>.from(
          is2W ? VehicleProfile.defaultBikeZones : VehicleProfile.defaultCarZones,
        ),
      );
    } else {
      _profile = VehicleProfile.empty();
    }

    _regController.text = _profile.registrationNumber;
    _purchasePriceController.text = _profile.actualPurchasePrice > 0
        ? _profile.actualPurchasePrice.round().toString()
        : (_profile.oemPrice > 0 ? _profile.oemPrice.round().toString() : '');
    _odometerController.text =
        _profile.currentOdometerKm > 0 ? _profile.currentOdometerKm.toString() : '';
    _mileageController.text =
        _profile.observedMileageKmpl > 0 ? _profile.observedMileageKmpl.toStringAsFixed(1) : '';

    _initTireControllers();
  }

  void _initTireControllers() {
    _tireControllers.clear();
    final keys = !_profile.isTwoWheeler ? ['FL', 'FR', 'RL', 'RR'] : ['Front', 'Rear'];
    for (final pos in keys) {
      _tireControllers[pos] = TextEditingController(text: _profile.tireDotCodes[pos] ?? '');
    }
  }

  @override
  void dispose() {
    _regController.dispose();
    _purchasePriceController.dispose();
    _odometerController.dispose();
    _mileageController.dispose();
    for (final c in _tireControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDifferentVehicle() async {
    final chosen = await Navigator.of(context).push<IndianVehicle>(
      MaterialPageRoute(
        builder: (ctx) => VehicleSearchScreen(
          onVehicleSelected: (v) => Navigator.of(ctx).pop(v),
        ),
      ),
    );
    if (chosen != null) {
      setState(() {
        _profile = _profile.copyWith(
          brand: chosen.brand,
          model: chosen.model,
          variant: chosen.variant,
          type: chosen.type,
          fuelType: chosen.fuelType,
          engineCC: chosen.engineCC,
          maxRpm: chosen.maxRpm,
          resaleRetention: chosen.resaleRetention,
          oemPrice: chosen.oemPrice,
          actualPurchasePrice: chosen.oemPrice,
          oemMileage: chosen.oemMileage,
          exteriorZones: Map<String, String>.from(
            chosen.isTwoWheeler ? VehicleProfile.defaultBikeZones : VehicleProfile.defaultCarZones,
          ),
        );
        _purchasePriceController.text = chosen.oemPrice.round().toString();
        _initTireControllers();
      });
    }
  }

  InputDecoration _fieldDecoration(String label, {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      floatingLabelStyle: const TextStyle(color: AppColors.accentMint, fontSize: 13),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      prefixIcon: icon != null ? Icon(icon, color: AppColors.accentMint, size: 20) : null,
      filled: true,
      fillColor: AppColors.cardBgLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentMint),
      ),
    );
  }

  void _nextStep() {
    if (_step == 0 && _profile.brand.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your vehicle first.')),
      );
      return;
    }
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      _save();
    }
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (_profile.brand.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your vehicle first.')),
      );
      return;
    }
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final dotCodes = <String, String>{};
    _tireControllers.forEach((key, ctrl) {
      if (ctrl.text.trim().isNotEmpty) {
        dotCodes[key] = ctrl.text.trim();
      }
    });

    final enteredPrice = double.tryParse(_purchasePriceController.text.trim()) ?? _profile.oemPrice;
    final enteredOdo = int.tryParse(_odometerController.text.trim()) ?? _profile.currentOdometerKm;
    final enteredMileage = double.tryParse(_mileageController.text.trim()) ?? 0.0;
    final regText = _regController.text.trim().toUpperCase();

    final updated = _profile.copyWith(
      registrationNumber: regText.isNotEmpty ? regText : '${_profile.brand.toUpperCase()} ${_profile.model.toUpperCase()}',
      actualPurchasePrice: enteredPrice > 0 ? enteredPrice : _profile.oemPrice,
      currentOdometerKm: enteredOdo,
      observedMileageKmpl: enteredMileage,
      tireDotCodes: dotCodes,
      rtoVerified: true,
      inspectionCompleted: true,
    );

    final settings = context.read<SettingsProvider>();
    if (widget.isAddingNewCar) {
      await settings.addGarageVehicle(updated);
    } else {
      await settings.updateVehicleProfile(updated);
    }

    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context, updated);
    } else if (mounted) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        leading: (_step > 0 || Navigator.canPop(context))
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: _prevStep,
              )
            : null,
        title: Text(
          'Step ${_step + 1} of $_totalSteps',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          if (_step >= 2 && _step < _totalSteps - 1)
            TextButton(
              onPressed: _save,
              child: const Text('Skip & Save', style: TextStyle(color: AppColors.accentMint, fontSize: 13)),
            ),
        ],
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentMint))
          : SafeArea(
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Progress bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / _totalSteps,
                          minHeight: 4,
                          backgroundColor: AppColors.cardBgLight,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentMint),
                        ),
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _stepTitles[_step],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _stepSubtitles[_step],
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                            ),
                            const SizedBox(height: 24),
                            _buildStepContent(),
                          ],
                        ),
                      ),
                    ),

                    // Bottom CTA
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      decoration: BoxDecoration(
                        color: AppColors.darkBg,
                        border: Border(top: BorderSide(color: AppColors.divider.withOpacity(0.5))),
                      ),
                      child: Row(
                        children: [
                          if (_step > 0) ...[
                            Expanded(
                              flex: 1,
                              child: SizedBox(
                                height: 50,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textSecondary,
                                    side: const BorderSide(color: AppColors.divider),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  onPressed: _prevStep,
                                  child: const Text('Back', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentMint,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                onPressed: _nextStep,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _step == _totalSteps - 1
                                          ? (widget.isAddingNewCar ? 'Add Vehicle' : 'Save & Finish')
                                          : 'Continue',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      _step == _totalSteps - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildIdentityStep();
      case 1:
        return _buildUsageStep();
      case 2:
        return _buildStructureStep();
      case 3:
        return _buildExteriorStep();
      case 4:
        return _buildInteriorStep();
      case 5:
        return _buildTyresStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _fetchFromRegNumber() async {
    final raw = _regController.text.trim();
    if (raw.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid registration number (e.g. RJ14 CV 2023)')),
      );
      return;
    }
    setState(() => _fetchingRto = true);
    final res = await RtoLookupService.fetchLive(raw);
    if (!mounted) return;
    setState(() {
      _fetchingRto = false;
      _rtoResult = res;
      final v = res.matchedVehicle;
      _profile = _profile.copyWith(
        registrationNumber: res.normalizedReg,
        brand: v?.brand ?? _profile.brand,
        model: v?.model ?? _profile.model,
        variant: v?.variant ?? _profile.variant,
        type: v?.type ?? _profile.type,
        fuelType: res.fuelType ?? v?.fuelType ?? _profile.fuelType,
        engineCC: v?.engineCC ?? _profile.engineCC,
        maxRpm: v?.maxRpm ?? _profile.maxRpm,
        resaleRetention: v?.resaleRetention ?? _profile.resaleRetention,
        oemPrice: v?.oemPrice ?? _profile.oemPrice,
        actualPurchasePrice: v?.oemPrice ?? _profile.actualPurchasePrice,
        oemMileage: v?.oemMileage ?? _profile.oemMileage,
        exteriorZones: v != null
            ? Map<String, String>.from(
                v.isTwoWheeler ? VehicleProfile.defaultBikeZones : VehicleProfile.defaultCarZones,
              )
            : _profile.exteriorZones,
        registrationYear: res.registrationYear ?? _profile.registrationYear,
        registrationMonth: res.registrationMonth ?? _profile.registrationMonth,
        ownershipSerial: res.ownershipSerial ?? _profile.ownershipSerial,
        insuranceStatus: res.insuranceStatus ?? _profile.insuranceStatus,
        rtoVerified: res.isLiveVerified || res.isValidFormat,
      );
      if (v != null) {
        _purchasePriceController.text = v.oemPrice.round().toString();
        _initTireControllers();
      }
    });
  }

  Future<void> _showApiKeyDialog() async {
    final cfg = await RtoLookupService.getApiConfig();
    if (!mounted) return;
    final keyCtrl = TextEditingController(text: cfg['key']);
    final hostCtrl = TextEditingController(text: cfg['host']);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgLight,
        title: const Text('Live VAHAN API (RapidAPI)', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste your free RapidAPI key to fetch real VAHAN RC data (model, year, fuel, insurance, ownership).',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: _fieldDecoration('X-RapidAPI-Key', hint: 'Paste key here'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: hostCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: _fieldDecoration('X-RapidAPI-Host', hint: RtoLookupService.defaultRapidApiHost),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentMint, foregroundColor: Colors.black),
            onPressed: () async {
              await RtoLookupService.saveApiConfig(keyCtrl.text, hostCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('RapidAPI config saved. Tap Fetch now.')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPhoto(int stepIndex) async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (stepIndex == 3) _exteriorPhotoBytes = bytes;
      if (stepIndex == 4) _interiorPhotoBytes = bytes;
      if (stepIndex == 5) _tyrePhotoBytes = bytes;
    });
  }

  Widget _photoCard({
    required String title,
    required Uint8List? bytes,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBgLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bytes != null ? AppColors.accentMint.withOpacity(0.5) : AppColors.divider),
      ),
      child: bytes == null
          ? InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined, color: AppColors.accentMint, size: 20),
                    const SizedBox(width: 10),
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            )
          : Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(bytes, width: 64, height: 64, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Photo attached', style: TextStyle(color: AppColors.accentMint, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppColors.textSecondary, size: 20),
                  onPressed: onPick,
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.dangerCrimson, size: 20),
                  onPressed: onClear,
                ),
              ],
            ),
    );
  }

  Widget _buildIdentityStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _regController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: _fieldDecoration(
                  'Registration Number',
                  hint: 'e.g. RJ14 CV 2023',
                  icon: Icons.badge_outlined,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentMint,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _fetchingRto ? null : _fetchFromRegNumber,
                child: _fetchingRto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Text('Fetch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_rtoResult != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (_rtoResult!.isLiveVerified ? AppColors.accentMint : AppColors.secondaryTeal).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (_rtoResult!.isLiveVerified ? AppColors.accentMint : AppColors.divider).withOpacity(0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _rtoResult!.isLiveVerified
                          ? Icons.verified
                          : (_rtoResult!.isValidFormat ? Icons.location_on_outlined : Icons.error_outline),
                      color: _rtoResult!.isValidFormat ? AppColors.accentMint : AppColors.warningAmber,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _rtoResult!.rtoLocation,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _rtoResult!.errorMessage ?? _rtoResult!.sourceLabel,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                ),
                if (_rtoResult!.isLiveVerified) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      if (_rtoResult!.rcStatus != null)
                        Text('RC: ${_rtoResult!.rcStatus}', style: const TextStyle(color: AppColors.accentMint, fontSize: 11)),
                      if (_rtoResult!.insuranceUpto != null)
                        Text('Ins: ${_rtoResult!.insuranceUpto}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      if (_rtoResult!.pucUpto != null)
                        Text('PUC: ${_rtoResult!.pucUpto}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ],
              ],
            ),
          )
        else
          const Text(
            'Enter RC number & tap Fetch to decode RTO, or pick your vehicle below.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _profile.brand.isNotEmpty
                  ? AppColors.accentMint.withOpacity(0.35)
                  : AppColors.divider,
            ),
          ),
          child: _profile.brand.isNotEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _profile.isTwoWheeler ? Icons.two_wheeler : Icons.directions_car_filled,
                          color: AppColors.accentMint,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${_profile.brand} ${_profile.model} ${_profile.variant}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickDifferentVehicle,
                          child: const Text('Change', style: TextStyle(color: AppColors.accentMint)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_profile.fuelType.toUpperCase()} • ${_profile.engineCC > 0 ? "${_profile.engineCC} CC" : "EV"} • ₹${(_profile.oemPrice / 100000).toStringAsFixed(2)}L • ${_profile.oemMileage} km/l',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'No vehicle detected yet',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    TextButton(
                      onPressed: _pickDifferentVehicle,
                      child: const Text('Pick Manually', style: TextStyle(color: AppColors.accentMint)),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildUsageStep() {
    final now = DateTime.now();
    final currentYear = now.year;
    final years = List.generate(22, (i) => currentYear - i);
    final maxMonth = _profile.registrationYear == currentYear ? now.month : 12;
    final safeMonth = _profile.registrationMonth.clamp(1, maxMonth);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int>(
                value: years.contains(_profile.registrationYear) ? _profile.registrationYear : currentYear,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Reg Year'),
                items: years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                onChanged: (y) {
                  if (y != null) {
                    final clampedMonth = y == currentYear
                        ? _profile.registrationMonth.clamp(1, now.month)
                        : _profile.registrationMonth;
                    setState(() => _profile = _profile.copyWith(registrationYear: y, registrationMonth: clampedMonth));
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                value: safeMonth,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Month'),
                items: List.generate(maxMonth, (i) => DropdownMenuItem(value: i + 1, child: Text('M${i + 1}'))),
                onChanged: (m) {
                  if (m != null) setState(() => _profile = _profile.copyWith(registrationMonth: m));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _purchasePriceController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Purchase Price (₹)', hint: '780000'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                value: _profile.ownershipSerial,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Ownership'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('1st Owner')),
                  DropdownMenuItem(value: 2, child: Text('2nd Owner')),
                  DropdownMenuItem(value: 3, child: Text('3rd+ Owner')),
                ],
                onChanged: (o) {
                  if (o != null) setState(() => _profile = _profile.copyWith(ownershipSerial: o));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _odometerController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Odometer (km)', hint: '34500').copyWith(
                  helperText: 'Auto-updated by OBD when supported',
                  helperStyle: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _mileageController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Real Mileage (opt)', hint: '${_profile.oemMileage}').copyWith(
                  helperText: 'Auto-updated by OBD when supported',
                  helperStyle: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _profile.serviceHistory,
                isExpanded: true,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Service Record'),
                items: const [
                  DropdownMenuItem(value: 'authorized', child: Text('OEM Showroom')),
                  DropdownMenuItem(value: 'local', child: Text('Local Garage')),
                  DropdownMenuItem(value: 'irregular', child: Text('Irregular')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _profile = _profile.copyWith(serviceHistory: v));
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _profile.insuranceStatus,
                isExpanded: true,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Insurance'),
                items: const [
                  DropdownMenuItem(value: 'comprehensive', child: Text('Comprehensive')),
                  DropdownMenuItem(value: 'third_party', child: Text('Third-Party')),
                  DropdownMenuItem(value: 'expired', child: Text('Expired')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _profile = _profile.copyWith(insuranceStatus: v));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStructureStep() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _profile.structuralStatus,
          isExpanded: true,
          dropdownColor: AppColors.cardBgLight,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _fieldDecoration('Chassis & Pillars'),
          items: const [
            DropdownMenuItem(value: 'intact', child: Text('Factory Intact')),
            DropdownMenuItem(value: 'minor_repair', child: Text('Minor Apron Repair')),
            DropdownMenuItem(value: 'major_damage', child: Text('Major Structural Damage')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _profile = _profile.copyWith(structuralStatus: v));
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _profile.accidentHistory,
          isExpanded: true,
          dropdownColor: AppColors.cardBgLight,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _fieldDecoration('Accident Claims'),
          items: const [
            DropdownMenuItem(value: 'none', child: Text('No Claims (Clean)')),
            DropdownMenuItem(value: 'minor', child: Text('Minor Claim')),
            DropdownMenuItem(value: 'major', child: Text('Major Collision Claim')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _profile = _profile.copyWith(accidentHistory: v));
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Flood or Heavy Rust',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
            value: _profile.floodOrRustDamage,
            activeColor: AppColors.dangerCrimson,
            onChanged: (val) => setState(() => _profile = _profile.copyWith(floodOrRustDamage: val)),
          ),
        ),
      ],
    );
  }

  Widget _buildExteriorStep() {
    final zoneLabels = _profile.isTwoWheeler ? _bikeZoneLabels : _carZoneLabels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _photoCard(
          title: 'Add Exterior Photo (Optional)',
          bytes: _exteriorPhotoBytes,
          onPick: () => _pickPhoto(3),
          onClear: () => setState(() => _exteriorPhotoBytes = null),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: zoneLabels.entries.map((entry) {
            final status = _profile.exteriorZones[entry.key] ?? 'original';
            return _buildExteriorZoneChip(entry.key, entry.value, status);
          }).toList(),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          value: _profile.glassCondition,
          isExpanded: true,
          dropdownColor: AppColors.cardBgLight,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _fieldDecoration('Glass & Lights'),
          items: const [
            DropdownMenuItem(value: 'intact', child: Text('All Clear & Original')),
            DropdownMenuItem(value: 'chipped', child: Text('Minor Chip / Foggy Lamp')),
            DropdownMenuItem(value: 'cracked', child: Text('Cracked Glass / Broken Lamp')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _profile = _profile.copyWith(glassCondition: v));
          },
        ),
      ],
    );
  }

  Widget _buildInteriorStep() {
    return Column(
      children: [
        _photoCard(
          title: 'Add Interior Photo (Optional)',
          bytes: _interiorPhotoBytes,
          onPick: () => _pickPhoto(4),
          onClear: () => setState(() => _interiorPhotoBytes = null),
        ),
        DropdownButtonFormField<String>(
          value: _profile.seatCondition,
          isExpanded: true,
          dropdownColor: AppColors.cardBgLight,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _fieldDecoration('Seats & Upholstery'),
          items: const [
            DropdownMenuItem(value: 'mint', child: Text('Clean / Mint')),
            DropdownMenuItem(value: 'normal_wear', child: Text('Normal Wear')),
            DropdownMenuItem(value: 'stained', child: Text('Stained Covers')),
            DropdownMenuItem(value: 'torn', child: Text('Torn / Sagging')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _profile = _profile.copyWith(seatCondition: v));
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _profile.dashboardTrimCondition,
                isExpanded: true,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Dashboard'),
                items: const [
                  DropdownMenuItem(value: 'intact', child: Text('Clean')),
                  DropdownMenuItem(value: 'scratched', child: Text('Scratched')),
                  DropdownMenuItem(value: 'cracked', child: Text('Cracked')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _profile = _profile.copyWith(dashboardTrimCondition: v));
                },
              ),
            ),
            if (!_profile.isTwoWheeler) ...[
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _profile.acCondition,
                  isExpanded: true,
                  dropdownColor: AppColors.cardBgLight,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: _fieldDecoration('AC & Heater'),
                  items: const [
                    DropdownMenuItem(value: 'chilled', child: Text('Chilled')),
                    DropdownMenuItem(value: 'weak', child: Text('Weak')),
                    DropdownMenuItem(value: 'not_working', child: Text('Not Working')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _profile = _profile.copyWith(acCondition: v));
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _profile.electricalsCondition,
          isExpanded: true,
          dropdownColor: AppColors.cardBgLight,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _fieldDecoration('Electricals & Switches'),
          items: const [
            DropdownMenuItem(value: 'all_working', child: Text('All Working')),
            DropdownMenuItem(value: 'minor_fault', child: Text('Minor Switch Issue')),
            DropdownMenuItem(value: 'major_fault', child: Text('Wiring / Cluster Issue')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _profile = _profile.copyWith(electricalsCondition: v));
          },
        ),
      ],
    );
  }

  Widget _buildTyresStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _photoCard(
          title: 'Add Tyre / Battery Photo (Optional)',
          bytes: _tyrePhotoBytes,
          onPick: () => _pickPhoto(5),
          onClear: () => setState(() => _tyrePhotoBytes = null),
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<String>(
                value: _profile.tyreTreadCondition,
                isExpanded: true,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Tyre Tread'),
                items: const [
                  DropdownMenuItem(value: 'above_75', child: Text('>75% (Like New)')),
                  DropdownMenuItem(value: '50_to_75', child: Text('50–75% (Good)')),
                  DropdownMenuItem(value: '25_to_50', child: Text('25–50% (Aging)')),
                  DropdownMenuItem(value: 'below_25', child: Text('<25% (Replace)')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _profile = _profile.copyWith(tyreTreadCondition: v));
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                value: [6, 12, 24, 36, 48].contains(_profile.batteryAgeMonths)
                    ? _profile.batteryAgeMonths
                    : 12,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _fieldDecoration('Battery Age'),
                items: const [
                  DropdownMenuItem(value: 6, child: Text('< 1 Yr')),
                  DropdownMenuItem(value: 12, child: Text('1–2 Yrs')),
                  DropdownMenuItem(value: 24, child: Text('2–3 Yrs')),
                  DropdownMenuItem(value: 36, child: Text('3–4 Yrs')),
                  DropdownMenuItem(value: 48, child: Text('4+ Yrs')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _profile = _profile.copyWith(batteryAgeMonths: v));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Tyre DOT Codes (Optional)', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: _profile.isTwoWheeler ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          children: _tireControllers.entries
              .map((e) => TextFormField(
                    controller: e.value,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: _fieldDecoration('${e.key} DOT', hint: '3823').copyWith(
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildExteriorZoneChip(String key, String label, String currentStatus) {
    const order = ['original', 'scratch', 'dent', 'repainted', 'replaced'];
    const display = {
      'original': 'Original',
      'scratch': 'Scratch',
      'dent': 'Dent',
      'repainted': 'Repainted',
      'replaced': 'Replaced',
    };
    Color color;
    switch (currentStatus) {
      case 'original':
        color = AppColors.accentMint;
        break;
      case 'scratch':
        color = Colors.lightBlueAccent;
        break;
      case 'dent':
        color = AppColors.warningAmber;
        break;
      case 'repainted':
        color = Colors.orangeAccent;
        break;
      default:
        color = AppColors.dangerCrimson;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        final nextIdx = (order.indexOf(currentStatus) + 1) % order.length;
        final updatedZones = Map<String, String>.from(_profile.exteriorZones);
        updatedZones[key] = order[nextIdx];
        setState(() {
          _profile = _profile.copyWith(exteriorZones: updatedZones);
        });
      },
      child: Container(
        width: (MediaQuery.of(context).size.width - 52) / 2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              display[currentStatus] ?? currentStatus,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
