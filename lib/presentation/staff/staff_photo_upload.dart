import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Staff photo capture + upload.
///
/// All staff-writable buckets share the same storage convention:
/// the first path segment must be `auth.uid()` (enforced by RLS).
/// Returns the storage path on success, null when the user cancels.
class StaffPhotoUpload {
  StaffPhotoUpload._();

  static final ImagePicker _picker = ImagePicker();

  /// Pick a photo (camera first, gallery fallback via source param) and
  /// upload it to [bucket] under `{uid}/[folder]/<timestamp>.jpg`.
  /// [folder] is a second-level prefix, e.g. the request/order id.
  static Future<String?> pickAndUpload({
    required String bucket,
    String? folder,
    ImageSource source = ImageSource.camera,
  }) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return null;

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 80,
      );
    } catch (e) {
      // Camera permission denied / no camera — fall back to gallery.
      if (source == ImageSource.camera) {
        return pickAndUpload(bucket: bucket, folder: folder, source: ImageSource.gallery);
      }
      if (kDebugMode) debugPrint('staff photo pick failed: $e');
      return null;
    }
    if (picked == null) return null;

    final Uint8List bytes = await picked.readAsBytes();
    final ext = picked.name.contains('.')
        ? picked.name.split('.').last.toLowerCase()
        : 'jpg';
    final mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = folder == null || folder.isEmpty
        ? '$uid/$ts.$ext'
        : '$uid/$folder/$ts.$ext';

    await Supabase.instance.client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false),
        ).timeout(const Duration(seconds: 20));
    return path;
  }
}
