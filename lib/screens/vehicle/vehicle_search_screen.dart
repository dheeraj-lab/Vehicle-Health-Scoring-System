import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/oem_database.dart';

class VehicleSearchScreen extends StatefulWidget {
  final Function(IndianVehicle) onVehicleSelected;

  const VehicleSearchScreen({Key? key, required this.onVehicleSelected}) : super(key: key);

  @override
  State<VehicleSearchScreen> createState() => _VehicleSearchScreenState();
}

class _VehicleSearchScreenState extends State<VehicleSearchScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedBrand;
  String? _selectedModel;
  IndianVehicle? _selectedVariant;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  InputDecoration _dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      floatingLabelStyle: const TextStyle(color: AppColors.accentMint, fontSize: 13),
      filled: true,
      fillColor: AppColors.cardBgLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.divider.withOpacity(0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentMint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brands = OemDatabase.getBrands();
    final models = _selectedBrand != null ? OemDatabase.getModels(_selectedBrand!) : <String>[];
    final variants = (_selectedBrand != null && _selectedModel != null)
        ? OemDatabase.getVariants(_selectedBrand!, _selectedModel!)
        : <IndianVehicle>[];

    final quickSearchMatches = _searchQuery.trim().isEmpty
        ? <IndianVehicle>[]
        : OemDatabase.search(_searchQuery).take(6).toList();

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        title: const Text('Select Your Vehicle'),
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Search or choose your make, model, and variant.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),

              // ── Instant Search Bar ──
              TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search model (e.g. Swift, Creta, Nexon)',
                  hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.accentMint, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, color: AppColors.textMuted, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.cardBgLight,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                ),
                onChanged: (q) => setState(() => _searchQuery = q),
              ),

              if (quickSearchMatches.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: quickSearchMatches.map((v) {
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          v.isTwoWheeler ? Icons.two_wheeler : Icons.directions_car,
                          color: AppColors.accentMint,
                          size: 20,
                        ),
                        title: Text(v.displayName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        subtitle: Text(
                          '${v.fuelType.toUpperCase()} • ₹${(v.oemPrice / 100000).toStringAsFixed(2)}L • ${v.oemMileage} ${v.fuelType == "electric" ? "km/chg" : "km/l"}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                        ),
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _selectedBrand = v.brand;
                            _selectedModel = v.model;
                            _selectedVariant = v;
                            _searchQuery = '';
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // ── Brand Selection ──
              DropdownButtonFormField<String>(
                value: _selectedBrand,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _dropdownDecoration('Brand'),
                items: brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedBrand = val;
                    _selectedModel = null;
                    _selectedVariant = null;
                  });
                },
              ),
              const SizedBox(height: 14),

              // ── Model Selection ──
              DropdownButtonFormField<String>(
                value: _selectedModel,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _dropdownDecoration('Model'),
                items: models.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: _selectedBrand == null
                    ? null
                    : (val) {
                        setState(() {
                          _selectedModel = val;
                          _selectedVariant = null;
                        });
                      },
              ),
              const SizedBox(height: 14),

              // ── Variant Selection ──
              DropdownButtonFormField<IndianVehicle>(
                value: _selectedVariant,
                isExpanded: true,
                dropdownColor: AppColors.cardBgLight,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _dropdownDecoration('Variant'),
                items: variants
                    .map((v) => DropdownMenuItem(
                          value: v,
                          child: Text(
                            '${v.variant} • ${v.fuelType.toUpperCase()}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: _selectedModel == null
                    ? null
                    : (val) {
                        setState(() => _selectedVariant = val);
                      },
              ),

              const SizedBox(height: 22),

              if (_selectedVariant != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.accentMint.withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified, color: AppColors.accentMint, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedVariant!.displayName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.accentMint.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _selectedVariant!.fuelType.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.accentMint,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _specTile(
                              'Engine',
                              _selectedVariant!.engineCC > 0
                                  ? '${_selectedVariant!.engineCC} CC'
                                  : 'EV Motor',
                            ),
                          ),
                          Expanded(
                            child: _specTile(
                              'Max RPM / Torque',
                              '${_selectedVariant!.maxRpm} • ${_selectedVariant!.maxTorqueNm} Nm',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _specTile(
                              'Mileage',
                              _selectedVariant!.fuelType == 'electric'
                                  ? '${_selectedVariant!.oemMileage} km/chg'
                                  : '${_selectedVariant!.oemMileage} km/l',
                            ),
                          ),
                          Expanded(
                            child: _specTile(
                              'Ex-Showroom',
                              '₹${(_selectedVariant!.oemPrice / 100000).toStringAsFixed(2)}L',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentMint,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: AppColors.cardBgLight,
                    disabledForegroundColor: AppColors.textMuted,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _selectedVariant == null
                      ? null
                      : () => widget.onVehicleSelected(_selectedVariant!),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Continue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _specTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
