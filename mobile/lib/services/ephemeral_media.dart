import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Capture photo/video into app-private temp only (never gallery),
/// then delete immediately after the caller finishes sending.
class EphemeralMedia {
  EphemeralMedia._();

  static final ImagePicker _picker = ImagePicker();

  static Future<Directory> _dir() async {
    final root = await getTemporaryDirectory();
    final dir = Directory(p.join(root.path, 'ephemeral_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copy picker result into our private temp folder and drop the original path file if possible.
  static Future<File?> _materialize(XFile? picked, String prefix, String fallbackExt) async {
    if (picked == null) return null;
    final dir = await _dir();
    final ext = p.extension(picked.path).isNotEmpty
        ? p.extension(picked.path)
        : (picked.name.contains('.') ? '.${picked.name.split('.').last}' : fallbackExt);
    final dest = File(
      p.join(dir.path, '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext'),
    );
    await picked.saveTo(dest.path);

    // Best-effort delete of picker temp / any accidental public path.
    try {
      final original = File(picked.path);
      if (await original.exists() && original.path != dest.path) {
        await original.delete();
      }
    } catch (_) {}

    return dest;
  }

  static Future<void> deleteQuietly(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Camera photo only — does not open album; writes to private temp.
  static Future<File?> capturePhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
      requestFullMetadata: false,
    );
    return _materialize(picked, 'cam', '.jpg');
  }

  /// Camera video only — does not open album; writes to private temp.
  static Future<File?> captureVideo({Duration maxDuration = const Duration(minutes: 2)}) async {
    final picked = await _picker.pickVideo(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxDuration: maxDuration,
    );
    return _materialize(picked, 'vid', '.mp4');
  }
}
