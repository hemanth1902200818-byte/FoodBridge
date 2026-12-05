import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/device_helper_service.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import 'shareable_impact_card.dart';

class RoleProfileView extends ConsumerStatefulWidget {
  final AppUserModel user;

  const RoleProfileView({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<RoleProfileView> createState() => _RoleProfileViewState();
}

class _RoleProfileViewState extends ConsumerState<RoleProfileView> {
  final _picker = ImagePicker();
  bool _uploadingPhoto = false;
  bool _savingProfile = false;

  Future<void> _pickAndSavePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 75);
      if (picked == null) return;

      setState(() => _uploadingPhoto = true);

      final compressedBytes = await FlutterImageCompress.compressWithFile(
        picked.path,
        minWidth: 320,
        minHeight: 320,
        quality: 68,
      );

      if (compressedBytes == null) return;

      final base64Image = base64Encode(compressedBytes);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({
        'photoBase64': base64Image,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text('Could not update photo: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderSoft,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Update Profile Photo',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppColors.primaryGreen),
              title: const Text('Take Photo with Camera',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndSavePhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.primaryGreen),
              title: const Text('Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndSavePhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openEditProfileDialog(Map<String, dynamic> liveData) {
    final nameController = TextEditingController(
      text: liveData['displayName']?.toString() ?? widget.user.displayName,
    );
    final phoneController = TextEditingController(
      text: liveData['phone']?.toString() ?? '',
    );
    final addressController = TextEditingController(
      text: liveData['address']?.toString() ?? '',
    );
    final orgController = TextEditingController(
      text: liveData['organization']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Profile Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: orgController,
                decoration: InputDecoration(
                  labelText: widget.user.role == UserRole.ngo
                      ? 'NGO / Trust Name'
                      : widget.user.role == UserRole.donor
                          ? 'Hotel / Restaurant / Organization (Optional)'
                          : 'Vehicle / Hub / Organization (Optional)',
                  prefixIcon: const Icon(Icons.business_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'Base Area / Address',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  suffixIcon: IconButton(
                    tooltip: 'Use Current GPS',
                    icon: const Icon(Icons.my_location_rounded,
                        color: AppColors.primaryGreen),
                    onPressed: () async {
                      try {
                        final loc = await DeviceHelperService
                            .getCurrentLocationWithAddress();
                        addressController.text = loc.address;
                      } catch (_) {}
                    },
                  ),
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
            onPressed: _savingProfile
                ? null
                : () async {
                    if (nameController.text.trim().isEmpty) return;
                    setState(() => _savingProfile = true);
                    try {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(widget.user.uid)
                          .set({
                        'displayName': nameController.text.trim(),
                        'phone': phoneController.text.trim(),
                        'organization': orgController.text.trim(),
                        'address': addressController.text.trim(),
                        'updatedAt': FieldValue.serverTimestamp(),
                      }, SetOptions(merge: true));

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Profile details saved!')),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _savingProfile = false);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Save Changes',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final roleLabel = user.role?.label ?? 'Participant';

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snap) {
        final data = (snap.data?.data() as Map<String, dynamic>?) ?? {};
        final displayName =
            data['displayName']?.toString() ?? user.displayName;
        final email = data['email']?.toString() ?? user.email ?? 'Not linked';
        final phone = data['phone']?.toString() ?? '';
        final org = data['organization']?.toString() ?? '';
        final address = data['address']?.toString() ?? '';
        final photoBase64 = data['photoBase64']?.toString();

        ImageProvider? avatarImage;
        if (photoBase64 != null && photoBase64.isNotEmpty) {
          try {
            avatarImage = MemoryImage(base64Decode(photoBase64));
          } catch (_) {}
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            // Profile Header Card with Camera Photo Update
            DepthCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.softMint,
                        backgroundImage: avatarImage,
                        child: _uploadingPhoto
                            ? const CircularProgressIndicator(
                                color: AppColors.primaryGreen)
                            : avatarImage == null
                                ? Text(
                                    displayName.isNotEmpty
                                        ? displayName[0].toUpperCase()
                                        : 'F',
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primaryGreen,
                                    ),
                                  )
                                : null,
                      ),
                      InkWell(
                        onTap: _uploadingPhoto ? null : _showPhotoPickerSheet,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.softMint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            size: 14, color: AppColors.primaryGreen),
                        const SizedBox(width: 5),
                        Text(
                          '$roleLabel · Locked Workspace',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _openEditProfileDialog(data),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text(
                        'Edit Profile & Address',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Complete Account Information Card
            DepthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Account & Verification Details',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Assigned Role',
                    value: roleLabel,
                  ),
                  _InfoRow(
                    icon: Icons.email_outlined,
                    label: 'Google Email',
                    value: email,
                  ),
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Mobile Number',
                    value: phone.isEmpty ? 'Tap Edit Profile to add' : phone,
                  ),
                  _InfoRow(
                    icon: Icons.business_outlined,
                    label: 'Organization / Hub',
                    value: org.isEmpty ? 'Individual Participant' : org,
                  ),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Base Location',
                    value: address.isEmpty ? 'Tap Edit Profile to set' : address,
                  ),
                  _InfoRow(
                    icon: Icons.fingerprint_rounded,
                    label: 'Member ID',
                    value: user.uid.substring(0, 10).toUpperCase(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Impact & Contribution Stats Card
            DepthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Verified Activity Metrics',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      _StatMetric('Meals Saved', '${user.stats.mealsSaved}'),
                      _StatMetric(
                          'Rescues Done', '${user.stats.rescuesCompleted}'),
                      _StatMetric('CO2 Prevented',
                          '${user.stats.co2KgPrevented.toStringAsFixed(1)} kg'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Shareable Impact Certificate
            ShareableImpactSection(user: user),
            const SizedBox(height: 16),

            // Sign Out Button
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () =>
                    ref.read(authActionProvider.notifier).signOut(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.dangerRed,
                  side: const BorderSide(color: AppColors.dangerRed),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Sign Out of Account',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primaryGreen),
          const SizedBox(width: 10),
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  final String label;
  final String value;
  const _StatMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style:
                const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}