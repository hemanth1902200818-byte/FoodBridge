import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/app_user_model.dart';
import '../controllers/auth_controller.dart';

class ProfileOnboardingScreen extends ConsumerStatefulWidget {
  const ProfileOnboardingScreen({super.key});

  @override
  ConsumerState<ProfileOnboardingScreen> createState() =>
      _ProfileOnboardingScreenState();
}

class _ProfileOnboardingScreenState
    extends ConsumerState<ProfileOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _orgNameController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _capacityController = TextEditingController(text: '100');
  final _addressController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _orgNameController.dispose();
    _regNumberController.dispose();
    _capacityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider).value;
    final actionState = ref.watch(authActionProvider);

    if (user != null && !_initialized) {
      _nameController.text = user.displayName;
      _phoneController.text = user.phoneNumber ?? '';
      _initialized = true;
    }

    final role = user?.role ?? UserRole.donor;

    return Scaffold(
      appBar: AppBar(title: const Text('Complete Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${role.label} Setup',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Required so handoffs and pickup alerts stay accountable.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (for handoff coordination)',
                  ),
                  validator: (v) => (v == null || v.trim().length < 8)
                      ? 'Enter a valid phone number'
                      : null,
                ),
                if (role == UserRole.ngo) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _orgNameController,
                    decoration:
                        const InputDecoration(labelText: 'NGO / Shelter Name'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter organization name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _regNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Darpan / Trust / CSR Registration ID',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter registration number'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _capacityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily Meal Capacity (servings)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Shelter / Pickup Drop-off Address',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter drop-off address'
                        : null,
                  ),
                ],
                const SizedBox(height: 26),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: (user == null || actionState.isLoading)
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;
                            await ref
                                .read(authActionProvider.notifier)
                                .completeOnboarding(
                                  uid: user.uid,
                                  role: role,
                                  displayName: _nameController.text,
                                  phoneNumber: _phoneController.text,
                                  organizationName: _orgNameController.text,
                                  registrationNumber: _regNumberController.text,
                                  dailyCapacityServings:
                                      int.tryParse(_capacityController.text) ??
                                          100,
                                  address: _addressController.text,
                                );
                            if (context.mounted) {
                              context.go('/home');
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: actionState.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Finish & Enter FoodBridge',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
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
