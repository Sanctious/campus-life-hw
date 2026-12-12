import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Picks an image from the gallery and keeps a private copy in the app's
/// documents folder (event posters, profile photo).
class ImageStore {
  ImageStore({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns the stored file path, or null when the user cancelled.
  Future<String?> pickAndStore(String folder) async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, folder));
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final target = p.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}$ext');
      await File(picked.path).copy(target);
      return target;
    } on PlatformException {
      return null;
    }
  }

  Future<void> delete(String? path) async {
    if (path == null) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  static bool exists(String? path) => path != null && File(path).existsSync();
}
