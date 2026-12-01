import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/device_helper_service.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/food_listing_model.dart';
import '../controllers/listings_controller.dart';

class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({super.key});

  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _quantityController = TextEditingController(text: '25');
  final _storageController =
      TextEditingController(text: 'Packed in clean sealed containers');
  final _allergensController = TextEditingController();
  final _addressController = TextEditingController();

  FoodCategory _category = FoodCategory.freshCooked;
  DietaryType _dietaryType = DietaryType.veg;
  String _unit = 'meals';
  int _safeHours = 3;
  String? _photoBase64;
  double _lat = 12.9716;
  double _lng = 77.5946;
  bool _fetchingLocation = false;
  bool _pickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _detectGpsLocation();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _quantityController.dispose();
    _storageController.dispose();
    _allergensController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _detectGpsLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      final result = await DeviceHelperService.getCurrentLocationWithAddress();
      if (!mounted) return;
      setState(() {
        _lat = result.lat;
        _lng = result.lng;
        _addressController.text = result.address;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }

  Future<void> _capturePhoto(bool fromCamera) async {
    setState(() => _pickingPhoto = true);
    try {
      final b64 =
          await DeviceHelperService.pickAndCompressPhoto(fromCamera: fromCamera);
      if (b64 != null && mounted) {
        setState(() => _photoBase64 = b64);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider).value;
    final actionState = ref.watch(listingActionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Post Surplus Food',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Category Toggle (Fresh Cooked vs Packaged Reserve)
                DepthCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1. Food Handling Category',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: FoodCategory.values.map((cat) {
                          final selected = _category == cat;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: cat == FoodCategory.freshCooked ? 6 : 0,
                                left: cat == FoodCategory.packagedReserve ? 6 : 0,
                              ),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _category = cat;
                                    _unit = cat == FoodCategory.freshCooked
                                        ? 'meals'
                                        : 'kg / packs';
                                    _safeHours = cat == FoodCategory.freshCooked
                                        ? 3
                                        : 720;
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primaryGreen
                                        : AppColors.backgroundLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primaryGreen
                                          : AppColors.borderSoft,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        cat == FoodCategory.freshCooked
                                            ? Icons.local_fire_department_rounded
                                            : Icons.inventory_2_rounded,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.primaryGreen,
                                        size: 22,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        cat.label,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Food Details & Quantity
                DepthCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '2. Meal & Quantity Details',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Food Item / Menu Description',
                          hintText: 'e.g., Veg Biryani, Dal Rice & Chapati Boxes',
                        ),
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Enter food description'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: DietaryType.values.map((d) {
                          final selected = _dietaryType == d;
                          return ChoiceChip(
                            label: Text(d.label),
                            selected: selected,
                            selectedColor: AppColors.softMint,
                            onSelected: (_) => setState(() => _dietaryType = d),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _quantityController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Available Quantity',
                              ),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                if (n == null || n <= 0) {
                                  return 'Enter valid count';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              initialValue: _unit,
                              decoration:
                                  const InputDecoration(labelText: 'Unit'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'meals', child: Text('Meals / Boxes')),
                                DropdownMenuItem(
                                    value: 'kg / packs',
                                    child: Text('Kg / Packs')),
                                DropdownMenuItem(
                                    value: 'trays', child: Text('Bulk Trays')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _unit = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _storageController,
                        decoration: const InputDecoration(
                          labelText: 'Storage & Packaging Condition',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _allergensController,
                        decoration: const InputDecoration(
                          labelText: 'Allergen Note (optional)',
                          hintText: 'e.g., Contains nuts, dairy, gluten',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Safe Consumption Window
                DepthCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '3. Safe Collection Window',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _safeHours <= 2
                                  ? AppColors.dangerRed.withValues(alpha: 0.12)
                                  : AppColors.softMint,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _category == FoodCategory.freshCooked
                                  ? 'Next $_safeHours hrs'
                                  : '${(_safeHours / 24).round()} days shelf-life',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _safeHours <= 2
                                    ? AppColors.dangerRed
                                    : AppColors.primaryGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_category == FoodCategory.freshCooked)
                        Slider(
                          value: _safeHours.toDouble(),
                          min: 1,
                          max: 8,
                          divisions: 7,
                          activeColor: AppColors.primaryGreen,
                          label: '$_safeHours hours',
                          onChanged: (val) =>
                              setState(() => _safeHours = val.round()),
                        )
                      else
                        Slider(
                          value: (_safeHours / 24).clamp(1, 90).toDouble(),
                          min: 1,
                          max: 90,
                          divisions: 89,
                          activeColor: AppColors.primaryGreen,
                          label: '${(_safeHours / 24).round()} days',
                          onChanged: (val) =>
                              setState(() => _safeHours = val.round() * 24),
                        ),
                      const Text(
                        'FSSAI Safety Rule: Cooked food must be collected and distributed promptly within its safe handling window.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 4. Live Photo & GPS Location
                DepthCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '4. Photo Verification & Pickup GPS',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_photoBase64 != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            base64Decode(_photoBase64!),
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      if (_photoBase64 != null) const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickingPhoto
                                  ? null
                                  : () => _capturePhoto(true),
                              icon: const Icon(Icons.camera_alt_rounded, size: 18),
                              label: const Text('Camera'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickingPhoto
                                  ? null
                                  : () => _capturePhoto(false),
                              icon: const Icon(Icons.photo_library_rounded,
                                  size: 18),
                              label: const Text('Gallery'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Pickup Street Address / Landmark',
                          suffixIcon: IconButton(
                            tooltip: 'Refresh GPS',
                            onPressed:
                                _fetchingLocation ? null : _detectGpsLocation,
                            icon: _fetchingLocation
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.my_location_rounded,
                                    color: AppColors.primaryGreen),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().length < 5)
                            ? 'Enter pickup address'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Submit CTA
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: (user == null || actionState.isLoading)
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;
                            final now = DateTime.now();
                            final ok = await ref
                                .read(listingActionProvider.notifier)
                                .runAction(
                                  () => ref
                                      .read(foodListingRepositoryProvider)
                                      .createListing(
                                        donorUid: user.uid,
                                        donorName: user.displayName,
                                        donorPhone: user.phoneNumber ?? '',
                                        title: _titleController.text,
                                        category: _category,
                                        dietaryType: _dietaryType,
                                        storageCondition:
                                            _storageController.text,
                                        allergens: _allergensController.text,
                                        photoBase64: _photoBase64,
                                        quantityListed: int.parse(
                                            _quantityController.text.trim()),
                                        quantityUnit: _unit,
                                        preparedAt: now,
                                        safeUntil: now
                                            .add(Duration(hours: _safeHours)),
                                        pickupAddress: _addressController.text,
                                        pickupLat: _lat,
                                        pickupLng: _lng,
                                      ),
                                );
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Surplus food published! Nearby partners & volunteers alerted.'),
                                ),
                              );
                              context.pop();
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.bolt_rounded),
                    label: actionState.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Publish Live Food Rescue',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}