import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class PickedDeviceImage {
  const PickedDeviceImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Cross-platform device image picker (Android, iOS, Windows, Web)
/// returning in-memory bytes so Image.memory works identically everywhere.
class DeviceImagePickerService {
  DeviceImagePickerService._();

  static final ImagePicker _picker = ImagePicker();

  /// Optional test overrides for deterministic widget testing.
  static Future<PickedDeviceImage?> Function()? debugOverrideSinglePicker;
  static Future<List<PickedDeviceImage>> Function()? debugOverrideMultiPicker;

  static Future<PickedDeviceImage?> pickSingleImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    if (debugOverrideSinglePicker != null) {
      return debugOverrideSinglePicker!();
    }
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return PickedDeviceImage(name: file.name, bytes: bytes);
  }

  static Future<PickedDeviceImage?> pickFromCamera() async {
    return pickSingleImage(source: ImageSource.camera);
  }

  static Future<List<PickedDeviceImage>> pickMultipleImages() async {
    if (debugOverrideMultiPicker != null) {
      return debugOverrideMultiPicker!();
    }
    final List<XFile> files = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    if (files.isEmpty) return const [];
    final results = <PickedDeviceImage>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) {
        results.add(PickedDeviceImage(name: file.name, bytes: bytes));
      }
    }
    return results;
  }
}
