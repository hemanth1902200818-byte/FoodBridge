import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

class PickedLocationResult {
  final double lat;
  final double lng;
  final String address;

  const PickedLocationResult({
    required this.lat,
    required this.lng,
    required this.address,
  });
}

class DeviceHelperService {
  static final ImagePicker _picker = ImagePicker();

  /// Captures or picks a photo and compresses it under ~120 KB Base64
  /// so it stores directly in Cloud Firestore on the $0 Spark plan.
  static Future<String?> pickAndCompressPhoto({required bool fromCamera}) async {
    final XFile? picked = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 75,
    );
    if (picked == null) return null;

    final compressedBytes = await FlutterImageCompress.compressWithFile(
      File(picked.path).absolute.path,
      minWidth: 640,
      minHeight: 640,
      quality: 60,
    );

    if (compressedBytes == null) return null;
    return base64Encode(compressedBytes);
  }

  /// Fetches live GPS coordinates and converts them to a readable street address.
  static Future<PickedLocationResult> getCurrentLocationWithAddress() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied in Settings.');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );

    String formattedAddress =
        '${pos.latitude.toStringAsFixed(5)},${pos.longitude.toStringAsFixed(5)}';
    try {
      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [
          p.name,
          p.subLocality,
          p.locality,
          p.administrativeArea,
          p.postalCode,
        ].where((e) => e != null && e.trim().isNotEmpty).toSet().toList();
        if (parts.isNotEmpty) {
          formattedAddress = parts.join(', ');
        }
      }
    } catch (_) {
      // Fallback to lat/lng string if offline geocoding is unavailable
    }

    return PickedLocationResult(
      lat: pos.latitude,
      lng: pos.longitude,
      address: formattedAddress,
    );
  }
}